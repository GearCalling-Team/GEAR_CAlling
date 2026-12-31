import { readFileSync } from 'node:fs'
import { randomBytes } from 'node:crypto'

const read = file => readFileSync(new URL('../../database/lab/I5C/' + file, import.meta.url), 'utf8').replaceAll('\r','')
const routines = file => read('base/routines/' + file)
const contract = read('modules/install/candidate.sql')

// Copy only reviewed procedures from the project into the new, disposable BE-04 container.
function select(source, names) {
  const parts = source.match(/^CREATE DEFINER=.*? PROCEDURE [\s\S]*?^END\$\$/gm) ?? []
  return names.map(name => {
    const sql = parts.find(block => block.includes(' PROCEDURE ' + name + '('))
    if (!sql) throw new Error('Missing SQL procedure ' + name)
    return sql
  }).join('\n')
}

const permissions = {
  enroll: ['gear_identity.enroll_member'],
  verify: ['gear_identity.redeem_link'],
  auth: ['gear_identity.credential_snapshot','gear_identity.open_session'],
  logout: ['gear_service.session_logout'],
  self: ['gear_read_lab.me_read','gear_read_lab.my_cart_read'],
  cart: ['gear_service.cart_open','gear_service.cart_set_line','gear_service.check_quantity']
}

export function memberSchema() {
  const owners = ['party_owner','cart_owner','session_owner','u_member_owner','u_auth_owner','i4_self_owner']
  const grants = [
    routines('identity-grants.inc'), routines('15_cart_grants.inc'),
    routines('17_sessions_grants.inc'), routines('14_party_grants.inc'), contract
  ].join('\n').split('\n').filter(line => {
    if (!line.startsWith('GRANT ') || !owners.some(owner => line.endsWith(" TO '" + owner + "'@'localhost';"))) return false
    if (line.includes("'party_owner'")) return line.includes('PROCEDURE gear_service.party_') || /^GRANT SELECT .* ON gear_calling_dev\.(sessions|accounts|account_roles|roles|permissions|role_permissions|account_permissions) /.test(line)
    return !line.includes('session_list') && !line.includes('request_link')
  })
  const logins = {}
  const sql = [
    routines('iam.sql'),
    ...owners.map(name => "CREATE USER '" + name + "'@'localhost' ACCOUNT LOCK;"),
    'CREATE DATABASE gear_service CHARACTER SET utf8mb4;',
    'CREATE DATABASE gear_identity CHARACTER SET utf8mb4;',
    'USE gear_service;', 'DELIMITER $$',
    select(routines('14_party.inc'), ['party_actor','party_right']),
    select(routines('15_cart.inc'), ['cart_open','cart_set_line']),
    select(routines('17_sessions.inc'), ['session_logout']),
    // shop_live exposes only a boolean. Check quantity without exposing precise inventory to GraphQL.
    `CREATE DEFINER='gear_view_owner'@'localhost' PROCEDURE check_quantity(IN sku BIGINT UNSIGNED, IN qty INT)
     READS SQL DATA SQL SECURITY DEFINER
     SELECT EXISTS(SELECT 1 FROM gear_calling_dev.inventory WHERE sku_id=sku AND on_hand>=qty) AS enough$$`,
    'DELIMITER ;','USE gear_identity;','DELIMITER $$',
    select(routines('identity.sql'), ['enroll_member','redeem_link','credential_snapshot','open_session']),
    'DELIMITER ;','USE gear_read_lab;','DELIMITER $$',
    select(contract,['me_read','my_cart_read']),
    'DELIMITER ;', "GRANT EXECUTE ON PROCEDURE gear_service.check_quantity TO 'gear_view_owner'@'localhost';", ...grants
  ]
  for (const [key,names] of Object.entries(permissions)) {
    const user = 'be05_' + key
    const password = randomBytes(32).toString('hex')
    logins[key] = { user,password }
    sql.push(`CREATE USER '${user}'@'%' IDENTIFIED BY '${password}' REQUIRE SSL;`)
    for (const name of names) sql.push(`GRANT EXECUTE ON PROCEDURE ${name} TO '${user}'@'%';`)
  }
  return { sql:sql.join('\n') + '\n', logins }
}
