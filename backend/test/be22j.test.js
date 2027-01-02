import assert from 'node:assert/strict'
import test from 'node:test'
import {withPreview} from '../integration/be22j.js'
import {relatedMetadata,relatedNames} from '../integration/checkout-contract.js'

const seed={uuid:'a'.repeat(36)}
const stage=()=>{}
const run=()=>assert.fail('unexpected preview setup')

test('BE-22J · FR-IAM-005 · no source port or duplicate server UUID',async()=>{
  let calls=0
  const root=()=>{calls++;return seed.uuid}
  await assert.rejects(withPreview({root,port:3309,stage,seed},run))
  assert.equal(calls,0)
  await assert.rejects(withPreview({root,port:43000,stage,seed},run))
  assert.equal(calls,1)
})

test('BE-22J · FR-ORD-001 · stop before installing over existing policies or accounts',async()=>{
  for(const state of ['1\t0','0\t1']) {
    const calls=[]
    const root=sql=>{calls.push(sql);return calls.length===1?'b'.repeat(36):state}
    await assert.rejects(withPreview({root,port:43000,stage,seed},run))
    assert.equal(calls.length,2)
    assert.ok(calls.every(sql=>sql.startsWith('SELECT')))
  }
})

test('BE-22J · FR-IAM-005 · related names only, no automatic alias',()=>{
  assert.doesNotMatch(relatedMetadata,/\b(CALL|INSERT|UPDATE|DELETE|GRANT|ALTER|DROP|routine_definition)\b/i)
  assert.equal(relatedNames('gear_service.quoted_order\r\ngear_service.checkout_order'),'gear_service.checkout_order')
  assert.equal(relatedNames(''),'none')
  assert.throws(()=>relatedNames('bad input'))
})
