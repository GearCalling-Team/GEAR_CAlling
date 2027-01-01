import { reject } from './validation.js'

// The SQL result is ordered by join_seq, including the Host exactly once.
// Keep amounts in integer VND, even above Number.MAX_SAFE_INTEGER.
export function splitBudget(head,members) {
  if (!members.length) reject('NO_MEMBERS')
  const total = BigInt(head.subtotal)+BigInt(head.delivery_fee)-BigInt(head.discount)
  if (total<0n || total>999999999999999999n) reject('AMOUNT_RANGE')
  const count = BigInt(members.length)
  const base = total/count, extra = total%count
  return {
    limit:String(head.budget_limit),subtotal:String(head.subtotal),
    deliveryFee:String(head.delivery_fee),discount:String(head.discount),
    total:String(total),exceeded:total>BigInt(head.budget_limit),
    roomVersion:String(head.room_version),cartVersion:String(head.cart_version),
    shares:members.map(({account_id},i)=>({
      account:{id:String(account_id)},amount:String(base+(BigInt(i)<extra?1n:0n))
    }))
  }
}
