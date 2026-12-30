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
import { resolvers } from './catalog/resolvers.js'

// Keep the shared SDL untouched. A missing resolver must not look like a valid null.
const source = readFileSync(new URL('../../docs/08-API/schema.graphql', import.meta.url), 'utf8')
const typeDefs = visit(parse(source), {
  ObjectTypeDefinition(node) {
    if (node.name.value === 'Mutation') return null
    if (node.name.value === 'Query') {
      return { ...node, fields: node.fields.filter(f => Object.hasOwn(resolvers.Query, f.name.value)) }
    }
  }
})

export async function createApp(repository = memoryCatalog()) {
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
      if (error.extensions?.code !== 'INTERNAL_SERVER_ERROR') return error
      return { message: 'Internal server error', extensions: { code: 'INTERNAL_SERVER_ERROR' } }
    }
  })
  await server.start()
  const app = express()
  app.disable('x-powered-by')
  app.get('/health', (_, res) => res.json({ status: 'ok' }))
  app.get('/ready', (_, res) => res.json({ status: 'ready', source: 'memory' }))

  app.use('/graphql', (req, res, next) => {
    res.set('Cache-Control', 'no-store')
    const origin = req.get('Origin')
    if (origin) {
      if (!['http://localhost:5173', 'http://127.0.0.1:5173'].includes(origin)) {
        return res.sendStatus(403)
      }
      res.vary('Origin')
      res.set('Access-Control-Allow-Origin', origin)
      res.set('Access-Control-Allow-Methods', 'POST')
      res.set('Access-Control-Allow-Headers', 'Content-Type')
    }
    if (req.method === 'OPTIONS') return res.sendStatus(204)
    if (req.method !== 'POST') return res.set('Allow', 'POST, OPTIONS').sendStatus(405)
    if (!req.is('application/json')) return res.sendStatus(415)
    next()
  })
  app.post('/graphql', express.json({ limit: '32kb' }), expressMiddleware(server, {
    context: async () => ({ catalog: catalogService(repository) })
  }))
  app.use((error, _req, res, _next) => {
    const status = [400, 413, 415].includes(error.status) ? error.status : 500
    res.status(status).json({ error: status === 500 ? 'INTERNAL_SERVER_ERROR' : 'BAD_REQUEST' })
  })
  return { app, stop: () => server.stop() }
}
