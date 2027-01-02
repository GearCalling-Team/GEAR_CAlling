import assert from 'node:assert/strict'
import {randomUUID} from 'node:crypto'
import {readFileSync} from 'node:fs'
import {targetPort} from './be22e.js'

const payload='order{id state version completedAt history(page:{size:5}){items{state version} pageInfo{totalCount}}} errors{code}'
export const lifecycleDocs={
  cancelOrder:'mutation($i:OrderActionInput!){cancelOrder(input:$i){'+payload+'}}',
  advanceOrder:'mutation($i:OrderStateInput!){advanceOrder(input:$i){'+payload+'}}'
}
const read=p=>readFileSync(new URL(p,import.meta.url),'utf8').replaceAll('\r','')
const unused=`SELECT
 (SELECT COUNT(*) FROM information_schema.schemata WHERE schema_name='gear_ops_lab'),
 (SELECT COUNT(*) FROM information_schema.routines WHERE routine_schema='gear_status_lab' AND routine_name='cancel_order'),
 (SELECT COUNT(*) FROM mysql.user WHERE User IN ('order_owner','i4g_flow')),
 (SELECT COUNT(*) FROM mysql.procs_priv WHERE User IN ('be22f_cancel','be22f_advance')),
 (SELECT COUNT(*) FROM information_schema.triggers WHERE trigger_schema='gear_calling_dev' AND trigger_name='be22n_fail_history');`
const route=`SELECT definer FROM information_schema.routines WHERE routine_schema='gear_service'
 AND routine_name='order_stock' AND routine_type='PROCEDURE' AND security_type='DEFINER';`

export function writeRoutes() {
  const base='../../database/lab/I5C/'
  const flow=read(base+'modules/install/orders.sql')
  const extract=(source,owner,name)=>{
    const blocks=source.match(/^CREATE DEFINER=.*? PROCEDURE [\s\S]*?^END\$\$/gm)??[]
    const selected=blocks.filter(s=>s.startsWith("CREATE DEFINER='"+owner+"'@'localhost' PROCEDURE "+name+"("))
    assert.equal(selected.length,1)
    return selected[0]
  }
  return [
    "CREATE USER 'order_owner'@'localhost' ACCOUNT LOCK;",
    "CREATE USER 'i4g_flow'@'localhost' ACCOUNT LOCK;",
    ...read(base+'base/routines/12_orders_grants.inc').split('\n')
      .filter(s=>s.startsWith('GRANT ') && s.endsWith(" TO 'order_owner'@'localhost';")),
    ...flow.replaceAll(",'i4g_read'@'localhost'",'').split('\n')
      .filter(s=>s.startsWith('GRANT ') && s.endsWith(" TO 'i4g_flow'@'localhost';")),
    'CREATE DATABASE gear_ops_lab CHARACTER SET utf8mb4;', 'USE gear_ops_lab;', 'DELIMITER $$',
    extract(flow,'i4g_flow','advance_order'),'DELIMITER ;','USE gear_status_lab;','DELIMITER $$',
    extract(read('./orders.sql'),'order_owner','cancel_order'),'DELIMITER ;',
    "GRANT EXECUTE ON PROCEDURE gear_status_lab.cancel_order TO 'order_owner'@'localhost','be22f_cancel'@'%';",
    "GRANT EXECUTE ON PROCEDURE gear_ops_lab.advance_order TO 'i4g_flow'@'localhost','be22f_advance'@'%';"
  ].join('\n')
}

export async function withOrderWrites({root,stage,port,seed,pools},run) {
  targetPort('127.0.0.1:'+port)
  stage('BE-22N isolated order_stock preflight')
  const uuid=root('SELECT @@server_uuid;')
  for(const id of [uuid,seed.uuid]) assert.match(id,/^[0-9a-f-]{36}$/)
  assert.notEqual(uuid,seed.uuid)
  assert.equal(root(route),'order_owner@localhost')
  const clean='0\t0\t0\t0\t0'
  assert.equal(root(unused),clean)
  stage('BE-22N isolated operation grants')
  root(writeRoutes())
  for(const pool of [pools.cancel,pools.advance]) {
    await assert.rejects(pool.query('CALL gear_service.order_stock(NULL,NULL,NULL,NULL,NULL)'),{errno:1370})
    await assert.rejects(pool.query('SELECT id FROM gear_calling_dev.orders LIMIT 0'),{errno:1142})
  }
  await assert.rejects(pools.advance.query('CALL gear_status_lab.cancel_order(NULL,1,1,NULL)'),{errno:1370})
  await assert.rejects(pools.cancel.query('CALL gear_ops_lab.advance_order(NULL,1,1,NULL)'),{errno:1370})
  await run()
  stage('BE-22N remove temporary grants')
  root(`REVOKE EXECUTE ON PROCEDURE gear_status_lab.cancel_order FROM 'be22f_cancel'@'%';
    REVOKE EXECUTE ON PROCEDURE gear_ops_lab.advance_order FROM 'be22f_advance'@'%';
    DROP PROCEDURE gear_status_lab.cancel_order;
    DROP DATABASE gear_ops_lab;
    DROP USER 'order_owner'@'localhost','i4g_flow'@'localhost';`)
  assert.equal(root(unused),clean)
  assert.equal(root(route),'order_owner@localhost')
  console.log('PASS BE-22N temporary operations and grants removed')
}

export async function verifyLifecycle({root,stage,a,b,operator}) {
  const sql=q=>root('USE gear_calling_dev; '+q)
  stage('BE-22N two pending orders and role checks')
  const [personal,room]=sql("SELECT id FROM orders WHERE state='PENDING' ORDER BY room_id IS NOT NULL,id;").split('\n')
  const [sku,price,qty]=sql(`SELECT s.id,s.unit_price,i.on_hand FROM skus s JOIN inventory i ON i.sku_id=s.id
    WHERE s.code='GC21-CPU-B';`).split('\t')
  for(const id of [personal,room,sku,price,qty]) assert.match(id,/^[1-9]\d*$/)
  const staff=await operator('STAFF'),admin=await operator('ADMIN')
  const cancel=(u,orderId,expectedVersion,expected,reason='Test cancellation')=>
    u('cancelOrder',{orderId,expectedVersion,reason},expected)
  const advance=(u,orderId,expectedVersion,state,expected)=>
    u('advanceOrder',{orderId,expectedVersion,state},expected)
  const ledger=()=>sql(`SELECT (SELECT on_hand FROM inventory WHERE sku_id=${sku}),
    (SELECT COUNT(*) FROM stock_moves WHERE kind='RETURN' AND sku_id=${sku}),
    (SELECT SUM(returned_qty) FROM stock_sale_allocations WHERE sku_id=${sku}),
    (SELECT COUNT(*) FROM audit_events WHERE action_code='LAB_RETURN');`)
  // A later sale reduces on-hand stock but never the cumulative returned quantity.
  const checkLedger=(returned,moves,soldAgain=0)=>assert.equal(ledger(),
    [BigInt(qty)+BigInt(returned)-BigInt(soldAgain),moves,returned,moves].join('\t'))
  await cancel(b,personal,'1','FORBIDDEN')
  await cancel(staff,personal,'1','INVALID_INPUT','  ')
  await cancel(a,personal,'99','VERSION_CONFLICT')
  await advance(a,personal,'1','PREPARING','FORBIDDEN')
  stage('BE-22N cancellation rollback on history failure')
  const before=await a('order',personal)
  sql(`CREATE TRIGGER be22n_fail_history BEFORE INSERT ON order_history FOR EACH ROW
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='BE22N_TEST';`)
  try { await cancel(a,personal,'1','INTERNAL_SERVER_ERROR') }
  finally { sql('DROP TRIGGER be22n_fail_history;') }
  assert.deepEqual(await a('order',personal),before)
  checkLedger(0,0)
  stage('BE-22N two competing cancellations')
  const pair=await Promise.all([a,a].map(u=>cancel(u,personal,'1',[null,'ORDER_CLOSED'])))
  assert.deepEqual(pair.map(x=>x.order?.state??x.errors[0].code).sort(),['CANCELLED','ORDER_CLOSED'])
  checkLedger(2,1)
  assert.equal((await a('order',personal)).history.pageInfo.totalCount,2)
  console.log('PASS BE-22N rollback and concurrent cancellation | one return of two units')
  stage('BE-22N room order version race and Staff cancellation')
  await advance(staff,room,'1','SHIPPING','INVALID_TRANSITION')
  const race=await Promise.all([staff,admin].map(u=>advance(u,room,'1','PREPARING',[null,'VERSION_CONFLICT'])))
  assert.deepEqual(race.map(x=>x.order?.state??x.errors[0].code).sort(),['PREPARING','VERSION_CONFLICT'])
  await cancel(b,room,'2','STATE_DENIED')
  checkLedger(2,1)
  const group=await cancel(staff,room,'2')
  assert.deepEqual(group.order.history.items.map(h=>h.state),['CANCELLED','PREPARING','PENDING'])
  await cancel(admin,room,'3','ORDER_CLOSED')
  checkLedger(3,2)
  console.log('PASS BE-22N room order | version race, Host denied, Staff return once')
  stage('BE-22N third order through shipping and completion')
  const {cart}=await a('ensureMyCart')
  const added=await a('setCartLine',{cartId:cart.id,expectedCartVersion:cart.version,skuId:sku,quantity:1,expectedUnitPrice:price})
  const base={cartId:added.cart.id,expectedCartVersion:added.cart.version,
    address:{recipient:'Test Buyer',phone:'0000000000',address:'LAB-ZONE-A'}}
  const p=await a('checkoutPreview',base)
  const {order}=await a('checkout',{...base,approvedTotal:p.total,approvedDeliveryFee:p.deliveryFee,quoteToken:p.quoteToken,requestKey:randomUUID()})
  checkLedger(3,2,1)
  await advance(staff,order.id,'1','PREPARING')
  await advance(staff,order.id,'2','PENDING','INVALID_TRANSITION')
  await advance(staff,order.id,'2','SHIPPING')
  await cancel(admin,order.id,'3','STATE_DENIED')
  const {order:done}=await advance(admin,order.id,'3','COMPLETED')
  assert.ok(done.completedAt)
  assert.deepEqual(done.history.items.map(h=>[h.state,h.version]),
    [['COMPLETED','4'],['SHIPPING','3'],['PREPARING','2'],['PENDING','1']])
  await advance(staff,order.id,'4','PREPARING','ORDER_CLOSED')
  assert.equal((await a('order',order.id)).state,'COMPLETED')
  checkLedger(3,2,1)
  console.log('PASS BE-22N shipping, completion, ordered history and terminal state')
}
