import assert from 'node:assert/strict'

// FR-ROM-001–004, FR-IAM-004/005 and FR-FOD-006. Never print invite credentials.
const room = 'id name scheduledAt budgetLimit state version host{id} members{account{id displayName} isHost isCoHost joinSeq} cart{id version subtotal lines{skuId}}'
const payload = 'room{'+room+'} errors{code}'
const docs = {
  room:'query($i:ID!){room(id:$i){'+room+'}}',
  myRooms:'query($i:PageInput!){myRooms(page:$i){items{id} pageInfo{totalCount hasNextPage}}}',
  createRoom:'mutation($i:CreateRoomInput!){createRoom(input:$i){'+payload+'}}',
  revokeInvite:'mutation($i:RevokeInviteInput!){revokeInvite(input:$i){'+payload+'}}',
  joinRoom:'mutation($i:String!){joinRoom(token:$i){'+payload+'}}',
  leaveRoom:'mutation($i:RoomVersionInput!){leaveRoom(input:$i){'+payload+'}}',
  declineInvite:'mutation($i:ID!){declineInvite(inviteId:$i){ok errors{code}}}',
  createFoodPoll:'mutation($i:RoomVersionInput!){createFoodPoll(input:$i){poll{id} roomVersion errors{code}}}',
  voteFood:'mutation($i:VoteInput!){voteFood(input:$i){roomVersion errors{code}}}'
}

async function run(c,name,input,error,doc=docs[name]) {
  const {data,errors} = await c.post(doc,input)
  const result = data?.[name]
  assert.deepEqual(errors?.map(e=>e.extensions.code) ?? result?.errors?.map(e=>e.code) ?? [],
    error?[error]:[],name+' expected '+(error ?? 'success'))
  return result
}

export async function verifyParty({a,b,admin,staff,guest,fixture,api}) {
  const db = async (sql,params=[])=> (await fixture.execute(sql,params))[0]
  const self = async c=>(await c.post('{me{id} myCart{id version subtotal}}')).data
  const host = await self(a), member = await self(b)
  const scheduledAt = new Date(Date.now()+86400000).toISOString().slice(0,19)+'Z'
  const input = {name:'LAN party',scheduledAt,budget:'500000',requestKey:'lab-room-1'}
  const mine = (c,number=1)=>run(c,'myRooms',{number,size:9})
  const before = (await mine(a)).pageInfo.totalCount
  for (const pool of [api.party,api.roomCreate,api.invite,api.reply,api.leave]) {
    await assert.rejects(pool.query('SELECT * FROM gear_calling_dev.room_invites LIMIT 0'),{errno:1142})
  }
  await run(guest,'createRoom',input,'UNAUTHENTICATED')
  await run(a,'createRoom',{...input,budget:'0'},'INVALID_INPUT')
  await run(a,'createRoom',{...input,scheduledAt:'2000-01-01T00:00:00Z'},'INVALID_INPUT')
  const created = (await run(a,'createRoom',input)).room
  const roomId = created.id
  const read = (c=a)=>run(c,'room',roomId)
  const version = expectedVersion=>({roomId,expectedVersion})
  assert.equal(created.state,'OPEN')
  assert.equal(created.scheduledAt,scheduledAt)
  assert.equal(created.budgetLimit,'500000')
  assert.equal(created.members.length,1)
  assert.ok(created.members[0].isHost)
  assert.equal(created.host.id,host.me.id)
  assert.notEqual(created.cart.id,host.myCart.id)
  assert.equal(created.cart.subtotal,'0')
  assert.equal((await run(a,'createRoom',input)).room.id,roomId)
  await run(a,'createRoom',{...input,name:'Other'},'REQUEST_CONFLICT')
  assert.equal((await mine(a)).pageInfo.totalCount,before+1)
  assert.equal(await read(b),null)
  assert.equal(await read(admin),null)
  assert.ok(!(await mine(b)).items.some(i=>i.id===roomId))
  console.log('PASS T95–T96 private rooms, Host membership, isolated cart and creation replay')

  const invite = (c,v,to=null,error)=>run(c,'createInvite',version(v),error,
    'mutation($i:RoomVersionInput!){createInvite(input:$i'+(to?',recipientId:"'+to+'"':'')+
    '){invite{id token expiresAt} roomVersion errors{code}}}')
  const revoke = (c,id,v,error)=>run(c,'revokeInvite',{inviteId:id,...version(v)},error)
  const join = (c,token,error)=>run(c,'joinRoom',token,error)
  const issued = await invite(a,'1')
  assert.equal(issued.roomVersion,'2')
  const link = issued.invite
  assert.ok(link.expiresAt.endsWith('Z'))
  assert.ok(/^[a-f0-9]{64}$/.test(link.token))
  await invite(a,'1',null,'VERSION_CONFLICT')
  await join(guest,link.token,'UNAUTHENTICATED')
  await join(b,'0'.repeat(64),'FORBIDDEN')
  const race = await Promise.all([1,2].map(()=>b.post(docs.joinRoom,link.token)))
  const replies = race.map(r=>r.data.joinRoom)
  assert.deepEqual(replies.flatMap(r=>r.errors.map(e=>e.code)),['ALREADY_MEMBER'])
  assert.equal(replies.find(r=>r.room).room.members[1].joinSeq,2)
  await join(b,link.token,'ALREADY_MEMBER')
  await invite(b,'3',null,'FORBIDDEN')
  await revoke(b,link.id,'3','FORBIDDEN')
  assert.equal((await join(staff,link.token)).room.members.length,3)
  await revoke(a,link.id,'3','VERSION_CONFLICT')
  assert.equal((await revoke(a,link.id,'4')).room.version,'5')
  await join(admin,link.token,'CLOSED')
  assert.equal((await read()).members.length,3)
  console.log('PASS T97–T98 reusable link, simultaneous join, repeated scan and Host revocation')

  const target = (await self(admin)).me.id
  const direct = (await invite(a,'5',target)).invite
  const [meta] = await db(`SELECT TIMESTAMPDIFF(SECOND,created_at,expires_at) seconds_valid,
    (SELECT COUNT(*) FROM gear_calling_dev.notifications WHERE invite_id=? AND recipient_id=?) notices
    FROM gear_calling_dev.room_invites WHERE id=?`,[direct.id,target,direct.id])
  assert.equal(Number(meta.seconds_valid),300)
  assert.equal(Number(meta.notices),1)
  await invite(a,'6',target,'PENDING')
  await join(b,direct.token,'FORBIDDEN')
  await run(b,'declineInvite',direct.id,'FORBIDDEN')
  assert.ok((await run(admin,'declineInvite',direct.id)).ok)
  await join(admin,direct.token,'CLOSED')
  const expired = (await invite(a,'7',target)).invite
  await db('UPDATE gear_calling_dev.room_invites SET created_at=UTC_TIMESTAMP()-INTERVAL 6 MINUTE,expires_at=UTC_TIMESTAMP()-INTERVAL 1 MINUTE WHERE id=?',[expired.id])
  await join(admin,expired.token,'EXPIRED')
  const fresh = (await invite(a,'8',target)).invite
  assert.equal((await join(admin,fresh.token)).room.members.length,4)
  await join(admin,fresh.token,'ALREADY_MEMBER')
  console.log('PASS T99–T100 direct recipient, notification, decline, five-minute expiry and acceptance')

  await db('INSERT INTO gear_calling_dev.room_cohosts(room_id,account_id,assigned_by) VALUES (?,?,?)',[roomId,member.me.id,host.me.id])
  await db('INSERT INTO gear_calling_dev.cart_lines(cart_id,added_by,sku_id,quantity,seen_price) VALUES (?,?,601,1,35000),(?,?,602,1,35000)',
    [created.cart.id,host.me.id,created.cart.id,member.me.id])
  assert.ok((await read()).members[1].isCoHost)
  const poll = await run(a,'createFoodPoll',version('10'))
  await run(b,'voteFood',{...version('11'),pollId:poll.poll.id,skuId:'601'})
  await run(a,'leaveRoom',version('12'),'FORBIDDEN')
  await run(b,'leaveRoom',version('11'),'VERSION_CONFLICT')
  assert.equal((await run(b,'leaveRoom',version('12'))).room,null)
  assert.equal(await read(b),null)
  const remaining = await read()
  assert.equal(remaining.version,'13')
  assert.equal(remaining.cart.version,'2')
  assert.deepEqual(remaining.cart.lines,[{skuId:'601'}])
  assert.deepEqual(remaining.members.map(m=>m.joinSeq),[1,3,4])
  assert.ok(remaining.members.every(m=>!m.isCoHost))
  const polls = await a.post('query($i:ID!){foodPolls(roomId:$i){items{tallies{count}}}}',roomId)
  assert.deepEqual(polls.data.foodPolls.items[0].tallies,[])
  assert.deepEqual((await self(b)).myCart,member.myCart)
  console.log('PASS T101–T102 leave clears member lines, open votes and co-host without renumbering')
  const [life] = await db('SELECT TIMESTAMPDIFF(SECOND,created_at,expires_at) ttl FROM gear_calling_dev.room_invites WHERE id=?',[link.id])
  assert.equal(Number(life.ttl),86400)
  await db("UPDATE gear_calling_dev.rooms SET state='LOCKED' WHERE id=?",[roomId])
  await invite(a,'13',null,'ROOM_CLOSED')
  await run(staff,'leaveRoom',version('13'),'ROOM_CLOSED')
  const otherCount = (await mine(b)).pageInfo.totalCount
  for (let n=0;n<9;n++) await run(a,'createRoom',{...input,name:'Page '+n,requestKey:'page-'+n})
  const first = await mine(a), second = await mine(a,2)
  assert.equal(first.items.length,9)
  assert.equal(first.pageInfo.totalCount,before+10)
  assert.equal(second.items[0].id,roomId)
  assert.equal(new Set([...first.items,...second.items].map(r=>r.id)).size,9+second.items.length)
  assert.equal((await mine(b)).pageInfo.totalCount,otherCount)
  console.log('PASS T103–T104 link lifetime, locked room and membership filtering before paging')
}
