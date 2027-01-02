import test from 'node:test'
import assert from 'node:assert/strict'
import {readFileSync} from 'node:fs'
import {gearCartProcedure} from '../integration/gear-cart.js'
import {rehearseV2} from '../integration/be22i.js'
import {assessCheckout,checkoutMetadata} from '../integration/checkout-contract.js'
import {memberSchema} from '../integration/member-schema.js'

test('BE-22I · FR-CAT-005 · migration matches the lock-tested GEAR procedure',()=>{
  const read=name=>readFileSync(new URL('../../database/migrations/be22i/'+name+'.sql',import.meta.url),'utf8').replaceAll('\r','')
  const up=read('up')
  assert.ok(up.includes(gearCartProcedure().replace("'cart_owner'","'gc_cart_v2_owner'").replace('cart_set_line(','cart_set_line_v2(')))
  assert.match(up,/ACCOUNT LOCK;/)
  assert.doesNotMatch(up,/be22f_cart|gear_dev|DROP PROCEDURE/)
  assert.doesNotMatch(read('down'),/DROP PROCEDURE gear_service\.cart_set_line;/)
})

test('BE-22I · FR-IAM-005 · stop before DDL if a v2 owner or routine exists',async()=>{
  let n=0
  const root=sql=>{
    assert.match(sql,/^SELECT/)
    return ++n===1?'cart_owner@localhost\t'+'a'.repeat(64):'1'
  }
  await assert.rejects(rehearseV2({root,stage:()=>{}}))
  assert.equal(n,2)
})

test('BE-22I · FR-ORD-001 · Checkout and Order metadata distinguish mismatch from unseen',()=>{
  const {sql}=memberSchema()
  const name='gear_status_lab.checkout_status'
  const rows=[name+'\t1\tIN\tp_session\tvarbinary(128)',name+'\t2\tIN\tp_key\tblob'].join('\n')
  assert.doesNotMatch(checkoutMetadata,/\b(CALL|INSERT|UPDATE|DELETE|GRANT|ALTER|DROP)\b/i)
  const result=assessCheckout(sql,rows)
  assert.equal(result.length,10)
  assert.equal(result.filter(([,s])=>s==='UNSEEN').length,9)
  assert.equal(Object.fromEntries(result)[name],'MATCH')
  assert.equal(Object.fromEntries(assessCheckout(sql,rows.replace('blob','text')))[name],'DELTA@2')
})
