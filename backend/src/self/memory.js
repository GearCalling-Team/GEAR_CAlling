// Synthetic data only. Profiles are chosen by the server, never by GraphQL input.
export function memorySelf(scenario = 'member') {
  const accounts = new Map([
    ['A', { id: '21', displayName: 'Demo Member', email: 'a@example.invalid', roles: ['MEMBER'] }],
    ['B', { id: '22', displayName: 'Demo B', email: 'b@example.invalid', roles: ['MEMBER'] }]
  ])
  const carts = new Map([
    ['22', { id: '32', version: '1', lines: [] }]
  ])
  if (scenario !== 'no-cart') {
    carts.set('21', { id: '31', version: '1', lines: [
      { id: '41', skuId: '101', quantity: 2, seenPrice: '50000', addedBy: '21' }
    ] })
  }
  return {
    accounts, carts,
    async accountFor(session) { return accounts.get(session) },
    async cartFor(ownerId) { return carts.get(ownerId) ?? null }
  }
}

export function demoOptions(profile = 'guest') {
  if (!['guest', 'A', 'B', 'no-cart', 'invalid', 'expired', 'revoked', 'locked'].includes(profile)) {
    throw new Error('Unknown local session profile')
  }
  return {
    self: memorySelf(profile),
    sessionFor: () => profile === 'no-cart' ? 'A' : profile
  }
}
