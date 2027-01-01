import { GraphQLError } from 'graphql'
import { positive, reject } from './validation.js'
import { mutation, fail } from './payload.js'

// LAB proposals only. Never disclose a different member's individual vote.
export const pollExtension = `
  extend input ApprovePollInput { expectedUnitPrice: Money! }
  type FoodTally { skuId: ID! count: Int! }
  extend type FoodPoll { myVoteSkuId: ID tallies: [FoodTally!]! }
  extend type FoodPollPage { roomVersion: Version! cartVersion: Version }
  extend type PollPayload { roomVersion: Version }
  extend type CartPayload { roomVersion: Version }
  extend type Mutation {
    closeFoodPoll(roomId: ID!, pollId: ID!, expectedVersion: Version!): PollPayload!
    unvoteFood(roomId: ID!, pollId: ID!, expectedVersion: Version!): PollPayload!
  }
`

function problem(code) {
  if (code==='DENIED') reject('FORBIDDEN')
  if (code==='STALE_ROOM' || code==='STALE_CART') reject('VERSION_CONFLICT')
  if (code==='INVALID' || code==='INVALID_PAGE') reject('INVALID_INPUT')
  if (['ROOM_CLOSED','POLL_EXISTS','POLL_OPEN','CLOSED','ALREADY_APPROVED','NOT_VOTED',
    'SHORT','UNAVAILABLE','PRICE_CHANGED','AMOUNT_RANGE','NO_CART'].includes(code)) reject(code)
  throw new Error('Unexpected poll result')
}

export function pollService(pools,session) {
  async function call(pool,sql,...args) {
    const token = session()
    if (token?.length!==32) reject('UNAUTHENTICATED')
    const [sets] = await pools[pool].execute(sql,[token,...args])
    return sets
  }
  const read = (room,mode,page,size,focus=null)=>
    call('pollRead','CALL gear_room_lab.room_read(?,?,?,?,?,?)',positive(room),mode,page,size,focus)

  async function list({roomId,page},focus=null) {
    const {number=1,size=12} = page ?? {}
    if (number<1 || ![9,12].includes(size)) reject('INVALID_INPUT')
    const [[head],rows,counts] = await read(roomId,'POLLS',number,size,focus)
    if (head.result!=='POLLS') problem(Object.values(head)[0])
    const totalCount = Number(head.total_count), totalPages = Math.ceil(totalCount/size)
    const items = rows.map(row=>{
      const myVoteSkuId = row.my_vote==null ? null : String(row.my_vote)
      return {id:String(row.id),closedAt:row.closed_at,approvedSkuId:row.approved_sku==null?null:String(row.approved_sku),
        myVoteSkuId, votes:myVoteSkuId ? [{account:{id:String(row.viewer)},skuId:myVoteSkuId}] : [],
        tallies:counts.filter(c=>String(c.poll_id)===String(row.id)).map(c=>({skuId:String(c.sku_id),count:Number(c.tally)}))}
    })
    return {items,roomVersion:String(head.room_version),cartVersion:head.cart_version==null?null:String(head.cart_version),
      pageInfo:{page:number,pageSize:size,totalCount,totalPages,hasNextPage:number<totalPages,hasPreviousPage:number>1}}
  }

  async function change(action,{roomId,pollId,skuId,expectedVersion}) {
    const [[row]] = await call('pollWrite','CALL gear_write.food_poll(?,?,?,?,?,?,NULL)',
      positive(roomId),positive(expectedVersion),action,action==='OPEN'?null:positive(pollId),
      action==='VOTE'?positive(skuId):null)
    const status = Object.values(row)[0]
    const [label,id] = status.split('/')
    if (label!==(action==='OPEN'?'OPENED':action) || !id) problem(status)
    const snapshot = await list({roomId},action==='OPEN'?id:pollId)
    return {poll:snapshot.items[0],roomVersion:snapshot.roomVersion}
  }

  async function approve({roomId,pollId,skuId,quantity,expectedUnitPrice,expectedVersion,expectedCartVersion}) {
    if (quantity<1 || quantity>999999 || typeof expectedUnitPrice!=='string' ||
      !/^(0|[1-9]\d{0,17})$/.test(expectedUnitPrice)) reject('INVALID_INPUT')
    const [[row]] = await call('pollApprove',"CALL gear_room_lab.room_change(?,'APPROVE',?,NULL,?,?,NULL,?,?,?,?)",
      positive(roomId),positive(expectedVersion),positive(expectedCartVersion),positive(pollId),
      positive(skuId),String(quantity),expectedUnitPrice)
    const status = Object.values(row)[0]
    if (!status.startsWith('CHANGED/')) problem(status)
    return cart(roomId)
  }
  async function cart(roomId) {
    const [[head],lines] = await read(roomId,'CART',null,null)
    if (head.result!=='CART') problem(Object.values(head)[0])
    return {roomVersion:String(head.room_version),cart:{
      id:String(head.cart_id),version:String(head.cart_version),subtotal:String(head.subtotal),
      lines:lines.map(l=>({id:String(l.id),skuId:String(l.sku_id),quantity:l.quantity,
        seenPrice:String(l.seen_price),addedBy:{id:String(l.added_by)}}))
    }}
  }
  return {list,change,approve,cart}
}

function write(action) {
  const run = mutation(async ({polls},input)=>{
    try { return await (action==='APPROVE'?polls.approve(input):polls.change(action,input)) }
    catch (error) {
      if (error instanceof GraphQLError) fail(error.extensions.code)
      throw error
    }
  })
  return (_,args,ctx)=>run(_,{input:args.input ?? args},ctx)
}
export const pollMutations = {
  createFoodPoll:write('OPEN'),voteFood:write('VOTE'),unvoteFood:write('UNVOTE'),
  closeFoodPoll:write('CLOSE'),approveFoodPoll:write('APPROVE')
}
