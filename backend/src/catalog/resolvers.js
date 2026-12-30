import { GraphQLError } from 'graphql'
import { InvalidInput, paginate } from './service.js'

async function resolve(action) {
  try {
    return await action()
  } catch (error) {
    if (error instanceof InvalidInput) {
      throw new GraphQLError(error.message, { extensions: { code: 'INVALID_INPUT' } })
    }
    throw error
  }
}

export const resolvers = {
  Query: {
    products: (_, args, { catalog }) => resolve(() => catalog.products(args)),
    product: (_, { id }, { catalog }) => resolve(() => catalog.product(id)),
    sku: (_, { id }, { catalog }) => resolve(() => catalog.sku(id))
  },
  Product: {
    skus: (product, { page }) => resolve(() => {
      const result = paginate(product.skus, page)
      return { ...result, items: result.items.map(sku => ({ ...sku, product })) }
    })
  }
}
