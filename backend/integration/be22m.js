import assert from 'node:assert/strict'
import {readFileSync} from 'node:fs'
import {targetPort} from './be22e.js'

const fields=`id version state placedAt total deliveryFee delivery{recipient phone address fee}
  lines{skuId quantity unitPrice} shares{account{id} amount}
  history(page:{size:1}){items{state version} pageInfo{totalCount}}`
const page='items{'+fields+'} pageInfo{totalCount totalPages hasNextPage hasPreviousPage}'
export const orderDocs={
  order:'query($i:ID!){order(id:$i){'+fields+'}}',
  myOrders:'query($i:OrderFilter){myOrders(filter:$i,page:{size:1}){'+page+'}}',
  orderQueue:'query($i:Int!){orderQueue(filter:{state:PENDING},page:{number:$i,size:1}){'+page+'}}'
}

const state=`SELECT
 (SELECT COUNT(*) FROM information_schema.routines WHERE routine_schema='gear_status_lab' AND routine_name='orders_page'),
 (SELECT COUNT(*) FROM mysql.procs_priv WHERE User='be22f_orderRead');`
export function installRead() {
  const sql=readFileSync(new URL('./orders.sql',import.meta.url),'utf8').replaceAll('\r','')
  const blocks=sql.match(/^CREATE DEFINER='i4d_owner'@'localhost' PROCEDURE orders_page\([\s\S]*?^END\$\$/gm)
  assert.equal(blocks?.length,1)
  assert.match(blocks[0],/READS SQL DATA SQL SECURITY DEFINER/)
  return `USE gear_status_lab;
DELIMITER $$
${blocks[0]}
DELIMITER ;
GRANT EXECUTE ON PROCEDURE gear_status_lab.orders_page TO 'i4d_owner'@'localhost';
GRANT EXECUTE ON PROCEDURE gear_status_lab.orders_page TO 'be22f_orderRead'@'%';`
}

export async function withOrderRead({root,port,seed,stage,pool},run) {
  targetPort('127.0.0.1:'+port)
  stage('BE-22M order reader preflight')
  const uuid=root('SELECT @@server_uuid;')
  for(const id of [seed.uuid,uuid]) assert.match(id,/^[0-9a-f-]{36}$/)
  assert.notEqual(uuid,seed.uuid)
  assert.equal(root(state),'0\t0')
  stage('BE-22M restricted orders_page')
  root(installRead())
  assert.equal(root(state),'1\t1')
  await assert.rejects(pool.query('SELECT id FROM gear_calling_dev.orders LIMIT 0'),{errno:1142})
  await assert.rejects(pool.query('CALL gear_status_lab.receipt(NULL,1)'),{errno:1370})
  await run()
  stage('BE-22M remove order reader')
  root(`REVOKE EXECUTE ON PROCEDURE gear_status_lab.orders_page FROM 'be22f_orderRead'@'%';
    DROP PROCEDURE gear_status_lab.orders_page;`)
  assert.equal(root(state),'0\t0')
  console.log('PASS BE-22M temporary orders_page and reader grant removed')
}

export async function verifyOrders({root,stage,a,b,guest,operator}) {
  const sql=q=>root('USE gear_calling_dev; '+q)
  stage('BE-22M guest, buyer, Host and non-owner')
  const [personal,room]=sql('SELECT id FROM orders ORDER BY room_id IS NOT NULL,id;').split('\n')
  for(const id of [personal,room]) assert.match(id,/^[1-9]\d*$/)
  await guest('myOrders',null,'UNAUTHENTICATED')
  await guest('order',room,'UNAUTHENTICATED')
  await guest('orderQueue',1,'UNAUTHENTICATED')
  const details=[]
  for(const [buyer,id,other,recipient] of [[a,personal,room,'Test Buyer'],[b,room,personal,'Room Host']]) {
    await buyer('orderQueue',1,'FORBIDDEN')
    assert.equal(await buyer('order',other),null)
    const mine=await buyer('myOrders')
    assert.equal(mine.pageInfo.totalCount,1)
    assert.equal(mine.items.length,1)
    const detail=await buyer('order',id)
    assert.equal(detail.id,id)
    assert.deepEqual(detail.delivery,{recipient,phone:'0000000000',address:'LAB-ZONE-A',fee:id===room?'30000':'0'})
    assert.deepEqual(detail.history,{items:[{state:'PENDING',version:'1'}],pageInfo:{totalCount:1}})
    assert.deepEqual(mine.items[0],{...detail,delivery:null})
    assert.equal((await buyer('myOrders',{to:detail.placedAt})).pageInfo.totalCount,0)
    assert.equal((await buyer('myOrders',{from:detail.placedAt})).pageInfo.totalCount,1)
    assert.equal((await buyer('myOrders',{foodOnly:true})).pageInfo.totalCount,0)
    details.push(detail)
  }
  console.log('PASS BE-22M private history | guest, buyer, Host, room member, dates and hidden delivery')
  stage('BE-22M Staff and Admin queue')
  for(const role of ['STAFF','ADMIN']) {
    const user=await operator(role)
    assert.equal((await user('myOrders')).pageInfo.totalCount,0)
    for(const [index,detail] of [details[1],details[0]].entries()) {
      const result=await user('orderQueue',index+1)
      assert.deepEqual(result.pageInfo,{totalCount:2,totalPages:2,hasNextPage:index===0,hasPreviousPage:index===1})
      assert.deepEqual(result.items,[{...detail,delivery:null}])
      assert.deepEqual(await user('order',detail.id),detail)
    }
    assert.deepEqual((await user('orderQueue',3)).items,[])
    await user('orderQueue',0,'INVALID_INPUT')
    await user('logout')
    await user('orderQueue',1,'UNAUTHENTICATED')
  }
  console.log('PASS BE-22M Staff and Admin | separate personal scope, queue paging, detail and logout')
  stage('BE-22M immutable purchase prices')
  const [line]=details[0].lines
  for(const n of [line.skuId,line.unitPrice]) assert.match(n,/^[1-9]\d*$/)
  const set=price=>sql(`UPDATE skus SET unit_price=${price} WHERE id=${line.skuId}; SELECT unit_price FROM skus WHERE id=${line.skuId};`)
  const changed=String(BigInt(line.unitPrice)+1n)
  assert.equal(set(changed),changed)
  try {
    assert.deepEqual(await a('order',personal),details[0])
    assert.deepEqual(await b('order',room),details[1])
  } finally {
    assert.equal(set(line.unitPrice),line.unitPrice)
  }
  console.log('PASS BE-22M both order snapshots unchanged after catalog price change')
}
