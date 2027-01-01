import { GraphQLError } from 'graphql'
import { paginate } from '../catalog/service.js'

function reject(code) {
  throw new GraphQLError(code,{extensions:{code}})
}

function positive(value) {
  if (typeof value !== 'string' || !/^[1-9]\d{0,19}$/.test(value) || BigInt(value)>18446744073709551615n) {
    reject('INVALID_INPUT')
  }
  return value
}

// Preserve MySQL microseconds for half-open UTC ranges.
function utc(value) {
  if (value==null) return null
  if (typeof value!=='string' || !/^[1-9]\d{3}-\d\d-\d\dT\d\d:\d\d:\d\d(?:\.\d{1,6})?Z$/.test(value)) {
    reject('INVALID_INPUT')
  }
  const seconds = value.slice(0,19)
  const date = new Date(seconds+'Z')
  if (!Number.isFinite(date.getTime()) || date.toISOString().slice(0,19)!==seconds) reject('INVALID_INPUT')
  return seconds.replace('T',' ')+'.'+value.slice(20,-1).padEnd(6,'0')
}

const errors = {
  DENIED:'FORBIDDEN', INVALID:'INVALID_INPUT', STALE_ORDER:'VERSION_CONFLICT',
  ORDER_CLOSED:'ORDER_CLOSED', STATE_DENIED:'STATE_DENIED', INVALID_TRANSITION:'INVALID_TRANSITION',
  NOT_FOUND:'NOT_FOUND', UNPAID:'UNPAID', CHECKOUT_REQUIRED:'CHECKOUT_REQUIRED',
  STOCK_RANGE:'STOCK_RANGE', MISSING_SKU:'MISSING_SKU', NOT_SOLD:'NOT_SOLD'
}

export function orderService(pools,session) {
  async function call(pool,sql,params) {
    const sid = session()
    if (sid?.length!==32) reject('UNAUTHENTICATED')
    return (await pools[pool].execute(sql,[sid,...params]))[0]
  }

  async function read(mode,{id,page,filter}) {
    const {number=1,size=12} = page ?? {}
    if (number<1 || size<1 || size>100) reject('INVALID_INPUT')
    const from = utc(filter?.from)
    const to = utc(filter?.to)
    if (from && to && from>=to) reject('INVALID_INPUT')
    const [[head],rows,lines,shares,history] = await call('orderRead',
      'CALL gear_status_lab.orders_page(?,?,?,?,?,?,?,?,?)',
      [mode,mode==='DETAIL' ? positive(id) : null,filter?.state ?? null,from,to,
        filter?.foodOnly ? 1 : 0,(number-1)*size,size])
    if (head.problem) reject(head.problem)
    const totalCount = Number(head.totalCount)
    const items = rows.map(({recipient,phone,address,...order})=>{
      const belongs = r=>r.order_id===order.id
      const events = history.filter(belongs)
      return {...order,lines:lines.filter(belongs),
        delivery:recipient==null ? null : {recipient,phone,address,fee:order.deliveryFee},
        shares:shares.filter(belongs).map(s=>({account:{id:s.account_id},amount:s.amount})),
        history:({page})=>{
          if (page && (page.number<1 || page.size<1 || page.size>100)) reject('INVALID_INPUT')
          return paginate(events,page)
        }}
    })
    if (mode==='DETAIL') return items[0] ?? null
    const totalPages = Math.ceil(totalCount/size)
    return {items,pageInfo:{page:number,pageSize:size,totalCount,totalPages,
      hasPreviousPage:number>1,hasNextPage:number<totalPages}}
  }

  async function change(action,input) {
    const id = positive(input.orderId)
    const version = positive(input.expectedVersion)
    const cancel = action==='cancel'
    const reason = input.reason?.trim()
    if (cancel && (!reason || [...reason].length>255)) reject('INVALID_INPUT')
    const [[row]] = await call(action,cancel ? 'CALL gear_status_lab.cancel_order(?,?,?,?)'
      : 'CALL gear_ops_lab.advance_order(?,?,?,?)',[id,version,cancel ? reason : input.state])
    const result = Object.values(row)[0]
    if (Object.hasOwn(errors,result)) reject(errors[result])
    const expected = cancel ? 'CANCELLED' : ['CHANGED',id,BigInt(version)+1n,input.state].join('/')
    if (result!==expected) throw new Error('Unexpected order result')
    const order = await read('DETAIL',{id})
    if (!order) throw new Error('Order unavailable after change')
    return order
  }
  return {read,change}
}

export const orderQueries = {
  myOrders: (_,args,ctx)=>ctx.lifecycle.read('MINE',args),
  order: (_,args,ctx)=>ctx.lifecycle.read('DETAIL',args),
  orderQueue: (_,args,ctx)=>ctx.lifecycle.read('QUEUE',args)
}

function write(action) {
  return async (_, {input}, ctx)=>{
    try {
      return {order:await ctx.lifecycle.change(action,input),errors:[]}
    } catch (error) {
      if (!(error instanceof GraphQLError)) throw error
      const code = error.extensions.code
      return {errors:[{code,messageKey:'api.'+code,retryable:false}]}
    }
  }
}

export const orderMutations = { cancelOrder:write('cancel'), advanceOrder:write('advance') }
