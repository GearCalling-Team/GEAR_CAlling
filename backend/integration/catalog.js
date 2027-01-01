import assert from 'node:assert/strict'
import { randomUUID } from 'node:crypto'

const fields = 'id code variant specs version status unitPrice available'
const product = 'id name imageUrl category{id slug name} brand{id name} skus{items{'+fields+'}}'
const docs = {
  saveProduct:'mutation($i:ProductInput!){saveProduct(input:$i){product{'+product+'} errors{code}}}',
  saveSku:'mutation($i:SkuInput!){saveSku(input:$i){sku{'+fields+' product{id}} errors{code}}}',
  publishSku:'mutation($i:PublishSkuInput!){publishSku(input:$i){sku{'+fields+' product{id}} errors{code}}}',
  receiveStock:'mutation($i:ReceiptInput!){receiveStock(input:$i){ok errors{code}}}'
}

export async function run(c,name,input,error) {
  const {data,errors} = await c.post(docs[name],input)
  const result = data?.[name]
  const codes = errors?.map(e=>e.extensions.code) ?? result?.errors?.map(e=>e.code) ?? []
  assert.deepEqual(codes,error ? [error] : [],name+' received '+codes.join(','))
  return result
}

export async function verifyCatalog({admin,staff,member,guest,audit,api}) {
  const categories = async()=> (await guest.post('{categories{id slug name}}')).data.categories
  const detail = async id=>(await guest.post('query($i:ID!){product(id:$i){'+product+'}}',id)).data.product
  const lookup = async id=>(await guest.post('query($i:ID!){sku(id:$i){'+fields+'}}',id)).data.sku
  const count = async()=>Number((await audit.query("SELECT COUNT(*) n FROM gear_calling_dev.audit_events WHERE action_code IN ('CAT_APPROVE','CAT_HIDE','CAT_DRAFT','SKU_EDIT','PRODUCT_CREATE','PRODUCT_EDIT')"))[0][0].n)
  const base = {name:'Demo Phone',brandId:'1',categoryId:'2',imageUrl:'https://example.invalid/phone.webp'}
  assert.deepEqual((await categories()).map(c=>c.slug),['gear'])
  await assert.rejects(api.categories.query('SELECT * FROM gear_calling_dev.products LIMIT 0'),{errno:1142})
  await assert.rejects(api.catalogEdit.query('SELECT * FROM gear_calling_dev.skus LIMIT 0'),{errno:1142})
  for (const c of [guest,staff,member]) await run(c,'saveProduct',base,c===guest?'UNAUTHENTICATED':'FORBIDDEN')
  await run(admin,'saveProduct',{...base,brandId:'9999'},'INVALID_INPUT')
  await run(admin,'saveProduct',{...base,imageUrl:'javascript:bad'},'INVALID_INPUT')
  const {product:p} = await run(admin,'saveProduct',base)
  assert.equal(p.imageUrl,base.imageUrl)
  assert.deepEqual(p.skus.items,[])
  assert.equal(await detail(p.id),null)
  assert.equal((await categories()).length,1)
  console.log('PASS T58–T59 public categories, Admin only and empty product isolation')

  const draft = {productId:p.id,code:'lab-128',variant:'128 GB',specs:{color:'Blue',private:'LAB'}}
  await run(staff,'saveSku',draft,'FORBIDDEN')
  await run(admin,'saveSku',{...draft,specs:[1]},'INVALID_INPUT')
  await run(admin,'saveSku',{...draft,productId:'11'},'NOT_FOUND')
  const {sku:first} = await run(admin,'saveSku',draft)
  assert.equal(first.status,'DRAFT')
  assert.equal(first.unitPrice,null)
  assert.equal(first.code,'LAB-128')
  assert.equal(await lookup(first.id),null)
  await run(admin,'saveSku',{...draft,code:'LAB-128'},'DUPLICATE_SKU')
  const edit = {...draft,id:first.id,expectedVersion:first.version,variant:'128 GB Blue'}
  await run(admin,'saveSku',{...edit,code:'new-code'},'SKU_IDENTITY_LOCKED')
  const {sku:updated} = await run(admin,'saveSku',edit)
  assert.equal(updated.version,'2')
  await run(admin,'saveSku',edit,'VERSION_CONFLICT')
  const {sku:second} = await run(admin,'saveSku',{...draft,code:'LAB-256',variant:'256 GB'})
  assert.notEqual(first.id,second.id)
  assert.equal((await categories()).length,1)
  console.log('PASS T60–T61 SKU uniqueness, immutable code, draft edit and version')

  const approve = {skuId:first.id,expectedVersion:updated.version,status:'LIVE',unitPrice:'9007199254740993'}
  await run(staff,'publishSku',approve,'FORBIDDEN')
  for (const unitPrice of [null,'0','1.5',123]) await run(admin,'publishSku',{...approve,unitPrice},'INVALID_INPUT')
  const before = await count()
  const race = await Promise.all([admin,admin].map(c=>c.post(docs.publishSku,approve)))
  const results = race.map(r=>r.data.publishSku)
  assert.deepEqual(results.map(r=>r.sku?.status ?? r.errors[0].code).sort(),['LIVE','VERSION_CONFLICT'])
  assert.equal(await count(),before+1)
  const live = await lookup(first.id)
  assert.equal(live.unitPrice,approve.unitPrice)
  assert.equal(live.available,false)
  assert.deepEqual(live.specs,{color:'Blue'})
  assert.equal(live.version,'3')
  assert.equal((await detail(p.id)).skus.items.length,1)
  assert.ok((await categories()).some(c=>c.slug==='gear-lab'))
  await run(admin,'saveSku',{...edit,expectedVersion:live.version},'STATE_DENIED')
  await run(admin,'publishSku',{...approve,expectedVersion:live.version})
  assert.equal(await count(),before+1)
  console.log('PASS T62–T63 concurrent approval, exact VND, public specs and missing stock')

  const receipt = {skuId:first.id,requestKey:randomUUID(),source:'LAB',document:randomUUID(),
    line:'1',quantity:2,reason:'Initial delivery'}
  await run(admin,'receiveStock',receipt)
  await run(admin,'receiveStock',receipt)
  assert.equal((await lookup(first.id)).available,true)
  assert.equal(Number((await audit.execute('SELECT on_hand FROM gear_calling_dev.inventory WHERE sku_id=?',[first.id]))[0][0].on_hand),2)
  await run(admin,'publishSku',{skuId:second.id,expectedVersion:second.version,status:'LIVE',unitPrice:'200000'})
  await run(admin,'saveProduct',{...base,id:p.id,name:'Renamed phone'})
  const renamed = await detail(p.id)
  assert.equal(renamed.name,'Renamed phone')
  assert.deepEqual(renamed.skus.items.map(s=>s.available),[true,false])
  for (const s of renamed.skus.items) {
    await run(admin,'publishSku',{skuId:s.id,status:'HIDDEN',expectedVersion:s.version})
    assert.equal(await lookup(s.id),null)
    if (s.id===first.id) assert.deepEqual((await detail(p.id)).skus.items.map(x=>x.id),[second.id])
  }
  assert.equal(await detail(p.id),null)
  assert.deepEqual((await categories()).map(c=>c.slug),['gear'])
  console.log('PASS T64–T65 first receipt, independent variants, rename and last SKU hidden')
}
