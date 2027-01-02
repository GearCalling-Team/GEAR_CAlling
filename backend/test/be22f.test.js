import test from 'node:test'
import assert from 'node:assert/strict'
import {checkDependencies,verifyWrites} from '../integration/be22f.js'

test('BE-22F · FR-IAM-005 · restored login, logout and cart require expected definers',()=>{
  const seen=[]
  const owners=['u_auth_owner','u_auth_owner','session_owner','cart_owner','cart_owner']
  checkDependencies(sql=>{
    assert.match(sql,/SECURITY_TYPE='DEFINER'/)
    assert.match(sql,/^SELECT DEFINER/)
    seen.push(sql)
    return owners[seen.length-1]+'@localhost'
  },()=>{})
  assert.equal(new Set(seen).size,5)
})

test('BE-22F · FR-ORD-001 · missing cart procedure stops before any grants',async()=>{
  const seen=[]
  let step
  await assert.rejects(verifyWrites({port:42000,stage:s=>{step=s},root(sql){
    seen.push(sql)
    return ['u_auth_owner@localhost','u_auth_owner@localhost','session_owner@localhost','cart_owner@localhost',''][seen.length-1]
  }}))
  assert.match(step,/cart_set_line$/)
  assert.ok(seen.every(sql=>sql.startsWith('SELECT DEFINER')))
})

test('BE-22F · FR-IAM-004 · never prepare credentials or test writes on source port',async()=>{
  let calls=0
  await assert.rejects(verifyWrites({port:3309,root:()=>calls++,stage:()=>calls++}))
  assert.equal(calls,0)
})
