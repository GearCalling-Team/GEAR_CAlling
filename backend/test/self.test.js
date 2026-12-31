import assert from 'node:assert/strict'
import { randomUUID } from 'node:crypto'
import test from 'node:test'
import { client, contract } from '../test-support/client.js'
import { demoOptions, memorySelf } from '../src/self/memory.js'

const buyer = contract('CurrentBuyer')
const cart = contract('PersonalCart')
const both = '{ me { id email } myCart { id subtotal lines { addedBy { id } } } }'

// Only the test harness accepts these ephemeral handles. No account ID on the wire.
async function fixture(t, scenario = 'member') {
  const self = memorySelf(scenario)
  const sessions = new Map()
  function issue(profile) {
    const handle = randomUUID()
    sessions.set(handle, profile)
    return handle
  }
  const a = issue('A')
  const b = issue('B')
  const { post } = await client(t, undefined, {
    self, sessionFor: req => {
      const handle = req.get('X-Test-Session')
      return handle === undefined ? 'guest' : sessions.get(handle) ?? 'invalid'
    }
  })
  async function send(query, handle, headers = {}, variables = {}) {
    if (handle !== undefined) headers = { ...headers, 'X-Test-Session': handle }
    const { status, body } = await post(query, variables, undefined, headers)
    assert.equal(status, 200)
    return body
  }
  return { self, sessions, a, b, send, issue }
}

function denied(body, field) {
  assert.deepEqual(body.data, { [field]: null })
  assert.deepEqual(body.errors.map(e => [e.path, e.extensions.code]), [[[field], 'UNAUTHENTICATED']])
}

test('T05 · API-IAM-001 · FR-IAM-001/003 · guest, owner email and revocation', async t => {
  const { a, b, send, sessions } = await fixture(t)
  assert.deepEqual(await send(buyer), { data: { me: null } })
  assert.deepEqual(await send(buyer, a), { data: { me: {
    id: '21', displayName: 'Demo Member', roles: ['MEMBER']
  } } })
  const before = await send(buyer, b)
  assert.equal(before.data.me.id, '22')
  assert.deepEqual(await send('{ me { email } }', a), { data: { me: { email: 'a@example.invalid' } } })
  sessions.set(a, 'revoked')
  denied(await send(buyer, a), 'me')
  denied(await send(cart, a), 'myCart')
  assert.deepEqual(await send(buyer, b), before)
})

test('T06 · API-ORD-036 · FR-IAM-003 · invalid sessions and no cart on repeated reads', async t => {
  const { self, send, a, issue } = await fixture(t, 'no-cart')
  denied(await send(cart), 'myCart')
  for (const handle of [issue('expired'), issue('locked'), randomUUID(), '']) {
    denied(await send(buyer, handle), 'me')
    denied(await send(cart, handle), 'myCart')
  }
  const count = self.carts.size
  for (let i = 0; i < 2; i++) assert.deepEqual(await send(cart, a), { data: { myCart: null } })
  assert.equal(self.carts.size, count)
  assert.equal(self.carts.has('21'), false)
})

test('T07 · API-ORD-036 · FR-ORD-001 · empty cart, seen price and exact strings', async t => {
  const { send, a, b, self } = await fixture(t)
  assert.deepEqual(await send('{myCart {lines {id} subtotal}}', b),
    { data: { myCart: { lines: [], subtotal: '0' } } })
  assert.deepEqual(await send(cart, a), { data: { myCart: { id: '31', version: '1', subtotal: '100000' } } })
  const lines = '{ myCart { lines { id quantity seenPrice skuId sku { id unitPrice } addedBy { id displayName } } } }'
  assert.deepEqual((await send(lines, a)).data.myCart.lines, [{
    id: '41', quantity: 2, seenPrice: '50000', skuId: '101',
    sku: { id: '101', unitPrice: '100000' }, addedBy: { id: '21', displayName: 'Demo Member' }
  }])
  self.carts.get('21').lines.push({ id: '42', quantity: 1, skuId: '111', seenPrice: '9007199254740993', addedBy: '21' })
  assert.equal((await send(cart, a)).data.myCart.subtotal, '9007199254840993')
  assert.equal((await send(lines, a)).data.myCart.lines[1].sku, null)
})

test('T08 · API-IAM-001 / API-ORD-036 · FR-IAM-004 · concurrent isolation and spoofing', async t => {
  const { send, a, b, self, sessions } = await fixture(t)
  const before = structuredClone([self.carts, sessions])
  const fake = { 'X-Mock-Mode': 'member', 'X-Account-Id': '21' }
  await Promise.all(Array.from({length: 16}, async (_, i) => {
    const isA = i % 2 === 0
    const result = await send(both, isA ? a : b, fake, {accountId: '21'})
    assert.deepEqual(result, { data: {
      me: isA ? {id:'21',email:'a@example.invalid'} : {id:'22',email:'b@example.invalid'},
      myCart: isA ? {id:'31',subtotal:'100000',lines:[{addedBy:{id:'21'}}]} : {id:'32',subtotal:'0',lines:[]}
    } })
  }))
  assert.deepEqual([self.carts, sessions], before)
  const { post } = await client(t)
  const { body } = await post(both, {accountId:'21'}, undefined, { ...fake, 'X-Test-Session': a })
  assert.deepEqual(body.data, { me:null, myCart:null })
  assert.equal(body.errors[0].extensions.code, 'UNAUTHENTICATED')
  for (const query of ['{me(accountId:"21"){email}}','{myCart(accountId:"21"){id}}']) {
    const result = await post(query)
    assert.equal(result.status, 400)
    assert.equal(result.body.errors[0].extensions.code, 'GRAPHQL_VALIDATION_FAILED')
  }
})

test('BE-02 · server-selected profiles ignore client identity overrides', async t => {
  assert.throws(() => demoOptions('unknown'), /Unknown local session/)
  for (const [profile, id, subtotal] of [['A', '21', '100000'], ['B', '22', '0'], ['no-cart', '21', null]]) {
    const { post } = await client(t, undefined, demoOptions(profile))
    const { body } = await post(both, { accountId: '99' }, undefined, { 'X-Mock-Mode': 'revoked' })
    assert.equal(body.errors, undefined)
    assert.equal(body.data.me.id, id)
    if (subtotal === null) assert.equal(body.data.myCart, null)
    else assert.equal(body.data.myCart.subtotal, subtotal)
  }
})

test('FR-IAM-004/005 · claimed Admin, Staff or room role cannot select another personal cart', async t => {
  const { send, b } = await fixture(t)
  for (const role of ['ADMIN', 'STAFF', 'HOST', 'CO_HOST']) {
    const headers = { 'X-Role': role, 'X-Account-Id': '21' }
    const variables = { role, accountId: '21', cartId: '31' }
    denied(await send(cart, undefined, headers, variables), 'myCart')
    const result = await send('{me{id roles} myCart{id}}', b, headers, variables)
    assert.deepEqual(result, { data: { me: { id: '22', roles: ['MEMBER'] }, myCart: { id: '32' } } })
  }
})

test('FR-IAM-001/004 · mixed public and private query isolates guest errors', async t => {
  const { post } = await client(t)
  const { status, body } = await post('{ product(id:"1"){id} me{id} privateCart:myCart{id} }')
  assert.equal(status, 200)
  assert.deepEqual(body.data, { product: { id:'1' }, me:null, privateCart:null })
  assert.deepEqual(body.errors.map(e => [e.path, e.extensions.code]), [[['privateCart'], 'UNAUTHENTICATED']])
})
