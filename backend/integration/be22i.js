import {readFileSync} from 'node:fs'
import assert from 'node:assert/strict'

const migration=name=>readFileSync(new URL('../../database/migrations/be22i/'+name+'.sql',import.meta.url),'utf8')
const original=`SELECT DEFINER,SHA2(ROUTINE_DEFINITION,256) FROM information_schema.routines
 WHERE routine_schema='gear_service' AND routine_name='cart_set_line' AND routine_type='PROCEDURE';`
const state=`SELECT
 (SELECT COUNT(*) FROM mysql.user WHERE User='gc_cart_v2_owner' AND account_locked='Y'),
 (SELECT COUNT(*) FROM information_schema.routines WHERE routine_schema='gear_service'
   AND routine_name='cart_set_line_v2' AND definer='gc_cart_v2_owner@localhost'),
 (SELECT COUNT(*) FROM mysql.procs_priv WHERE Db='gear_service' AND User='be22f_cart' AND Host='%'
   AND Routine_name='cart_set_line' AND FIND_IN_SET('Execute',Proc_priv)),
 (SELECT COUNT(*) FROM mysql.procs_priv WHERE Db='gear_service' AND User='be22f_cart' AND Host='%'
   AND Routine_name='cart_set_line_v2' AND FIND_IN_SET('Execute',Proc_priv));`

export async function rehearseV2({root,stage,pool,exercise}) {
  stage('BE-22I check v1, v2 and test grants')
  const before=root(original)
  assert.match(before,/^cart_owner@localhost\t[a-f0-9]{64}$/)
  assert.equal(root(`SELECT (SELECT COUNT(*) FROM mysql.user WHERE User='gc_cart_v2_owner')+
    (SELECT COUNT(*) FROM information_schema.routines WHERE routine_schema='gear_service' AND routine_name='cart_set_line_v2');`),'0')
  const baseline=()=>{
    assert.equal(root(original),before)
    assert.equal(root(state),'0\t0\t1\t0')
    assert.equal(root("SELECT COUNT(*) FROM mysql.user WHERE User='gc_cart_v2_owner';"),'0')
  }
  baseline()
  for(const pass of [1,2]) {
    stage('BE-22I install '+pass)
    root(migration('up'))
    assert.equal(root(state),'1\t1\t1\t0')
    root(`GRANT EXECUTE ON PROCEDURE gear_service.cart_set_line_v2 TO 'be22f_cart'@'%';
      REVOKE EXECUTE ON PROCEDURE gear_service.cart_set_line FROM 'be22f_cart'@'%';`)
    assert.equal(root(state),'1\t1\t0\t1')
    await assert.rejects(pool.query('CALL gear_service.cart_set_line(NULL,1,1,1,1,1)'),{errno:1370})
    if (pass===2) {
      console.log('BE-22I v2 | repeating GraphQL and locking checks with v1 access revoked')
      await exercise()
    }
    stage('BE-22I revert '+pass)
    root(`GRANT EXECUTE ON PROCEDURE gear_service.cart_set_line TO 'be22f_cart'@'%';
      REVOKE EXECUTE ON PROCEDURE gear_service.cart_set_line_v2 FROM 'be22f_cart'@'%';`)
    root(migration('down'))
    baseline()
    const [rows]=await pool.query('CALL gear_service.cart_set_line(NULL,1,1,1,1,1)')
    assert.equal(Object.values(rows[0][0])[0],'DENIED')
  }
  console.log('PASS BE-22I v2 | two installs and rollbacks, GraphQL writes, v1 definition and access restored')
}
