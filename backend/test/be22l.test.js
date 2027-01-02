import assert from 'node:assert/strict'
import test from 'node:test'
import {roomScripts,withRoom} from '../integration/be22l.js'

const seed={uuid:'a'.repeat(36)}
const clone='b'.repeat(36)
const stage=()=>{}

test('BE-22L · FR-IAM-005 · refuse source, unexpected sale owner and route collisions before DDL',async()=>{
  for (const [port,rows] of [[3309,[]],[45000,[seed.uuid]],[45000,[clone,'']],
    [45000,[clone,'unknown@localhost']],[45000,[clone,'party_owner@localhost','1']]]) {
    const queries=[]
    const root=sql=>{queries.push(sql);return rows[queries.length-1]}
    await assert.rejects(withRoom({root,stage,port,seed},()=>assert.fail()))
    assert.equal(queries.length,rows.length)
    assert.ok(queries.every(q=>q.startsWith('SELECT')))
  }
})

test('BE-22L · FR-ORD-002 · submit receives only Host lookup and quoted room execution',()=>{
  const {up,down}=roomScripts()
  assert.deepEqual(up.split('\n').filter(s=>s.includes("'be22f_submit'")),[
    "GRANT EXECUTE ON PROCEDURE gear_service.quoted_room TO 'be22f_submit'@'%';",
    "GRANT EXECUTE ON PROCEDURE gear_status_lab.host_room TO 'be22f_submit'@'%';"
  ])
  assert.doesNotMatch(up,/GRANT ALL|CREATE USER|DROP |checkout_room|party_api|i5a_api|quoted_order/i)
  assert.match(up,/CALL gear_service.room_sale/)
  for(const grant of up.split('\n').filter(s=>s.startsWith('GRANT '))) {
    assert.ok(down.includes(grant.replace('GRANT ','REVOKE ').replace(' TO ',' FROM ')))
  }
  assert.deepEqual(down.split('\n').filter(s=>s.startsWith('DROP ')),[
    'DROP PROCEDURE gear_service.quoted_room;','DROP PROCEDURE gear_status_lab.host_room;'
  ])
})

test('BE-22L · FR-IAM-005 · grant drift after cleanup fails the rehearsal',async()=>{
  const responses=[clone,'party_owner@localhost','0','original','','','0','changed']
  let ran=false
  await assert.rejects(withRoom({root:()=>responses.shift(),stage,seed,port:45000},async()=>{ran=true}),
    {code:'ERR_ASSERTION'})
  assert.ok(ran)
  assert.equal(responses.length,0)
})
