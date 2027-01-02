import test from 'node:test'
import assert from 'node:assert/strict'
import {checkoutInstall,withCheckout} from '../integration/be22k.js'
import {legacyCheckout,checkoutMetadata} from '../integration/checkout-contract.js'

test('BE-22K · FR-ORD-004 · legacy signatures stay separate from quoted routes',()=>{
  const fields=['session varbinary(128)','cart bigint unsigned','version bigint unsigned',
    'request varbinary(128)','coupon varchar(80)','total decimal(22,2)','sim varchar(16)']
  const output=fields.map((field,i)=>'gear_service.checkout_order\t'+(i+1)+'\tIN\tp_'+field.replace(' ','\t')).join('\r\n')
  assert.equal(legacyCheckout(output),'gear_service.checkout_order(7)=MATCH gear_service.checkout_room(0)=UNSEEN')
  assert.match(legacyCheckout(output.replace('decimal(22,2)','decimal(22,0)')),/DELTA@6/)
  assert.match(checkoutMetadata,/START TRANSACTION READ ONLY/)
  assert.doesNotMatch(checkoutMetadata,/\b(CALL|INSERT|UPDATE|DELETE|GRANT|ALTER|DROP)\b/i)
})

test('BE-22K · FR-IAM-005 · forbid source and missing movement dependencies before install',async()=>{
  const seed={uuid:'a'.repeat(36)}
  for(const [port,uuid,unused,n] of [[3309,seed.uuid,'',0],[40000,seed.uuid,'',1],
    [40001,'b'.repeat(36),'1\t0\t0',2],[40001,'b'.repeat(36),'0\t0\t0',4]]) {
    const rows=[uuid,unused,'checkout_owner@localhost','']
    const calls=[]
    const root=sql=>{calls.push(sql);return rows.shift()}
    await assert.rejects(withCheckout({root,seed,port,stage:()=>{}},()=>assert.fail()))
    assert.equal(calls.length,n)
    assert.ok(calls.every(sql=>sql.startsWith('SELECT')))
  }
})

test('BE-22K · FR-ORD-002/004 · personal routes only, no fixture SQL or base writes',()=>{
  const sql=checkoutInstall()
  assert.doesNotMatch(sql,/quoted_room|host_room|CREATE TRIGGER|DROP |i5a_api|i4d_api|GRANT ALL|gear_dev|gear_status_lab\.fault/i)
  assert.match(sql,/PROCEDURE quoted_order\(/)
  assert.match(sql,/CALL gear_service.checkout_sale/)
  assert.equal(sql.split('\n').filter(line=>line.includes(" TO 'be22f_")).length,3)
  assert.ok(sql.split('\n').filter(line=>line.includes(" TO 'be22f_")).every(line=>line.startsWith('GRANT EXECUTE ON PROCEDURE ')))
})
