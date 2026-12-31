import { GraphQLError } from 'graphql'
import { Unauthenticated } from './service.js'

async function read(action) {
  try {
    return await action()
  } catch (error) {
    if (!(error instanceof Unauthenticated)) throw error
    throw new GraphQLError('UNAUTHENTICATED', { extensions: { code: 'UNAUTHENTICATED' } })
  }
}

export const selfResolvers = {
  Query: {
    me: (_, args, { self }) => read(self.me),
    myCart: (_, args, { self }) => read(self.myCart)
  },
  CartLine: {
    sku: (line, args, { catalog }) => catalog.sku(line.skuId)
  }
}
