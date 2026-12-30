import { readFileSync } from 'node:fs'

export async function checkShop(base) {
  async function request(path, options) {
    const response = await fetch(base + path, {
      ...options, redirect: 'error', signal: AbortSignal.timeout(10000)
    })
    if (!response.ok) throw new Error(path + ' HTTP ' + response.status)
    return response.json()
  }
  const health = await request('/health')
  const ready = await request('/ready')
  if (health.status !== 'ok' || ready.status !== 'ready' || ready.source !== 'memory') {
    throw new Error('Expected the local memory backend at ' + base)
  }
  const query = readFileSync(new URL('../../handoff/I7A/contracts/ShopFirstPage.graphql', import.meta.url), 'utf8')
  const result = await request('/graphql', {
    method: 'POST',
    headers: { 'Content-Type': 'application/json' },
    body: JSON.stringify({ operationName: 'ShopFirstPage', query, variables: {} })
  })
  const products = result.data?.products
  const page = products?.pageInfo
  if (result.errors || !Array.isArray(products?.items) || products.items.length !== 9 ||
      page?.page !== 1 || page.pageSize !== 9 || page.totalCount !== 10 ||
      page.totalPages !== 2 || page.hasNextPage !== true) {
    throw new Error('Unexpected ShopFirstPage result. Check the BE-01 fixtures.')
  }
  console.table(products.items.map(({ id, name }) => ({ id, name })))
  console.log('PASS /health + /ready (memory) + ShopFirstPage | 9/10 products | page 1/2')
}
