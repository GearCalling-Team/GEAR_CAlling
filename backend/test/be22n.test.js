import assert from 'node:assert/strict'
import test from 'node:test'
import {withOrderWrites,writeRoutes,lifecycleDocs} from '../integration/be22n.js'
import {client} from '../test-support/client.js'

test('BE-22N · FR-IAM-005 · require isolated database, known owner and unused routes before DDL',async()=>{
  const seed={uuid:'a'.repeat(36)},clone='b'.repeat(36)
  for(const [port,rows] of [[3309,[]],[45000,[seed.uuid]],[45000,[clone,'']],
    [45000,[clone,'other@localhost']],[45000,[clone,'order_owner@localhost','0\t0\t0\t0\t1']]]) {
    const calls=[]
    const root=sql=>{calls.push(sql);return rows[calls.length-1]}
    await assert.rejects(withOrderWrites({root,stage:()=>{},seed,port},()=>assert.fail()))
    assert.equal(calls.length,rows.length)
    assert.ok(calls.every(sql=>sql.startsWith('SELECT')))
  }
})

test('BE-22N · FR-OPS-003/004 · only cancellation wrapper and progression for API users',()=>{
  const sql=writeRoutes()
  assert.deepEqual(sql.split('\n').filter(s=>s.includes("@'%'")),[
    "GRANT EXECUTE ON PROCEDURE gear_status_lab.cancel_order TO 'order_owner'@'localhost','be22f_cancel'@'%';",
    "GRANT EXECUTE ON PROCEDURE gear_ops_lab.advance_order TO 'i4g_flow'@'localhost','be22f_advance'@'%';"
  ])
  assert.match(sql,/CALL gear_service\.order_stock\(p_session,'CANCEL',/)
  assert.equal(sql.match(/ACCOUNT LOCK;/g).length,2)
  assert.equal(sql.match(/CREATE DEFINER=/g).length,2)
  assert.doesNotMatch(sql,/GRANT ALL|GRANT OPTION|DROP |sales_summary|i4g_read|CREATE TRIGGER/i)
})

test('BE-22N · FR-OPS-002 · both mutations return the requested order state',async t=>{
  const calls=[]
  const lifecycle={change:async action=>{
    calls.push(action)
    return {id:'1',state:action==='cancel'?'CANCELLED':'PREPARING',version:'2',
      history:{items:[],pageInfo:{totalCount:0}}}
  }}
  const {read}=await client(t,undefined,{sqlCatalog:{},sqlMember:{
    checkoutEnabled:true,ordersEnabled:true,forRequest:()=>({lifecycle})
  }})
  const base={orderId:'1',expectedVersion:'1'}
  const cancel=await read(lifecycleDocs.cancelOrder,{i:{...base,reason:'test'}})
  const advance=await read(lifecycleDocs.advanceOrder,{i:{...base,state:'PREPARING'}})
  assert.equal(cancel.cancelOrder.order.state,'CANCELLED')
  assert.equal(advance.advanceOrder.order.state,'PREPARING')
  assert.deepEqual(calls,['cancel','advance'])
})
