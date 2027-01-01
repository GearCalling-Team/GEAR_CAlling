import assert from 'node:assert/strict'
import { randomUUID } from 'node:crypto'

const page = 'pageInfo{page pageSize totalCount totalPages hasNextPage hasPreviousPage}'
const queries = {
  inventory:'query($i:PageInput){inventory(page:$i){items{skuId onHand version} '+page+'}}',
  stockMoves:'query($i:PageInput){stockMoves(skuId:"105",page:$i){items{id skuId orderId before after reason at} '+page+'}}',
  auditEvents:'query($i:PageInput){auditEvents(page:$i){items{id action at correlationId} '+page+'}}',
  salesSummary:'query($i:DateTime!){salesSummary(from:$i,to:"2099-01-01T00:00:00Z"){completedCount total}}',
  adjustStock:'mutation($i:StockInput!){adjustStock(input:$i){ok errors{code}}}'
}

async function run(c,name,input,error,query=queries[name]) {
  const {data,errors} = await c.post(query,input)
  const result = data?.[name]
  const codes = errors?.map(e=>e.extensions.code) ?? result?.errors?.map(e=>e.code) ?? []
  assert.deepEqual(codes,error ? [error] : [],name+' received '+codes.join(','))
  if (name==='adjustStock' && !errors) assert.equal(result.ok,!error)
  return result
}

export async function verifyStock({admin,staff,member,guest,audit,api,done}) {
  const page = {size:9,number:1}
  const count = async table=>Number((await audit.query('SELECT COUNT(*) n FROM gear_calling_dev.'+table))[0][0].n)
  const inventory = async()=> (await run(admin,'inventory',page)).items.find(r=>r.skuId==='105')
  const change = (expectedVersion,delta=-1)=>({skuId:'105',delta,expectedVersion,
    requestKey:randomUUID(),sourceRef:randomUUID(),reasonCode:'STOCKTAKE',reason:'LAB private note'})
  const adjust = (input,error)=>run(admin,'adjustStock',input,error)
  const initial = await inventory()
  const first = change(initial.version)
  await run(admin,'stockMoves',{size:1},'INVALID_INPUT')
  const missing = await admin.post(queries.adjustStock,{skuId:'105',delta:1,reason:'LAB'},undefined,400)
  assert.ok(missing.errors?.length)
  const before = await count('audit_events')
  for (const c of [guest,member,staff]) {
    for (const name of Object.keys(queries)) {
      await run(c,name,name==='salesSummary' ? done.completedAt : name==='adjustStock' ? first : page,
        c===guest ? 'UNAUTHENTICATED' : 'FORBIDDEN')
    }
  }
  await assert.rejects(api.stockRead.query('SELECT * FROM gear_calling_dev.inventory LIMIT 0'),{errno:1142})
  await assert.rejects(api.adjust.query('CALL gear_service.stock_change(NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL)'),{errno:1370})
  assert.equal(await count('audit_events'),before)
  const p1 = await run(admin,'inventory',page)
  const p2 = await run(admin,'inventory',{...page,number:2})
  const ids = [...p1.items,...p2.items].map(i=>Number(i.skuId))
  assert.equal(new Set(ids).size,await count('inventory'))
  assert.deepEqual(ids,[...ids].sort((x,y)=>x-y))
  assert.equal(p1.items.find(i=>i.skuId==='102').onHand,0)
  await run(admin,'inventory',{size:10},'INVALID_INPUT')
  assert.deepEqual((await run(admin,'stockMoves',page)).items,[])
  console.log('PASS T42–T43 Admin scope, restricted SQL accounts and inventory pages')

  await adjust({...first,reason:' '},'INVALID_INPUT')
  await adjust({...first,delta:0},'INVALID_INPUT')
  await adjust({...first,delta:-5},'STOCK_RANGE')
  await adjust({...first,delta:2147483647},'STOCK_RANGE')
  await adjust({...first,skuId:'99999'},'NOT_FOUND')
  await adjust({...first,reasonCode:'CUSTOMER_RETURN'},'INVALID_INPUT')
  assert.deepEqual(await inventory(),initial)
  const pair = await Promise.all([adjust(first),adjust(first)])
  assert.ok(pair.every(r=>r.ok))
  const saved = await inventory()
  assert.equal(saved.onHand,initial.onHand-1)
  assert.equal(await count('audit_events'),before+1)
  await adjust({...first,delta:1},'REQUEST_CONFLICT')
  await adjust({...first,expectedVersion:saved.version,requestKey:randomUUID()},'DUPLICATE_SOURCE')
  await adjust(change(initial.version),'VERSION_CONFLICT')
  const race = await Promise.all([1,2].map(()=>admin.post(queries.adjustStock,change(saved.version,1))))
  assert.deepEqual(race.map(r=>r.data.adjustStock).map(r=>r.ok?'OK':r.errors[0].code).sort(),['OK','VERSION_CONFLICT'])
  assert.equal((await inventory()).onHand,initial.onHand)
  assert.equal(await count('audit_events'),before+2)
  console.log('PASS T44–T46 adjustment limits, retry, duplicate source and version race')

  for (let n=0;n<8;n++) await adjust(change((await inventory()).version,n%2 ? 1 : -1))
  for (const name of ['stockMoves','auditEvents']) {
    const a = await run(admin,name,page)
    const b = await run(admin,name,{...page,number:2})
    const items = [...a.items,...b.items]
    assert.ok(a.pageInfo.hasNextPage && b.pageInfo.hasPreviousPage)
    assert.equal(new Set(items.map(x=>x.id)).size,items.length)
    assert.ok(items.every(x=>x.at.endsWith('Z')))
    if (name==='stockMoves') {
      assert.equal(items.length,10)
      assert.ok(items.every(x=>x.reason==='ADJUST' && x.skuId==='105' && Math.abs(x.before-x.after)===1))
    } else {
      assert.equal(a.pageInfo.totalCount,before+10)
      assert.ok(items.every(x=>x.correlationId===null))
    }
    assert.deepEqual((await run(admin,name,{...page,number:99})).items,[])
  }
  const denied = await admin.post('{auditEvents{items{beforeData afterData}}}',undefined,undefined,400)
  assert.equal(denied.errors[0].extensions.code,'GRAPHQL_VALIDATION_FAILED')
  const at = done.completedAt
  assert.deepEqual(await run(admin,'salesSummary',at),{completedCount:1,total:done.total})
  const previous = queries.salesSummary.replace('from:$i,to:"2099-01-01T00:00:00Z"','from:"2000-01-01T00:00:00Z",to:$i')
  assert.deepEqual(await run(admin,'salesSummary',at,null,previous),{completedCount:0,total:'0'})
  await run(admin,'salesSummary','2099-01-01T00:00:00Z','INVALID_INPUT')
  console.log('PASS T47–T49 stock history, audit privacy and completed sales boundaries')
}
