import assert from 'node:assert/strict'
import {randomUUID} from 'node:crypto'
import {readFileSync} from 'node:fs'
import {targetPort} from './be22e.js'

const read=file=>readFileSync(new URL('../../database/lab/I5C/'+file,import.meta.url),'utf8').replaceAll('\r','')
const names=['checkout_owner','movement_owner','c_owner','i4d_owner']
const unused=`SELECT
 (SELECT COUNT(*) FROM information_schema.schemata WHERE schema_name='gear_status_lab'),
 (SELECT COUNT(*) FROM information_schema.routines WHERE routine_schema='gear_service' AND routine_name='quoted_order'),
 (SELECT COUNT(*) FROM mysql.user WHERE User IN ('checkout_owner','movement_owner','c_owner','i4d_owner'));`

export function checkoutInstall() {
  const grants=['base/03_trigger_grants.inc','base/routines/11_movement_grants.inc','base/routines/13_checkout_grants.inc']
    .flatMap(file=>read(file).replaceAll(/\n +ON /g,' ON ').split('\n'))
    .filter(s=>s.startsWith('GRANT ') && names.some(n=>s.endsWith(" TO '"+n+"'@'localhost';")) &&
      !/\.(stock_change|checkout_order) /.test(s))
  const consume=read('modules/install/consume.sql').split("GRANT EXECUTE ON PROCEDURE gear_service.quoted_order TO")[0]
    .replace(",'party_owner'@'localhost'",'')
  const status=read('modules/install/status.sql').replace(",'i4d_api'@'%'",'')
  const sql=readFileSync(new URL('./checkout.sql',import.meta.url),'utf8').replaceAll('\r','')
  const receipt=sql.slice(sql.indexOf('USE gear_status_lab;'),sql.indexOf("CREATE DEFINER='party_owner'"))
  assert.ok(consume.endsWith('DELIMITER ;\n') && receipt.endsWith('END$$\n'))
  return [
    ...names.filter(n=>n!=='i4d_owner').map(n=>"CREATE USER '"+n+"'@'localhost' ACCOUNT LOCK;"),
    ...grants,consume,status,receipt,'DELIMITER ;',
    "GRANT EXECUTE ON PROCEDURE gear_service.quoted_order TO 'checkout_owner'@'localhost';",
    "GRANT EXECUTE ON PROCEDURE gear_status_lab.receipt TO 'i4d_owner'@'localhost';",
    "GRANT EXECUTE ON PROCEDURE gear_service.quoted_order TO 'be22f_submit'@'%';",
    "GRANT EXECUTE ON PROCEDURE gear_status_lab.receipt TO 'be22f_submit'@'%';",
    "GRANT EXECUTE ON PROCEDURE gear_status_lab.checkout_status TO 'be22f_status'@'%';"
  ].join('\n')
}

export async function withCheckout({root,port,seed,stage},run) {
  targetPort('127.0.0.1:'+port)
  stage('BE-22K isolated checkout dependencies')
  const uuid=root('SELECT @@server_uuid;')
  for(const id of [uuid,seed.uuid]) assert.match(id,/^[0-9a-f-]{36}$/)
  assert.notEqual(uuid,seed.uuid)
  assert.equal(root(unused),'0\t0\t0')
  for(const [routine,owner] of [['checkout_sale','checkout_owner'],['post_move','movement_owner']]) {
    stage('BE-22K restored '+routine)
    assert.equal(root(`SELECT definer FROM information_schema.routines WHERE routine_schema='gear_service'
      AND routine_type='PROCEDURE' AND security_type='DEFINER' AND routine_name='${routine}';`),owner+'@localhost')
  }
  stage('BE-22K stock triggers')
  assert.equal(root(`SELECT trigger_name,definer FROM information_schema.triggers
    WHERE trigger_schema='gear_calling_dev' AND event_object_table='stock_moves'
    AND event_manipulation='INSERT' ORDER BY trigger_name;`),'trg_c_limit\tc_owner@localhost\ntrg_c_post\tc_owner@localhost')
  stage('BE-22K install personal checkout')
  root(checkoutInstall())
  await run()
  stage('BE-22K remove temporary routes and owners')
  root(`REVOKE EXECUTE ON PROCEDURE gear_service.quoted_order FROM 'be22f_submit'@'%';
    REVOKE EXECUTE ON PROCEDURE gear_status_lab.receipt FROM 'be22f_submit'@'%';
    REVOKE EXECUTE ON PROCEDURE gear_status_lab.checkout_status FROM 'be22f_status'@'%';
    DROP PROCEDURE gear_service.quoted_order;
    DROP DATABASE gear_status_lab;
    DROP PROCEDURE gear_delivery_lab.claim_quote;
    DROP USER 'checkout_owner'@'localhost','movement_owner'@'localhost','c_owner'@'localhost','i4d_owner'@'localhost';`)
  assert.equal(root(unused),'0\t0\t0')
  console.log('PASS BE-22K temporary checkout routes and owners removed')
}

export async function verifyPersonal({root,stage,a,b,other}) {
  stage('BE-22K personal checkout seed')
  const [skuId,price,qty]=root(`SELECT s.id,s.unit_price,i.on_hand FROM gear_calling_dev.skus s
    JOIN gear_calling_dev.inventory i ON i.sku_id=s.id WHERE s.code='GC21-CPU-B' AND s.status='LIVE';`).split('\t')
  for(const n of [skuId,price,qty]) assert.match(n,/^[1-9]\d*$/)
  assert.ok(BigInt(qty)>=2n)
  const current=await a('myCart')
  const {cart}=await a('setCartLine',{cartId:current.id,expectedCartVersion:current.version,skuId,expectedUnitPrice:price,quantity:2})
  const address={recipient:'Test Buyer',phone:'0000000000',address:'LAB-ZONE-A'}
  const base={address,cartId:cart.id,expectedCartVersion:cart.version}
  const p=await a('checkoutPreview',base)
  const key=randomUUID()
  const input={...base,approvedTotal:p.total,approvedDeliveryFee:p.deliveryFee,quoteToken:p.quoteToken,requestKey:key}
  const counts=()=>root(`USE gear_calling_dev; SELECT
    (SELECT COUNT(*) FROM orders),(SELECT COUNT(*) FROM checkout_attempts),
    (SELECT COUNT(*) FROM stock_moves WHERE kind='SALE'),(SELECT on_hand FROM inventory WHERE sku_id=${skuId}),
    (SELECT COUNT(*) FROM order_history),(SELECT COUNT(*) FROM delivery_snapshots);`)
  stage('BE-22K ownership and approval')
  await b('checkout',input,'FORBIDDEN')
  await a('checkout',{...input,approvedDeliveryFee:'1'},'APPROVAL_MISMATCH')
  assert.equal(await a('checkoutStatus',key),null)
  assert.equal(counts(),['0','0','0',qty,'0','0'].join('\t'))
  stage('BE-22K ignore response and recover by original key')
  await a('checkout',input,'discard')
  const status=await a('checkoutStatus',key)
  assert.equal(status?.state,'COMMITTED')
  assert.match(status.orderId,/^[1-9]\d*$/)
  assert.equal(await b('checkoutStatus',key),null)
  const after=['1','1','1',String(BigInt(qty)-2n),'1','1'].join('\t')
  assert.equal(counts(),after)
  stage('BE-22K replay and conflict')
  const {order}=await a('checkout',input)
  assert.deepEqual(order,{id:status.orderId,state:'PENDING',total:String(2n*BigInt(price)),deliveryFee:'0',shares:[],
    delivery:{...address,fee:'0'},lines:[{skuId,quantity:2,unitPrice:price}]})
  await a('checkout',{...input,approvedTotal:'1'},'REQUEST_CONFLICT')
  assert.equal(counts(),after)
  assert.deepEqual((await a('myCart')).lines,[])
  assert.deepEqual(await b('myCart'),other)
  console.log('PASS BE-22K personal checkout and status | ignored response, private recovery, replay, one order and one sale')
}
