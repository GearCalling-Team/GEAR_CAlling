import assert from 'node:assert/strict'
import {randomUUID} from 'node:crypto'
import {readFileSync} from 'node:fs'
import {targetPort} from './be22e.js'

const read=path=>readFileSync(new URL(path,import.meta.url),'utf8').replaceAll('\r','')
const owner="'party_owner'@'localhost'"
const caller="'be22f_submit'@'%'"
const sale="SELECT definer FROM information_schema.routines WHERE routine_schema='gear_service' AND routine_name='room_sale' AND routine_type='PROCEDURE' AND security_type='DEFINER';"
const absent=`SELECT COUNT(*) FROM information_schema.routines WHERE
 (routine_schema='gear_service' AND routine_name='quoted_room') OR
 (routine_schema='gear_status_lab' AND routine_name='host_room');`
const inventory=`SHOW GRANTS FOR ${owner}; SHOW GRANTS FOR ${caller};`

export function roomScripts() {
  const base='../../database/lab/I5C/'
  const grants=read(base+'base/routines/14_party_grants.inc').split('\n').filter(line=>
    line.endsWith(' TO '+owner+';') && /^GRANT (SELECT(,| ON)|INSERT |EXECUTE ON PROCEDURE gear_service\.(post_move|room_sale) )/.test(line))
  const extract=(sql,name)=>{
    const blocks=sql.match(/^CREATE DEFINER=.*? PROCEDURE [\s\S]*?^END\$\$/gm)??[]
    const selected=blocks.filter(s=>s.startsWith('CREATE DEFINER='+owner+' PROCEDURE '+name+'('))
    assert.equal(selected.length,1)
    return selected[0]
  }
  const quoted=extract(read(base+'modules/install/consume.sql'),'quoted_room')
  const host=extract(read('./checkout.sql'),'host_room')
  const routes=['gear_service.quoted_room','gear_status_lab.host_room']
  grants.push('GRANT EXECUTE ON PROCEDURE gear_delivery_lab.claim_quote TO '+owner+';')
  const routeGrants=routes.flatMap(route=>[owner,caller].map(user=>'GRANT EXECUTE ON PROCEDURE '+route+' TO '+user+';'))
  const revoke=g=>g.replace(/^GRANT /,'REVOKE ').replace(' TO ',' FROM ')
  return {
    up:[...grants,'USE gear_service;','DELIMITER $$',quoted,'DELIMITER ;',
      'USE gear_status_lab;','DELIMITER $$',host,'DELIMITER ;',...routeGrants].join('\n'),
    down:[...routeGrants.map(revoke),...routes.map(r=>'DROP PROCEDURE '+r+';'),...grants.map(revoke)].join('\n')
  }
}

export async function withRoom({root,stage,port,seed},run) {
  targetPort('127.0.0.1:'+port)
  stage('BE-22L isolated room_sale and route preflight')
  const uuid=root('SELECT @@server_uuid;')
  for(const id of [uuid,seed.uuid]) assert.match(id,/^[0-9a-f-]{36}$/)
  assert.notEqual(uuid,seed.uuid)
  assert.equal(root(sale),'party_owner@localhost')
  assert.equal(root(absent),'0')
  const before=root(inventory)
  const {up,down}=roomScripts()
  stage('BE-22L temporary room checkout grants')
  root(up)
  await run()
  stage('BE-22L restore room access')
  root(down)
  assert.equal(root(absent),'0')
  assert.equal(root(inventory),before)
  console.log('PASS BE-22L temporary routes removed and original grants restored')
}

export async function verifyRoom({root,stage,host,member,hostId,memberId}) {
  stage('BE-22L room seed')
  const sql=query=>root('USE gear_calling_dev; '+query)
  const [sku,price,qty]=sql(`SELECT s.id,s.unit_price,i.on_hand FROM skus s JOIN inventory i ON i.sku_id=s.id
    WHERE s.code='GC21-CPU-B' AND s.status='LIVE';`).split('\t')
  for(const value of [hostId,memberId,sku,price,qty]) assert.match(value,/^[1-9]\d*$/)
  assert.ok(BigInt(hostId)>BigInt(memberId))
  const fee='30000'
  const discount=BigInt(price)%2n===0n?'1':'2'
  const total=BigInt(price)+BigInt(fee)-BigInt(discount)
  const [room,cartId]=sql(`INSERT INTO coupons(code,amount,valid_from,valid_until)
    VALUES ('BE22L',${discount},UTC_TIMESTAMP()-INTERVAL 1 DAY,UTC_TIMESTAMP()+INTERVAL 1 DAY);
    INSERT INTO rooms(host_id,name,starts_at,budget) VALUES (${hostId},'BE22L',UTC_TIMESTAMP()+INTERVAL 1 DAY,${total-1n});
    SET @r=LAST_INSERT_ID();
    INSERT INTO room_members(room_id,account_id,join_seq) VALUES (@r,${hostId},1),(@r,${memberId},2);
    INSERT INTO carts(room_id) VALUES (@r);
    SET @c=LAST_INSERT_ID();
    INSERT INTO cart_lines(cart_id,added_by,sku_id,quantity,seen_price) VALUES (@c,${memberId},${sku},1,${price});
    SELECT @r,@c;`).split('\t')
  for(const id of [room,cartId]) assert.match(id,/^[1-9]\d*$/)
  const address={recipient:'Room Host',phone:'0000000000',address:'LAB-ZONE-A'}
  const quote={cartId,address}
  const preview=version=>({...quote,expectedCartVersion:'1',expectedRoomVersion:version,couponCode:'BE22L'})
  const balances=()=>sql(`SELECT (SELECT COUNT(*) FROM orders WHERE room_id=${room}),
    (SELECT COUNT(*) FROM stock_moves WHERE sku_id=${sku} AND kind='SALE'),
    (SELECT on_hand FROM inventory WHERE sku_id=${sku}),
    (SELECT COUNT(*) FROM order_shares),(SELECT COUNT(*) FROM cart_lines WHERE cart_id=${cartId});`)
  const before=balances()
  stage('BE-22L Host, room lock and one-dong budget boundary')
  await member('deliveryQuote',quote,'FORBIDDEN')
  assert.deepEqual(await host('deliveryQuote',quote),{fee,mode:'FIXED',requiresApproval:false})
  await host('checkoutPreview',preview('1'),'ROOM_NOT_LOCKED')
  sql(`UPDATE rooms SET state='LOCKED',version=2 WHERE id=${room};`)
  await member('checkoutPreview',preview('2'),'FORBIDDEN')
  await host('checkoutPreview',preview('1'),'STALE_ROOM')
  await host('checkoutPreview',preview('2'),'BUDGET_EXCEEDED')
  sql(`UPDATE rooms SET budget=${total},version=3 WHERE id=${room};`)
  const p=await host('checkoutPreview',preview('3'))
  const shares=[{account:{id:hostId},amount:String(total/2n+1n)},{account:{id:memberId},amount:String(total/2n)}]
  assert.deepEqual([p.subtotal,p.discount,p.deliveryFee,p.total,p.shares],[price,discount,fee,String(total),shares])
  const input={...preview('3'),approvedTotal:p.total,approvedDeliveryFee:fee,quoteToken:p.quoteToken,requestKey:randomUUID()}
  stage('BE-22L approval and wrong buyer')
  await member('checkout',input,'FORBIDDEN')
  await host('checkout',{...input,approvedDeliveryFee:'0'},'APPROVAL_MISMATCH')
  assert.equal(balances(),before)
  stage('BE-22L room commit, receipt and replay')
  const {order}=await host('checkout',input)
  assert.match(order.id,/^[1-9]\d*$/)
  assert.deepEqual(order,{id:order.id,state:'PENDING',total:String(total),deliveryFee:fee,shares,
    delivery:{...address,fee},lines:[{skuId:sku,quantity:1,unitPrice:price}]})
  assert.equal(await member('checkoutStatus',input.requestKey),null)
  assert.deepEqual(await host('checkoutStatus',input.requestKey),{state:'COMMITTED',orderId:order.id})
  assert.deepEqual((await host('checkout',input)).order,order)
  assert.equal(sql(`SELECT r.state,r.version,o.buyer_id,o.delivery_fee,o.discount,o.total,d.fee_mode
    FROM rooms r JOIN orders o ON o.room_id=r.id JOIN delivery_snapshots d ON d.order_id=o.id
    WHERE r.id=${room} AND o.id=${order.id};`),['ORDERED',4,hostId,fee,discount,total,'FIXED'].join('\t'))
  assert.equal(balances(),[1,2,BigInt(qty)-1n,2,0].join('\t'))
  console.log('PASS BE-22L locked Host, exact budget, one 30000 fee, ordered shares, private status and replay')
}
