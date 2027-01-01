import { verifyGame } from './game.js'
import { verifyBudget } from './budget.js'
import { verifyParty } from './party.js'
import { verifyPolls } from './polls.js'
import { verifyFood } from './food.js'
import { verifyBuilder } from './builder.js'
import { verifyCatalog } from './catalog.js'
import { verifyAdmin } from './admin.js'
import { verifyStock } from './stock.js'
import assert from 'node:assert/strict'

const fields = `id version state placedAt completedAt total delivery { address }
  lines { skuId unitPrice quantity } shares { amount }
  history(page:{size:2}) { items { version state } pageInfo { totalCount } }`
const page = `items { ${fields} } pageInfo { totalCount totalPages hasNextPage hasPreviousPage }`
const docs = {
  myOrders: 'query($i:OrderFilter){myOrders(filter:$i,page:{size:1}){'+page+'}}',
  orderQueue: 'query($i:OrderFilter){orderQueue(filter:$i){'+page+'}}',
  order: 'query($i:ID!){order(id:$i){'+fields+'}}',
  advanceOrder:'mutation($i:OrderStateInput!){advanceOrder(input:$i){order{'+fields+'} errors{code}}}',
  cancelOrder:'mutation($i:OrderActionInput!){cancelOrder(input:$i){order{'+fields+'} errors{code}}}'
}

async function run(c,name,input,error,query=docs[name]) {
  const {data,errors} = await c.post(query,input)
  const value = data?.[name]
  const codes = errors?.map(e=>e.extensions.code) ?? value?.errors?.map(e=>e.code) ?? []
  assert.deepEqual(codes,error ? [error] : [],name+' received '+codes.join(','))
  return value
}

export async function verifyOrders({a,b,fixture,audit,api,placed,enroll,client}) {
  const {personal,room} = placed
  const stock = async sku=>Number((await audit.execute(
    'SELECT on_hand FROM gear_calling_dev.inventory WHERE sku_id=?',[sku]))[0][0].on_hand)
  const cancel = (c,o,e,reason='LAB cancel')=>run(c,'cancelOrder',
    {orderId:o.id,expectedVersion:o.version,reason},e)
  const advance = (c,o,state,e)=>run(c,'advanceOrder',
    {orderId:o.id,expectedVersion:o.version,state},e)
  await assert.rejects(api.cancel.query('CALL gear_service.order_stock(NULL,NULL,NULL,NULL,NULL)'),{errno:1370})
  await assert.rejects(api.orderRead.query('SELECT id FROM gear_calling_dev.orders LIMIT 0'),{errno:1142})
  await run(client(),'myOrders',null,'UNAUTHENTICATED')
  await run(a,'orderQueue',null,'FORBIDDEN')
  await advance(a,personal,'PREPARING','FORBIDDEN')
  assert.equal(await run(b,'order',personal.id),null)
  assert.equal(await run(b,'order',room.id),null)
  await cancel(b,personal,'FORBIDDEN')
  const mine = await run(a,'myOrders')
  const theirs = await run(b,'myOrders')
  assert.equal(mine.pageInfo.totalCount+theirs.pageInfo.totalCount,3)
  assert.equal(mine.items[0].id,room.id)
  assert.equal(mine.items[0].delivery,null)
  assert.equal(mine.pageInfo.hasNextPage,true)
  const next = await run(a,'myOrders',null,null,docs.myOrders.replace('size:1','size:1,number:2'))
  assert.notEqual(next.items[0].id,room.id)
  const empty = await run(a,'myOrders',null,null,docs.myOrders.replace('size:1','size:1,number:9'))
  assert.deepEqual(empty.items,[])
  assert.equal(empty.pageInfo.totalCount,mine.pageInfo.totalCount)
  assert.equal((await run(a,'myOrders',{to:personal.placedAt})).pageInfo.totalCount,0)
  assert.equal((await run(a,'myOrders',{from:room.placedAt})).pageInfo.totalCount,1)
  await run(a,'myOrders',{from:'2026-02-30T00:00:00Z'},'INVALID_INPUT')
  await run(a,'myOrders',null,'INVALID_INPUT',docs.myOrders.replace('size:1','size:0'))
  const detail = await run(a,'order',personal.id)
  assert.equal(detail.delivery.address,'LAB-ZONE-A')
  assert.equal(detail.lines[0].unitPrice,'10000')
  console.log('PASS T33–T35 owner scope, dates, pagination and private detail')

  async function operator(role) {
    const c = client()
    const {id} = await enroll(c,role.toLowerCase())
    await fixture.execute('INSERT INTO gear_calling_dev.account_roles(account_id,role_id) SELECT ?,id FROM gear_calling_dev.roles WHERE code=?',[id,role])
    return c
  }
  const staff = await operator('STAFF')
  const admin = await operator('ADMIN')
  const queue = (c,state)=>run(c,'orderQueue',{state})
  const pending = await queue(staff,'PENDING')
  assert.equal(pending.pageInfo.totalCount,3)
  assert.ok(pending.items.every(o=>o.delivery===null))
  assert.equal((await run(admin,'order',room.id)).delivery.address,'LAB-ZONE-A')
  assert.equal((await run(staff,'myOrders')).pageInfo.totalCount,0)
  assert.equal((await run(staff,'orderQueue',{foodOnly:true})).pageInfo.totalCount,0)
  await cancel(staff,personal,'INVALID_INPUT','   ')
  await cancel(a,{...personal,version:'99'},'VERSION_CONFLICT')
  await fixture.query('UPDATE gear_status_lab.fault SET active=TRUE')
  const before = await stock(101)
  try { await cancel(a,personal,'INTERNAL_SERVER_ERROR') }
  finally { await fixture.query('UPDATE gear_status_lab.fault SET active=FALSE') }
  assert.equal(await stock(101),before)
  assert.equal((await run(a,'order',personal.id)).state,'PENDING')
  const repeated = await Promise.all([a,a].map(c=>c.post(docs.cancelOrder,
    {orderId:personal.id,expectedVersion:personal.version,reason:'LAB cancel'})))
  assert.deepEqual(repeated.map(x=>x.data.cancelOrder).map(r=>r.order?.state ?? r.errors[0].code).sort(),
    ['CANCELLED','ORDER_CLOSED'])
  assert.equal(await stock(101),4)
  assert.equal((await run(a,'order',personal.id)).history.pageInfo.totalCount,2)
  console.log('PASS T36–T38 Staff/Admin queue, cancellation rollback and one return')

  const order = pending.items.find(o=>o.id!==personal.id && o.id!==room.id)
  await advance(staff,order,'SHIPPING','INVALID_TRANSITION')
  const writes = await Promise.all([staff,admin].map(c=>c.post(docs.advanceOrder,
    {orderId:order.id,expectedVersion:order.version,state:'PREPARING'})))
  const results = writes.map(x=>x.data.advanceOrder)
  assert.deepEqual(results.flatMap(x=>x.errors.map(e=>e.code)),['VERSION_CONFLICT'])
  const preparing = results.find(x=>x.order).order
  assert.equal(preparing.state,'PREPARING')
  assert.equal((await queue(admin,'PENDING')).pageInfo.totalCount,1)
  await advance(staff,preparing,'PENDING','INVALID_TRANSITION')
  const shipping = (await advance(staff,preparing,'SHIPPING')).order
  await cancel(admin,shipping,'STATE_DENIED')
  const done = (await advance(admin,shipping,'COMPLETED')).order
  assert.ok(done.completedAt)
  assert.equal(done.history.pageInfo.totalCount,4)
  assert.deepEqual(done.history.items.map(x=>x.state),['COMPLETED','SHIPPING'])
  await advance(staff,done,'PREPARING','ORDER_CLOSED')
  assert.equal(await stock(103),0)
  const group = (await advance(admin,room,'PREPARING')).order
  await cancel(a,group,'STATE_DENIED')
  assert.equal((await cancel(staff,group)).order.state,'CANCELLED')
  await cancel(admin,group,'ORDER_CLOSED')
  assert.equal(await stock(104),4)
  assert.equal((await queue(staff,'CANCELLED')).pageInfo.totalCount,2)
  const foodCart = (await staff.run('ensureMyCart')).cart
  const {cart} = await staff.run('setFoodLine',{cartId:foodCart.id,expectedCartVersion:foodCart.version,
    skuId:'111',quantity:1,expectedUnitPrice:'110000'})
  const input = {cartId:cart.id,expectedCartVersion:cart.version,
    address:{recipient:'LAB',phone:'0000000000',address:'LAB-ZONE-A'}}
  const quote = await staff.post('query($i:CheckoutPreviewInput!){checkoutPreview(input:$i){quoteToken total deliveryFee}}',input)
  const {quoteToken,total,deliveryFee} = quote.data.checkoutPreview
  const food = await staff.post('mutation($i:CheckoutInput!){checkout(input:$i){order{id}}}',
    {...input,approvedTotal:total,approvedDeliveryFee:deliveryFee,quoteToken,requestKey:'lab-food'})
  const filtered = await run(admin,'orderQueue',{foodOnly:true,state:'PENDING'})
  assert.equal(filtered.pageInfo.totalCount,1)
  assert.equal(filtered.items[0].id,food.data.checkout.order.id)
  assert.equal((await run(a,'myOrders',{foodOnly:true})).pageInfo.totalCount,0)
  console.log('PASS T39–T41 version race, ordered transitions, Staff cancellation and terminal states')
  await verifyStock({admin,staff,member:a,guest:client(),audit,api,done})
  await verifyAdmin({admin,staff,member:a,client,enroll,fixture,audit,api})
  await verifyCatalog({admin,staff,member:a,guest:client(),audit,api})
  await verifyBuilder({admin,a,b,guest:client(),audit,api})
  await verifyFood({admin,staff,a,guest:client(),fixture,audit,api,cancel})
  await verifyPolls({a,b,admin,guest:client(),fixture,audit,api})
  await verifyParty({a,b,admin,staff,guest:client(),fixture,api})
  await verifyBudget({a,b,admin,staff,guest:client(),fixture,api,audit})
  await verifyGame({a,b,admin,staff,guest:client(),api,audit})
  await staff.run('logout')
  await run(staff,'orderQueue',null,'UNAUTHENTICATED')
  await admin.run('logout')
}
