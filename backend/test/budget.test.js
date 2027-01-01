import test from 'node:test'
import assert from 'node:assert/strict'
import { splitBudget } from '../src/member/budget.js'

const head = {room_version:'8',cart_version:'5',budget_limit:'100001',subtotal:'70001',delivery_fee:'30000',discount:'0'}
const members = ['30','7','19'].map(account_id=>({account_id}))

test('FR-BUD-003/005 · exact cap, remainder in join order and one dong over',()=>{
  const exact = splitBudget(head,members)
  assert.equal(exact.exceeded,false)
  assert.deepEqual(exact.shares.map(s=>[s.account.id,s.amount]),[['30','33334'],['7','33334'],['19','33333']])
  assert.equal(splitBudget({...head,budget_limit:'100000'},members).exceeded,true)
})

test('FR-BUD-002/004 · exact large VND, no invalid split or overflow',()=>{
  const result = splitBudget({...head,subtotal:'9007199254740993',discount:'10000'},members)
  assert.equal(result.total,'9007199254760993')
  assert.equal(result.shares.reduce((n,s)=>n+BigInt(s.amount),0n),BigInt(result.total))
  assert.throws(()=>splitBudget(head,[]),/NO_MEMBERS/)
  assert.throws(()=>splitBudget({...head,subtotal:'999999999999999999'},members),/AMOUNT_RANGE/)
})
