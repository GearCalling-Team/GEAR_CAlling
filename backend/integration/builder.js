// FR-PCB-001–007 · member builds and personal cart on disposable MySQL
import assert from 'node:assert/strict'
import { randomUUID } from 'node:crypto'
import { run as catalog } from './catalog.js'

const report = 'state canAddToCart ramSlotsUsed ramSlotsTotal ramSlotsFree ramTotalGb issues{rule blocking skuIds missingFields}'
const build = 'id name owner{id} versions{pageInfo{totalCount} items{id createdAt items{skuId quantity sku{id}} compatibility{'+report+'}}}'
const cart = 'id version subtotal lines{skuId quantity seenPrice}'
const docs = {
  checkBuild:'query($i:[BuildItemInput!]!){checkBuild(items:$i){'+report+'}}',
  myBuilds:'query($i:PageInput!){myBuilds(page:$i){items{id} pageInfo{totalCount hasNextPage}}}',
  build:'query($i:ID!){build(id:$i){'+build+'}}',
  saveBuild:'mutation($i:SaveBuildInput!){saveBuild(input:$i){build{'+build+'} errors{code}}}',
  addBuildToCart:'mutation($i:AddBuildInput!){addBuildToCart(input:$i){cart{'+cart+'} errors{code details}}}'
}
async function run(c,name,input,error) {
  const {data,errors} = await c.post(docs[name],input)
  assert.deepEqual(errors?.map(e=>e.extensions.code) ?? [],error?[error]:[],name)
  return data?.[name]
}

export async function verifyBuilder({admin,a,b,guest,audit,api}) {
  for (const pool of [api.builds,api.buildSave,api.buildCart]) {
    await assert.rejects(pool.query('SELECT * FROM gear_calling_dev.build_items LIMIT 0'),{errno:1142})
  }
  let seq = 0
  async function part(categoryId,specs,quantity=1) {
    const code = 'PCB-'+(++seq)
    const {product} = await catalog(admin,'saveProduct',{name:code,categoryId:String(categoryId)})
    const {sku} = await catalog(admin,'saveSku',{productId:product.id,code,variant:code,specs})
    await catalog(admin,'publishSku',{skuId:sku.id,expectedVersion:sku.version,status:'LIVE',unitPrice:'10000'})
    await catalog(admin,'receiveStock',{skuId:sku.id,requestKey:randomUUID(),source:'LAB',
      document:randomUUID(),line:'1',quantity:4,reason:'Builder stock'})
    return {skuId:sku.id,quantity}
  }
  const cpu = await part(31,{socket:'AM5',tdp_w:350,has_igpu:true})
  const board = await part(32,{socket:'AM5',ram_type:'DDR5',ram_slots:4,max_ram_gb:128,form_factor:'ATX'})
  const ram = await part(33,{ram_type:'DDR5',sticks_per_kit:2,gb_per_stick:8},2)
  const box = await part(34,{supported_form_factors:['ATX']})
  const psu = await part(35,{wattage_w:450})
  const drive = await part(36,{})
  const items = [cpu,board,ram,box,psu,drive]
  const check = input=>run(a,'checkBuild',input)
  await run(guest,'checkBuild',items,'UNAUTHENTICATED')
  await run(a,'checkBuild',[cpu,cpu],'INVALID_INPUT')
  await run(a,'myBuilds',{size:0},'INVALID_INPUT')
  const good = await check(items)
  assert.equal(good.state,'COMPATIBLE')
  assert.equal(good.canAddToCart,true)
  assert.deepEqual([good.ramSlotsUsed,good.ramSlotsTotal,good.ramSlotsFree,good.ramTotalGb],[4,4,0,32])
  const loose = await part(33,{ram_type:'DDR5',sticks_per_kit:1,gb_per_stick:8})
  const mixed = await check([...items.with(2,{...ram,quantity:1}),loose])
  assert.deepEqual([mixed.ramSlotsUsed,mixed.ramSlotsFree,mixed.ramTotalGb],[3,1,24])
  const small = await check(items.with(2,loose))
  assert.ok(small.issues.some(i=>i.rule==='SUGGEST_16GB' && !i.blocking))
  assert.equal(small.canAddToCart,true)
  const mismatch = [await part(31,{socket:'AM4',tdp_w:350,has_igpu:true}),board,
    await part(33,{ram_type:'DDR4',sticks_per_kit:2,gb_per_stick:32},3),box,psu,drive]
  const invalid = await check(mismatch)
  assert.equal(invalid.state,'INCOMPATIBLE')
  for (const rule of ['SOCKET','DDR','RAM_SLOTS','RAM_CAPACITY']) assert.ok(invalid.issues.some(i=>i.rule===rule))
  const unknown = await check([cpu,board,await part(33,{ram_type:'DDR5'}),box,psu,drive])
  assert.equal(unknown.state,'UNKNOWN')
  assert.equal(unknown.ramSlotsUsed,null)
  assert.equal(unknown.canAddToCart,false)
  console.log('PASS T66–T68 member scope, socket, DDR, RAM limits and missing specs')

  for (const [idx,sku,rule] of [
    [0,await part(31,{socket:'AM5',tdp_w:350,has_igpu:false}),'GPU_REQUIRED'],
    [3,await part(34,{supported_form_factors:['ITX']}),'CASE_MISMATCH'],
    [4,await part(35,{wattage_w:449}),'LOW_POWER']
  ]) {
    const result = await check(items.with(idx,sku))
    assert.ok(result.issues.some(i=>i.rule===rule && i.blocking),rule)
    assert.equal(result.canAddToCart,false)
  }
  const save = (lines,extra={})=>run(a,'saveBuild',{name:'PC',items:lines,...extra})
  const first = (await save([cpu])).build
  const draft = (await save(mismatch)).build
  const latest = x=>x.versions.items[0]
  assert.equal(latest(first).compatibility.canAddToCart,false)
  assert.equal(await run(b,'build',draft.id),null)
  assert.equal((await run(b,'myBuilds',{})).pageInfo.totalCount,0)
  const builds = await run(a,'myBuilds',{size:1})
  assert.equal(builds.pageInfo.totalCount,2)
  assert.equal(builds.items[0].id,draft.id)
  assert.deepEqual((await run(a,'myBuilds',{size:1,number:3})).items,[])
  const edit = {buildId:draft.id,baseVersionId:latest(draft).id}
  assert.equal((await save(items,{...edit,baseVersionId:latest(first).id})).errors[0].code,'VERSION_CONFLICT')
  const saves = await Promise.all([save(items,edit),save(items,edit)])
  assert.deepEqual(saves.flatMap(s=>s.errors.map(e=>e.code)),['VERSION_CONFLICT'])
  const reopened = await run(a,'build',draft.id)
  assert.equal(reopened.versions.pageInfo.totalCount,2)
  assert.equal(reopened.versions.items[1].id,edit.baseVersionId)
  assert.equal(latest(reopened).compatibility.canAddToCart,true)
  console.log('PASS T69–T71 GPU, case, PSU, private history and concurrent saves')

  const snapshot = async()=> (await a.post('{myCart{'+cart+'}}')).data.myCart
  await a.run('ensureMyCart')
  const before = await snapshot()
  const other = (await b.run('ensureMyCart')).cart
  const input = {cartId:before.id,versionId:latest(reopened).id,expectedCartVersion:before.version}
  const add = (c,extra={})=>run(c,'addBuildToCart',{...input,...extra})
  const denied = async (c,extra,code,skuId)=>{
    const [error] = (await add(c,extra)).errors
    assert.equal(error.code,code)
    if (skuId) assert.equal(error.details.skuId,skuId)
  }
  await denied(a,{versionId:edit.baseVersionId},'INCOMPATIBLE')
  await denied(b,{cartId:other.id,expectedCartVersion:other.version},'FORBIDDEN')
  await denied(a,{cartId:other.id},'FORBIDDEN')
  await denied(a,{expectedRoomVersion:'1'},'FORBIDDEN')
  const short = (await save(items.with(5,{...drive,quantity:5}))).build
  assert.deepEqual(latest(short).compatibility.issues.find(i=>i.rule==='STOCK').skuIds,[drive.skuId])
  await denied(a,{versionId:latest(short).id},'UNAVAILABLE',drive.skuId)
  assert.deepEqual(await snapshot(),before)
  console.log('PASS T72–T73 private cart, incompatible version and stock rollback')

  const results = await Promise.all([add(a),add(a)])
  assert.deepEqual(results.flatMap(s=>s.errors.map(e=>e.code)),['VERSION_CONFLICT'])
  const after = await snapshot()
  assert.deepEqual(results.find(r=>r.cart).cart,after)
  assert.equal(BigInt(after.subtotal)-BigInt(before.subtotal),70000n)
  for (const {skuId,quantity} of items) {
    assert.equal(after.lines.find(l=>l.skuId===skuId).quantity,quantity)
    assert.equal(Number((await audit.execute('SELECT on_hand FROM gear_calling_dev.inventory WHERE sku_id=?',[skuId]))[0][0].on_hand),4)
  }
  const current = {expectedCartVersion:after.version}
  const more = (await save(items.with(5,{...drive,quantity:4}))).build
  await denied(a,{...current,versionId:latest(more).id},'SHORT',drive.skuId)
  const {sku} = await catalog(admin,'publishSku',{skuId:cpu.skuId,status:'LIVE',unitPrice:'11000',expectedVersion:'2'})
  await denied(a,current,'PRICE_CHANGED',cpu.skuId)
  assert.equal(latest(await run(a,'build',draft.id)).compatibility.canAddToCart,false)
  await catalog(admin,'publishSku',{skuId:cpu.skuId,status:'HIDDEN',expectedVersion:sku.version})
  await denied(a,current,'UNAVAILABLE',cpu.skuId)
  const old = latest(await run(a,'build',draft.id))
  assert.equal(old.items.find(i=>i.skuId===cpu.skuId).sku,null)
  assert.equal(old.compatibility.canAddToCart,false)
  assert.deepEqual(await snapshot(),after)
  console.log('PASS T74–T75 one whole build, exact subtotal, stock unchanged, price and visibility recheck')

  // FR-SOC-001..004, BP-11. Reuse the catalog and authenticated clients from BE-12.
  for (const pool of [api.shareWrite,api.shareRead,api.cloneBuild]) {
    await assert.rejects(pool.query('SELECT * FROM gear_calling_dev.build_shares LIMIT 0'),{errno:1142})
  }
  await assert.rejects(api.shareRead.query('CALL gear_pc_lab.manage_share(NULL,1,NULL)'),{errno:1370})
  const source = (await save([ram,drive],{name:'Public PC'})).build
  const version = latest(source).id
  async function social(c,name,i,code,key) {
    const query = {
      shareBuild:'mutation($i:ID!){shareBuild(input:{versionId:$i}){share{id token} errors{code}}}',
      sharedBuild:'query($i:String!){sharedBuild(token:$i){name items{label quantity indicativePrice}}}',
      revokeShare:'mutation($i:ID!){revokeShare(id:$i){ok errors{code}}}',
      cloneSharedBuild:'mutation($i:String!){cloneSharedBuild(token:$i){build{'+build+'} errors{code}}}'
    }[name]
    const response = await c.post(query,i,undefined,200,key?{'Idempotency-Key':key}:{})
    assert.deepEqual(response.errors?.map(e=>e.extensions.code)??[],[],name)
    const value = response.data[name]
    assert.deepEqual(value?.errors?.map(e=>e.code)??[],code?[code]:[],name)
    return value
  }
  const publish = async id=>(await social(a,'shareBuild',id)).share
  const view = token=>social(guest,'sharedBuild',token)
  await social(guest,'shareBuild',version,'UNAUTHENTICATED')
  await social(b,'shareBuild',version,'FORBIDDEN')
  await social(a,'shareBuild','0','INVALID_INPUT')
  const link = await publish(version)
  assert.ok(/^[A-Za-z0-9_-]{43}$/.test(link.token))
  await social(b,'revokeShare',link.id,'FORBIDDEN')
  assert.equal(await view('bad'),null)
  assert.equal(await view('A'.repeat(43)),null)
  assert.equal((await guest.post('query($i:String!){sharedBuild(token:$i){owner{id}}}',link.token,undefined,400)).errors[0].extensions.code,'GRAPHQL_VALIDATION_FAILED')
  const visible = await view(link.token)
  assert.deepEqual(visible,{name:'Public PC',items:[
    {label:'PCB-3 / PCB-3',quantity:2,indicativePrice:'10000'},
    {label:'PCB-6 / PCB-6',quantity:1,indicativePrice:'10000'}
  ]})
  const another = await publish(version)
  const editSource = {buildId:source.id,baseVersionId:version,name:'Private name',items:[drive]}
  assert.equal((await run(b,'saveBuild',editSource)).errors[0].code,'FORBIDDEN')
  assert.ok((await run(a,'saveBuild',editSource)).build)
  assert.deepEqual(await view(link.token),visible)
  console.log('PASS T124–T126 owner-only links, public fields, pinned version and title')

  await social(guest,'cloneSharedBuild',link.token,'UNAUTHENTICATED')
  await social(b,'cloneSharedBuild',link.token,'INVALID_INPUT','x'.repeat(97))
  const copy = async()=> (await social(b,'cloneSharedBuild',link.token,undefined,'copy-1')).build
  const [one,two] = await Promise.all([copy(),copy()])
  assert.equal(one.id,two.id)
  assert.notEqual(one.id,source.id)
  assert.notEqual(one.owner.id,source.owner.id)
  assert.equal((await run(b,'myBuilds',{})).pageInfo.totalCount,1)
  assert.equal(await run(a,'build',one.id),null)
  assert.notEqual(latest(one).id,version)
  assert.deepEqual(latest(one).items.map(({skuId,quantity})=>({skuId,quantity})),[ram,drive])
  await social(b,'cloneSharedBuild',another.token,'REQUEST_CONFLICT','copy-1')
  assert.ok((await run(b,'saveBuild',{name:'My copy',items:[drive],buildId:one.id,baseVersionId:latest(one).id})).build)
  assert.deepEqual(await view(link.token),visible)
  console.log('PASS T127–T129 authenticated independent draft, concurrent retry and key conflict')

  assert.ok((await social(a,'revokeShare',link.id)).ok)
  assert.ok((await social(a,'revokeShare',link.id)).ok)
  assert.equal(await view(link.token),null)
  await social(admin,'cloneSharedBuild',link.token,'FORBIDDEN')
  await social(b,'cloneSharedBuild',link.token,'FORBIDDEN','copy-1')
  assert.equal((await run(b,'build',one.id)).name,'My copy')
  assert.deepEqual(await view(another.token),visible)
  const stale = await publish(latest(reopened).id)
  assert.equal(await view(stale.token),null)
  await social(b,'cloneSharedBuild',stale.token,'UNAVAILABLE')
  assert.equal((await run(b,'myBuilds',{})).pageInfo.totalCount,1)
  assert.deepEqual(await snapshot(),after)
  const low = (await save([{...drive,quantity:5}])).build
  const lowLink = await publish(latest(low).id)
  await catalog(admin,'publishSku',{skuId:drive.skuId,status:'LIVE',unitPrice:'13500',expectedVersion:'2'})
  assert.equal((await view(lowLink.token)).items[0].indicativePrice,'13500')
  const fresh = (await social(b,'cloneSharedBuild',lowLink.token)).build
  assert.equal((await social(b,'cloneSharedBuild',lowLink.token)).build.id,fresh.id)
  const compatibility = latest(fresh).compatibility
  assert.equal(compatibility.canAddToCart,false)
  assert.ok(compatibility.issues.some(i=>i.rule==='STOCK' && i.blocking))
  assert.ok(!compatibility.issues.some(i=>i.rule==='PRICE_CHANGED'))
  assert.equal(Number((await audit.execute('SELECT on_hand FROM gear_calling_dev.inventory WHERE sku_id=?',[drive.skuId]))[0][0].on_hand),4)
  console.log('PASS T130–T132 revoke, retained copy, sibling link, hidden SKU rollback, price and stock')
}
