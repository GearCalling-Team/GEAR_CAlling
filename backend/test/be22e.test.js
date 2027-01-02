import test from 'node:test'
import assert from 'node:assert/strict'
import {checkSeed,preflight,schemas,targetPort} from '../integration/be22e.js'

const counts={accounts:1,roles:3,permissions:14,role_permissions:23,brands:5,categories:9,
  products:15,skus:18,inventory:16,stock_moves:14,audit_events:15}
function sample(extra={}) {
  const expected={...counts,...extra}
  const totals=[...preflight.matchAll(/SELECT COUNT\(\*\) FROM `(\w+)`/g)].map(m=>expected[m[1]]??0)
  return ['a'.repeat(36)+'\tOFF','8.0.46\t1\t1\t43','3290000\t8','MEMBER_CART',
    ...Array(14).fill('metadata'),'BE22E','1','18',totals.join('\t'),...schemas].join('\n')
}
test('BE-22E · FR-IAM-004 · only approved seed, no other accounts, tokens or sessions',()=>{
  assert.equal(checkSeed(sample()).price,'3290000')
  for (const change of [{accounts:2},{sessions:1},{account_tokens:1},{cart_lines:1},{skus:17}]) {
    assert.throws(()=>checkSeed(sample(change)))
  }
})
test('BE-22E · FR-IAM-005 · reject incomplete or writable source and scheduler',()=>{
  for (const bad of [sample().replace('OFF','ON'),sample().replace('1\t1\t43','1\t0\t43'),
    sample().replace('gear_frame',''),sample().replace('BE22E\n1\n','BE22E\n0\n')]) {
    assert.throws(()=>checkSeed(bad))
  }
  assert.doesNotMatch(preflight,/\b(INSERT|DELETE|UPDATE|GRANT|DROP|CALL|ALTER|CREATE)\b/i)
})
test('BE-22E · FR-ORD-001 · isolate HTTP test database from port 3309',()=>{
  assert.equal(targetPort('127.0.0.1:41112'),41112)
  for (const address of ['127.0.0.1:3309','0.0.0.0:41112','127.0.0.1:0','127.0.0.1:65536','']) {
    assert.throws(()=>targetPort(address))
  }
})
