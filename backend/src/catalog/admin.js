import { randomUUID } from 'node:crypto'
import { mutation, fail } from '../member/payload.js'

function id(value) {
  if (typeof value!=='string' || !/^[1-9]\d{0,19}$/.test(value) || BigInt(value)>18446744073709551615n) {
    fail('INVALID_INPUT')
  }
  return value
}

function label(value,limit) {
  const text = value.trim()
  if (!text || [...text].length>limit || /[\x00-\x1f\x7f]/.test(text)) fail('INVALID_INPUT')
  return text
}

function imageUrl(value) {
  if (value==null) return null
  const text = label(value,700)
  const url = URL.parse(text)
  if (url?.protocol!=='https:' || url.username || url.password) fail('INVALID_INPUT','imageUrl')
  return text
}

function snapshot(rows) {
  const head = rows[0]
  if (head?.problem) fail(head.problem)
  const product = {
    id:String(head.product_id),name:head.product_name,imageUrl:head.image_url,
    category:{id:String(head.category_id),name:head.category_name,slug:head.category_slug},
    brand:head.brand_id==null ? null : {id:String(head.brand_id),name:head.brand_name},
    skus:rows.filter(r=>r.sku_id!=null).map(r=>({
      id:String(r.sku_id),code:r.code,variant:r.variant,specs:r.specs,version:String(r.version),
      unitPrice:r.unit_price==null ? null : String(r.unit_price),status:r.status,available:Number(r.available)===1
    }))
  }
  return product
}

export function catalogAdmin(pools,call,session) {
  function token() {
    const sid = session()
    if (sid?.length!==32) fail('UNAUTHENTICATED')
    return sid
  }
  async function edit(mode,{product=null,category=null,brand=null,name=null,image=null,slug=null,
    sku=null,version=null,code=null,variant=null,specs=null}) {
    const rows = await call('catalogEdit','CALL gear_service.catalog_edit(?,?,?,?,?,?,?,?,?,?,?,?,?)',
      [token(),mode,product,category,brand,name,image,slug,sku,version,code,variant,specs])
    return snapshot(rows)
  }
  async function categories() {
    const [rows] = await pools.categories.query('SELECT id,slug,name FROM gear_read_lab.public_categories ORDER BY name,id')
    return rows
  }
  async function saveProduct(input) {
    const product = await edit('PRODUCT',{
      product:input.id==null ? null : id(input.id),category:id(input.categoryId),
      brand:input.brandId==null ? null : id(input.brandId),name:label(input.name,255),
      image:imageUrl(input.imageUrl),slug:input.id==null ? 'gear-'+randomUUID() : null
    })
    return {product}
  }
  async function saveSku(input) {
    if ((input.id==null)!==(input.expectedVersion==null)) fail('INVALID_INPUT','expectedVersion')
    if (!input.specs || typeof input.specs!=='object' || Array.isArray(input.specs)) fail('INVALID_INPUT','specs')
    const code = label(input.code,96).toUpperCase()
    if (!/^[A-Z0-9][A-Z0-9._-]{0,95}$/.test(code)) fail('INVALID_INPUT','code')
    const product = await edit('SKU',{
      product:id(input.productId),sku:input.id==null ? null : id(input.id),
      version:input.id==null ? null : id(input.expectedVersion),code,
      variant:label(input.variant,180),specs:JSON.stringify(input.specs)
    })
    const sku = product.skus.find(s=>s.code===code)
    if (!sku) throw new Error('Missing saved SKU')
    return {sku:{...sku,product}}
  }
  async function publishSku({skuId,expectedVersion,status,unitPrice}) {
    const [row] = await call('catalogEdit','CALL gear_service.catalog_status(?,?,?,?,?)',
      [token(),id(skuId),id(expectedVersion),status,unitPrice==null ? null : price(unitPrice)])
    const result = Object.values(row)[0]
    if (result==='DENIED') fail('FORBIDDEN')
    if (result==='INVALID') fail('INVALID_INPUT')
    if (result==='STALE_SKU') fail('VERSION_CONFLICT')
    if (result==='STATE_DENIED') fail(result)
    if (result!=='UNCHANGED' && !/^CHANGED\/[1-9]\d*$/.test(result)) throw new Error('Unexpected SKU result')
    const product = await edit('READ_SKU',{sku:skuId})
    const sku = product.skus.find(s=>s.id===skuId)
    if (!sku) throw new Error('Missing published SKU')
    return {sku:{...sku,product}}
  }
  return {categories,saveProduct,saveSku,publishSku}
}

function price(value) {
  if (typeof value!=='string' || !/^[1-9]\d{0,17}$/.test(value)) fail('INVALID_INPUT','unitPrice')
  return value
}

export const catalogWrites = {
  saveProduct:mutation((ctx,input)=>ctx.catalogAdmin.saveProduct(input)),
  saveSku:mutation((ctx,input)=>ctx.catalogAdmin.saveSku(input)),
  publishSku:mutation((ctx,input)=>ctx.catalogAdmin.publishSku(input))
}
