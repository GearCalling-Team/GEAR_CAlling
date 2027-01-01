import assert from 'node:assert/strict'

// FR-FOD-006, FR-IAM-004/005. The Host and co-host use real member sessions.
const poll = 'id closedAt approvedSkuId myVoteSkuId votes{account{id} skuId} tallies{skuId count}'
const fields = 'roomVersion errors{code} poll{'+poll+'}'
const docs = {
  foodPolls:'query($i:ID!){foodPolls(roomId:$i){roomVersion cartVersion items{'+poll+'} pageInfo{totalCount}}}',
  createFoodPoll:'mutation($i:RoomVersionInput!){createFoodPoll(input:$i){'+fields+'}}',
  voteFood:'mutation($i:VoteInput!){voteFood(input:$i){'+fields+'}}',
  approveFoodPoll:'mutation($i:ApprovePollInput!){approveFoodPoll(input:$i){roomVersion errors{code} cart{id version subtotal lines{skuId quantity addedBy{id}}}}}'
}

async function run(client,name,input,error,doc=docs[name]) {
  const {data,errors} = await client.post(doc,input)
  const result = data?.[name]
  assert.deepEqual(errors?.map(e=>e.extensions.code) ?? result?.errors?.map(e=>e.code) ?? [],
    error?[error]:[],name+' expected '+(error ?? 'success'))
  return result
}

export async function verifyPolls({a,b,admin,guest,fixture,audit,api}) {
  const db = async (sql,params=[])=> (await fixture.execute(sql,params))[0]
  const actor = async c=>(await c.post('{me{id}}')).data.me.id
  const host = await actor(a), co = await actor(b)
  const roomId = String((await db("INSERT INTO gear_calling_dev.rooms(host_id,name,starts_at,budget) VALUES (?,'Vote',UTC_TIMESTAMP()+INTERVAL 1 DAY,500000)",[host])).insertId)
  await db('INSERT INTO gear_calling_dev.room_members(room_id,account_id,join_seq) VALUES (?,?,1),(?,?,2)',[roomId,host,roomId,co])
  await db('INSERT INTO gear_calling_dev.room_cohosts(room_id,account_id,assigned_by) VALUES (?,?,?)',[roomId,co,host])
  const cart = String((await db('INSERT INTO gear_calling_dev.carts(room_id) VALUES (?)',[roomId])).insertId)
  await db('INSERT INTO gear_calling_dev.cart_lines(cart_id,added_by,sku_id,quantity,seen_price) VALUES (?,?,601,1,35000)',[cart,co])
  const lines = ()=>db('SELECT added_by,quantity FROM gear_calling_dev.cart_lines WHERE cart_id=? ORDER BY id',[cart])
  const initial = await lines()
  const list = (c,error)=>run(c,'foodPolls',roomId,error)
  const open = (c,expectedVersion,error)=>run(c,'createFoodPoll',{roomId,expectedVersion},error)
  for (const pool of [api.pollRead,api.pollWrite,api.pollApprove]) {
    await assert.rejects(pool.query('SELECT * FROM gear_calling_dev.food_votes LIMIT 0'),{errno:1142})
  }
  await list(guest,'UNAUTHENTICATED')
  await list(admin,'FORBIDDEN')
  await open(b,'1','FORBIDDEN')
  assert.equal((await list(b)).pageInfo.totalCount,0)
  const created = await open(a,'1')
  assert.equal(created.roomVersion,'2')
  const pollId = created.poll.id
  await open(a,'2','POLL_EXISTS')
  console.log('PASS T85–T86 current members only, Host opens one poll and co-host cannot open')

  const vote = (c,skuId,expectedVersion,error)=>run(c,'voteFood',{roomId,pollId,skuId,expectedVersion},error)
  const action = (name,c,v,error)=>run(c,name,pollId,error,
    'mutation($i:ID!){'+name+'(roomId:"'+roomId+'",pollId:$i,expectedVersion:"'+v+'"){'+fields+'}}')
  const approve = (c,v,extra={},error)=>run(c,'approveFoodPoll',{roomId,pollId,skuId:'601',quantity:2,
    expectedVersion:v,expectedCartVersion:'1',expectedUnitPrice:'35000',...extra},error)
  await vote(b,'601','1','VERSION_CONFLICT')
  for (const id of ['101','609','610']) await vote(b,id,'2','UNAVAILABLE')
  await vote(b,'601','2')
  const changed = await vote(b,'602','3')
  assert.deepEqual(changed.poll.tallies,[{skuId:'602',count:1}])
  assert.equal((await list(a)).items[0].myVoteSkuId,null)
  assert.deepEqual((await list(a)).items[0].votes,[])
  const removed = await action('unvoteFood',b,'4')
  assert.deepEqual(removed.poll.tallies,[])
  await vote(b,'601','5')
  const tie = await vote(a,'602','6')
  assert.deepEqual(tie.poll.tallies,[{skuId:'601',count:1},{skuId:'602',count:1}])
  assert.deepEqual(tie.poll.votes,[{account:{id:host},skuId:'602'}])
  await approve(a,'7',{},'POLL_OPEN')
  await action('closeFoodPoll',b,'7','FORBIDDEN')
  const closed = await action('closeFoodPoll',a,'7')
  assert.ok(closed.poll.closedAt.endsWith('Z'))
  await vote(a,'601','8','CLOSED')
  assert.deepEqual(await lines(),initial)
  console.log('PASS T87–T89 replace and withdraw vote, private ballots, tie and close without cart writes')

  await approve(b,'8',{},'FORBIDDEN')
  await approve(a,'8',{skuId:'604'},'NOT_VOTED')
  await approve(a,'8',{expectedCartVersion:'2'},'VERSION_CONFLICT')
  await approve(a,'8',{expectedUnitPrice:'34999'},'PRICE_CHANGED')
  await approve(a,'8',{quantity:0},'INVALID_INPUT')
  await approve(a,'8',{quantity:3},'SHORT')
  assert.deepEqual(await lines(),initial)
  assert.equal((await list(b)).items[0].approvedSkuId,null)
  const input = {roomId,pollId,skuId:'601',quantity:2,expectedVersion:'8',expectedCartVersion:'1',expectedUnitPrice:'35000'}
  const race = await Promise.all([1,2].map(()=>a.post(docs.approveFoodPoll,input)))
  const results = race.map(r=>r.data.approveFoodPoll)
  assert.deepEqual(results.flatMap(r=>r.errors.map(e=>e.code)),['VERSION_CONFLICT'])
  const winner = results.find(r=>r.cart)
  assert.equal(winner.cart.id,cart)
  assert.equal(winner.cart.subtotal,'105000')
  assert.equal(winner.cart.version,'2')
  assert.equal(winner.roomVersion,'9')
  assert.deepEqual(winner.cart.lines.map(l=>[l.addedBy.id,l.quantity]),[[co,1],[host,2]])
  assert.equal((await list(b)).items[0].approvedSkuId,'601')
  await approve(a,'9',{expectedCartVersion:'2'},'ALREADY_APPROVED')
  assert.equal(Number((await audit.query('SELECT on_hand FROM gear_calling_dev.inventory WHERE sku_id=601'))[0][0].on_hand),3)
  console.log('PASS T90–T92 Host approval, both versions, exact price, combined servings and concurrent replay')

  let version = winner.roomVersion
  for (let i=0;i<9;i++) {
    const next = await open(a,version)
    const end = await run(a,'closeFoodPoll',next.poll.id,null,
      'mutation($i:ID!){closeFoodPoll(roomId:"'+roomId+'",pollId:$i,expectedVersion:"'+next.roomVersion+'"){'+fields+'}}')
    version = end.roomVersion
  }
  const page = (number,size=9,error)=>run(b,'foodPolls',roomId,error,
    'query($i:ID!){foodPolls(roomId:$i,page:{number:'+number+',size:'+size+'}){items{id} pageInfo{totalCount}}}')
  assert.equal((await page(1)).items.length,9)
  assert.deepEqual((await page(2)).items,[{id:pollId}])
  assert.deepEqual(await page(3),{items:[],pageInfo:{totalCount:10}})
  await page(1,10,'INVALID_INPUT')
  const observer = await actor(admin)
  await db('INSERT INTO gear_calling_dev.room_members(room_id,account_id,join_seq) VALUES (?,?,3)',[roomId,observer])
  assert.equal((await list(admin)).pageInfo.totalCount,10)
  await db('DELETE FROM gear_calling_dev.room_members WHERE room_id=? AND account_id=?',[roomId,observer])
  await list(admin,'FORBIDDEN')
  await db("UPDATE gear_calling_dev.rooms SET state='LOCKED' WHERE id=?",[roomId])
  await open(a,version,'ROOM_CLOSED')
  assert.equal((await list(a)).cartVersion,'2')
  console.log('PASS T93–T94 room-scoped paging, former member denied and locked room read-only')
}
