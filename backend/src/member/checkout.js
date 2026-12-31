import { GraphQLError } from 'graphql'
import { paginate } from '../catalog/service.js'

const codes = new Set(('AMOUNT_RANGE APPROVAL_MISMATCH BUDGET_EXCEEDED COUPON_INVALID DENIED EMPTY_CART ' +
  'EXPIRED INVALID INVALID_ADDRESS INVALID_LINE INVALID_TOKEN OUT_OF_ZONE POLICY_INACTIVE PRICE_CHANGED ' +
  'QUOTE_CHANGED QUOTE_USED ROOM_NOT_LOCKED ROOM_CLOSED ROOM_ORDERED SHORT STALE_CART STALE_ROOM TOTAL_CHANGED ' +
  'STOCK_RANGE MISSING_SKU REQUEST_CONFLICT PAYMENT_FAILED INVALID_KEY').split(' '))

function reject(code) {
  throw new GraphQLError(code,{extensions:{code}})
}

function check(code) {
  if (!codes.has(code)) throw new Error('Unexpected checkout result')
  reject(code === 'DENIED' ? 'FORBIDDEN' : code)
}

function key(value) {
  if (!value.trim() || !value.isWellFormed() || Buffer.byteLength(value)>96) reject('INVALID_KEY')
  return Buffer.from(value)
}

function positive(value) {
  if (typeof value !== 'string' || !/^[1-9]\d{0,19}$/.test(value) || BigInt(value)>18446744073709551615n) {
    reject('INVALID_INPUT')
  }
  return value
}

function money(value) {
  if (typeof value !== 'string' || !/^(0|[1-9]\d{0,17})$/.test(value)) reject('INVALID_INPUT')
  return value
}

const shares = rows => rows.map(r=>({account:{id:String(r.account_id)},amount:String(r.amount)}))
const first = row => Object.values(row)[0]

export function checkoutService(pools, session, simulate) {
  // Routine names below are constants. Never interpolate GraphQL variables into SQL.
  async function call(pool, routine, args) {
    const sid = session()
    if (sid?.length !== 32) reject('UNAUTHENTICATED')
    const [sets] = await pools[pool].execute(
      'CALL '+routine+'('+[sid,...args].map(()=>'?').join(',')+')',[sid,...args])
    return sets
  }

  async function status(requestKey) {
    const [[row]] = await call('status','gear_status_lab.checkout_status',[key(requestKey)])
    if (row.state) return row
    if (first(row)==='NOT_FOUND') return null
    check(first(row))
  }

  async function execute(action,input) {
    const cart = positive(input.cartId)
    const dest = [input.address.recipient,input.address.phone,input.address.address]
    if (dest.some((v,i)=>!v.trim() || [...v].length>[120,16,500][i] || /[\x00-\x1f\x7f]/.test(v))) {
      reject('INVALID_ADDRESS')
    }
    if (action==='delivery') {
      const [[row]] = await call('delivery','gear_delivery_lab.delivery_quote',[cart,...dest])
      if (row.fee==null) check(first(row))
      return {fee:String(row.fee),mode:row.fee_mode,requiresApproval:Number(row.requiresApproval) === 1}
    }
    const cv = positive(input.expectedCartVersion)
    const rv = input.expectedRoomVersion == null ? null : positive(input.expectedRoomVersion)
    const coupon = input.couponCode ?? null
    if (coupon && [...coupon].length>40) reject('COUPON_INVALID')
    if (action==='preview') {
      const [[row],split] = await call('preview','gear_delivery_lab.checkout_preview',
        [cart,...dest,cv,rv,coupon,'ISSUE',null,null,null])
      if (!row.quoteToken) check(first(row))
      return {...row,issues:[],shares:rv ? shares(split) : []}
    }
    if (input.approveFallback) reject('FALLBACK_UNAVAILABLE')
    if (!/^[A-F0-9]{64}$/.test(input.quoteToken)) reject('INVALID_TOKEN')
    const request = key(input.requestKey)
    const args = [cart,cv,request,coupon,money(input.approvedTotal),simulate(input.requestKey),
      ...dest,money(input.approvedDeliveryFee),Buffer.from(input.quoteToken)]
    if (rv) {
      const [[room]] = await call('submit','gear_status_lab.host_room',[cart])
      if (!room) reject('FORBIDDEN')
      args.unshift(room.room_id,rv)
    }
    const [[result]] = await call('submit',rv ? 'gear_service.quoted_room' : 'gear_service.quoted_order',args)
    const code = first(result)
    if (code==='PAYMENT_FAILED') {
      return {attempt:{state:'FAILED',failureCode:code},errors:[issue(code)]}
    }
    if (!/^(CREATED|REPLAY)\/[1-9]\d*$/.test(code)) check(code)
    const orderId = code.split('/')[1]
    const [[row],lines,split,history] = await call('submit','gear_status_lab.receipt',[orderId])
    if (!row) throw new Error('Receipt unavailable')
    const {recipient,phone,address,...order} = row
    return {order:{...order,lines,shares:shares(split),history:({page})=>paginate(history,page),
      delivery:{recipient,phone,address,fee:row.deliveryFee}},
      attempt:{state:'COMMITTED',orderId},errors:[]}
  }
  return {execute,status}
}

const issue = code => ({code,messageKey:'api.'+code,retryable:false})
export const checkoutQueries = {
  deliveryQuote: (_, {input}, ctx) => ctx.orders.execute('delivery',input),
  checkoutPreview: (_, {input}, ctx) => ctx.orders.execute('preview',input),
  checkoutStatus: (_, {requestKey}, ctx) => ctx.orders.status(requestKey)
}

export async function checkout(_, {input}, ctx) {
  try {
    return await ctx.orders.execute('submit',input)
  } catch (error) {
    if (!(error instanceof GraphQLError)) throw error
    return {errors:[issue(error.extensions.code)]}
  }
}
