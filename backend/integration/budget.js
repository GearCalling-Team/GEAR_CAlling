import assert from 'node:assert/strict'

// FR-ROM-004/005, FR-BUD-001–005. Compare the room estimate against real checkout preview.
const amounts = 'subtotal deliveryFee discount total shares{account{id} amount}'
const budget = 'limit exceeded roomVersion cartVersion '+amounts
const room = 'id version state members{account{id}} cart{id version lines{id skuId}} budget{'+budget+'}'
const payload = 'room{'+room+'} errors{code}'
const docs = {
  createRoom:'mutation($i:CreateRoomInput!){createRoom(input:$i){'+payload+'}}',
  createInvite:'mutation($i:RoomVersionInput!){createInvite(input:$i){invite{id token} errors{code}}}',
  joinRoom:'mutation($i:String!){joinRoom(token:$i){'+payload+'}}',
  leaveRoom:'mutation($i:RoomVersionInput!){leaveRoom(input:$i){errors{code}}}',
  room:'query($i:ID!){room(id:$i){'+room+'}}',
  roomBudget:'query($i:ID!){roomBudget(roomId:$i){'+budget+'}}',
  setRoomBudget:'mutation($i:BudgetInput!){setRoomBudget(input:$i){'+payload+'}}',
  setRoomState:'mutation($i:RoomStateInput!){setRoomState(input:$i){'+payload+'}}',
  removeRoomLine:'mutation($i:RemoveLineInput!){removeRoomLine(input:$i){roomVersion cart{id version lines{id}} errors{code}}}',
  checkoutPreview:'query($i:CheckoutPreviewInput!){checkoutPreview(input:$i){'+amounts+'}}'
}

async function run(c,name,input,error,doc=docs[name]) {
  const {data,errors} = await c.post(doc,input)
  const result = data?.[name]
  assert.deepEqual(errors?.map(e=>e.extensions.code) ?? result?.errors?.map(e=>e.code) ?? [],
    error?[error]:[],name+' expected '+(error ?? 'success'))
  return result
}

export async function verifyBudget({a,b,admin,staff,guest,fixture,api,audit}) {
  for (const pool of [api.budget,api.roomControl,api.roomLock,api.roomRemove]) {
    await assert.rejects(pool.query('SELECT * FROM gear_calling_dev.rooms LIMIT 0'),{errno:1142})
  }
  const {room:created} = await run(a,'createRoom',{name:'Budget',budget:'100001',
    scheduledAt:new Date(Date.now()+86400000).toISOString(),requestKey:'budget-demo'})
  const roomId = created.id, cartId = created.cart.id
  const version = expectedVersion=>({roomId,expectedVersion})
  const state = (c,v,state,error)=>run(c,'setRoomState',{...version(v),state},error)
  const change = (c,v,limit,error)=>run(c,'setRoomBudget',{...version(v),limit},error)
  const read = ()=>run(a,'room',roomId)
  const amount = (c,error)=>run(c,'roomBudget',roomId,error)
  const preview = (rv,couponCode,error)=>run(a,'checkoutPreview',{cartId,expectedRoomVersion:rv,
    expectedCartVersion:'1',couponCode,address:{recipient:'LAB',phone:'0000000000',address:'LAB-ZONE-A'}},error)
  assert.equal(created.budget.total,'0')
  const {invite} = await run(a,'createInvite',version('1'))
  assert.equal((await amount(a)).shares.length,1)
  await amount(guest,'UNAUTHENTICATED')
  await amount(admin,'FORBIDDEN')
  await run(b,'joinRoom',invite.token)
  const joined = (await run(staff,'joinRoom',invite.token)).room
  const [host,co] = joined.members.map(m=>m.account.id)
  await fixture.execute('INSERT INTO gear_calling_dev.room_cohosts(room_id,account_id,assigned_by) VALUES (?,?,?)',[roomId,co,host])
  await fixture.execute('INSERT INTO gear_calling_dev.cart_lines(cart_id,added_by,sku_id,quantity,seen_price) VALUES (?,?,601,1,35000),(?,?,602,1,35000)',
    [cartId,host,cartId,co])
  const original = await read()
  assert.deepEqual(original.budget,await amount(b))
  assert.equal(original.budget.total,'100000')
  assert.equal(original.budget.exceeded,false)
  assert.deepEqual(original.budget.shares.map(s=>s.amount),['33334','33333','33333'])
  assert.deepEqual(original.budget.shares.map(s=>s.account.id),joined.members.map(m=>m.account.id))
  for (const value of ['0','-1','1.5']) await change(a,'4',value,'INVALID_INPUT')
  await change(b,'4','100000','FORBIDDEN')
  await state(b,'4','LOCKED','FORBIDDEN')
  await state(a,'4','PLACED','INVALID_STATE')
  await state(a,'4','OPEN','INVALID_STATE')
  assert.equal((await read()).version,'4')
  console.log('PASS T105–T106 room scope, empty cart, positive limits, ordered shares and Host rights')

  const over = (await change(a,'4','99999')).room
  assert.equal(over.budget.exceeded,true)
  await change(a,'4','100000','VERSION_CONFLICT')
  await state(a,'5','LOCKED')
  await change(a,'6','100000','ROOM_CLOSED')
  await preview('6',null,'BUDGET_EXCEEDED')
  const discounted = await run(a,'roomBudget',roomId,null,docs.roomBudget.replace('roomId:$i','roomId:$i,couponCode:"lab"'))
  const quote = await preview('6','LAB')
  for (const key of Object.keys(quote)) assert.deepEqual(discounted[key],quote[key],key)
  assert.equal(discounted.total,'90000')
  assert.equal(discounted.exceeded,false)
  await run(a,'roomBudget',roomId,'COUPON_INVALID',docs.roomBudget.replace('roomId:$i','roomId:$i,couponCode:"missing"'))
  await state(a,'6','OPEN')
  const exact = (await change(a,'7','100000')).room
  assert.equal(exact.budget.exceeded,false)
  await state(a,'8','LOCKED')
  const equalQuote = await preview('9',null)
  for (const key of Object.keys(equalQuote)) assert.deepEqual(exact.budget[key],equalQuote[key],key)
  console.log('PASS T107–T109 checkout matches budget, one delivery fee, coupon and one-dong boundary')

  const lineId = original.cart.lines.find(l=>l.skuId==='602').id
  const remove = (c,rv,cv,error)=>run(c,'removeRoomLine',{cartId,lineId,expectedRoomVersion:rv,expectedCartVersion:cv},error)
  await remove(a,'9','1','ROOM_CLOSED')
  await state(a,'9','OPEN')
  await remove(b,'10','1','FORBIDDEN')
  await remove(a,'9','1','VERSION_CONFLICT')
  await remove(a,'10','2','VERSION_CONFLICT')
  const removed = await remove(a,'10','1')
  assert.equal(removed.roomVersion,'11')
  assert.equal(removed.cart.version,'2')
  assert.equal(removed.cart.lines.length,1)
  await remove(a,'11','2','FORBIDDEN')
  await run(b,'leaveRoom',version('11'))
  assert.deepEqual((await amount(staff)).shares.map(s=>s.amount),['32500','32500'])
  console.log('PASS T110–T111 Host removal checks both versions and shares recalculate after exit')

  const writes = await Promise.all(['65000','70000'].map(limit=>a.post(docs.setRoomBudget,{...version('12'),limit})))
  assert.deepEqual(writes.flatMap(r=>r.data.setRoomBudget.errors.map(e=>e.code)),['VERSION_CONFLICT'])
  const stock = async()=>Number((await audit.query('SELECT on_hand FROM gear_calling_dev.inventory WHERE sku_id=601'))[0][0].on_hand)
  const before = await stock()
  const poll = await run(a,'createFoodPoll',version('13'),null,
    'mutation($i:RoomVersionInput!){createFoodPoll(input:$i){poll{id} errors{code}}}')
  await state(a,'14','LOCKED')
  const cancelled = (await state(a,'15','CANCELLED')).room
  assert.equal(cancelled.state,'CANCELLED')
  assert.equal(cancelled.budget,null)
  assert.equal(await amount(a),null)
  await state(a,'16','OPEN','ROOM_CLOSED')
  await run(admin,'joinRoom',invite.token,'ROOM_CLOSED')
  const [invitations] = await fixture.execute('SELECT status FROM gear_calling_dev.room_invites WHERE id=?',[invite.id])
  assert.equal(invitations[0].status,'REVOKED')
  const history = await run(a,'foodPolls',roomId,null,
    'query($i:ID!){foodPolls(roomId:$i){items{id closedAt}}}')
  assert.ok(history.items.some(item=>item.id===poll.poll.id && item.closedAt))
  assert.equal(await stock(),before)
  console.log('PASS T112–T114 concurrent limit update, cancellation, terminal room and unchanged stock')
}
