import assert from 'node:assert/strict'
import test from 'node:test'
import {memberSchema} from '../integration/member-schema.js'
import {gearCartProcedure} from '../integration/gear-cart.js'
import {guardedSQL} from '../integration/be22g.js'
import {waitForInventory} from '../integration/be22h.js'

test('BE-22H · FR-CAT-005 · default LAB installs the reviewed GEAR guard exactly once',()=>{
  const {sql}=memberSchema()
  const procedure=gearCartProcedure()
  assert.equal(sql.split(procedure).length,2)
  assert.ok(guardedSQL().includes(procedure.replace('PROCEDURE cart_set_line(', 'PROCEDURE be22g_cart_set_line(')))
  assert.match(sql,/GRANT SELECT\(sku_id,on_hand\) ON gear_calling_dev.inventory TO 'cart_owner'/)
  assert.match(sql,/PROCEDURE food_set_line\([\s\S]*?p.kind IN \('FOOD','COMBO'\)/)
})
test('BE-22H · FR-ORD-001 · require the inventory wait on the expected writer and cart thread',async()=>{
  await waitForInventory(sql=>{
    assert.match(sql,/t.processlist_id=17 AND r.processlist_user='be22f_cart'/)
    assert.match(sql,/object_name='inventory'/)
    return '1'
  },17,()=>false)
  await assert.rejects(waitForInventory(()=> '0',17,()=>true),/not observed/)
  await assert.rejects(waitForInventory(()=> '1','17',()=>false))
})
