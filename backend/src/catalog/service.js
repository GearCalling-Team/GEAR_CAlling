export class InvalidInput extends Error {}

export function amount(value) {
  if (typeof value !== 'string' || !/^(0|[1-9][0-9]{0,17})$/.test(value)) {
    throw new InvalidInput('Money must be an integer VND string')
  }
  return BigInt(value)
}

export function paginate(items, page) {
  const { number = 1, size = 12 } = page ?? {}
  if (number < 1 || size < 1 || size > 100) throw new InvalidInput('Invalid page')
  const offset = (number - 1) * size
  return {
    items: items.slice(offset, offset + size),
    pageInfo: {
      page: number, pageSize: size, totalCount: items.length,
      totalPages: Math.ceil(items.length / size),
      hasNextPage: offset + size < items.length, hasPreviousPage: number > 1
    }
  }
}

function visibleProducts(rows, filter = {}) {
  const search = filter.search?.trim().toLowerCase()
  const min = filter.minPrice == null ? null : amount(filter.minPrice)
  const max = filter.maxPrice == null ? null : amount(filter.maxPrice)
  if (min != null && max != null && min > max) throw new InvalidInput('Invalid price range')

  const result = []
  for (const item of rows) {
    if (item.kind !== 'GEAR') continue
    if (search && !item.name.toLowerCase().includes(search)) continue
    if (filter.categoryId != null && filter.categoryId !== item.category.id) continue
    if (filter.brandId != null && filter.brandId !== item.brand?.id) continue

    const skus = []
    for (const sku of item.skus) {
      if (sku.status !== 'LIVE' || sku.unitPrice == null) continue
      const price = amount(sku.unitPrice)
      if ((min != null && price < min) || (max != null && price > max)) continue
      const available = sku.onHand > 0
      if (filter.inStock != null && available !== filter.inStock) continue
      // Never pass the storage object through the JSON scalar.
      skus.push({
        id: sku.id, code: sku.code, status: sku.status, variant: sku.variant,
        unitPrice: sku.unitPrice, version: sku.version, available,
        specs: typeof sku.specs?.color === 'string' ? { color: sku.specs.color } : {}
      })
    }
    if (skus.length) {
      result.push({
        id: item.id, name: item.name, brand: item.brand, category: item.category,
        imageUrl: item.imageUrl, createdAt: item.createdAt, skus
      })
    }
  }
  return result
}

function sortBy(order) {
  const lowest = p => p.skus.reduce((min, s) => BigInt(s.unitPrice) < min
    ? BigInt(s.unitPrice) : min, BigInt(p.skus[0].unitPrice))
  return (a, b) => {
    let delta
    switch (order) {
      case 'NAME_ASC': delta = a.name.localeCompare(b.name, 'vi'); break
      case 'PRICE_ASC':
      case 'PRICE_DESC': {
        const difference = lowest(a) - lowest(b)
        const sign = difference < 0n ? -1 : difference > 0n ? 1 : 0
        delta = order === 'PRICE_ASC' ? sign : -sign
        break
      }
      default: delta = b.createdAt - a.createdAt
    }
    return delta || a.id.localeCompare(b.id)
  }
}

// One service per request. A SQL implementation can replace the fixture repository later.
export function catalogService(repository) {
  let snapshot
  const load = () => snapshot ??= repository.listProducts()
  return {
    async products({ page, filter }) {
      const products = visibleProducts(await load(), filter ?? {})
      return paginate(products.sort(sortBy(filter?.sort)), page)
    },
    async product(id) {
      return visibleProducts(await load()).find(p => p.id === id) ?? null
    },
    async cartQuote(id) {
      const rows = await load()
      const sku = rows.filter(row => row.kind === 'GEAR')
        .flatMap(row => row.skus).find(item => item.id === id)
      if (!sku || sku.status !== 'LIVE' || sku.unitPrice == null) return null
      return { unitPrice: sku.unitPrice, onHand: sku.onHand }
    },
    async sku(id) {
      for (const product of visibleProducts(await load())) {
        const sku = product.skus.find(s => s.id === id)
        if (sku) return { ...sku, product }
      }
      return null
    }
  }
}
