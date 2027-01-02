import {test} from 'node:test'
import assert from 'node:assert/strict'
import {snapshot,sourceSQL,rehearse} from '../integration/be22d.js'

const sample=['8.0.46\t1\t1\t43','3290000\t8','MEMBER_CART',...Array(15).fill('column')].join('\n')
test('BE-22D · FR-IAM-004 · fixed read-only batch and source guards',()=>{
  assert.ok(sourceSQL.startsWith('START TRANSACTION READ ONLY;'))
  assert.ok(sourceSQL.endsWith('ROLLBACK;'))
  assert.doesNotMatch(sourceSQL,/\b(INSERT|DELETE|ALTER|CREATE|CALL|UPDATE|DROP|GRANT|REVOKE)\b/i)
  assert.equal(snapshot(sample.replaceAll('\n','\r\n')).qty,'8')
  for (const bad of ['8.0.45\t1\t1\t43','8.0.46\t0\t1\t43','8.0.46\t1\t0\t43','8.0.46\t1\t1\t42']) {
    assert.throws(()=>snapshot(sample.replace(/^.+/,bad)))
  }
})
test('BE-22D · FR-ORD-001 · reject missing seed, permission and malformed values before setup',()=>{
  for (const bad of ['','3290000\t0','1\t2147483647','1;DROP\t1']) {
    assert.throws(()=>snapshot(sample.replace('3290000\t8',bad)))
  }
  let calls=0
  assert.throws(()=>rehearse(sample.replace('MEMBER_CART',''),()=>calls++))
  assert.equal(calls,0)
})
test('BE-22D · FR-IAM-005 · metadata drift stops before candidate install',()=>{
  const queries=[]
  assert.throws(()=>rehearse(sample,sql=>{queries.push(sql);return 'different'}))
  assert.equal(queries.length,2)
  assert.ok(queries.every(sql=>!sql.includes('gc_be22c_owner')))
})
