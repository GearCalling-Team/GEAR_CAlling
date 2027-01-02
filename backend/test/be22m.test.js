import assert from 'node:assert/strict'
import test from 'node:test'
import {client} from '../test-support/client.js'
import {installRead,withOrderRead,orderDocs} from '../integration/be22m.js'

test('BE-22M · FR-IAM-005 · block source and existing reader before DDL',async()=>{
  const seed={uuid:'a'.repeat(36)}
  for(const [port,rows] of [[3309,[]],[45000,[seed.uuid]],[45001,['b'.repeat(36),'1\t0']],
    [45001,['b'.repeat(36),'0\t1']]]) {
    const calls=[]
    const root=sql=>{calls.push(sql);return rows[calls.length-1]}
    await assert.rejects(withOrderRead({root,stage:()=>{},seed,port},()=>assert.fail()))
    assert.equal(calls.length,rows.length)
    assert.ok(calls.every(sql=>sql.startsWith('SELECT')))
  }
})

test('BE-22M · FR-ORD-007 · install only orders_page with two execute grants',()=>{
  const sql=installRead()
  assert.equal(sql.match(/CREATE DEFINER/g).length,1)
  assert.doesNotMatch(sql,/cancel_order|advance_order|order_stock|\b(INSERT|UPDATE|DELETE|DROP|ALTER)\b/i)
  assert.deepEqual(sql.split('\n').filter(s=>s.startsWith('GRANT ')),[
    "GRANT EXECUTE ON PROCEDURE gear_status_lab.orders_page TO 'i4d_owner'@'localhost';",
    "GRANT EXECUTE ON PROCEDURE gear_status_lab.orders_page TO 'be22f_orderRead'@'%';"
  ])
})

test('BE-22M · FR-IAM-004 · order queries do not expose cancellation or state changes',async t=>{
  const modes=[]
  const lifecycle={read(mode){
    modes.push(mode)
    if(mode==='DETAIL') return null
    return {items:[],pageInfo:{totalCount:0,totalPages:0,hasNextPage:false,hasPreviousPage:false}}
  }}
  const {read,post}=await client(t,undefined,{sqlCatalog:{},sqlMember:{
    checkoutEnabled:true,orderReadEnabled:true,forRequest:()=>({lifecycle})
  }})
  await read(orderDocs.myOrders)
  await read(orderDocs.orderQueue,{i:1})
  assert.equal((await read(orderDocs.order,{i:'1'})).order,null)
  assert.deepEqual(modes,['MINE','QUEUE','DETAIL'])
  for(const [name,type] of [['advanceOrder','OrderStateInput'],['cancelOrder','OrderActionInput']]) {
    const {body}=await post('mutation($i:'+type+'!){'+name+'(input:$i){errors{code}}}')
    assert.equal(body.errors[0].extensions.code,'GRAPHQL_VALIDATION_FAILED')
  }
})
