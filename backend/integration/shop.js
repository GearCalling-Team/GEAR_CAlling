import { strict as assert } from 'node:assert'
import { readFileSync } from 'node:fs'
import { once } from 'node:events'
import mysql from 'mysql2/promise'
import { createApp } from '../src/app.js'
import { mysqlCatalog } from '../src/catalog/mysql.js'

const read = path => readFileSync(new URL(path, import.meta.url), 'utf8')
const lab = '../../database/lab/I5C/'
const core = read(lab + 'base/core.sql')
const view = read(lab + 'modules/install/candidate.sql').match(/VIEW shop_live AS[\s\S]+?;/)?.[0]
const fixture = read('./shop.sql')

// Bootstrap is for a newly created disposable server only. No DROP or shared login.
export function bootstrap(password) {
  assert.match(password, /^[0-9a-f]{64}$/)
  assert.ok(view)
  return `CREATE DATABASE gear_calling_dev CHARACTER SET utf8mb4;
USE gear_calling_dev;
${core}
${fixture}
CREATE DATABASE gear_read_lab CHARACTER SET utf8mb4;
USE gear_read_lab;
CREATE USER 'gear_view_owner'@'localhost' ACCOUNT LOCK;
GRANT SELECT (id,category_id,brand_id,name,image_url,kind) ON gear_calling_dev.products TO 'gear_view_owner'@'localhost';
GRANT SELECT (id,product_id,status,unit_price,variant,code,specs,version) ON gear_calling_dev.skus TO 'gear_view_owner'@'localhost';
GRANT SELECT (id,slug,name) ON gear_calling_dev.categories TO 'gear_view_owner'@'localhost';
GRANT SELECT (id,name) ON gear_calling_dev.brands TO 'gear_view_owner'@'localhost';
GRANT SELECT (sku_id,on_hand) ON gear_calling_dev.inventory TO 'gear_view_owner'@'localhost';
CREATE DEFINER='gear_view_owner'@'localhost' SQL SECURITY DEFINER ${view}
CREATE USER 'gear_shop_test'@'%' IDENTIFIED BY '${password}';
GRANT SELECT ON gear_read_lab.shop_live TO 'gear_shop_test'@'%';`
}

export async function verifyShop(port, password, ca) {
  assert.ok(Number.isInteger(port) && port >= 1024 && port <= 65535 && ![3306,3308,3309].includes(port))
  assert.match(ca, /BEGIN CERTIFICATE/)
  const pool = mysql.createPool({
    host: '127.0.0.1', port, ssl: { ca, rejectUnauthorized: true }, user: 'gear_shop_test', password, database: 'gear_read_lab',
    supportBigNumbers: true, bigNumberStrings: true, connectionLimit: 2, connectTimeout: 5000
  })
  let server, stop
  let closed = false
  try {
    const [tls] = await pool.query("SHOW SESSION STATUS LIKE 'Ssl_cipher'")
    assert.ok(tls[0].Value)
    const [rows] = await pool.execute('SELECT VERSION() v, COUNT(DISTINCT product_id) n, COUNT(*) skus FROM shop_live')
    assert.match(rows[0].v, /^8\.0\.46\b/)
    assert.equal(Number(rows[0].n),10)
    assert.equal(Number(rows[0].skus),11)
    await assert.rejects(pool.execute('SELECT id FROM gear_calling_dev.products LIMIT 0'), { errno:1142 })
    await assert.rejects(pool.query('UPDATE gear_calling_dev.inventory SET on_hand=0 WHERE FALSE'), { errno:1142 })
    console.log('PASS MySQL 8.0.46 | shop_live 10 products, 11 SKUs | base access denied')
    const app = await createApp(undefined, { sqlCatalog:mysqlCatalog(pool) })
    stop = app.stop
    server = app.app.listen(0, '127.0.0.1')
    await once(server,'listening')
    const url = 'http://127.0.0.1:' + server.address().port
    async function post(query, variables = {}) {
      const res = await fetch(url + '/graphql', {
        method:'POST', headers:{'Content-Type':'application/json'},
        body:JSON.stringify({ query, variables }), signal:AbortSignal.timeout(10000)
      })
      return res.json()
    }
    async function query(doc, vars) {
      const body = await post(doc, vars)
      assert.equal(body.errors, undefined)
      return body.data
    }
    const run = (name, vars) => query(read('../../handoff/I7A/contracts/' + name + '.graphql'), vars)
    assert.deepEqual(await (await fetch(url+'/ready')).json(),{ status:'ready', source:'mysql-shop' })
    const { products } = await run('ShopFirstPage')
    assert.equal(products.items.length,9)
    assert.equal(products.pageInfo.totalCount,10)
    assert.equal(products.pageInfo.hasNextPage,true)
    assert.equal(products.items[0].name,'Shop SQL 10')
    assert.equal(products.items[0].skus.items[0].unitPrice,'9007199254740993')
    const second = await query('{ products(page:{number:2,size:9}) { items {id} pageInfo {hasNextPage} } }')
    assert.deepEqual(second.products, {items:[{id:'1'}],pageInfo:{hasNextPage:false}})
    const { product } = await run('ProductDetail',{id:'1'})
    assert.deepEqual(product.skus.items.map(s=>s.id),['101','201'])
    assert.equal((await run('SkuDetail',{id:'102'})).sku.available,false)
    for (const id of ['111','112','202','999']) assert.equal((await run('SkuDetail',{id})).sku,null)
    const filtered = await query(`{products(filter:{minPrice:"0",maxPrice:"0",inStock:true}){items{id skus{items{id}}}}
      sku(id:"101"){specs product{id}} productsEmpty:products(page:{number:4,size:9}){items{id} pageInfo{totalCount}}}`)
    assert.deepEqual(filtered.products.items,[{id:'1',skus:{items:[{id:'201'}]}}])
    assert.deepEqual(filtered.sku,{specs:{color:'blue'},product:{id:'1'}})
    assert.deepEqual(filtered.productsEmpty,{items:[],pageInfo:{totalCount:10}})
    assert.ok((await post('{me{id}}')).errors)
    assert.ok((await post('mutation{ensureMyCart{cart{id}}}')).errors)
    console.log('PASS GraphQL products/product/sku | paging, prices, visibility, stock and scope')
    await pool.end()
    closed = true
    assert.equal((await fetch(url+'/ready')).status,503)
    const offline = await post('{product(id:"1"){id}}')
    assert.equal(offline.data.product,null)
    assert.equal(offline.errors[0].extensions.code,'INTERNAL_SERVER_ERROR')
    console.log('PASS closed pool | readiness 503, no memory fallback')
  } finally {
    if (server) await new Promise(resolve => server.close(resolve))
    if (stop) await stop()
    if (!closed) await pool.end()
  }
}
