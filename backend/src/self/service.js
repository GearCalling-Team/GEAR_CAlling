export class Unauthenticated extends Error {}

// One instance per HTTP request. Sibling GraphQL fields share the same identity.
export function selfService(repository, session) {
  let pending
  async function owner() {
    if (session === 'guest') return null
    pending ??= repository.accountFor(session)
    const account = await pending
    if (!account) throw new Unauthenticated()
    return account
  }
  return {
    me: owner,
    async myCart() {
      const account = await owner()
      if (!account) throw new Unauthenticated()
      const cart = await repository.cartFor(account.id)
      if (!cart) return null
      return projectCart(cart, account)
    }
  }
}

export function projectCart(cart, account) {
  let subtotal = 0n
  const lines = cart.lines.map(line => {
    subtotal += BigInt(line.quantity) * BigInt(line.seenPrice)
    return {
      id: line.id, skuId: line.skuId, quantity: line.quantity, seenPrice: String(line.seenPrice),
      addedBy: { id: line.addedBy, displayName: line.addedBy === account.id ? account.displayName : null }
    }
  })
  return { id: cart.id, version: String(cart.version), lines, subtotal: String(subtotal) }
}
