import assert from 'node:assert/strict'
import {readFileSync} from 'node:fs'

// Shared by fresh LAB installs and the temporary BE-22G comparison route.
// Keep food_set_line on its separate combined-demand check.
export function gearCartProcedure() {
  const source=readFileSync(new URL('../../database/lab/I5C/base/routines/15_cart.inc',import.meta.url),'utf8').replaceAll('\r','')
  const original=source.match(/^CREATE DEFINER=.*? PROCEDURE cart_set_line\([\s\S]*?^END\$\$/m)?.[0]
  assert.ok(original)
  let sql=original
  for(const [from,to] of [
    ["p.kind IN ('GEAR','FOOD','COMBO')", "p.kind='GEAR'"],
    ['DECLARE v_missing BOOLEAN', 'DECLARE v_available BIGINT UNSIGNED DEFAULT NULL;\n DECLARE v_missing BOOLEAN'],
    ['IF v_old_qty IS NULL THEN\n   INSERT',`SELECT on_hand INTO v_available FROM gear_calling_dev.inventory WHERE sku_id=p_sku FOR SHARE;
  IF v_available IS NULL OR v_available<v_qty THEN
    ROLLBACK; SELECT 'SHORT'; LEAVE edit_tx;
  END IF;
  IF v_old_qty IS NULL THEN
   INSERT`]
  ]) {
    assert.equal(sql.split(from).length,2,'Review the cart SQL before applying the LAB guard')
    sql=sql.replace(from,to)
  }
  return sql
}
