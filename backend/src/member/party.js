import { splitBudget } from './budget.js'
import { randomBytes } from 'node:crypto'
import { GraphQLError } from 'graphql'
import { positive, reject, utc } from './validation.js'
import { mutation, fail } from './payload.js'

// Optional LAB inputs preserve existing LINK calls. DIRECT is addressed by recipient.
export const partyExtension = `
  extend type Budget { roomVersion: Version! cartVersion: Version! }
  extend input CreateRoomInput { requestKey: String }
  extend type Room { scheduledAt: DateTime! budgetLimit: Money! }
  extend type RoomMember { isCoHost: Boolean! }
  extend type InvitePayload { roomVersion: Version }
  extend type Mutation { declineInvite(inviteId: ID!): ActionPayload! }
`

function problem(code) {
  if (code==='DENIED') reject('FORBIDDEN')
  if (code==='STALE_ROOM' || code==='STALE_CART') reject('VERSION_CONFLICT')
  if (code==='INVALID') reject('INVALID_INPUT')
  if (['INVALID_STATE','COUPON_INVALID','ALREADY_MEMBER','PENDING','ROOM_CLOSED','EXPIRED','CLOSED','UNAVAILABLE','REQUEST_CONFLICT'].includes(code)) reject(code)
  throw new Error('Unexpected room response')
}

export function partyService(pools,session,polls) {
  async function call(pool,sql,...args) {
    const token = session()
    if (token?.length!==32) reject('UNAUTHENTICATED')
    const [sets] = await pools[pool].execute(sql,[token,...args])
    return sets
  }
  async function list(page,id=null) {
    const {number=1,size=12} = page ?? {}
    if (number<1 || ![9,12].includes(size)) reject('INVALID_INPUT')
    const [[head],rows] = await call('party','CALL gear_room_lab.party_read(?,?,?,?)',id,number,size)
    if (head.problem) problem(head.problem)
    const rooms = new Map()
    for (const row of rows) {
      const key = String(row.id)
      if (!rooms.has(key)) rooms.set(key,{
        id:key,name:row.name,state:row.state==='ORDERED'?'PLACED':row.state,
        version:String(row.version),scheduledAt:row.scheduled_at,budgetLimit:String(row.budget),
        budget:()=>budget(key,null,String(row.version)),
        members:[],cart:async()=> (await polls.cart(key)).cart
      })
      const room = rooms.get(key)
      const account = {id:String(row.account_id),displayName:row.display_name}
      const isHost = account.id===String(row.host_id)
      if (isHost) room.host = account
      room.members.push({account,isHost,isCoHost:Boolean(Number(row.cohost)),joinSeq:Number(row.join_seq)})
    }
    const totalCount = Number(head.total), totalPages = Math.ceil(totalCount/size)
    return {items:[...rooms.values()],pageInfo:{page:number,pageSize:size,totalCount,totalPages,
      hasNextPage:number<totalPages,hasPreviousPage:number>1}}
  }
  const find = async id=>(await list(null,positive(id))).items[0] ?? null
  async function create({name,scheduledAt,budget,requestKey}) {
    if (typeof budget!=='string' || !/^[1-9]\d{0,17}$/.test(budget) ||
      !name.trim() || [...name.trim()].length>140 || (requestKey!=null && !/^[a-zA-Z0-9._-]{1,96}$/.test(requestKey))) reject('INVALID_INPUT')
    const [[row]] = await call('roomCreate','CALL gear_write.room_create(?,?,?,?,?)',
      name.trim(),utc(scheduledAt).slice(0,19),budget,requestKey ?? randomBytes(32))
    const [status,id] = Object.values(row)[0].split('/')
    if (!['CREATED','REPLAY'].includes(status)) problem(status)
    return {room:await find(id)}
  }
  async function issue({roomId,expectedVersion},recipientId) {
    const secret = randomBytes(32)
    const [[row]] = await call('invite','CALL gear_write.room_invite(?,?,?,?,?)',
      positive(roomId),positive(expectedVersion),recipientId==null?null:positive(recipientId),secret)
    const [status,id] = Object.values(row)[0].split('/')
    if (status!=='INVITED') problem(status)
    // A DIRECT reference is not a bearer credential. SQL always checks the signed-in recipient.
    return {roomVersion:String(BigInt(expectedVersion)+1n),invite:{id,expiresAt:row.expires_at,
      token:recipientId==null ? secret.toString('hex') : 'direct:'+id}}
  }
  async function reply(action,{roomId,expectedVersion,inviteId,token}) {
    let secret = null
    if (action==='JOIN') {
      if (/^direct:[1-9]\d{0,19}$/.test(token)) inviteId = token.slice(7)
      else if (/^[a-f0-9]{64}$/.test(token)) secret = Buffer.from(token,'hex')
      else reject('INVALID_INPUT')
    }
    const [[row]] = await call('reply','CALL gear_write.invite_reply(?,?,?,?,?,?)',
      action==='REVOKE'?positive(roomId):null,action==='REVOKE'?positive(expectedVersion):null,
      secret?null:positive(inviteId),secret,action)
    const status = Object.values(row)[0]
    if (status==='DECLINED') return {ok:true}
    if (!['JOINED','REVOKED'].includes(status)) problem(status)
    return {room:await find(String(row.room_id))}
  }
  async function leave({roomId,expectedVersion}) {
    const [[row]] = await call('leave',"CALL gear_write.room_manage(?,?,?,'LEAVE',NULL)",
      positive(roomId),positive(expectedVersion))
    const status = Object.values(row)[0]
    if (!status.startsWith('LEAVE/')) problem(status)
    return {room:null}
  }
  async function budget(roomId,couponCode,version) {
    if (couponCode!=null && [...couponCode].length>40) reject('COUPON_INVALID')
    const [[head],members] = await call('budget','CALL gear_room_lab.budget_read(?,?,?)',
      positive(roomId),couponCode ?? null)
    if (head.problem==='CLOSED') return null
    if (head.problem) problem(head.problem)
    if (version!=null && String(head.room_version)!==version) reject('VERSION_CONFLICT')
    return splitBudget(head,members)
  }
  async function control(action,{roomId,expectedVersion,limit}) {
    if (action==='BUDGET' && (typeof limit!=='string' || !/^[1-9]\d{0,17}$/.test(limit))) reject('INVALID_INPUT')
    const [[row]] = await call('roomControl','CALL gear_write.room_control(?,?,?,?,?)',
      positive(roomId),positive(expectedVersion),action,limit ?? null)
    const result = Object.values(row)[0]
    if (!result.startsWith(action+'/')) problem(result)
    return {room:await find(roomId)}
  }
  async function state(input) {
    if (input.state==='CANCELLED') return control('CANCEL',input)
    if (!['LOCKED','OPEN'].includes(input.state)) reject('INVALID_STATE')
    const [[row]] = await call('roomLock','CALL gear_service.room_lock(?,?,?,?)',
      positive(input.roomId),positive(input.expectedVersion),input.state)
    const status = Object.values(row)[0]
    if (status!==input.state) problem(status)
    return {room:await find(input.roomId)}
  }
  async function remove({cartId,lineId,expectedRoomVersion,expectedCartVersion}) {
    const [[row]] = await call('roomRemove',
      "CALL gear_room_lab.host_remove(?,'REMOVE_HOST',NULL,?,?,?,?,NULL,NULL,NULL,NULL)",
      positive(cartId),positive(expectedRoomVersion),positive(expectedCartVersion),positive(lineId))
    const [code,,,roomId] = Object.values(row)[0].split('/')
    if (code!=='CHANGED') problem(code)
    return polls.cart(roomId)
  }
  return {list,find,create,issue,reply,leave,budget,control,state,remove}
}

const write = action=> {
  const run = mutation(async ({party},args)=>{
    try { return await action(party,args) }
    catch (error) {
      if (error instanceof GraphQLError) fail(error.extensions.code)
      throw error
    }
  })
  return (_,args,ctx)=>run(_,{input:args},ctx)
}
export const partyQueries = {
  roomBudget:(_,{roomId,couponCode},ctx)=>ctx.party.budget(roomId,couponCode),
  room:(_,{id},ctx)=>ctx.party.find(id),
  myRooms:(_,{page},ctx)=>ctx.party.list(page)
}
export const partyMutations = {
  setRoomState:write((p,args)=>p.state(args.input)),
  setRoomBudget:write((p,args)=>p.control('BUDGET',args.input)),
  removeRoomLine:write((p,args)=>p.remove(args.input)),
  createRoom:write((p,args)=>p.create(args.input)),
  createInvite:write((p,args)=>p.issue(args.input,args.recipientId)),
  revokeInvite:write((p,args)=>p.reply('REVOKE',args.input)),
  joinRoom:write((p,args)=>p.reply('JOIN',args)),
  declineInvite:write((p,args)=>p.reply('DECLINE',args)),
  leaveRoom:write((p,args)=>p.leave(args.input))
}
