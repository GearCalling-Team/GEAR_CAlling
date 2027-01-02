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

const trigger='trg_04_sku_identity\tBEFORE\tsku_owner@localhost'
const empty='0\t0\t0\t0'
function cloneMetadata(responses) {
  const calls=[]
  function root(sql) {
    calls.push(sql)
    return responses.shift()
  }
  return {calls,args:{root,port:43000,stage,seed}}
}

test('BE-22J · FR-IAM-005 · reject trigger drift, account collisions and missing permit before DDL',async()=>{
  for(const [name,state,columns] of [
    ['',empty,'4'],[trigger.replace('sku_owner','other'),empty,'4'],
    [trigger,'1\t0\t0\t0','4'],[trigger,empty,'3']
  ]) {
    const {calls,args}=cloneMetadata(['b'.repeat(36),'0\t0',name,state,columns])
    await assert.rejects(withPreview(args,run))
    assert.ok(calls.length>=3 && calls.every(sql=>sql.startsWith('SELECT')))
  }
})

test('BE-22J · FR-CAT-006 · temporary locked SKU owner removed when preview fails',async()=>{
  const {calls,args}=cloneMetadata(['b'.repeat(36),'0\t0',trigger,empty,'4',
    '', '1\t1\t2\t2', '', '', empty])
  await assert.rejects(withPreview(args,async()=>{throw Error('preview failed')}),/preview failed/)
  assert.match(calls[5],/CREATE USER 'sku_owner'@'localhost' ACCOUNT LOCK;/)
  assert.doesNotMatch(calls[5],/ALL PRIVILEGES|unit_price|GRANT OPTION|DROP TRIGGER/i)
  assert.equal(calls.at(-2),"DROP USER 'sku_owner'@'localhost';")
  assert.match(calls.at(-1),/mysql\.columns_priv/)
})
