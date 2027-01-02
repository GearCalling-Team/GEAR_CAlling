import { verifyOrders } from './orders.js'
import { verifyCheckout } from './checkout.js'
import assert from 'node:assert/strict'
import { randomUUID } from 'node:crypto'
import { once } from 'node:events'
import mysql from 'mysql2/promise'
import { createApp } from '../src/app.js'
import { mysqlCatalog } from '../src/catalog/mysql.js'
import { mysqlMember } from '../src/member/mysql.js'

const fields = 'cart { id version subtotal lines { id skuId seenPrice quantity addedBy { id } } } errors { code }'
const account = 'account { id email roles } errors { code }'
const documents = {
  register: 'mutation($i:RegisterInput!){register(input:$i){'+account+'}}',
  login: 'mutation($i:LoginInput!){login(input:$i){'+account+'}}',
  logout: 'mutation{logout{ok errors{code}}}',
  ensureMyCart: 'mutation{ensureMyCart{'+fields+'}}',
  setCartLine: 'mutation($i:CartLineInput!){setCartLine(input:$i){'+fields+'}}',
  setFoodLine: 'mutation($i:CartLineInput!){setFoodLine(input:$i){'+fields+'}}',
  saveCombo: 'mutation($i:ComboInput!){saveCombo(input:$i){ok errors{code}}}',
  removeCartLine: 'mutation($i:RemoveLineInput!){removeCartLine(input:$i){'+fields+'}}'
}

function client(url) {
  let cookie = ''
  async function post(query,i,header = cookie,expectedStatus = 200, extraHeaders = {}) {
    const res = await fetch(url+'/graphql',{method:'POST',headers:{'Content-Type':'application/json',Cookie:header,...extraHeaders},
      body:JSON.stringify({query,variables:{i}}),signal:AbortSignal.timeout(15000)})
    const set = res.headers.get('set-cookie')
    if (set) {
      assert.ok(set.includes('HttpOnly') && set.includes('SameSite=Strict'))
      cookie = set.split(';')[0]
    }
    const body = await res.json()
    assert.equal(res.status,expectedStatus)
    return body
  }
  async function run(op,input,error) {
    const body = await post(documents[op],input)
    assert.equal(body.errors,undefined,op + ' unexpected GraphQL error')
    const result = body.data[op]
    assert.deepEqual(result.errors.map(x=>x.code),error ? [error] : [],op)
    return result
  }
  return {run,post,cookie:()=>cookie}
}

export async function verifyMember(port,ca,password,logins,be22c=false) {
  assert.ok(Number.isInteger(port) && port>=1024 && port<=65535 && ![3306,3308,3309].includes(port))
  const connect = config => mysql.createPool({host:'127.0.0.1',port,ssl:{ca,rejectUnauthorized:true},
    bigNumberStrings:true,supportBigNumbers:true,connectionLimit:3,connectTimeout:5000,...config})
  const shop = connect({user:'gear_shop_test',password})
  const pools = Object.fromEntries(Object.entries(logins).map(([key,config])=>[key,connect(config)]))
  const { verify, fixture, audit, ...api } = pools
  const mailbox = new Map()
  const declines = new Set()
  let server, stop
  try {
    const app = await createApp(undefined,{
      sqlCatalog:mysqlCatalog(shop),sqlMember:mysqlMember(api,(email,ticket)=>mailbox.set(email,ticket),
        key=>declines.has(key) ? 'FAILURE' : 'SUCCESS',{be22c})
    })
    stop = app.stop
    server = app.app.listen(0,'127.0.0.1')
    await once(server,'listening')
    const url = 'http://127.0.0.1:' + server.address().port
    assert.equal((await (await fetch(url+'/ready')).json()).source,'mysql-member')
    await assert.rejects(api.cart.query('SELECT id FROM gear_calling_dev.accounts LIMIT 0'),{errno:1142})
    await assert.rejects(api.self.query('CALL gear_service.cart_open(NULL)'),{errno:1370})
    const query = '{me{id roles} myCart{id version subtotal}}'
    const a = client(url)
    const b = client(url)
    const guest = await a.post(query)
    assert.equal(guest.data.me,null)
    assert.equal(guest.errors[0].extensions.code,'UNAUTHENTICATED')
    async function enroll(c,name) {
      const input = {email:'demo.'+name+'@gmail.com',password:randomUUID()}
      const registration = {...input,displayName:'Buyer '+name}
      assert.equal((await c.run('register',registration)).account,null)
      await c.run('login',input,'INVALID_CREDENTIALS')
      const ticket = mailbox.get(input.email)
      assert.ok(ticket?.length === 32)
      mailbox.delete(input.email)
      await c.run('register',registration)
      assert.equal(mailbox.size,0)
      const redeem = async () => {
        const [sets] = await verify.execute('CALL gear_identity.redeem_link(?,?,?,?)',[input.email,'VERIFY_EMAIL',ticket,null])
        return Object.values(sets[0][0])[0]
      }
      assert.equal(await redeem(),'VERIFIED')
      assert.equal(await redeem(),'DENIED')
      await c.run('login',{...input,password:randomUUID()},'INVALID_CREDENTIALS')
      const {account} = await c.run('login',input)
      assert.deepEqual(account.roles,['MEMBER'])
      const {data} = await c.post(query)
      assert.equal(data.me.id,account.id)
      assert.equal(data.myCart,null)
      return {input,id:account.id}
    }
    const first = await enroll(a,'alpha')
    const second = await enroll(b,'beta')
    assert.notEqual(first.id,second.id)
    if (be22c) {
      await assert.rejects(api.self.query('SELECT email FROM gear_calling_dev.accounts'),{errno:1142})
      await assert.rejects(api.self.query('CALL gear_read_lab.me_read(NULL)'),{errno:1370})
      await assert.rejects(api.self.query('CALL gear_read_lab.my_cart_read(NULL)'),{errno:1370})
      await assert.rejects(api.cart.query('CALL gear_service.check_quantity(101,1)'),{errno:1370})
      await assert.rejects(api.cart.query('SELECT on_hand FROM gear_calling_dev.inventory'),{errno:1142})
      const session = Buffer.from(a.cookie().split('=')[1],'hex')
      for (const [id,qty,enough] of [[101,4,1],[101,5,0],[101,0,0],[102,1,0],[111,1,0],[112,1,0],[202,1,0]]) {
        const [sets] = await api.cart.execute('CALL gear_service.be22c_quantity(?,?,?)',[session,id,qty])
        assert.deepEqual(sets[0],[{enough:String(enough)}])
      }
      console.log('PASS BE-22C | denied base and legacy access, stock boundaries and visibility')
    }
    console.log('PASS SQL register, one-use verification fixture, login, me, least privilege')
    const [one,two] = await Promise.all([a.run('ensureMyCart'),a.run('ensureMyCart')])
    assert.deepEqual(one.cart,two.cart)
    const {cart} = one
    const other = (await b.run('ensureMyCart')).cart
    const input = {cartId:cart.id,expectedCartVersion:cart.version,skuId:'101',quantity:2,expectedUnitPrice:'10000'}
    await b.run('setCartLine',input,'FORBIDDEN')
    await a.run('setCartLine',{...input,expectedUnitPrice:'9900'},'PRICE_CHANGED')
    await a.run('setCartLine',{...input,quantity:5},'OUT_OF_STOCK')
    await a.run('setCartLine',{...input,skuId:'102',expectedUnitPrice:'20000'},'OUT_OF_STOCK')
    await a.run('setCartLine',{...input,skuId:'111'},'NOT_FOUND')
    assert.deepEqual((await a.run('ensureMyCart')).cart,cart)
    // BE-22H · bypass the HTTP precheck to prove the default procedure enforces stock.
    async function rejectShort(view) {
      const session = Buffer.from(a.cookie().split('=')[1],'hex')
      const [sets] = await api.cart.execute('CALL gear_service.cart_set_line(?,?,?,?,?,?)',
        [session,view.id,view.version,input.skuId,'5',input.expectedUnitPrice])
      assert.equal(Object.values(sets[0][0])[0],'SHORT')
      assert.deepEqual((await a.run('ensureMyCart')).cart,view)
    }
    await rejectShort(cart)
    const saved = (await a.run('setCartLine',input)).cart
    await rejectShort(saved)
    console.log('PASS BE-22H default cart_set_line | short add and edit denied without API precheck')
    assert.equal(saved.subtotal,'20000')
    assert.equal(saved.lines[0].addedBy.id,first.id)
    await a.run('setCartLine',input,'VERSION_CONFLICT')
    const line = {cartId:saved.id,expectedCartVersion:saved.version,lineId:saved.lines[0].id}
    await b.run('removeCartLine',{...line,cartId:other.id,expectedCartVersion:other.version},'FORBIDDEN')
    const old = a.cookie()
    assert.ok(old)
    assert.equal((await a.run('logout')).ok,true)
    if (be22c) {
      const revoked = Buffer.from(old.split('=')[1],'hex')
      const [cartSets] = await api.self.execute('CALL gear_service.be22c_cart(?)',[revoked])
      const [qtySets] = await api.cart.execute('CALL gear_service.be22c_quantity(?,101,1)',[revoked])
      for (const sets of [cartSets,qtySets]) assert.deepEqual(sets[0],[{result:'UNAUTHENTICATED'}])
      console.log('PASS BE-22C | revoked session denied cart and quantity')
    }
    const replay = await a.post('{me{id}}',undefined,old)
    assert.equal(replay.errors[0].extensions.code,'UNAUTHENTICATED')
    assert.equal((await b.post(query)).data.me.id,second.id)
    await a.run('login',first.input)
    assert.equal((await a.post(query)).data.myCart.subtotal,'20000')
    const removed = (await a.run('removeCartLine',line)).cart
    assert.deepEqual(removed.lines,[])
    assert.equal(removed.subtotal,'0')
    assert.equal((await a.post(query)).data.myCart.subtotal,'0')
    const writes = await Promise.all([1,3].map(quantity =>
      a.post(documents.setCartLine,{...input,expectedCartVersion:removed.version,quantity})))
    const results = writes.map(result=>result.data.setCartLine)
    assert.deepEqual(results.flatMap(r=>r.errors.map(e=>e.code)),['VERSION_CONFLICT'])
    const winner = results.find(r=>r.cart).cart
    assert.equal((await a.post(query)).data.myCart.subtotal,winner.subtotal)
    assert.ok(['10000','30000'].includes(winner.subtotal))
    assert.deepEqual((await b.run('ensureMyCart')).cart,other)
    const placed = await verifyCheckout({url,a,b,fixture,audit,api,declines,first,second,winner,other})
    await verifyOrders({a,b,fixture,audit,api,placed,enroll,client:()=>client(url)})
    await a.run('logout')
    await b.run('logout')
    console.log('PASS SQL concurrent writes | one winner, one VERSION_CONFLICT, B unchanged')
    console.log('PASS SQL ensureMyCart, setCartLine, myCart, removeCartLine, logout and replay')
  } finally {
    if (server) await new Promise(resolve=>server.close(resolve))
    if (stop) await stop()
    await Promise.all([shop,...Object.values(pools)].map(p=>p.end()))
  }
}
