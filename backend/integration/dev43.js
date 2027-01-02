// BE-21 / FR-CAT-003..005. One local read-only probe. No bootstrap or member routes.
import { execFileSync } from 'node:child_process'
import { once } from 'node:events'
import { readFileSync } from 'node:fs'
import { pathToFileURL } from 'node:url'
import assert from 'node:assert/strict'
import mysql from 'mysql2/promise'
import { createApp } from '../src/app.js'
import { readOnlyShop } from '../src/catalog/mysql.js'

export async function probe(db) {
  const app = await createApp(undefined,{sqlCatalog:readOnlyShop(db)})
  const server = app.app.listen(0,'127.0.0.1')
  try {
    await once(server,'listening')
    const url = 'http://127.0.0.1:'+server.address().port
    async function run(name,variables={}) {
      const query = readFileSync(new URL('../../handoff/I7A/contracts/'+name+'.graphql',import.meta.url),'utf8')
      const res = await fetch(url+'/graphql',{method:'POST',headers:{'Content-Type':'application/json'},
        body:JSON.stringify({query,variables}),signal:AbortSignal.timeout(15000)})
      const body = await res.json()
      assert.equal(res.status,200)
      assert.equal(body.errors,undefined)
      return body.data
    }
    const ready = await fetch(url+'/ready',{signal:AbortSignal.timeout(10000)})
    assert.deepEqual(await ready.json(),{status:'ready',source:'mysql-shop'})
    const {products} = await run('ShopFirstPage')
    const [[row]] = await db.execute(`SELECT COUNT(DISTINCT p.id) AS total
      FROM gear_calling_dev.products p JOIN gear_calling_dev.skus s ON s.product_id=p.id
      WHERE p.kind='GEAR' AND s.status='LIVE' AND s.unit_price IS NOT NULL`)
    assert.equal(products.pageInfo.totalCount,Number(row.total))
    assert.equal(products.items.length,Math.min(9,Number(row.total)))
    if (!products.items.length) return 'EMPTY'
    const first = products.items[0]
    const {product} = await run('ProductDetail',{id:first.id})
    assert.deepEqual(product,first)
    const sample = product.skus.items[0]
    const {sku} = await run('SkuDetail',{id:sample.id})
    assert.deepEqual(sku,sample)
    assert.equal(sku.status,'LIVE')
    const [[actual]] = await db.execute(`SELECT s.unit_price,COALESCE(i.on_hand,0)>0 AS available
      FROM gear_calling_dev.skus s LEFT JOIN gear_calling_dev.inventory i ON i.sku_id=s.id
      WHERE s.product_id=? AND s.id=?`,[first.id,sku.id])
    assert.equal(sku.unitPrice,String(actual.unit_price))
    assert.equal(sku.available,Number(actual.available)===1)
    return 'OK'
  } finally {
    server.close()
    await app.stop()
  }
}

export async function verifyTarget(db) {
  const [[s]] = await db.query(`SELECT VERSION() AS v,CURRENT_USER() AS account,DATABASE() AS db_name,
    @@port AS port,@@global.read_only AS ro,@@global.super_read_only AS sro,@@global.event_scheduler AS scheduler`)
  const [[tls]] = await db.query("SHOW SESSION STATUS LIKE 'Ssl_cipher'")
  if (!tls?.Value || s.v!=='8.0.46' || s.account!=='gear_dev@%' || s.db_name!=='gear_calling_dev' ||
      Number(s.port)!==3306 || Number(s.ro)!==1 || Number(s.sro)!==1 || s.scheduler!=='OFF') {
    throw new Error('TARGET_MISMATCH')
  }
}

async function main() {
  let db,stage='Docker mapping or CA'
  try {
    const container = 'gear-calling-mysql-dev43'
    const docker = (...args)=>execFileSync('docker',args,{encoding:'utf8',timeout:10000,stdio:['ignore','pipe','pipe']}).trim()
    if (docker('port',container,'3306/tcp')!=='127.0.0.1:3309') throw new Error()
    const ca = docker('exec',container,'cat','/var/lib/mysql/ca.pem')
    stage='credential input'
    if (process.stdin.isTTY) throw new Error()
    const password = readFileSync(0,'utf8').replace(/\r?\n$/,'')
    if (!password || /[\r\n]/.test(password)) throw new Error()
    stage='TLS or login'
    db = await mysql.createConnection({host:'127.0.0.1',port:3309,user:'gear_dev',password,
      database:'gear_calling_dev',ssl:{ca,rejectUnauthorized:true},supportBigNumbers:true,
      bigNumberStrings:true,connectTimeout:5000})
    stage='Dev43 identity or read-only flags'
    await verifyTarget(db)
    await db.query('START TRANSACTION READ ONLY')
    stage='Shop SQL and GraphQL'
    const result = await probe(db)
    if (result==='EMPTY') {
      console.log('PASS connection and empty listing | BLOCKED product and SKU: no eligible GEAR products')
      process.exitCode=2
    } else console.log('PASS Dev43 read-only | listing count, sample product, SKU, price and availability')
  } catch (error) {
    console.error(error.code==='ERR_ASSERTION'?'FAIL':'BLOCKED',stage,error.code??'CHECK_REQUIRED')
    process.exitCode=1
  } finally {
    if (db) {
      try { await db.rollback() } finally { await db.end() }
    }
  }
}
if (process.argv[1] && import.meta.url===pathToFileURL(process.argv[1]).href) {
  main().catch(()=>{ console.error('BLOCKED cleanup'); process.exitCode=1 })
}
