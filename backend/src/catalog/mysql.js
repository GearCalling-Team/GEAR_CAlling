import { readFileSync } from 'node:fs'
import { amount, InvalidInput, paginate } from './service.js'

// Reuse the I5C paged query, including the count row returned on an empty page.
const sql = readFileSync(new URL('../../../database/lab/I5C/modules/contract/queries.sql', import.meta.url), 'utf8')
const listing = sql.match(/WITH args AS \([\s\S]+?;/)?.[0]
if (!listing) throw new Error('I5C Shop query missing')

function validId(id) {
  return /^[1-9]\d{0,19}$/.test(id) && BigInt(id) <= 18446744073709551615n
}

function group(rows) {
  const products = new Map()
  for (const row of rows) {
    if (row.product_id == null) continue
    const id = String(row.product_id)
    if (!products.has(id)) products.set(id, {
      id, name: row.product_name, imageUrl: row.image_url,
      category: { id: String(row.category_id), slug: row.category_slug, name: row.category_name },
      brand: row.brand_id == null ? null : { id: String(row.brand_id), name: row.brand_name },
      skus: []
    })
    products.get(id).skus.push({
      id: String(row.sku_id), code: row.code, status: row.status, variant: row.variant,
      version: String(row.sku_version), unitPrice: String(row.unit_price),
      available: Number(row.available) === 1,
      specs: typeof row.specs?.color === 'string' ? { color: row.specs.color } : {}
    })
  }
  return [...products.values()]
}

export function mysqlCatalog(pool, food=false) {
  const view = food ? 'gear_read_lab.food_live' : 'gear_read_lab.shop_live'
  const query = listing.replaceAll('gear_read_lab.shop_live',view)
  async function product(id) {
    if (!validId(id)) return null
    const [rows] = await pool.execute(
      `SELECT * FROM ${view} WHERE product_id=CAST(? AS UNSIGNED) ORDER BY sku_id`, [id])
    return group(rows)[0] ?? null
  }
  return {
    async check() {
      await pool.execute(`SELECT product_id FROM ${view} LIMIT 1`)
    },
    async products({ filter, page }) {
      const f = filter ?? {}
      const { pageInfo } = paginate([], page)
      const { page: number, pageSize: size } = pageInfo
      const min = f.minPrice == null ? null : amount(f.minPrice)
      const max = f.maxPrice == null ? null : amount(f.maxPrice)
      if (min != null && max != null && min > max) throw new InvalidInput('Invalid price range')
      if ([f.categoryId, f.brandId].some(id => id != null && !validId(id))) return { items: [], pageInfo }
      const [rows] = await pool.execute(query, [
        f.search?.trim() || null, f.categoryId ?? null, f.brandId ?? null,
        f.minPrice ?? null, f.maxPrice ?? null, f.inStock == null ? null : Number(f.inStock),
        f.sort ?? 'NEWEST', size, (number - 1) * size
      ])
      const totalCount = Number(rows[0].total_count)
      return { items: group(rows), pageInfo: {
        ...pageInfo, totalCount, totalPages: Math.ceil(totalCount / size), hasNextPage: number * size < totalCount
      } }
    },
    product,
    async sku(id) {
      if (!validId(id)) return null
      const [rows] = await pool.execute(
        `SELECT * FROM ${view} WHERE product_id=(SELECT product_id FROM ${view} WHERE sku_id=CAST(? AS UNSIGNED)) ORDER BY sku_id`, [id])
      const item = group(rows)[0]
      const sku = item?.skus.find(s => s.id === id)
      return sku ? { ...sku, product: item } : null
    }
  }
}
