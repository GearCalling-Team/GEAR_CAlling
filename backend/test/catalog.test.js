import assert from 'node:assert/strict'
import test from 'node:test'
import { memoryCatalog, demoProducts } from '../src/catalog/memory.js'
import { client, contract } from '../test-support/client.js'

test('T01 · API-CAT-007 · ShopFirstPage filters visibility before counting', async t => {
  const { run, post } = await client(t)
  const { products } = await run('ShopFirstPage')
  assert.deepEqual(products.pageInfo, {
    page: 1, pageSize: 9, totalCount: 10, totalPages: 2, hasNextPage: true
  })
  assert.deepEqual(products.items.map(p => p.id), ['1','2','3','4','5','6','7','8','9'])
  for (const product of products.items) {
    assert.equal(product.skus.items.length, 1)
    const [sku] = product.skus.items
    assert.equal(sku.status, 'LIVE')
    assert.equal(sku.id, String(Number(product.id) + 100))
    assert.equal(typeof sku.unitPrice, 'string')
  }
  const bad = await post('{ sku(id:"101") { cost onHand } }')
  assert.equal(bad.body.errors[0].extensions.code, 'GRAPHQL_VALIDATION_FAILED')
  assert.equal(bad.body.data, undefined)
})

test('T02 · API-CAT-007 · pages 9/12, no duplicate products, separate SKU page', async t => {
  const rows = demoProducts()
  const first = rows.find(p => p.id === '1')
  first.skus.push({ ...first.skus[0], id: '201', code: 'DEMO-201', variant: 'Plus' })
  const { run, read } = await client(t, memoryCatalog(rows))
  const page1 = (await run('ShopFirstPage')).products
  const page2 = (await read('{ products(page:{number:2,size:9}) { items {id} } }')).products
  const all = (await read('{ products(page:{size:12}) { items {id} } }')).products
  assert.equal(page2.items.length, 1)
  assert.equal(all.items.length, 10)
  assert.equal(new Set(all.items.map(p => p.id)).size, 10)
  assert.deepEqual([...page1.items, ...page2.items].map(p => p.id), all.items.map(p => p.id))
  const { product } = await read('{ product(id:"1") { skus(page:{number:2,size:1}) {items{id} pageInfo{totalCount}} } }')
  assert.deepEqual(product.skus, { items: [{ id:'201' }], pageInfo: { totalCount: 2 } })
})

test('T03 · API-CAT-008 · product matches listing, no hidden, draft, unpriced or FOOD', async t => {
  const { run } = await client(t)
  const page = (await run('ShopFirstPage')).products
  assert.deepEqual((await run('ProductDetail', { id: '1' })).product, page.items[0])
  for (const id of ['999', '11', '12', '13', '14', '101']) {
    assert.equal((await run('ProductDetail', { id })).product, null)
  }
})

test('T04 · API-CAT-009 · invalid variables stop before repository, zero stock remains visible', async t => {
  let calls = 0
  const { post, run } = await client(t, { async listProducts() { calls++; return demoProducts() } })
  const bad = await post(contract('SkuDetail'), {}, 'SkuDetail')
  assert.equal(bad.body.errors[0].extensions.code, 'BAD_USER_INPUT')
  assert.equal(calls, 0)
  assert.equal((await run('SkuDetail', { id: '102' })).sku.available, false)
  for (const id of ['111','112','113','114','115','999']) {
    assert.equal((await run('SkuDetail', { id })).sku, null)
  }
  assert.ok(calls > 0)
})

test('FR-CAT-003 · combined filters, exact prices and public projection', async t => {
  const rows = demoProducts()
  const sku = rows.find(p => p.id === '1').skus[0]
  sku.unitPrice = '990000000000000001'
  sku.specs.cost = 'internal'
  const { read, post } = await client(t, memoryCatalog(rows))
  const query = 'query Find($f: ProductFilter) { products(filter:$f) {items {id skus {items {specs unitPrice product {id}}}}}}'
  const f = { search:'demo 1', categoryId:'1', brandId:'2', inStock:true,
    minPrice: sku.unitPrice, maxPrice:sku.unitPrice }
  const { products } = await read(query, { f })
  assert.deepEqual(products.items, [{id:'1', skus:{items:[{
    specs:{ color:'black' }, unitPrice:sku.unitPrice, product:{id:'1'}
  }]}}])
  f.maxPrice = '990000000000000000'
  assert.equal((await post(query, { f })).body.errors[0].extensions.code, 'INVALID_INPUT')
  const bad = await post('{ products(page:{number:0}) { pageInfo {page} } }')
  assert.equal(bad.body.errors[0].extensions.code, 'INVALID_INPUT')
})

test('BE-01 · local health and readiness, POST only, undeclared scope rejected', async t => {
  const { base, post } = await client(t)
  assert.deepEqual(await (await fetch(base + '/health')).json(), {status:'ok'})
  assert.deepEqual(await (await fetch(base + '/ready')).json(), {status:'ready',source:'memory'})
  assert.equal((await fetch(base + '/graphql')).status, 405)
  const headers = { Origin: 'http://localhost:5173' }
  const preflight = await fetch(base + '/graphql', { method:'OPTIONS', headers })
  assert.equal(preflight.status, 204)
  assert.equal(preflight.headers.get('access-control-allow-origin'), headers.Origin)
  const denied = await fetch(base + '/graphql', { method:'OPTIONS', headers:{Origin:'https://other.example'} })
  assert.equal(denied.status, 403)
  for (const query of ['{ categories { id } }', 'mutation { startGame(roomId:"1") { __typename } }']) {
    const { body } = await post(query)
    assert.ok(body.errors?.length)
    assert.equal(body.data ?? null, null)
  }
})

test('FR-CAT-003 · price order, stock and empty pages', async t => {
  const { read } = await client(t)
  const query = 'query List($filter:ProductFilter){products(filter:$filter){items{id} pageInfo{totalCount hasNextPage}}}'
  const list = async filter => (await read(query, { filter })).products
  const sorted = await list({ sort: 'PRICE_DESC', inStock: true })
  assert.deepEqual(sorted.items.map(p => p.id), ['10','9','8','7','6','5','4','3','1'])
  assert.deepEqual((await list({ inStock:false })).items, [{ id: '2' }])
  assert.deepEqual(await list({ categoryId: 'missing' }), {
    items: [], pageInfo: {totalCount:0, hasNextPage:false}
  })
})

test('FR-CAT-003 · empty JSON returns 400 and the next local check succeeds', async t => {
  const { base } = await client(t)
  const response = await fetch(base + '/graphql', {
    method: 'POST', headers: { 'Content-Type': 'application/json' }, body: '{}'
  })
  assert.equal(response.status, 400)
  assert.equal((await response.json()).errors[0].extensions.code, 'BAD_REQUEST')
  const { checkShop } = await import('../src/check-shop.js')
  await checkShop(base)
})

test('A1 D1 · FR-CAT-003/004 · duplicate names keep distinct IDs across pages', async t => {
  const rows = demoProducts()
  for (const p of rows.filter(p => ['1','2'].includes(p.id))) p.name = 'Bàn phím'
  const { read } = await client(t, memoryCatalog(rows.reverse()))
  const query = `query Find($n:Int!) {
    products(filter:{search:" BÀN PHÍM ", sort:NAME_ASC}, page:{number:$n,size:1}) {
      items { id } pageInfo { totalCount }
    }
  }`
  for (const n of [1, 2]) {
    const { products } = await read(query, { n })
    assert.deepEqual(products, { items: [{ id: String(n) }], pageInfo: { totalCount: 2 } })
    const { product } = await read('query Detail($id:ID!){product(id:$id){id name}}', { id: products.items[0].id })
    assert.deepEqual(product, { id: String(n), name: 'Bàn phím' })
  }
})

test('A1 D3 · FR-CAT-002/003/004 · zero price is distinct from missing price', async t => {
  const rows = demoProducts()
  rows.find(p => p.id === '1').skus[0].unitPrice = '0'
  const { read } = await client(t, memoryCatalog(rows))
  const result = await read(`{
    products(filter:{minPrice:"0",maxPrice:"0"}) { items { id } pageInfo { totalCount } }
    free:sku(id:"101"){unitPrice available}
    missing:sku(id:"114"){unitPrice}
  }`)
  assert.deepEqual(result, {
    products: { items: [{ id:'1' }], pageInfo: { totalCount:1 } },
    free: { unitPrice:'0', available:true }, missing:null
  })
})

test('A1 D3 · FR-CAT-005 · unknown inventory and hidden SKU never promise stock', async t => {
  const rows = demoProducts()
  const first = rows.find(p => p.id === '1')
  first.skus[0].onHand = null
  const { read } = await client(t, memoryCatalog(rows))
  const result = await read(`{
    sku(id:"101"){available}
    products(filter:{inStock:true}){ items {id} }
    product(id:"1"){ skus { items { id available } } }
  }`)
  assert.equal(result.sku.available, false)
  assert.equal(result.products.items.some(p => p.id === '1'), false)
  assert.deepEqual(result.product.skus.items, [{id:'101',available:false}])
})
