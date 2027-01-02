import { strict as assert } from 'node:assert'
import { readFileSync } from 'node:fs'

// Only docker.js supplies the CLI bound to its newly created disposable instance.
const migration = name => readFileSync(new URL('../../database/migrations/be22c/'+name+'.sql',import.meta.url),'utf8')
const routes = [
  ['be05_self','gear_read_lab.me_read','gear_service.be22c_me'],
  ['be05_self','gear_read_lab.my_cart_read','gear_service.be22c_cart'],
  ['be05_cart','gear_service.check_quantity','gear_service.be22c_quantity']
]
function switchGrants(reverse) {
  return routes.map(([user,legacy,candidate])=>{
    const [from,to] = reverse ? [candidate,legacy] : [legacy,candidate]
    return "REVOKE EXECUTE ON PROCEDURE "+from+" FROM '"+user+"'@'%';\n"+
      "GRANT EXECUTE ON PROCEDURE "+to+" TO '"+user+"'@'%';"
  }).join('\n')
}
function baseline(exec) {
  assert.equal(exec(`SELECT
    (SELECT COUNT(*) FROM mysql.user WHERE User='gc_be22c_owner'),
    (SELECT COUNT(*) FROM information_schema.routines WHERE routine_schema='gear_service'
      AND routine_name IN ('be22c_me','be22c_cart','be22c_quantity')),
    (SELECT COUNT(*) FROM mysql.procs_priv WHERE Host='%' AND FIND_IN_SET('Execute',Proc_priv)
      AND (User,Db,Routine_name) IN (('be05_self','gear_read_lab','me_read'),
       ('be05_self','gear_read_lab','my_cart_read'),('be05_cart','gear_service','check_quantity')));`),'0\t0\t3')
}
export function installCandidate(exec) {
  baseline(exec)
  exec(migration('up'))
  exec(switchGrants(false))
}
export function rollbackCandidate(exec) {
  exec(switchGrants(true))
  exec(migration('down'))
  baseline(exec)
  console.log('PASS BE-22C rollback | candidate routines and owner absent, legacy grants restored')
}
