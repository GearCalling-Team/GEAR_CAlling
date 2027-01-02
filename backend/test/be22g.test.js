import test from 'node:test'
import assert from 'node:assert/strict'
import {guardedSQL,probePool} from '../integration/be22g.js'

test('BE-22G · FR-CAT-005 · lock GEAR stock inside transaction before insert and update',()=>{
  const sql=guardedSQL()
  assert.match(sql,/PROCEDURE be22g_cart_set_line\(/)
  assert.match(sql,/p.kind='GEAR'/)
  const lock=sql.indexOf('WHERE sku_id=p_sku FOR SHARE')
  assert.ok(lock>sql.indexOf('START TRANSACTION') && lock>sql.indexOf('DELETE FROM'))
  assert.ok(lock<sql.indexOf('INSERT INTO gear_calling_dev.cart_lines') && lock<sql.indexOf('UPDATE gear_calling_dev.cart_lines'))
  assert.match(sql,/v_available IS NULL OR v_available<v_qty/)
  assert.doesNotMatch(sql,/UPDATE gear_calling_dev.inventory/)
})
test('BE-22G · FR-ORD-001 · inject the change once only after successful precheck',async()=>{
  const calls=[]
  let enough=0
  const probe=probePool({execute:async sql=>{calls.push(sql);return [[[{enough}]]]}})
  const check=()=>probe.adapter.execute('CALL gear_service.be22c_quantity(?,?,?)',[null,'7',2])
  probe.arm(id=>calls.push(id))
  await check()
  assert.equal(calls.length,1)
  enough=1
  await check()
  await check()
  assert.equal(calls[2],'7')
  assert.equal(calls.length,4)
})
test('BE-22G · FR-CAT-005 · only the isolated cart write changes route',async()=>{
  const calls=[]
  const probe=probePool({execute:async sql=>calls.push(sql)})
  const write='CALL gear_service.cart_set_line(?,?,?,?,?,?)'
  const food='CALL gear_service.food_set_line(?,?,?,?,?,?)'
  await probe.adapter.execute(write)
  probe.enable()
  await probe.adapter.execute(write)
  await probe.adapter.execute(food)
  assert.deepEqual(calls,[write,write.replace('cart_set','be22g_cart_set'),food])
})
