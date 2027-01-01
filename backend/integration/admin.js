import assert from 'node:assert/strict'
import { randomUUID } from 'node:crypto'

const read = 'query($i:ID!){accountRoles(accountId:$i){accountId roles version}}'
const change = 'mutation($i:RoleInput!){setAccountRole(input:$i){ok errors{code}}}'
const receive = 'mutation($i:ReceiptInput!){receiveStock(input:$i){ok errors{code}}}'

async function run(c,doc,input,error) {
  const {data,errors} = await c.post(doc,input)
  const payload = data && Object.values(data)[0]
  const codes = errors?.map(e=>e.extensions.code) ?? payload?.errors?.map(e=>e.code) ?? []
  assert.deepEqual(codes,error ? [error] : [],'Admin API received '+codes.join(','))
  if (doc!==read) assert.equal(payload.ok,!error)
  return payload
}

export async function verifyAdmin({admin,staff,member,client,enroll,fixture,audit,api}) {
  const scalar = async sql=>Number(Object.values((await audit.query(sql))[0][0])[0])
  const audits = ()=>scalar("SELECT COUNT(*) FROM gear_calling_dev.audit_events WHERE action_code IN ('ACCOUNT_ROLE_CHANGE','STOCK_RECEIVE')")
  const receipts = ()=>scalar("SELECT COUNT(*) FROM gear_calling_dev.stock_moves WHERE kind='RECEIPT'")
  const onHand = ()=>scalar('SELECT on_hand FROM gear_calling_dev.inventory WHERE sku_id=106')
  const me = async c=>(await c.post('{me{id roles}}')).data.me
  const adminId = (await me(admin)).id
  const staffId = (await me(staff)).id
  const target = client()
  const {id,input} = await enroll(target,'rolelab')
  const second = client()
  await second.run('login',input)
  const guest = client()
  const initial = await run(admin,read,id)
  assert.deepEqual(initial.roles,['MEMBER'])
  const grant = {accountId:id,grant:true,role:'STAFF',expectedVersion:initial.version}
  await assert.rejects(api.roleAdmin.query('SELECT id FROM gear_calling_dev.accounts LIMIT 0'),{errno:1142})
  await assert.rejects(api.receive.query("CALL gear_iam_lab.role_action(NULL,1,'READ',NULL,NULL)"),{errno:1370})
  const before = await audits()
  for (const c of [guest,member,staff]) {
    const error = c===guest ? 'UNAUTHENTICATED':'FORBIDDEN'
    await run(c,read,id,error)
    await run(c,change,grant,error)
  }
  await run(admin,change,{...grant,accountId:adminId,grant:false,role:'ADMIN'},'FORBIDDEN')
  await run(admin,change,{...grant,role:'HOST'},'INVALID_INPUT')
  await run(admin,change,{...grant,role:'MEMBER',grant:false},'LAST_ROLE')
  await run(admin,change,{...grant,role:'MEMBER'})
  const absent = await admin.post(change,{accountId:id,role:'STAFF',grant:true},undefined,400)
  assert.ok(absent.errors?.length)
  assert.equal(await audits(),before)
  assert.deepEqual(await run(admin,read,id),initial)
  console.log('PASS T50–T51 Admin only, self and last-role protection, unchanged version')

  const writes = await Promise.all([admin,admin].map(c=>c.post(change,grant)))
  assert.deepEqual(writes.map(r=>r.data.setAccountRole).map(r=>r.ok?'OK':r.errors[0].code).sort(),
    ['OK','VERSION_CONFLICT'])
  const snapshot = await run(admin,read,id)
  assert.equal(snapshot.version,String(BigInt(initial.version)+1n))
  assert.deepEqual(snapshot.roles,['MEMBER','STAFF'])
  for (const c of [target,second]) {
    assert.equal((await c.post('{me{id}}')).errors[0].extensions.code,'UNAUTHENTICATED')
  }
  const login = await target.run('login',input)
  assert.ok(login.account.roles.includes('STAFF'))
  await run(admin,change,{...grant,grant:false,expectedVersion:snapshot.version})
  assert.equal((await target.post('{me{id}}')).errors[0].extensions.code,'UNAUTHENTICATED')
  assert.deepEqual((await run(admin,read,id)).roles,['MEMBER'])
  assert.equal(await audits(),before+2)
  console.log('PASS T52–T53 role version race, two sessions revoked and Staff removal')

  const receipt = {skuId:'106',requestKey:randomUUID(),source:'LAB',document:randomUUID(),
    line:'1',quantity:4,reason:'Synthetic receipt'}
  const start = await onHand()
  const n = await receipts()
  for (const c of [guest,member,staff]) {
    await run(c,receive,receipt,c===guest ? 'UNAUTHENTICATED':'FORBIDDEN')
  }
  await run(admin,receive,{...receipt,quantity:0},'INVALID_INPUT')
  await run(admin,receive,{...receipt,reason:' '},'INVALID_INPUT')
  await run(admin,receive,{...receipt,quantity:2147483647},'INVALID_INPUT')
  assert.equal(await onHand(),start)
  await Promise.all([admin,admin].map(c=>run(c,receive,receipt)))
  assert.equal(await onHand(),start+4)
  await run(admin,receive,{...receipt,quantity:1},'REQUEST_CONFLICT')
  await run(admin,receive,{...receipt,skuId:'107',requestKey:randomUUID()},'DUPLICATE_DOCUMENT')
  assert.equal(await receipts(),n+1)
  console.log('PASS T54–T55 receipt validation, concurrent replay and duplicate document')

  // Synthetic grant only. The GraphQL application cannot write account_permissions.
  await fixture.execute(`INSERT INTO gear_calling_dev.account_permissions(account_id,permission_id,effect,actor_id,reason)
    SELECT ?,id,'ALLOW',?,'LAB' FROM gear_calling_dev.permissions WHERE code='inventory.receive'`,[staffId,adminId])
  const staffReceipt = {...receipt,requestKey:randomUUID(),line:'2',quantity:2}
  await run(staff,receive,staffReceipt)
  const staffRoles = await run(admin,read,staffId)
  await run(admin,change,{...grant,accountId:staffId,role:'ADMIN',expectedVersion:staffRoles.version},'REVIEW_OVERRIDES')
  assert.equal((await staff.post('{inventory{items{skuId}}}')).errors[0].extensions.code,'FORBIDDEN')
  await fixture.execute("UPDATE gear_calling_dev.account_permissions SET effect='DENY' WHERE account_id=?",[staffId])
  await run(staff,receive,staffReceipt,'FORBIDDEN')
  await run(staff,receive,{...staffReceipt,line:'3',requestKey:randomUUID()},'FORBIDDEN')
  assert.equal(await onHand(),start+6)
  assert.equal(await receipts(),n+2)
  assert.equal(await audits(),before+4)
  console.log('PASS T56–T57 explicit Staff receipt grant, override review and revocation before retry')
}
