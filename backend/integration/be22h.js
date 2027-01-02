import assert from 'node:assert/strict'
import {randomBytes} from 'node:crypto'
import {setTimeout as delay} from 'node:timers/promises'
import mysql from 'mysql2/promise'
import {targetPort} from './be22e.js'

// Only used by the disposable restore. Observe the actual wait instead of
// inferring blocking from the elapsed time of an HTTP request.
export async function waitForInventory(root,thread,done) {
  assert.ok(Number.isSafeInteger(thread) && thread>0)
  const end=Date.now()+7500
  while (!done() && Date.now()<end) {
    const waiting=root(`SELECT EXISTS(
      SELECT 1 FROM performance_schema.data_lock_waits w
      JOIN performance_schema.threads t ON t.thread_id=w.blocking_thread_id
      JOIN performance_schema.threads r ON r.thread_id=w.requesting_thread_id
      JOIN performance_schema.data_locks l ON l.engine=w.engine AND l.engine_lock_id=w.requesting_engine_lock_id
      WHERE t.processlist_id=${thread} AND r.processlist_user='be22f_cart'
      AND l.object_schema='gear_calling_dev' AND l.object_name='inventory' AND l.lock_type='RECORD');`)
    if (waiting==='1') return
    await delay(80)
  }
  assert.fail('Inventory wait not observed')
}

export async function verifyInventoryWait({root,port,ca,stage,a,args,sql,stock}) {
  targetPort('127.0.0.1:'+port)
  const name="'be22h_writer'@'%'"
  const password=randomBytes(32).toString('hex')
  const [qty,version]=stock().split('\t')
  const id=args.skuId
  for (const n of [qty,version,id]) assert.match(n,/^[1-9]\d*$/)
  stage('BE-22H isolated inventory writer')
  root(`CREATE USER ${name} IDENTIFIED BY '${password}' REQUIRE SSL;
    GRANT SELECT(sku_id,on_hand,version), UPDATE(on_hand,version) ON gear_calling_dev.inventory TO ${name};`)
  let writer
  try {
    writer=await mysql.createConnection({host:'127.0.0.1',port,user:'be22h_writer',password,
      ssl:{ca,rejectUnauthorized:true},connectTimeout:5000})
    const [[info]]=await writer.query('SELECT @@server_uuid AS uuid, CONNECTION_ID() AS tid')
    assert.equal(info.uuid,root('SELECT @@server_uuid;'))
    for (const commit of [true,false]) {
      stage('BE-22H inventory wait '+(commit?'commit':'rollback'))
      const cart=await a('myCart')
      const before=sql()
      await writer.beginTransaction()
      const [write]=await writer.execute(`UPDATE gear_calling_dev.inventory SET on_hand=on_hand-1,version=version+1
        WHERE sku_id=? AND on_hand=? AND version=?`,[id,qty,version])
      assert.equal(write.affectedRows,1)
      let done=false
      const request=a('setCartLine',{...args,expectedCartVersion:cart.version,quantity:Number(qty)},
        commit?'OUT_OF_STOCK':undefined).finally(()=>{done=true})
      request.catch(()=>{}) // Await the original failure after releasing the lock.
      try {
        await waitForInventory(root,info.tid,()=>done)
        if (commit) await writer.commit()
        else await writer.rollback()
        const result=await request
        if (commit) {
          assert.equal(stock(),(BigInt(qty)-1n)+'\t'+(BigInt(version)+1n))
          assert.equal(sql(),before)
          assert.deepEqual(await a('myCart'),cart)
          root(`UPDATE gear_calling_dev.inventory SET on_hand=${qty},version=${version} WHERE sku_id=${id};`)
        } else {
          assert.equal(result.cart.lines[0].quantity,Number(qty))
          assert.equal(result.cart.subtotal,String(BigInt(qty)*BigInt(args.expectedUnitPrice)))
          assert.equal(result.cart.version,String(BigInt(cart.version)+1n))
          const remove={cartId:cart.id,lineId:result.cart.lines[0].id,expectedCartVersion:result.cart.version}
          assert.deepEqual((await a('removeCartLine',remove)).cart.lines,[])
        }
        assert.equal(stock(),qty+'\t'+version)
      } finally {
        await writer.rollback()
        await request.catch(()=>{})
      }
    }
  } finally {
    await writer?.end()
    root('DROP USER '+name+';')
  }
  assert.equal(root("SELECT COUNT(*) FROM mysql.user WHERE User='be22h_writer';"),'0')
  console.log('PASS BE-22H inventory lock observed | commit rejected stale stock, rollback allowed exact stock')
}
