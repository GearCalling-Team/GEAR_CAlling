import { fail } from './payload.js'
import { projectCart } from '../self/service.js'

const money = /^(0|[1-9][0-9]{0,17})$/

export function personalCarts(repository) {
  let nextCart = 100
  let nextLine = 100

  function owner(identity) {
    const account = repository.accounts.get(identity.session())
    if (!account) fail('UNAUTHENTICATED')
    return account
  }

  function checked(account, input) {
    const cart = repository.carts.get(account.id)
    if (!cart || cart.id !== input.cartId || input.expectedRoomVersion != null) fail('FORBIDDEN')
    if (cart.version !== input.expectedCartVersion) fail('VERSION_CONFLICT', 'expectedCartVersion')
    return cart
  }

  function commit(account, cart, lines) {
    const updated = { ...cart, version: String(BigInt(cart.version) + 1n), lines }
    const view = projectCart(updated, account)
    if (!money.test(view.subtotal)) fail('INVALID_INPUT', 'quantity')
    repository.carts.set(account.id, updated)
    return view
  }

  return {
    ensure({ identity }) {
      const account = owner(identity)
      if (!repository.carts.has(account.id)) {
        repository.carts.set(account.id, { id: String(nextCart++), version: '1', lines: [] })
      }
      return projectCart(repository.carts.get(account.id), account)
    },

    async set({ identity, catalog }, input) {
      const account = owner(identity)
      checked(account, input)
      const { skuId, quantity, expectedUnitPrice } = input
      if (quantity < 0) fail('INVALID_INPUT', 'quantity')
      const validPrice = typeof expectedUnitPrice === 'string' && money.test(expectedUnitPrice)
      if (quantity === 0 ? expectedUnitPrice != null : !validPrice) {
        fail('INVALID_INPUT', 'expectedUnitPrice')
      }
      const quote = quantity ? await catalog.cartQuote(skuId) : null
      // Recheck after async work. No await between compare and commit in this adapter.
      if (owner(identity).id !== account.id) fail('UNAUTHENTICATED')
      const cart = checked(account, input)
      const prior = cart.lines.find(line => line.skuId === skuId)
      if (prior && prior.addedBy !== account.id) fail('FORBIDDEN')
      if (!quantity) {
        if (!prior) return projectCart(cart, account)
        return commit(account, cart, cart.lines.filter(line => line !== prior))
      }
      if (!quote) fail('NOT_FOUND', 'skuId')
      if (quote.unitPrice !== expectedUnitPrice) {
        fail('PRICE_CHANGED', 'expectedUnitPrice', { currentUnitPrice: quote.unitPrice })
      }
      if (!Number.isSafeInteger(quote.onHand) || quote.onHand < quantity) fail('OUT_OF_STOCK', 'quantity')
      if (prior?.quantity === quantity && prior.seenPrice === expectedUnitPrice) return projectCart(cart, account)
      const line = {
        id: prior?.id ?? String(nextLine++), skuId, quantity, seenPrice: expectedUnitPrice, addedBy: account.id
      }
      const lines = prior ? cart.lines.map(item => item === prior ? line : item) : [...cart.lines, line]
      return commit(account, cart, lines)
    },

    remove({ identity }, input) {
      const account = owner(identity)
      const cart = checked(account, input)
      const line = cart.lines.find(item => item.id === input.lineId)
      if (line?.addedBy !== account.id) fail('FORBIDDEN')
      return commit(account, cart, cart.lines.filter(item => item !== line))
    }
  }
}
