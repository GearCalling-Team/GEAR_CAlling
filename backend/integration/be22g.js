import assert from 'node:assert/strict'
import {readFileSync} from 'node:fs'

// Clone only. Build a separate GEAR procedure from the reviewed reference.
// Keep the original procedure and the independent food route intact.
export function guardedSQL() {
  const source=readFileSync(new URL('../../database/lab/I5C/base/routines/15_cart.inc',import.meta.url),'utf8').replaceAll('\r','')
  const original=source.match(/^CREATE DEFINER=.*? PROCEDURE cart_set_line\([\s\S]*?^END\$\$/m)?.[0]
  assert.ok(original)
  let sql=original
  for(const [from,to] of [
    ['PROCEDURE cart_set_line(', 'PROCEDURE be22g_cart_set_line('],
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
  return `USE gear_service;
DELIMITER $$
${sql}
DELIMITER ;
GRANT SELECT(sku_id,on_hand) ON gear_calling_dev.inventory TO 'cart_owner'@'localhost';
GRANT EXECUTE ON PROCEDURE gear_service.be22g_cart_set_line TO 'cart_owner'@'localhost','be22f_cart'@'%';
REVOKE EXECUTE ON PROCEDURE gear_service.cart_set_line FROM 'be22f_cart'@'%';`
}

// Change the stock on a separate connection only after a successful precheck.
// The adapter belongs to the disposable integration server, never the public app.
export function probePool(pool) {
  let hook=null,guarded=false
  return {
    arm(fn) { assert.equal(hook,null); hook=fn },
    enable() { guarded=true },
    adapter:{
      query:(...args)=>pool.query(...args),
      async execute(sql,params) {
        if (guarded && sql==='CALL gear_service.cart_set_line(?,?,?,?,?,?)') {
          sql='CALL gear_service.be22g_cart_set_line(?,?,?,?,?,?)'
        }
        const result=await pool.execute(sql,params)
        if (hook && sql==='CALL gear_service.be22c_quantity(?,?,?)' && Number(result[0][0][0]?.enough)===1) {
          const change=hook
          hook=null
          change(params[1])
        }
        return result
      }
    }
  }
}

export async function verifyStockChange({root,stage,probe,a,b,args,other,sql,stock}) {
  const id=args.skuId
  assert.match(id,/^[1-9]\d*$/)
  const initial=stock()
  const [qty,version]=initial.split('\t')
  assert.match(qty,/^[1-9]\d*$/)
  assert.match(version,/^[1-9]\d*$/)
  const remaining=Number(qty)-1
  const inventory='gear_calling_dev.inventory'
  const baseline=()=>root(`SELECT (SELECT COUNT(*) FROM information_schema.routines
    WHERE routine_schema='gear_service' AND routine_name='be22g_cart_set_line'),
    (SELECT COUNT(*) FROM mysql.columns_priv WHERE User='cart_owner' AND Db='gear_calling_dev' AND Table_name='inventory'),
    (SELECT COUNT(*) FROM mysql.procs_priv WHERE User='be22f_cart' AND Db='gear_service' AND Routine_name='cart_set_line');`)
  assert.equal(baseline(),'0\t0\t1')
  async function attempt(guarded) {
    const cart=await a('myCart')
    const before=sql()
    let changed=false
    probe.arm(sku=>{
      assert.equal(sku,id)
      root(`UPDATE ${inventory} SET on_hand=${remaining},version=version+1 WHERE sku_id=${id} AND on_hand=${qty} AND version=${version};`)
      assert.equal(stock(),remaining+'\t'+(BigInt(version)+1n))
      changed=true
    })
    try {
      const result=await a('setCartLine',{...args,quantity:Number(qty),expectedCartVersion:cart.version},
        guarded?'OUT_OF_STOCK':['OUT_OF_STOCK',null])
      assert.ok(changed)
      assert.equal(stock(),remaining+'\t'+(BigInt(version)+1n))
      assert.deepEqual(await b('myCart'),other)
      if (result.errors.length) {
        assert.equal(sql(),before)
        assert.deepEqual(await a('myCart'),cart)
        if (!guarded) console.log('INFO BE-22G restored procedure already rejected stale stock')
      } else {
        assert.equal(guarded,false)
        assert.equal(result.cart.lines[0].quantity,Number(qty))
        assert.notEqual(sql(),before)
        console.log('REPRO BE-22G restored procedure accepted stale stock')
        await a('removeCartLine',{cartId:cart.id,lineId:result.cart.lines[0].id,expectedCartVersion:result.cart.version})
      }
    } finally {
      if (changed) root(`UPDATE ${inventory} SET on_hand=${qty},version=${version} WHERE sku_id=${id};`)
    }
    assert.equal(stock(),initial)
  }
  stage('BE-22G original stock change')
  await attempt(false)
  stage('BE-22G install and verify stock guard')
  root(guardedSQL())
  probe.enable()
  await attempt(true)
  const cart=await a('myCart')
  const added=(await a('setCartLine',{...args,expectedCartVersion:cart.version})).cart
  assert.equal(added.lines[0].quantity,1)
  await attempt(true)
  const updated=(await a('setCartLine',{...args,quantity:Number(qty),expectedCartVersion:added.version})).cart
  assert.equal(updated.subtotal,String(BigInt(qty)*BigInt(args.expectedUnitPrice)))
  const removed=await a('removeCartLine',{cartId:cart.id,lineId:updated.lines[0].id,expectedCartVersion:updated.version})
  assert.deepEqual(removed.cart.lines,[])
  assert.equal(stock(),initial)
  assert.deepEqual(await b('myCart'),other)
  console.log('PASS BE-22G candidate | stale add and edit rejected, exact stock accepted, removal OK')
  stage('BE-22G remove guard and restore grants')
  root(`DROP PROCEDURE gear_service.be22g_cart_set_line;
    REVOKE SELECT(sku_id,on_hand) ON gear_calling_dev.inventory FROM 'cart_owner'@'localhost';
    GRANT EXECUTE ON PROCEDURE gear_service.cart_set_line TO 'be22f_cart'@'%';`)
  assert.equal(baseline(),'0\t0\t1')
  console.log('PASS BE-22G rollback | original cart route grant restored')
}
