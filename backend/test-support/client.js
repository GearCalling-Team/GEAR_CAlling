import { readFileSync } from 'node:fs'
import { once } from 'node:events'
import assert from 'node:assert/strict'
import { createApp } from '../src/app.js'

export const contract = name => readFileSync(
  new URL('../../handoff/I7A/contracts/' + name + '.graphql', import.meta.url), 'utf8'
)

export async function client(t, repository, options) {
  const { app, stop } = await createApp(repository, options)
  const http = app.listen(0, '127.0.0.1')
  await once(http, 'listening')
  t.after(async () => {
    await new Promise(resolve => http.close(resolve))
    await stop()
  })
  const base = 'http://127.0.0.1:' + http.address().port
  async function post(query, variables = {}, operationName, headers = {}) {
    const response = await fetch(base + '/graphql', {
      method: 'POST', headers: { ...headers, 'Content-Type': 'application/json' },
      body: JSON.stringify({ query, variables, operationName })
    })
    return { status: response.status, body: await response.json() }
  }
  async function read(query, variables, operationName) {
    const { status, body } = await post(query, variables, operationName)
    assert.equal(status, 200)
    assert.equal(body.errors, undefined, JSON.stringify(body.errors))
    assert.ok(body.data)
    return body.data
  }
  const run = (name, variables) => read(contract(name), variables, name)
  return { base, post, read, run }
}
