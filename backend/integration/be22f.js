import {auditCheckout,beforeCheckout} from './be22o.js'
import {lifecycleDocs,verifyLifecycle,withOrderWrites} from './be22n.js'
import {orderDocs,verifyOrders,withOrderRead} from './be22m.js'
import {withRoom,verifyRoom} from './be22l.js'
import {verifyPersonal,withCheckout} from './be22k.js'
import {withPreview,verifyPreview} from './be22j.js'
import {verifyInventoryWait} from './be22h.js'
import {rehearseV2} from './be22i.js'
import {probePool,verifyStockChange} from './be22g.js'
import assert from 'node:assert/strict'
import {randomBytes} from 'node:crypto'
import {once} from 'node:events'
import {readFileSync} from 'node:fs'
import mysql from 'mysql2/promise'
import {createApp} from '../src/app.js'
import {mysqlMember,digest} from '../src/member/mysql.js'
import {readOnlyShop} from '../src/catalog/mysql.js'
import {targetPort} from './be22e.js'

const secret=()=>randomBytes(24).toString('hex')
const owners=['u_auth_owner','session_owner','cart_owner']
const routes={
  auth:['gear_identity.credential_snapshot','gear_identity.open_session'],
  logout:['gear_service.session_logout'],
  self:['gear_service.be22c_me','gear_service.be22c_cart'],
  cart:['gear_service.cart_open','gear_service.cart_set_line','gear_service.be22c_quantity']
}
const shop=[
  '(id,category_id,brand_id,name,image_url,kind) ON gear_calling_dev.products',
  '(id,product_id,status,unit_price,variant,code,specs,version) ON gear_calling_dev.skus',
  '(id,slug,name) ON gear_calling_dev.categories','(id,name) ON gear_calling_dev.brands',
  '(sku_id,on_hand) ON gear_calling_dev.inventory'
]
const ownerGrants=['identity-grants.inc','17_sessions_grants.inc','15_cart_grants.inc']
  .flatMap(name=>readFileSync(new URL('../../database/lab/I5C/base/routines/'+name,import.meta.url),'utf8').split(/\r?\n/))
  .filter(line=>line.startsWith('GRANT ') && !line.includes('session_list') &&
    owners.some(name=>line.endsWith(" TO '"+name+"'@'localhost';")))

export function checkDependencies(root,stage) {
  for (const [index,role] of ['auth','logout','cart'].entries()) {
    for (const proc of routes[role].filter(name=>!name.includes('be22c'))) {
      stage('BE-22F dependencies '+proc)
      assert.equal(root(`SELECT DEFINER FROM information_schema.routines
        WHERE CONCAT(routine_schema,'.',routine_name)='${proc}' AND routine_type='PROCEDURE'
        AND SECURITY_TYPE='DEFINER';`),owners[index]+'@localhost')
    }
  }
}

const cart='id version subtotal lines{id skuId quantity seenPrice addedBy{id}}'
const payload='cart{'+cart+'} errors{code}'
const docs={
  ...orderDocs,...lifecycleDocs,
  checkout:'mutation($i:CheckoutInput!){checkout(input:$i){order{id state total deliveryFee shares{account{id} amount} delivery{recipient phone address fee} lines{skuId quantity unitPrice}} errors{code}}}',
  checkoutStatus:'query($i:String!){checkoutStatus(requestKey:$i){state orderId}}',
  deliveryQuote:'query($i:DeliveryQuoteInput!){deliveryQuote(input:$i){fee mode requiresApproval}}',
  checkoutPreview:'query($i:CheckoutPreviewInput!){checkoutPreview(input:$i){cartId cartVersion subtotal deliveryFee discount total quoteToken shares{account{id} amount}}}',
  login:'mutation($i:LoginInput!){login(input:$i){account{id} errors{code}}}',
  logout:'mutation{logout{ok errors{code}}}',
  ensureMyCart:'mutation{ensureMyCart{'+payload+'}}',
  setCartLine:'mutation($i:CartLineInput!){setCartLine(input:$i){'+payload+'}}',
  removeCartLine:'mutation($i:RemoveLineInput!){removeCartLine(input:$i){'+payload+'}}',
  myCart:'query{myCart{'+cart+'}}'
}
function browser(url) {
  let cookie=''
  async function run(op,i,expected) {
    const res=await fetch(url,{method:'POST',signal:AbortSignal.timeout(12000),
      headers:{cookie,origin:'http://localhost:5173','content-type':'application/json'},
      body:JSON.stringify({query:docs[op],variables:{i}})})
    assert.equal(res.status,200)
    if (op==='checkout' && expected==='discard') {
      await res.arrayBuffer()
      return
    }
    const {data,errors}=await res.json()
    const value=data?.[op]
    if (op==='cancelOrder' && expected==='INTERNAL_SERVER_ERROR') {
      assert.equal(data,null)
      assert.deepEqual(errors.map(e=>e.extensions.code),[expected])
      return
    }
    if (Object.hasOwn(orderDocs,op) || ['myCart','checkoutStatus','deliveryQuote','checkoutPreview'].includes(op)) {
      assert.deepEqual(errors?.map(e=>e.extensions.code)??[],expected?[expected]:[])
      if (expected) assert.equal(['myCart','order','checkoutStatus'].includes(op)?value:data,null)
    } else {
      assert.equal(errors,undefined)
      if (Array.isArray(expected)) {
        assert.ok(value.errors.length<=1 && expected.includes(value.errors[0]?.code??null))
        expected=value.errors[0]?.code
      } else assert.deepEqual(value.errors.map(e=>e.code),expected?[expected]:[])
      if (expected) assert.ok(value.cart==null && value.account==null && value.order==null)
    }
    // Keep the pre-logout cookie for the explicit replay check.
    if (op==='login' && !expected) {
      cookie=res.headers.get('set-cookie')?.split(';')[0]
      assert.match(cookie,/^gear_sql_sid=[a-f0-9]{64}$/)
    }
    return value
  }
  return run
}

async function fixture(root,label) {
  const input={email:'be22f'+secret()+'@gmail.com',password:secret()}
  const hash=await digest(input.password,randomBytes(16))
  const id=root(`USE gear_calling_dev;
    INSERT INTO accounts(email,display_name,password_hash,status,email_verified_at)
    VALUES('${input.email}','${label}','${hash}','ACTIVE',UTC_TIMESTAMP(6));
    SET @member=LAST_INSERT_ID();
    INSERT INTO account_roles(account_id,role_id) SELECT @member,id FROM roles WHERE code='MEMBER';
    SELECT @member;`)
  assert.match(id,/^[1-9]\d*$/)
  return {id,input}
}

async function exercise({root,seed,stage,probe,port,ca},url) {
  const a=browser(url), b=browser(url)
  const first=await fixture(root,'A'),second=await fixture(root,'B')
  const skuId=root("SELECT id FROM gear_calling_dev.skus WHERE code='GC21-CPU-A';")
  assert.match(skuId,/^[1-9]\d*$/)
  assert.ok(Number(seed.qty)>=2)
  const sql=()=>root(`USE gear_calling_dev;
    SELECT c.account_id,c.id,c.version,l.id,l.sku_id,l.quantity,l.seen_price,l.added_by
    FROM carts c LEFT JOIN cart_lines l ON l.cart_id=c.id
    WHERE c.account_id IN (${first.id},${second.id}) ORDER BY c.id,l.id;`)
  const stock=()=>root('SELECT on_hand,version FROM gear_calling_dev.inventory WHERE sku_id='+skuId+';')
  const initial=stock()
  stage('BE-22F login and ensureMyCart')
  await a('login',{...first.input,password:secret()},'INVALID_CREDENTIALS')
  await a('ensureMyCart',undefined,'UNAUTHENTICATED')
  assert.equal((await a('login',first.input)).account.id,first.id)
  assert.equal((await b('login',second.input)).account.id,second.id)
  assert.equal(await a('myCart'),null)
  assert.equal(await b('myCart'),null)
  assert.equal(sql(),'')
  const {cart:empty}=await a('ensureMyCart')
  assert.deepEqual((await a('ensureMyCart')).cart,empty)
  assert.deepEqual(empty,{id:empty.id,version:'1',subtotal:'0',lines:[]})
  const {cart:other}=await b('ensureMyCart')
  assert.notEqual(empty.id,other.id)
  const rowB=[second.id,other.id,1,...Array(5).fill('NULL')].join('\t')
  const args={cartId:empty.id,skuId,quantity:1,expectedUnitPrice:seed.price,expectedCartVersion:'1'}
  function compare(view,n,version) {
    const line=view.lines[0]
    assert.deepEqual(view,{id:empty.id,version:String(version),subtotal:String(BigInt(seed.price)*BigInt(n)),
      lines:n?[{id:line.id,skuId,quantity:n,seenPrice:seed.price,addedBy:{id:first.id}}]:[]})
    const fields=n?[line.id,skuId,n,seed.price,first.id]:Array(5).fill('NULL')
    assert.equal(sql(),[first.id,empty.id,version,...fields].join('\t')+'\n'+rowB)
    assert.equal(stock(),initial)
  }
  compare(empty,0,1)
  stage('BE-22F add and reject owner, stale version, price and stock')
  const {cart:added}=await a('setCartLine',args)
  compare(added,1,2)
  const edit={...args,expectedCartVersion:'2',quantity:2}
  for (const [client,input,error] of [[b,edit,'FORBIDDEN'],[a,args,'VERSION_CONFLICT'],
    [a,{...edit,expectedUnitPrice:String(BigInt(seed.price)+1n)},'PRICE_CHANGED'],
    [a,{...edit,quantity:Number(seed.qty)+1},'OUT_OF_STOCK']]) {
    await client('setCartLine',input,error)
    compare(await a('myCart'),1,2)
  }
  console.log('PASS BE-22F login, ensure, add, owner, version, price and stock rejection')
  stage('BE-22F edit, logout, replay and persistence')
  const {cart:edited}=await a('setCartLine',edit)
  compare(edited,2,3)
  if (!probe) await verifyPreview({a,b,edited,root,stage,skuId,seed,owner:first.id})
  assert.equal((await a('logout')).ok,true)
  await a('myCart',undefined,'UNAUTHENTICATED')
  assert.deepEqual(await b('myCart'),other)
  assert.equal((await a('login',first.input)).account.id,first.id)
  assert.deepEqual(await a('myCart'),edited)
  const remove={cartId:empty.id,lineId:edited.lines[0].id,expectedCartVersion:'3'}
  await b('removeCartLine',remove,'FORBIDDEN')
  compare(await a('myCart'),2,3)
  compare((await a('removeCartLine',remove)).cart,0,4)
  assert.deepEqual(await b('myCart'),other)
  console.log('PASS BE-22F edit, logout, replay denied, login again, remove and unchanged stock')
  if (probe) await verifyStockChange({root,stage,probe,a,b,args,other,sql,stock,port,ca})
  else {
    await verifyInventoryWait({root,port,ca,stage,a,args,sql,stock})
    await verifyPersonal({root,stage,a,b,other})
    await withRoom({root,stage,port,seed},async()=>{
      auditCheckout(root,stage)
      await verifyRoom({root,stage,host:b,member:a,hostId:second.id,memberId:first.id})
    })
    async function operator(role) {
      assert.ok(['STAFF','ADMIN'].includes(role))
      const user=browser(url)
      const {id,input}=await fixture(root,role)
      root(`USE gear_calling_dev; INSERT INTO account_roles(account_id,role_id)
        SELECT ${id},id FROM roles WHERE code='${role}';`)
      assert.equal((await user('login',input)).account.id,id)
      return user
    }
    await verifyOrders({root,stage,a,b,guest:browser(url),operator})
    await verifyLifecycle({root,stage,a,b,operator})
  }
}

export async function verifyWrites({root,seed,stage,port,ca}) {
  targetPort('127.0.0.1:'+port)
  checkDependencies(root,stage)
  stage('BE-22F dependencies and isolated grants')
  const credentials=Object.fromEntries([...Object.keys(routes),'shop','delivery','preview','submit','status','orderRead','cancel','advance'].map(role=>[role,secret()]))
  const users=Object.keys(credentials).map(key=>"'be22f_"+key+"'@'%'")
  const names=[...owners,...Object.keys(credentials).map(key=>'be22f_'+key)].map(s=>"'"+s+"'").join(',')
  const absent=()=>assert.equal(root(`SELECT (SELECT COUNT(*) FROM mysql.user WHERE User IN (${names})),
    (SELECT COUNT(*) FROM mysql.procs_priv WHERE User IN (${names})),
    (SELECT COUNT(*) FROM mysql.columns_priv WHERE User IN (${names}));`),'0\t0\t0')
  absent()
  root([...owners.map(o=>"CREATE USER '"+o+"'@'localhost' ACCOUNT LOCK;"),...ownerGrants,
    ...Object.entries(credentials).map(([key,pwd])=>"CREATE USER 'be22f_"+key+"'@'%' IDENTIFIED BY '"+pwd+"' REQUIRE SSL;"),
    ...Object.entries(routes).flatMap(([key,procs])=>procs.map(p=>"GRANT EXECUTE ON PROCEDURE "+p+" TO 'be22f_"+key+"'@'%';")),
    ...shop.map(g=>"GRANT SELECT "+g+" TO 'be22f_shop'@'%';")].join('\n'))
  const pools={}
  try {
    for (const [key,password] of Object.entries(credentials)) {
      const pool=pools[key]=mysql.createPool({host:'127.0.0.1',port,ssl:{ca,rejectUnauthorized:true},
        user:'be22f_'+key,password,connectionLimit:2,supportBigNumbers:true,bigNumberStrings:true,connectTimeout:5000})
      const [[target]]=await pool.query('SELECT @@server_uuid AS id')
      assert.equal(target.id,root('SELECT @@server_uuid;'))
      assert.notEqual(target.id,seed.uuid)
      await assert.rejects(pool.query('SELECT id FROM gear_calling_dev.accounts LIMIT 0'),{errno:1142})
    }
    await assert.rejects(pools.self.query('CALL gear_service.cart_open(NULL)'),{errno:1370})
    await assert.rejects(pools.cart.query("CALL gear_identity.credential_snapshot('')"),{errno:1370})
    async function run(cartV2) {
      const probe=cartV2?null:probePool(pools.cart)
      const {submit,status,orderRead,cancel,advance,...cartPools}=pools
      const app=await createApp(undefined,{sqlCatalog:readOnlyShop(pools.shop),
        sqlMember:{...mysqlMember(probe?{...cartPools,cart:probe.adapter}:pools,undefined,undefined,{be22c:true,cartV2}),previewEnabled:cartV2,orderReadEnabled:cartV2}})
      let server
      try {
        server=app.app.listen(0,'127.0.0.1')
        await once(server,'listening')
        const progress=step=>stage(cartV2?'BE-22I v2 '+step:step)
        await exercise({root,seed,stage:progress,probe,port,ca},'http://127.0.0.1:'+server.address().port+'/graphql')
      } finally {
        if (server) await new Promise(resolve=>server.close(resolve))
        await app.stop()
      }
    }
    await run(false)
    const verifyRollback=beforeCheckout(root,stage)
    await rehearseV2({root,stage,pool:pools.cart,exercise:()=>withPreview({root,port,seed,stage},async()=>{
      await assert.rejects(pools.preview.query('SELECT * FROM gear_delivery_lab.quote_cache LIMIT 0'),{errno:1142})
      await withCheckout({root,port,seed,stage},async()=>{
        await assert.rejects(pools.submit.query('SELECT id FROM gear_calling_dev.orders LIMIT 0'),{errno:1142})
        await assert.rejects(pools.status.query('CALL gear_status_lab.receipt(NULL,1)'),{errno:1370})
        await withOrderRead({root,port,seed,stage,pool:pools.orderRead},()=>
          withOrderWrites({root,port,seed,stage,pools},()=>run(true)))
      })
    })})
    verifyRollback()
  } finally {
    await Promise.all(Object.values(pools).map(p=>p.end()))
  }
  stage('BE-22F remove clone-only grants')
  root('DROP USER '+[...users,...owners.map(o=>"'"+o+"'@'localhost'")].join(',')+';')
  absent()
  console.log('PASS BE-22F temporary service accounts and grants removed')
}
