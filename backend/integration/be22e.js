import {readFileSync} from 'node:fs'
import {once} from 'node:events'
import {randomBytes} from 'node:crypto'
import assert from 'node:assert/strict'
import mysql from 'mysql2/promise'
import {createApp} from '../src/app.js'
import {mysqlMember} from '../src/member/mysql.js'
import {sourceSQL,snapshot} from './be22d.js'

export const schemas = ['gear_calling_dev','gear_service','gear_write','gear_frame','gear_identity','ops005_lab']
const list = schemas.map(n=>"'"+n+"'").join(',')
const read = file=>readFileSync(new URL('../../database/'+file,import.meta.url),'utf8').replaceAll('\r','')
const objects = `
SELECT SCHEMA_NAME FROM information_schema.schemata WHERE schema_name IN (${list}) ORDER BY 1;
SELECT TABLE_SCHEMA,TABLE_NAME,TABLE_TYPE FROM information_schema.tables WHERE table_schema IN (${list}) ORDER BY 1,2;
SELECT routine_schema,routine_type,routine_name,definer FROM information_schema.routines WHERE routine_schema IN (${list}) ORDER BY 1,2,3;
SELECT trigger_schema,trigger_name,definer FROM information_schema.triggers WHERE trigger_schema IN (${list}) ORDER BY 1,2;`
const allowed = {accounts:1,roles:3,permissions:14,role_permissions:23,brands:5,categories:9,products:15,
  skus:18,inventory:16,stock_moves:14,audit_events:15}
const tables = [...read('lab/I5C/base/core.sql').matchAll(/^CREATE TABLE `(\w+)`/gm)].map(m=>m[1])
const inventory = `START TRANSACTION READ ONLY;
USE gear_calling_dev;
SELECT COUNT(*) FROM accounts WHERE email='be21b@seed.invalid' AND status='LOCKED'
 AND password_hash IS NULL AND avatar_url IS NULL;
SELECT COUNT(*) FROM skus WHERE code LIKE 'GC21-%';
SELECT ${tables.map(t=>'(SELECT COUNT(*) FROM `'+t+'`)').join(',')};
${objects}
ROLLBACK;`
export const preflight = `SELECT @@server_uuid,@@global.event_scheduler;
${sourceSQL}
SELECT 'BE22E';
${inventory}`

export function checkSeed(raw) {
  const [header,...rows]=raw.trim().split(/\r?\n/)
  assert.match(header,/^[a-f0-9-]{36}\tOFF$/)
  const split=rows.indexOf('BE22E')
  assert.ok(split>0)
  const seed=snapshot(rows.slice(0,split).join('\n'))
  const counts=rows.slice(split+1)
  assert.equal(tables.length,43)
  assert.deepEqual(counts.slice(0,3),['1','18',tables.map(t=>allowed[t]??0).join('\t')])
  for (const name of schemas) assert.ok(counts.includes(name))
  return {...seed,uuid:header.split('\t')[0],inventory:counts.join('\n')}
}

export function targetPort(address) {
  assert.match(address,/^127\.0\.0\.1:\d+$/)
  const port=Number(address.split(':')[1])
  assert.ok(port>0 && port<=65535 && port!==3309)
  return port
}

const grants=read('lab/I5C/base/routines/14_party_grants.inc').split('\n').filter(line=>
  /^GRANT SELECT \(.*\) ON gear_calling_dev\.(sessions|accounts|account_roles|roles|permissions|role_permissions|account_permissions) TO /.test(line) ||
  /^GRANT EXECUTE ON PROCEDURE gear_service\.party_(actor|right) TO 'party_owner'/.test(line))
const absent=`SELECT (SELECT COUNT(*) FROM mysql.user WHERE user IN ('be22e_api','gc_be22c_owner')),
 (SELECT COUNT(*) FROM mysql.procs_priv WHERE user IN ('be22e_api','gc_be22c_owner')),
 (SELECT COUNT(*) FROM information_schema.routines WHERE routine_schema='gear_service' AND routine_name LIKE 'be22c%');`
const metadata=sourceSQL.slice(sourceSQL.indexOf('SELECT TABLE_NAME'),sourceSQL.indexOf('ROLLBACK;'))
const token=()=>randomBytes(32).toString('hex')

export async function verifyClone({root,seed,port,ca,stage,verifyWrites}) {
  stage('compare restored data, objects and party grants')
  assert.equal(root(inventory),seed.inventory)
  const sku = "SELECT s.unit_price,i.on_hand FROM gear_calling_dev.skus s JOIN gear_calling_dev.inventory i ON i.sku_id=s.id WHERE s.code='GC21-CPU-A';"
  assert.equal(root(sku),seed.price+'\t'+seed.qty)
  assert.equal(grants.length,9)
  root("CREATE USER 'party_owner'@'localhost' ACCOUNT LOCK;\n"+grants.join('\n'))
  assert.deepEqual(root(metadata).split(/\r?\n/),seed.metadata)
  assert.equal(root(absent),'0\t0\t0')
  console.log('PASS BE-22E restore | counts, objects and scoped metadata')
  stage('install candidate on clone')
  const password=token(), a=token(), b=token()
  root(read('migrations/be22c/up.sql'))
  root(`CREATE USER 'be22e_api'@'%' IDENTIFIED BY '${password}' REQUIRE SSL;
GRANT EXECUTE ON PROCEDURE gear_service.be22c_me TO 'be22e_api'@'%';
GRANT EXECUTE ON PROCEDURE gear_service.be22c_cart TO 'be22e_api'@'%';`)
  const pool=mysql.createPool({host:'127.0.0.1',port,user:'be22e_api',password,ssl:{ca,rejectUnauthorized:true},
    supportBigNumbers:true,bigNumberStrings:true,connectionLimit:2,connectTimeout:5000})
  let server,stop,closed=false
  try {
    stage('TLS, target UUID and least privilege')
    const [[target]]=await pool.query('SELECT @@server_uuid AS id')
    assert.equal(target.id,root('SELECT @@server_uuid;'))
    assert.notEqual(target.id,seed.uuid)
    await assert.rejects(pool.query('SELECT id FROM gear_calling_dev.accounts LIMIT 0'),{errno:1142})
    await assert.rejects(pool.query('CALL gear_service.be22c_quantity(NULL,1,1)'),{errno:1370})
    stage('synthetic members and sessions')
    const ids=root(`USE gear_calling_dev;
INSERT INTO accounts(email,display_name,status,email_verified_at) VALUES
 ('a@example.invalid','A','ACTIVE',UTC_TIMESTAMP(6)),('b@example.invalid','B','ACTIVE',UTC_TIMESTAMP(6));
INSERT INTO account_roles(account_id,role_id) SELECT a.id,r.id FROM accounts a JOIN roles r ON r.code='MEMBER'
 WHERE a.email IN ('a@example.invalid','b@example.invalid');
INSERT INTO sessions(account_id,token_hash,expires_at)
 SELECT id,UNHEX(SHA2(UNHEX(IF(display_name='A','${a}','${b}')),256)),UTC_TIMESTAMP(6)+INTERVAL 1 HOUR
 FROM accounts WHERE email IN ('a@example.invalid','b@example.invalid');
SELECT id FROM accounts WHERE email IN ('a@example.invalid','b@example.invalid') ORDER BY email;`).split(/\r?\n/)
    assert.equal(ids.length,2)
    ids.forEach(id=>assert.match(id,/^[1-9]\d*$/))
    const member=mysqlMember({self:pool},undefined,undefined,{be22c:true})
    const app=await createApp(undefined,{sqlMember:member,sqlCatalog:{check:()=>pool.query('SELECT 1')}})
    stop=app.stop
    server=app.app.listen(0,'127.0.0.1')
    await once(server,'listening')
    const url='http://127.0.0.1:'+server.address().port
    const get=path=>fetch(url+path,{signal:AbortSignal.timeout(6000)})
    const query=async sid=>{
      const response=await fetch(url+'/graphql',{method:'POST',signal:AbortSignal.timeout(6000),
        headers:{'content-type':'application/json',cookie:'gear_sql_sid='+sid},
        body:JSON.stringify({query:'{me{id displayName} myCart{id version subtotal lines{skuId quantity seenPrice addedBy{id}}}}'})})
      assert.equal(response.status,200)
      return response.json()
    }
    stage('HTTP me and empty myCart')
    assert.deepEqual(await (await get('/ready')).json(),{status:'ready',source:'mysql-member'})
    const empty=(id,displayName)=>({data:{me:{id,displayName},myCart:null}})
    assert.deepEqual(await query(a),empty(ids[0],'A'))
    assert.deepEqual(await query(b),empty(ids[1],'B'))
    assert.equal(root('SELECT COUNT(*) FROM gear_calling_dev.carts;'),'0')
    stage('HTTP cart ownership and exact price')
    const [id,skuId,price]=root(`USE gear_calling_dev;
INSERT INTO carts(account_id,version) VALUES(${ids[0]},1);
SET @cart=LAST_INSERT_ID();
INSERT INTO cart_lines(cart_id,added_by,sku_id,quantity,seen_price)
 SELECT @cart,${ids[0]},id,1,unit_price FROM skus WHERE code='GC21-CPU-A';
SELECT cart_id,sku_id,seen_price FROM cart_lines WHERE cart_id=@cart;`).split('\t')
    assert.equal(price,seed.price)
    const [own,other]=await Promise.all([query(a),query(b)])
    assert.deepEqual(own,{data:{me:{id:ids[0],displayName:'A'},myCart:{id,version:'1',subtotal:price,
      lines:[{skuId,quantity:1,seenPrice:price,addedBy:{id:ids[0]}}]}}})
    assert.deepEqual(other,empty(ids[1],'B'))
    console.log('PASS BE-22E HTTP GraphQL | me, myCart, two owners and SQL price')
    stage('revocation and unavailable pool')
    root('UPDATE gear_calling_dev.sessions SET revoked_at=UTC_TIMESTAMP(6) WHERE account_id='+ids[0]+';')
    const denied=await query(a)
    assert.deepEqual(denied.data,{me:null,myCart:null})
    assert.deepEqual(denied.errors.map(e=>e.extensions.code),['UNAUTHENTICATED','UNAUTHENTICATED'])
    assert.deepEqual(await query(b),empty(ids[1],'B'))
    await pool.end()
    closed=true
    assert.equal((await get('/ready')).status,503)
    const offline=await query(b)
    assert.deepEqual(offline.data,{me:null,myCart:null})
    assert.equal(offline.errors.length,2)
    console.log('PASS BE-22E revoked A, B isolated, readiness 503 and no fallback')
  } finally {
    if (server) await new Promise(resolve=>server.close(resolve))
    if (stop) await stop()
    if (!closed) await pool.end()
  }
  if (verifyWrites) await verifyWrites({root,seed,port,ca,stage})
  stage('rollback candidate and verify privileges')
  root("DROP USER 'be22e_api'@'%';")
  root(read('migrations/be22c/down.sql'))
  assert.equal(root(absent),'0\t0\t0')
  assert.deepEqual(root(metadata).split(/\r?\n/),seed.metadata)
  assert.equal(root(sku),seed.price+'\t'+seed.qty)
  assert.equal(root(objects),seed.inventory.split('\n').slice(3).join('\n'))
  console.log('PASS BE-22E rollback | candidate absent and object inventory restored')
}
