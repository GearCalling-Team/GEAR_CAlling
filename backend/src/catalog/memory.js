// Synthetic inventory for local development. Only the service projects public fields.
export function demoProducts() {
  const gear = Array.from({ length: 10 }, (_, i) => ({
    id: String(i + 1),
    kind: 'GEAR',
    name: 'GEAR Demo ' + (i + 1),
    category: { id: '1', slug: 'demo', name: 'Demo' },
    brand: { id: '2', name: 'Gear Lab' },
    createdAt: Date.UTC(2026, 11, 20 - i),
    skus: [{
      id: String(101 + i), code: 'DEMO-' + (101 + i), status: 'LIVE',
      unitPrice: String(100000 + 5000 * i), onHand: i === 1 ? 0 : 5,
      cost: '75000', version: '1', variant: 'Standard', specs: { color: 'black' }
    }]
  }))
  const row = gear[0]
  const variant = (id, props) => ({ ...row.skus[0], id, code: 'DEMO-' + id, ...props })
  row.skus.push(variant('111', { status: 'HIDDEN' }))
  return [
    { ...row, id: '11', skus: [variant('112', { status: 'DRAFT' })] },
    { ...row, id: '12', skus: [variant('113', { status: 'HIDDEN' })] },
    { ...row, id: '13', skus: [variant('114', { unitPrice: null })] },
    { ...row, id: '14', kind: 'FOOD', skus: [variant('115', {})] },
    ...gear
  ]
}

export function memoryCatalog(rows = demoProducts()) {
  return { async listProducts() { return rows } }
}
