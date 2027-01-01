import { readFileSync } from 'node:fs'
import { randomUUID } from 'node:crypto'
import assert from 'node:assert/strict'
import { parse, print } from 'graphql'

const docs = parse(readFileSync(new URL('../../handoff/I7A/checkout/A3.graphql',import.meta.url),'utf8'))
const operations = Object.fromEntries(docs.definitions.map(d=>[d.selectionSet.selections[0].name.value,print(d)]))
const receipt = operations.checkout.replace('order {',`order {
  placedAt lines { quantity skuId unitPrice label } delivery { recipient address phone fee }
  shares { account { id } amount } history { items { state version at } pageInfo { totalCount } }`)

export async function verifyCheckout({url,a,b,fixture,audit,api,declines,first,second,winner,other}) {
  const db = async (sql,args=[]) => (await fixture.execute(sql,args))[0]
  const scalar = async (sql,args) => Number(Object.values((await audit.execute(sql,args))[0][0])[0])
  const count = table=>scalar('SELECT COUNT(*) FROM gear_calling_dev.'+table)
  const stock = sku=>scalar('SELECT on_hand FROM gear_calling_dev.inventory WHERE sku_id=?',[sku])
  const address = {recipient:'LAB Buyer',phone:'0000000000',address:'LAB-ZONE-A'}
  const quote = {cartId:winner.id,address}
  const base = {...quote,expectedCartVersion:winner.version}
  async function send(client,op,input,error,query=operations[op]) {
    const variables = op==='checkoutStatus' ? {requestKey:input} : {input}
    const response = await fetch(url+'/graphql',{method:'POST',
      headers:{'Content-Type':'application/json',Cookie:client?.cookie() ?? ''},
      body:JSON.stringify({query,variables}),signal:AbortSignal.timeout(15000)})
    const {data,errors} = await response.json()
    const result = data?.[op]
    const actual = errors?.map(x=>x.extensions.code) ?? result?.errors?.map(x=>x.code) ?? []
    assert.deepEqual(actual,error ? [error] : [],op+' received '+actual.join(','))
    return result
  }
  const preview = (c,i,e)=>send(c,'checkoutPreview',i,e)
  const submit = (c,i,e)=>send(c,'checkout',i,e,receipt)
  const status = (c,i)=>send(c,'checkoutStatus',i.requestKey)
  async function prepare(c,input) {
    const p = await preview(c,input)
    assert.ok(/^[A-F0-9]{64}$/.test(p.quoteToken))
    assert.deepEqual(p.issues,[])
    return {...input,approvedTotal:p.total,approvedDeliveryFee:p.deliveryFee,quoteToken:p.quoteToken,requestKey:randomUUID()}
  }
  await assert.rejects(audit.query('UPDATE gear_calling_dev.inventory SET on_hand=0 WHERE FALSE'),{errno:1142})
  await assert.rejects(api.submit.query('SELECT id FROM gear_calling_dev.orders LIMIT 0'),{errno:1142})
  await assert.rejects(api.status.query('CALL gear_status_lab.receipt(NULL,1)'),{errno:1370})
  await send(null,'deliveryQuote',quote,'UNAUTHENTICATED')
  await send(a,'deliveryQuote',{...quote,address:{...address,recipient:''}},'INVALID_ADDRESS')
  await send(a,'deliveryQuote',{...quote,address:{...address,address:'UNKNOWN'}},'OUT_OF_ZONE')
  assert.deepEqual(await send(a,'deliveryQuote',quote),{fee:'0',mode:'FIXED',requiresApproval:false})
  await send(a,'deliveryQuote',{...quote,address:{...address,address:'LAB-OLD'}},'POLICY_INACTIVE')
  const pair = (await b.run('setCartLine',{cartId:other.id,expectedCartVersion:other.version,
    skuId:'107',quantity:2,expectedUnitPrice:'75000'})).cart
  const pairInput = {cartId:pair.id,expectedCartVersion:pair.version,address}
  assert.equal((await preview(b,pairInput)).total,'150000')
  assert.equal((await preview(b,{...pairInput,couponCode:'LAB'})).total,'140000')
  assert.equal(await stock(107),4)
  await preview(b,base,'FORBIDDEN')
  await preview(a,{...base,couponCode:'UNKNOWN'},'COUPON_INVALID')
  const original = await prepare(a,base)
  assert.equal(original.approvedTotal,winner.subtotal)
  assert.equal(await stock(101),4)
  await submit(b,original,'FORBIDDEN')
  await submit(b,{...original,...pairInput,approvedTotal:'150000'},'INVALID_TOKEN')
  await submit(null,original,'UNAUTHENTICATED')
  await submit(a,{...original,requestKey:'đ'.repeat(49)},'INVALID_KEY')
  await submit(a,{...original,approvedTotal:10000},'INVALID_INPUT')
  await submit(a,{...original,approvedTotal:'1'},'APPROVAL_MISMATCH')
  await submit(a,{...original,approvedDeliveryFee:'1'},'APPROVAL_MISMATCH')
  await submit(a,{...original,address:{...address,recipient:'Other'}},'QUOTE_CHANGED')
  await submit(a,{...original,expectedCartVersion:'999'},'STALE_CART')
  await submit(a,{...original,approveFallback:true},'FALLBACK_UNAVAILABLE')
  assert.equal(await count('orders'),0)
  console.log('PASS T20–T23 delivery, preview, approval and ownership')

  const auditBefore = await count('audit_events')
  const expired = await prepare(a,base)
  await db('UPDATE gear_delivery_lab.quote_cache SET expires_at=UTC_TIMESTAMP()-INTERVAL 1 SECOND WHERE token_digest=UNHEX(SHA2(?,256))',[expired.quoteToken])
  await submit(a,expired,'EXPIRED')
  const failed = await prepare(a,base)
  declines.add(failed.requestKey)
  for (let i=0;i<2;i++) assert.equal((await submit(a,failed,'PAYMENT_FAILED')).attempt.state,'FAILED')
  assert.equal((await status(a,failed)).failureCode,'PAYMENT_FAILED')
  await submit(a,{...failed,requestKey:randomUUID()},'QUOTE_USED')
  await db('UPDATE gear_status_lab.fault SET active=TRUE')
  try {
    await submit(a,original,'INTERNAL_SERVER_ERROR')
  } finally {
    await db('UPDATE gear_status_lab.fault SET active=FALSE')
  }
  assert.equal(await status(a,original),null)
  assert.equal(await count('audit_events'),auditBefore)
  for (const table of ['orders','order_history','delivery_snapshots','stock_moves']) assert.equal(await count(table),0)
  assert.equal(await count('checkout_attempts'),1)
  assert.equal(await stock(101),4)
  assert.equal((await a.run('ensureMyCart')).cart.version,winner.version)
  console.log('PASS T28–T29 decline, replay and rollback after history failure')

  original.requestKey = 'Đơn '+randomUUID()+' '
  const [one,two] = await Promise.all([submit(a,original),submit(a,original)])
  assert.equal(one.order.id,two.order.id)
  assert.equal(one.order.state,'PENDING')
  assert.equal(one.order.total,winner.subtotal)
  assert.equal(one.order.delivery.fee,'0')
  assert.equal(one.order.lines[0].skuId,'101')
  assert.equal(one.order.history.items[0].state,'PENDING')
  assert.equal(await stock(101),4-winner.lines[0].quantity)
  assert.equal(await count('audit_events'),auditBefore+1)
  assert.equal(await scalar('SELECT COUNT(*) FROM gear_calling_dev.cart_lines WHERE cart_id=?',[winner.id]),0)
  await submit(a,{...original,approvedTotal:'1'},'REQUEST_CONFLICT')
  assert.equal(await status(b,original),null)
  assert.equal(await status(a,{requestKey:original.requestKey.trim()}),null)
  assert.deepEqual(await status(a,original),{state:'COMMITTED',orderId:one.order.id,failureCode:null})
  for (const table of ['orders','order_history','delivery_snapshots','stock_moves']) assert.equal(await count(table),1)
  assert.equal(await scalar('SELECT COUNT(*) FROM gear_calling_dev.checkout_attempts WHERE retain_until>=created_at+INTERVAL 24 HOUR'),2)
  for (const seconds of [86390,20]) {
    await db(`UPDATE gear_calling_dev.checkout_attempts SET created_at=created_at-INTERVAL ? SECOND,
      completed_at=completed_at-INTERVAL ? SECOND,retain_until=retain_until-INTERVAL ? SECOND
      WHERE request_key=UNHEX(SHA2(?,256))`,[seconds,seconds,seconds,original.requestKey])
    assert.equal((await status(a,original)).orderId,one.order.id)
    assert.equal((await submit(a,original)).order.id,one.order.id)
  }
  console.log('PASS T24–T26 + T32 one order, conflict, expiry and retention')

  async function last(c,cart) {
    const saved = (await c.run('setCartLine',{cartId:cart.id,expectedCartVersion:cart.version,
      skuId:'103',quantity:1,expectedUnitPrice:'30000'})).cart
    return prepare(c,{cartId:saved.id,expectedCartVersion:saved.version,address})
  }
  const inputs = await Promise.all([last(a,(await a.run('ensureMyCart')).cart),last(b,pair)])
  const results = await Promise.all(inputs.map((i,index)=>[a,b][index].post(
    operations.checkout.replaceAll('$input','$i'),i)))
  const outcomes = results.map(r=>r.data?.checkout?.attempt?.state ?? r.data?.checkout?.errors[0]?.code ?? 'ERROR')
  assert.equal(outcomes.filter(x=>x==='COMMITTED').length,1,outcomes.join(','))
  assert.ok(outcomes.some(x=>['SHORT','STOCK_RANGE'].includes(x)),outcomes.join(','))
  assert.equal(await stock(103),0)
  assert.equal(await count('orders'),2)
  console.log('PASS T30 two buyers competing for remaining stock')

  const room = await db("INSERT INTO gear_calling_dev.rooms(host_id,name,starts_at,budget) VALUES (?,'LAB',UTC_TIMESTAMP()+INTERVAL 1 DAY,10000)",[first.id])
  await db('INSERT INTO gear_calling_dev.room_members(room_id,account_id,join_seq) VALUES (?,?,1),(?,?,2)',[room.insertId,first.id,room.insertId,second.id])
  const cart = await db('INSERT INTO gear_calling_dev.carts(room_id) VALUES (?)',[room.insertId])
  await db('INSERT INTO gear_calling_dev.cart_lines(cart_id,added_by,sku_id,quantity,seen_price) VALUES (?,?,104,1,40000)',[cart.insertId,second.id])
  const group = {cartId:String(cart.insertId),expectedCartVersion:'1',expectedRoomVersion:'1',address}
  await preview(a,group,'ROOM_NOT_LOCKED')
  await db("UPDATE gear_calling_dev.rooms SET state='LOCKED' WHERE id=?",[room.insertId])
  await preview(a,group,'BUDGET_EXCEEDED')
  await db('UPDATE gear_calling_dev.rooms SET budget=100000 WHERE id=?',[room.insertId])
  await db('UPDATE gear_calling_dev.cart_lines SET seen_price=1 WHERE cart_id=?',[cart.insertId])
  await preview(a,group,'PRICE_CHANGED')
  await db('UPDATE gear_calling_dev.cart_lines SET seen_price=40000 WHERE cart_id=?',[cart.insertId])
  const locked = await prepare(a,group)
  assert.equal(locked.approvedDeliveryFee,'30000')
  await submit(b,locked,'FORBIDDEN')
  // T27 discard the response body after commit. Recover using only the original key.
  const lost = await fetch(url+'/graphql',{method:'POST',signal:AbortSignal.timeout(15000),
    headers:{'Content-Type':'application/json',Cookie:a.cookie()},
    body:JSON.stringify({query:operations.checkout,variables:{input:locked}})})
  await lost.body.cancel()
  const recovered = await status(a,locked)
  assert.equal(recovered.state,'COMMITTED')
  assert.equal(await status(b,locked),null)
  const placed = await submit(a,locked)
  assert.equal(placed.order.id,recovered.orderId)
  assert.equal(placed.order.total,'70000')
  assert.deepEqual(placed.order.shares.map(x=>x.amount),['35000','35000'])
  assert.equal((await submit(a,locked)).order.id,placed.order.id)
  assert.equal(await count('orders'),3)
  assert.equal(await count('order_shares'),2)
  assert.equal(await stock(104),3)
  console.log('PASS T27 + T31 lost response, locked Host, room budget, price, split and replay')
  return {personal:one.order,room:placed.order}
}
