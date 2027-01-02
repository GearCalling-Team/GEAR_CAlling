import { gameMutations } from './member/game.js'
import { partyExtension, partyMutations, partyQueries } from './member/party.js'
import { pollExtension, pollMutations } from './member/polls.js'
import { foodMutations } from './member/food.js'
import { builderQueries, builderMutations, socialMutations } from './member/builder.js'
import { catalogWrites } from './catalog/admin.js'
import { adminExtension, adminQueries, adminMutations } from './member/admin.js'
import { stockQueries, adjustStock, stockExtension } from './member/stock.js'
import { orderQueries, orderMutations } from './member/orders.js'
import { readFileSync } from 'node:fs'
import express from 'express'
import { ApolloServer } from '@apollo/server'
import {
  ApolloServerPluginLandingPageDisabled,
  ApolloServerPluginSchemaReportingDisabled,
  ApolloServerPluginUsageReportingDisabled
} from '@apollo/server/plugin/disabled'
import { expressMiddleware } from '@as-integrations/express5'
import { parse, visit } from 'graphql'
import { memoryCatalog } from './catalog/memory.js'
import { catalogService } from './catalog/service.js'
import { resolvers as catalogResolvers } from './catalog/resolvers.js'
import { memorySelf } from './self/memory.js'
import { selfService } from './self/service.js'
import { selfResolvers } from './self/resolvers.js'
import { identityStore } from './member/identity.js'
import { personalCarts } from './member/cart.js'
import { mutations } from './member/resolvers.js'

import { checkoutQueries, checkout } from './member/checkout.js'

const allResolvers = {
  Mutation: mutations,
  ...catalogResolvers, ...selfResolvers,
  Query: { ...catalogResolvers.Query, ...selfResolvers.Query }
}

// Expose only the implemented roots from the shared SDL. A missing resolver must not look like a valid null.
const source = readFileSync(new URL('../../docs/08-API/schema.graphql', import.meta.url), 'utf8')
export async function createApp(repository = memoryCatalog(), {
  self = memorySelf(), sessionFor, now = Date.now, sqlCatalog, sqlMember
} = {}) {
  if (sqlMember && !sqlCatalog) throw new Error('SQL member requires SQL catalog')
  const resolvers = sqlCatalog && !sqlMember ? catalogResolvers : {
    ...allResolvers, Query:{...allResolvers.Query}, Mutation:{...mutations}
  }
  let schema = source
  if (sqlMember?.previewEnabled) {
    resolvers.Query.deliveryQuote = checkoutQueries.deliveryQuote
    resolvers.Query.checkoutPreview = checkoutQueries.checkoutPreview
  }
  if (sqlMember?.checkoutEnabled) {
    Object.assign(resolvers.Query,checkoutQueries)
    resolvers.Mutation.checkout = checkout
    if (sqlMember.orderReadEnabled || sqlMember.ordersEnabled) Object.assign(resolvers.Query,orderQueries)
    if (sqlMember.ordersEnabled) {
      Object.assign(resolvers.Mutation,orderMutations)
    }
    if (sqlMember.stockEnabled) {
      Object.assign(resolvers.Query,stockQueries)
      resolvers.Mutation.adjustStock = adjustStock
      schema += stockExtension
    }
    if (sqlMember.gameEnabled) {
      schema += "\nextend type GameResult { rank: Int }\n"
      resolvers.Query.leaderboard = (_,args,ctx)=>ctx.game.board(args)
      Object.assign(resolvers.Mutation,gameMutations)
    }
    if (sqlMember.partyEnabled) {
      schema = schema.replace('roomBudget(roomId: ID!)','roomBudget(roomId: ID!, couponCode: String)')
        .replace('createInvite(input: RoomVersionInput!)','createInvite(input: RoomVersionInput!, recipientId: ID)') + partyExtension
      Object.assign(resolvers.Query,partyQueries)
      Object.assign(resolvers.Mutation,partyMutations)
    }
    if (sqlMember.pollsEnabled) {
      schema += pollExtension
      resolvers.Query.foodPolls = (_,args,ctx)=>ctx.polls.list(args)
      Object.assign(resolvers.Mutation,pollMutations)
    }
    if (sqlMember.foodEnabled) {
      resolvers.Query.foodMenu = (_,args,{menu})=>catalogResolvers.Query.products(_,args,{catalog:menu})
      Object.assign(resolvers.Mutation,foodMutations)
    }
    if (sqlMember.builderEnabled) {
      if (sqlMember.socialEnabled) {
        resolvers.Query.sharedBuild = (_,args,ctx)=>ctx.builder.shared(args.token)
        Object.assign(resolvers.Mutation,socialMutations)
      }
      Object.assign(resolvers.Query,builderQueries)
      Object.assign(resolvers.Mutation,builderMutations)
    }
    if (sqlMember.catalogEnabled) {
      resolvers.Query.categories = (_,args,ctx)=>ctx.catalogAdmin.categories()
      Object.assign(resolvers.Mutation,catalogWrites)
    }
    if (sqlMember.adminEnabled) {
      Object.assign(resolvers.Query,adminQueries)
      Object.assign(resolvers.Mutation,adminMutations)
      schema += adminExtension
    }
  }
  const typeDefs = visit(parse(schema), {
    ObjectTypeDefinition(node) {
      if (['Query', 'Mutation'].includes(node.name.value)) {
        if (!resolvers[node.name.value]) return null
        return { ...node, fields: node.fields.filter(f => Object.hasOwn(resolvers[node.name.value], f.name.value)) }
      }
    }
  })
  const identities = identityStore(self.accounts, now)
  const carts = personalCarts(self)
  const server = new ApolloServer({
    typeDefs, resolvers,
    stopOnTerminationSignals: false,
    includeStacktraceInErrorResponses: false,
    introspection: false,
    maxRecursiveSelections: 100,
    plugins: [
      ApolloServerPluginLandingPageDisabled(),
      ApolloServerPluginSchemaReportingDisabled(),
      ApolloServerPluginUsageReportingDisabled()
    ],
    formatError(error) {
      const code = error.extensions?.code
      // GraphQL coercion errors can echo variable values, including credentials.
      if (['BAD_USER_INPUT', 'GRAPHQL_PARSE_FAILED', 'GRAPHQL_VALIDATION_FAILED'].includes(code)) {
        return { message: 'Invalid GraphQL request', extensions: { code } }
      }
      if (code !== 'INTERNAL_SERVER_ERROR') return error
      return { message: 'Internal server error', extensions: { code: 'INTERNAL_SERVER_ERROR' } }
    }
  })
  await server.start()
  const app = express()
  app.disable('x-powered-by')
  app.get('/health', (_, res) => res.json({ status: 'ok' }))
  app.get('/ready', async (_, res) => {
    if (!sqlCatalog) return res.json({ status: 'ready', source: 'memory' })
    try {
      await sqlCatalog.check()
      if (sqlMember) await sqlMember.check()
      res.json({ status: 'ready', source: sqlMember ? 'mysql-member' : 'mysql-shop' })
    } catch {
      res.status(503).json({ status: 'unavailable', source: sqlMember ? 'mysql-member' : 'mysql-shop' })
    }
  })

  app.use('/graphql', (req, res, next) => {
    res.set('Cache-Control', 'no-store')
    const origin = req.get('Origin')
    if (origin) {
      if (!['http://localhost:5173', 'http://127.0.0.1:5173'].includes(origin)) {
        return res.sendStatus(403)
      }
      res.vary('Origin')
      res.set('Access-Control-Allow-Origin', origin)
      res.set('Access-Control-Allow-Credentials', 'true')
      res.set('Access-Control-Allow-Methods', 'POST')
      res.set('Access-Control-Allow-Headers', sqlMember?.socialEnabled ? 'Content-Type, Idempotency-Key' : 'Content-Type')
    }
    if (req.method === 'OPTIONS') return res.sendStatus(204)
    if (req.method !== 'POST') return res.set('Allow', 'POST, OPTIONS').sendStatus(405)
    if (!req.is('application/json')) return res.sendStatus(415)
    next()
  })
  app.post('/graphql', express.json({ limit: '32kb' }), expressMiddleware(server, {
    context: async ({ req, res }) => {
      if (sqlMember) return sqlMember.forRequest(req, res, sqlCatalog)
      if (sqlCatalog) return { catalog: sqlCatalog }
      const identity = sessionFor ? null : identities.forRequest(req, res)
      const session = identity ? identity.session() : await sessionFor(req)
      return { catalog: catalogService(repository), self: selfService(self, session), identity, carts }
    }
  }))
  app.use((error, _req, res, _next) => {
    const status = [400, 413, 415].includes(error.status) ? error.status : 500
    res.status(status).json({ error: status === 500 ? 'INTERNAL_SERVER_ERROR' : 'BAD_REQUEST' })
  })
  return { app, stop: () => server.stop() }
}
