import {readFileSync} from 'node:fs'
import {randomBytes} from 'node:crypto'
import assert from 'node:assert/strict'

const read = path => readFileSync(new URL('../../database/'+path,import.meta.url),'utf8').replaceAll('\r','')
const base = path => read('lab/I5C/base/'+path)
const migrations = name => read('migrations/be22c/'+name+'.sql')
const tables = "'accounts','account_roles','account_permissions','roles','permissions','role_permissions','sessions','carts','cart_lines','skus','products','inventory'"

// Compare only the data contract used below. Never execute DDL from the source.
const contract = `
SELECT TABLE_NAME,COLUMN_NAME,COLUMN_TYPE,IS_NULLABLE,IFNULL(COLLATION_NAME,'-'),EXTRA
FROM information_schema.columns WHERE table_schema='gear_calling_dev'
AND table_name IN (${tables}) ORDER BY table_name,ordinal_position;
SELECT ROUTINE_NAME,SECURITY_TYPE,DEFINER,SHA2(REPLACE(ROUTINE_DEFINITION,CHAR(13),''),256)
FROM information_schema.routines WHERE routine_schema='gear_service'
AND routine_type='PROCEDURE' AND routine_name IN ('party_actor','party_right') ORDER BY routine_name;
SELECT specific_name,ordinal_position,parameter_mode,parameter_name,dtd_identifier
FROM information_schema.parameters WHERE specific_schema='gear_service'
AND specific_name IN ('party_actor','party_right') ORDER BY specific_name,ordinal_position;
SELECT Table_name,Column_name FROM mysql.columns_priv WHERE Db='gear_calling_dev'
AND User='party_owner' AND Host='localhost' AND FIND_IN_SET('Select',Column_priv)
AND Table_name IN ('sessions','accounts','roles','permissions','account_roles','account_permissions','role_permissions')
ORDER BY Table_name,Column_name;`

export const sourceSQL = `START TRANSACTION READ ONLY;
SELECT VERSION(),@@global.read_only,@@global.super_read_only,
 (SELECT COUNT(*) FROM information_schema.tables WHERE table_schema='gear_calling_dev' AND table_type='BASE TABLE');
SELECT s.unit_price,i.on_hand FROM gear_calling_dev.skus s JOIN gear_calling_dev.inventory i ON i.sku_id=s.id
JOIN gear_calling_dev.products p ON p.id=s.product_id WHERE s.code='GC21-CPU-A' AND p.kind='GEAR'
AND s.status='LIVE' AND s.unit_price IS NOT NULL AND i.on_hand BETWEEN 1 AND 2147483646;
SELECT 'MEMBER_CART' FROM gear_calling_dev.roles r JOIN gear_calling_dev.role_permissions rp ON rp.role_id=r.id
JOIN gear_calling_dev.permissions p ON p.id=rp.permission_id WHERE r.code='MEMBER' AND p.code='cart.own';
${contract}
ROLLBACK;`

export function snapshot(output) {
  const [server,item,permission,...metadata] = output.trim().split(/\r?\n/)
  assert.match(server,/^8\.0\.46\S*\t1\t1\t43$/,'SERVER_GUARD')
  assert.match(item,/^\d{1,18}\t[1-9]\d{0,9}$/,'SEED_MISSING')
  assert.equal(permission,'MEMBER_CART','MEMBER_GRANT_MISSING')
  const [price,qty] = item.split('\t')
  assert.ok(Number(qty)<2147483647 && metadata.length>12)
  return {price,qty,metadata}
}

export function setup() {
  const party = base('routines/14_party.inc').match(/^CREATE DEFINER=.*? PROCEDURE party_(?:actor|right)\([\s\S]*?^END\$\$/gm)
  assert.equal(party?.length,2)
  const grants = base('routines/14_party_grants.inc').split('\n').filter(line=>
    /^GRANT SELECT \(.*\) ON gear_calling_dev\.(sessions|accounts|account_roles|roles|permissions|role_permissions|account_permissions) TO /.test(line) ||
    /^GRANT EXECUTE ON PROCEDURE gear_service\.party_(actor|right) TO 'party_owner'/.test(line))
  assert.equal(grants.length,9)
  return `CREATE DATABASE gear_calling_dev CHARACTER SET utf8mb4 COLLATE utf8mb4_0900_ai_ci;
USE gear_calling_dev;
${base('core.sql')}
CREATE DATABASE gear_service CHARACTER SET utf8mb4 COLLATE utf8mb4_0900_ai_ci;
USE gear_service;
CREATE USER 'party_owner'@'localhost' ACCOUNT LOCK;
DELIMITER $$
${party.join('\n')}
DELIMITER ;
${grants.join('\n')}`
}

const baseline = `SELECT (SELECT COUNT(*) FROM mysql.user WHERE User IN ('gc_be22c_owner','gc22d_reader')),
 (SELECT COUNT(*) FROM information_schema.routines WHERE routine_schema='gear_service' AND routine_name LIKE 'be22c%'),
 (SELECT COUNT(*) FROM mysql.procs_priv WHERE User IN ('gc_be22c_owner','gc22d_reader'));`

export function rehearse(source,root,reader,report) {
  const {price,qty,metadata} = snapshot(source)
  root(setup())
  const actual = root(contract).split(/\r?\n/)
  const diff = actual.find(line=>!metadata.includes(line)) ?? metadata.find(line=>!actual.includes(line))
  if (diff) {
    const fields=diff.split('\t')
    const area=fields.length===2?'GRANTS':fields[0].startsWith('party_')?'ROUTINE':'COLUMN'
    const name=/^[a-z_]+$/.test(fields[0])?fields[0]:'unknown'
    throw Object.assign(new Error(),{code:area+'_DRIFT_'+name})
  }
  assert.deepEqual(actual,metadata)
  assert.equal(root(baseline),'0\t0\t0')
  report('contract')
  const token = () => "UNHEX('"+randomBytes(32).toString('hex')+"')"
  const a=token(), b=token(), password=randomBytes(32).toString('hex')
  root(`USE gear_calling_dev;
INSERT INTO accounts(id,email,display_name,status,email_verified_at) VALUES
 (1,'a@example.invalid','A','ACTIVE',UTC_TIMESTAMP(6)),(2,'b@example.invalid','B','ACTIVE',UTC_TIMESTAMP(6));
INSERT INTO roles(id,code,label) VALUES(1,'MEMBER','Member');
INSERT INTO permissions(id,code,label) VALUES(1,'cart.own','Own cart');
INSERT INTO role_permissions VALUES(1,1);
INSERT INTO account_roles(account_id,role_id) VALUES(1,1),(2,1);
INSERT INTO sessions(account_id,token_hash,expires_at) VALUES
 (1,UNHEX(SHA2(${a},256)),UTC_TIMESTAMP(6)+INTERVAL 1 HOUR),
 (2,UNHEX(SHA2(${b},256)),UTC_TIMESTAMP(6)+INTERVAL 1 HOUR);
INSERT INTO categories(id,slug,name) VALUES(1,'cpu','CPU');
INSERT INTO products(id,category_id,name,slug,kind) VALUES(1,1,'LAB','lab','GEAR');
INSERT INTO skus(id,product_id,code,variant,specs,status,unit_price,approved_by,approved_at)
 VALUES(1,1,'GC21-CPU-A','LAB',JSON_OBJECT(),'LIVE',${price},1,UTC_TIMESTAMP(6));
INSERT INTO inventory(sku_id,on_hand,version) VALUES(1,${qty},1);`)
  root(migrations('up'))
  root(`CREATE USER 'gc22d_reader'@'localhost' IDENTIFIED BY '${password}';
GRANT EXECUTE ON PROCEDURE gear_service.be22c_me TO 'gc22d_reader'@'localhost';
GRANT EXECUTE ON PROCEDURE gear_service.be22c_cart TO 'gc22d_reader'@'localhost';
GRANT EXECUTE ON PROCEDURE gear_service.be22c_quantity TO 'gc22d_reader'@'localhost';`)
  const call = (name,args)=>reader(password,'CALL gear_service.be22c_'+name+'('+args+');')
  assert.equal(call('me',a),'ME\t1\ta@example.invalid\tA\tMEMBER')
  assert.equal(call('me',b),'ME\t2\tb@example.invalid\tB\tMEMBER')
  assert.equal(call('cart',a),'NO_CART')
  assert.equal(root('SELECT COUNT(*) FROM gear_calling_dev.carts;'),'0')
  root(`USE gear_calling_dev;
INSERT INTO carts(id,account_id,version) VALUES(1,1,1);
INSERT INTO cart_lines(id,cart_id,added_by,sku_id,quantity,seen_price) VALUES(1,1,1,1,1,${price});`)
  assert.equal(call('cart',a),['CART',1,1,price,1,1,1,price,1].join('\t'))
  assert.equal(call('cart',b),'NO_CART')
  assert.equal(call('quantity',a+',1,'+qty),'1')
  assert.equal(call('quantity',a+',1,'+(Number(qty)+1)),'0')
  assert.equal(call('quantity',a+',1,0'),'0')
  assert.throws(()=>reader(password,'SELECT id FROM gear_calling_dev.accounts LIMIT 0;'),{code:'TABLE_DENIED'})
  report('ownership')
  root('UPDATE gear_calling_dev.sessions SET revoked_at=UTC_TIMESTAMP(6) WHERE account_id=1;')
  for (const name of ['me','cart','quantity']) assert.equal(call(name,name==='quantity'?a+',1,1':a),'UNAUTHENTICATED')
  assert.equal(call('cart',b),'NO_CART')
  assert.equal(root('SELECT on_hand FROM gear_calling_dev.inventory WHERE sku_id=1;'),qty)
  report('revocation')
  root("DROP USER 'gc22d_reader'@'localhost';")
  root(migrations('down'))
  assert.equal(root(baseline),'0\t0\t0')
  assert.deepEqual(root(contract).split(/\r?\n/),metadata)
  report('rollback')
}
