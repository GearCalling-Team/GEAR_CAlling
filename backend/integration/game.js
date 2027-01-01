import assert from 'node:assert/strict'

const fields = 'id player{id} averageMs finishedAt rank'
const docs = {
  createRoom:'mutation($i:CreateRoomInput!){createRoom(input:$i){room{id} errors{code}}}',
  createInvite:'mutation($i:RoomVersionInput!){createInvite(input:$i){invite{token} errors{code}}}',
  joinRoom:'mutation($i:String!){joinRoom(token:$i){room{version} errors{code}}}',
  leaveRoom:'mutation($i:RoomVersionInput!){leaveRoom(input:$i){errors{code}}}',
  room:'query($i:ID!){room(id:$i){version cart{version lines{id}} budget{total limit}}}',
  startGame:'mutation($i:ID!){startGame(roomId:$i){game{gameId requiredAttempts} errors{code}}}',
  finishGame:'mutation($i:FinishGameInput!){finishGame(input:$i){result{'+fields+'} errors{code}}}',
  leaderboard:'query($i:ID!){leaderboard(roomId:$i){items{'+fields+'} pageInfo{totalCount totalPages}}}'
}
async function run(c,name,input,error,doc=docs[name]) {
  const {data,errors} = await c.post(doc,input)
  const value = data?.[name]
  assert.deepEqual(errors?.map(e=>e.extensions.code) ?? value?.errors?.map(e=>e.code) ?? [],
    error?[error]:[],name+' expected '+(error ?? 'success'))
  return value
}

export async function verifyGame({a,b,admin,staff,guest,api,audit}) {
  await assert.rejects(api.game.query('SELECT * FROM gear_calling_dev.game_results LIMIT 0'),{errno:1142})
  const create = async key=>(await run(a,'createRoom',{name:key,requestKey:key,budget:'500000',
    scheduledAt:new Date(Date.now()+86400000).toISOString()})).room.id
  const roomId = await create('reaction-one'), other = await create('reaction-two')
  const {invite} = await run(a,'createInvite',{roomId,expectedVersion:'1'})
  await run(b,'joinRoom',invite.token)
  const joined = await run(staff,'joinRoom',invite.token)
  const snapshot = async ()=>[await run(a,'room',roomId),
    (await audit.query('SELECT * FROM gear_calling_dev.inventory ORDER BY sku_id'))[0]]
  const before = await snapshot()
  const start = async c=>(await run(c,'startGame',roomId)).game
  const board = ()=>run(a,'leaderboard',roomId)
  await run(guest,'startGame',roomId,'UNAUTHENTICATED')
  await run(admin,'leaderboard',roomId,'FORBIDDEN')
  assert.deepEqual((await board()).items,[])
  const {gameId,requiredAttempts} = await start(a)
  assert.equal(requiredAttempts,5)
  await run(a,'startGame',roomId,'ACTIVE')
  const attemptsMs = [200,210,215,220,220]
  const input = {roomId,gameId,attemptsMs}
  await run(b,'finishGame',input,'FORBIDDEN')
  await run(a,'finishGame',{...input,roomId:other},'FORBIDDEN')
  for (const list of [[],attemptsMs.slice(1),[...attemptsMs,1],[0,1,2,3,4],[-1,1,2,3,4]]) {
    await run(a,'finishGame',{...input,attemptsMs:list},'INVALID_INPUT')
  }
  assert.deepEqual((await board()).items,[])
  console.log('PASS T115–T117 game scope, single active round and five positive attempts')
  const finish = (c,id,ms)=>run(c,'finishGame',{roomId,gameId:id,attemptsMs:ms})
  const [first,retry] = await Promise.all([finish(a,gameId,attemptsMs),finish(a,gameId,attemptsMs)])
  assert.deepEqual(first,retry)
  assert.equal(first.result.averageMs,213)
  assert.match(first.result.finishedAt,/Z$/)
  await run(a,'finishGame',{...input,attemptsMs:[...attemptsMs].reverse()},'REQUEST_CONFLICT')
  const [rows] = await audit.execute('SELECT reaction_ms FROM gear_calling_dev.game_attempts WHERE result_id=? ORDER BY attempt_no',[first.result.id])
  assert.deepEqual(rows.map(r=>Number(r.reaction_ms)),attemptsMs)
  console.log('PASS T118–T119 concurrent finish, ordered attempts and conflicting retry')
  await finish(a,(await start(a)).gameId,[300,300,300,300,300])
  await finish(b,(await start(b)).gameId,attemptsMs)
  await finish(staff,(await start(staff)).gameId,[201,210,215,220,220])
  const {items,pageInfo} = await board()
  assert.deepEqual(items.map(x=>[x.rank,x.averageMs]),[[1,213],[1,213],[3,213.2]])
  assert.equal(new Set(items.map(x=>x.player.id)).size,3)
  assert.ok(items.some(x=>x.id===first.result.id))
  assert.equal(pageInfo.totalCount,3)
  const [history] = await audit.execute('SELECT id FROM gear_calling_dev.game_results WHERE room_id=?',[roomId])
  assert.equal(history.length,4)
  assert.deepEqual((await run(a,'leaderboard',other)).items,[])
  const page = n=>docs.leaderboard.replace('roomId:$i','roomId:$i,page:{number:'+n+',size:9}')
  assert.deepEqual((await run(a,'leaderboard',roomId,null,page(2))).items,[])
  await run(a,'leaderboard',roomId,'INVALID_INPUT',page(0))
  assert.deepEqual(await snapshot(),before)
  await run(b,'leaveRoom',{roomId,expectedVersion:joined.room.version})
  await run(b,'leaderboard',roomId,'FORBIDDEN')
  await run(b,'startGame',roomId,'FORBIDDEN')
  console.log('PASS T120–T123 best score, ties, paging, room isolation, former member and unchanged commerce')
}
