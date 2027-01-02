import test from 'node:test'
import assert from 'node:assert/strict'
import {checkAccess,auditCheckout,beforeCheckout} from '../integration/be22o.js'

const rows=[
  'gear_delivery_lab.delivery_quote i4m_owner delivery',
  'gear_delivery_lab.checkout_preview i4n_owner preview',
  'gear_service.quoted_order checkout_owner submit',
  'gear_service.quoted_room party_owner submit',
  'gear_status_lab.checkout_status i4d_owner status',
  'gear_status_lab.receipt i4d_owner submit',
  'gear_status_lab.host_room party_owner submit',
  'gear_status_lab.orders_page i4d_owner orderRead',
  'gear_status_lab.cancel_order order_owner cancel',
  'gear_ops_lab.advance_order i4g_flow advance'
].map(row=>row.split(' '))
const owners=rows.map(([name,owner])=>name+'\t'+owner+'@localhost\tDEFINER\tY').join('\r\n')
const access=[...new Set(rows.map(([,,role])=>'GRANT USAGE ON *.* TO be22f_'+role+'@%')),
  ...rows.map(([name,,role])=>'GRANT EXECUTE ON PROCEDURE '+name+' TO be22f_'+role+'@%')].join('\r\n')

test('BE-22O · FR-IAM-005 · reject unlocked or replaced owners and invoker routines',()=>{
  checkAccess(owners,access)
  for(const wrong of [owners.replace('DEFINER','INVOKER'),owners.replace('\tY','\tN'),
    owners.replace('party_owner','checkout_owner')]) assert.throws(()=>checkAccess(wrong,access))
})

test('BE-22O · FR-IAM-005 · reject extra, missing or reassigned API privileges',()=>{
  for(const wrong of [access+'\nGRANT SELECT ON gear_calling_dev.* TO be22f_submit@%',
    access.replace('cancel_order TO be22f_cancel','cancel_order TO be22f_submit'),
    access.slice(0,access.lastIndexOf('\n')),access+' WITH GRANT OPTION']) {
    assert.throws(()=>checkAccess(owners,wrong))
  }
})

test('BE-22O · FR-ORD-004 · missing signatures or pre-existing grants stop the check',()=>{
  const queries=[]
  const root=q=>{queries.push(q);return queries.length===1?'':'1\nGRANT USAGE ON *.* TO be22f_submit@%'}
  assert.throws(()=>auditCheckout(root,()=>{}))
  assert.throws(()=>beforeCheckout(root,()=>{}))
  assert.equal(queries.length,2)
  for(const q of queries) assert.doesNotMatch(q,/\b(CALL|INSERT|UPDATE|DELETE|GRANT|ALTER|DROP|CREATE)\b/i)
})
