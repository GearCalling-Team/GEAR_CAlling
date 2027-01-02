import assert from 'node:assert/strict'
import {assessCheckout,checkoutMetadata,legacyCheckout} from './checkout-contract.js'
import {memberSchema} from './member-schema.js'

const routes=[
  ['gear_delivery_lab.delivery_quote','i4m_owner','delivery'],
  ['gear_delivery_lab.checkout_preview','i4n_owner','preview'],
  ['gear_service.quoted_order','checkout_owner','submit'],
  ['gear_service.quoted_room','party_owner','submit'],
  ['gear_status_lab.host_room','party_owner','submit'],
  ['gear_status_lab.receipt','i4d_owner','submit'],
  ['gear_status_lab.checkout_status','i4d_owner','status'],
  ['gear_status_lab.orders_page','i4d_owner','orderRead'],
  ['gear_status_lab.cancel_order','order_owner','cancel'],
  ['gear_ops_lab.advance_order','i4g_flow','advance']
]
const users=[...new Set(routes.map(([, ,role])=>'be22f_'+role))]
const names=routes.map(([name])=>"'"+name+"'").join(',')
const metadata=`SELECT CONCAT(r.routine_schema,'.',r.routine_name),r.definer,r.security_type,u.account_locked
FROM information_schema.routines r LEFT JOIN mysql.user u ON CONCAT(u.User,'@',u.Host)=r.definer
WHERE r.routine_type='PROCEDURE' AND CONCAT(r.routine_schema,'.',r.routine_name) IN (${names});`
const grants=users.map(user=>"SHOW GRANTS FOR '"+user+"'@'%';").join('\n')
const lines=s=>s.trim().split(/\r?\n/).filter(Boolean).sort()

export function checkAccess(owners,access) {
  assert.deepEqual(lines(owners),routes.map(([name,owner])=>
    [name,owner+'@localhost','DEFINER','Y'].join('\t')).sort())
  const expected=users.map(user=>'GRANT USAGE ON *.* TO '+user+'@%')
  for(const [name,,role] of routes) expected.push('GRANT EXECUTE ON PROCEDURE '+name+' TO be22f_'+role+'@%')
  assert.deepEqual(lines(access.replaceAll('`','')),expected.sort())
}

// Run while the two temporary room procedures still exist.
export function auditCheckout(root,stage) {
  stage('BE-22O clone signatures')
  const output=root(checkoutMetadata)
  for(const [name,state] of assessCheckout(memberSchema().sql,output)) {
    stage('BE-22O clone '+name+' '+state)
    assert.equal(state,'MATCH')
  }
  stage('BE-22O locked definers and API grants')
  checkAccess(root(metadata),root(grants))
  console.log('PASS BE-22O clone | 10/10 signatures, locked definers and 7 API accounts')
}

// Compare temporary grants with the state just before BE-22J.
export function beforeCheckout(root,stage) {
  stage('BE-22O clone baseline')
  const inventory=()=>root(metadata+`
    SELECT COUNT(*) FROM mysql.procs_priv WHERE CONCAT(Db,'.',Routine_name) IN (${names});
    SHOW GRANTS FOR 'party_owner'@'localhost';
    `+grants)
  const before=inventory()
  assert.equal(before.split(/\r?\n/)[0],'0')
  const original=root(checkoutMetadata)
  assert.equal(legacyCheckout(original),'gear_service.checkout_order(7)=MATCH gear_service.checkout_room(13)=MATCH')
  return ()=>{
    stage('BE-22O compare clone after rollback')
    assert.equal(inventory(),before)
    assert.equal(root(checkoutMetadata),original)
    console.log('PASS BE-22O rollback | original signatures and scoped grants restored')
  }
}
