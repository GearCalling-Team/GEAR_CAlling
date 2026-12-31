import test from 'node:test'
import assert from 'node:assert/strict'
import { randomUUID } from 'node:crypto'
import { client } from '../test-support/client.js'
import { demoProducts, memoryCatalog } from '../src/catalog/memory.js'
import { demoOptions, memorySelf } from '../src/self/memory.js'

const errors = 'errors { code field retryable messageKey details }'
const auth = 'account { id email roles displayName } ' + errors
const result = 'cart { id version subtotal lines { id quantity skuId seenPrice addedBy { id } } } ' + errors
const docs = {
  register: 'mutation($input:RegisterInput!){register(input:$input){' + auth + '}}',
  login: 'mutation($input:LoginInput!){login(input:$input){' + auth + '}}',
  logout: 'mutation{logout{ok ' + errors + '}}',
  ensureMyCart: 'mutation{ensureMyCart{' + result + '}}',
  setCartLine: 'mutation($input:CartLineInput!){setCartLine(input:$input){' + result + '}}',
  removeCartLine: 'mutation($input:RemoveLineInput!){removeCartLine(input:$input){' + result + '}}'
}

async function fixture(t, options) {
  const rows = demoProducts()
  const sku = rows.find(p => p.id === '1').skus[0]
  sku.unitPrice = '75000'
  const { base, post } = await client(t, memoryCatalog(rows), options)
  function browser() {
    let cookie = ''
    async function request(query, variables = {}, extra = {}) {
      return fetch(base + '/graphql', {
        method: 'POST',
        headers: { 'Content-Type': 'application/json', Cookie: cookie, ...extra },
        body: JSON.stringify({ query, variables })
      })
    }
    async function run(op, input, expectedCode) {
      const response = await request(docs[op], { input })
      const body = await response.json()
      assert.equal(response.status, 200, body.errors?.[0]?.message)
      assert.equal(body.errors, undefined)
      const payload = body.data[op]
      assert.deepEqual(payload.errors.map(e => e.code), expectedCode ? [expectedCode] : [])
      const header = response.headers.get('set-cookie')
      if (header) {
        assert.match(header, /HttpOnly/i)
        assert.match(header, /SameSite=Strict/i)
        assert.match(header, /Path=\/graphql/)
        cookie = header.split(';')[0]
        assert.ok(!JSON.stringify(body).includes(cookie))
      }
      return payload
    }
    return { run, request, cookie: () => cookie }
  }
  async function join(name) {
    const user = browser()
    const input = { email: name + '@gmail.com', password: randomUUID() }
    await user.run('register', input)
    const { account } = await user.run('login', input)
    return { ...user, input, account }
  }
  return { browser, join, sku, post }
}

const line = cart => ({ cartId:cart.id, expectedCartVersion:cart.version, skuId:'101', quantity:2, expectedUnitPrice:'75000' })
const remove = cart => ({ cartId:cart.id, expectedCartVersion:cart.version, lineId:cart.lines[0].id })

test('T09 · API-IAM-002 · FR-IAM-002 · normalize Gmail, one member, no privilege input', async t => {
  const { browser, post } = await fixture(t)
  const u = browser()
  const input = { email:' Demo.User@GMAIL.COM ', password:randomUUID() }
  await u.run('register', { ...input, email:'bad@example.invalid' }, 'INVALID_INPUT')
  await u.run('register', { ...input, password:' ' }, 'INVALID_INPUT')
  const invalid = await post(docs.register, { input:{ ...input, role:'ADMIN' } })
  assert.equal(invalid.status, 400)
  assert.ok(!JSON.stringify(invalid.body).includes(input.password))
  const { account } = await u.run('register', { ...input, displayName:' Demo ' })
  assert.deepEqual(account.roles, ['MEMBER'])
  assert.equal(account.email, 'demo.user@gmail.com')
  assert.equal(account.displayName, 'Demo')
  assert.equal(u.cookie(), '')
  await u.run('register', { ...input, email:account.email }, 'EMAIL_EXISTS')
  await u.run('login', { ...input, password:randomUUID() }, 'INVALID_CREDENTIALS')
  assert.equal(u.cookie(), '')
})

test('T10 · API-IAM-003/004 · FR-IAM-003 · two sessions, logout, replay and expiration', async t => {
  let now = Date.now()
  const { join, browser, post } = await fixture(t, { now: () => now })
  const a = await join('session')
  const other = browser()
  await other.run('login', a.input)
  const old = a.cookie()
  assert.ok(old && other.cookie() && old !== other.cookie())
  assert.equal((await a.run('logout')).ok, true)
  assert.match(a.cookie(), /=$/)
  const replay = await post('{me{id}}', {}, undefined, {Cookie:old})
  assert.equal(replay.body.errors[0].extensions.code,'UNAUTHENTICATED')
  assert.equal((await (await other.request('{me{id}}')).json()).data.me.id,a.account.id)
  now += 86400000
  await other.run('ensureMyCart', undefined, 'UNAUTHENTICATED')
  await other.run('logout', undefined, 'UNAUTHENTICATED')
})

test('T11 · API-ORD-037 · FR-ORD-001 · guest denied, concurrent ensure, persistence on login', async t => {
  const { browser, join } = await fixture(t)
  await browser().run('ensureMyCart', undefined, 'UNAUTHENTICATED')
  const a = await join('create')
  assert.equal((await (await a.request('{myCart{id}}')).json()).data.myCart, null)
  const [one,two] = await Promise.all([a.run('ensureMyCart'),a.run('ensureMyCart')])
  assert.deepEqual(one.cart,two.cart)
  assert.equal(one.cart.subtotal,'0')
  await a.run('logout')
  await a.run('login',a.input)
  assert.deepEqual((await a.run('ensureMyCart')).cart,one.cart)
})

test('T12 · API-ORD-038 · FR-CAT-006 · explicit price approval, no silent changes', async t => {
  const { join, sku } = await fixture(t)
  const a = await join('price')
  const { cart } = await a.run('ensureMyCart')
  const input = line(cart)
  for (const expectedUnitPrice of [undefined, null, 75000, '075000', '-1']) {
    await a.run('setCartLine',{ ...input, expectedUnitPrice },'INVALID_INPUT')
  }
  const first = (await a.run('setCartLine',input)).cart
  assert.equal(first.subtotal,'150000')
  assert.equal(first.lines[0].addedBy.id,a.account.id)
  assert.deepEqual((await a.run('setCartLine',line(first))).cart,first)
  sku.unitPrice = '80000'
  const failed = await a.run('setCartLine',line(first),'PRICE_CHANGED')
  assert.equal(failed.cart,null)
  assert.equal(failed.errors[0].details.currentUnitPrice,'80000')
  assert.deepEqual((await a.run('ensureMyCart')).cart,first)
  const updated = (await a.run('setCartLine',{ ...line(first),expectedUnitPrice:'80000' })).cart
  assert.equal(updated.subtotal,'160000')
  assert.equal(updated.lines[0].id,first.lines[0].id)
  assert.notEqual(updated.version,first.version)
})

test('T13 · API-ORD-038/039 · FR-IAM-004 · cross-owner, stale writes and deletion', async t => {
  const { join } = await fixture(t)
  const a = await join('buyer.a')
  const b = await join('buyer.b')
  const { cart } = await a.run('ensureMyCart')
  const other = (await b.run('ensureMyCart')).cart
  await b.run('setCartLine',line(cart),'FORBIDDEN')
  const requests = [1,2].map(quantity => a.request(docs.setCartLine,{input:{ ...line(cart),quantity }}))
  const responses = await Promise.all(requests.map(async r => (await (await r).json()).data.setCartLine))
  assert.deepEqual(responses.flatMap(r => r.errors.map(e=>e.code)),['VERSION_CONFLICT'])
  const saved = responses.find(r => r.cart).cart
  await b.run('removeCartLine',remove(saved),'FORBIDDEN')
  await b.run('removeCartLine',{ ...remove(saved),cartId:other.id,expectedCartVersion:other.version },'FORBIDDEN')
  await a.run('removeCartLine',{ ...remove(saved),expectedCartVersion:cart.version },'VERSION_CONFLICT')
  assert.deepEqual((await a.run('ensureMyCart')).cart,saved)
  const empty = (await a.run('removeCartLine',remove(saved))).cart
  assert.deepEqual(empty.lines,[])
  assert.equal(empty.subtotal,'0')
  assert.notEqual(empty.version,saved.version)
})

test('T14 · FR-CAT-005 · unavailable, hidden, invalid quantity and room cannot write', async t => {
  const { join } = await fixture(t)
  const a = await join('stock')
  const { cart } = await a.run('ensureMyCart')
  for (const [patch,code] of [
    [{quantity:-1},'INVALID_INPUT'], [{quantity:6},'OUT_OF_STOCK'], [{skuId:'102',expectedUnitPrice:'105000'},'OUT_OF_STOCK'],
    [{skuId:'111'},'NOT_FOUND'], [{skuId:'115'},'NOT_FOUND'], [{expectedRoomVersion:'1'},'FORBIDDEN']
  ]) await a.run('setCartLine',{ ...line(cart),...patch },code)
  assert.deepEqual((await a.run('ensureMyCart')).cart,cart)
  const saved = (await a.run('setCartLine',line(cart))).cart
  const empty = await a.run('setCartLine',{ ...line(saved), quantity:0, expectedUnitPrice:null })
  assert.deepEqual(empty.cart.lines,[])
})

test('T15 · FR-IAM-003 · origin checks and read-only BE-02 profile', async t => {
  const { browser } = await fixture(t, demoOptions('A'))
  const u = browser()
  const blocked = await u.request(docs.ensureMyCart, {}, { Origin:'https://other.example' })
  assert.equal(blocked.status,403)
  const allowed = await u.request('{me{id}}', {}, { Origin:'http://127.0.0.1:5173' })
  assert.equal(allowed.headers.get('access-control-allow-credentials'),'true')
  await u.run('ensureMyCart',undefined,'FORBIDDEN')
})

test('T16 · FR-IAM-003 · locked account and rotated sessions lose access', async t => {
  const self = memorySelf()
  const { join, post } = await fixture(t, { self })
  const a = await join('rotate')
  const original = a.cookie()
  await a.run('login', a.input)
  assert.notEqual(a.cookie(), original)
  const replay = await post('{myCart{id}}', {}, undefined, { Cookie: original })
  assert.equal(replay.body.errors[0].extensions.code, 'UNAUTHENTICATED')
  self.accounts.get(a.account.id).locked = true
  await a.run('ensureMyCart', undefined, 'UNAUTHENTICATED')
  await a.run('login', a.input, 'ACCOUNT_LOCKED')
  assert.equal(self.carts.has(a.account.id),false)
})

test('T17 · FR-IAM-003/004 · logout immediately blocks a later field of the same mutation', async t => {
  const { join } = await fixture(t)
  const a = await join('serial')
  const response = await a.request('mutation { logout {ok} ensureMyCart { cart {id} errors {code} } }')
  assert.deepEqual((await response.json()).data, {
    logout: { ok:true }, ensureMyCart: { cart:null, errors:[{code:'UNAUTHENTICATED'}] }
  })
})

test('T18 · FR-ORD-001 · exact subtotal across lines, edit and remove by line ID', async t => {
  const { join, sku } = await fixture(t)
  const a = await join('subtotal')
  const { cart } = await a.run('ensureMyCart')
  sku.unitPrice = '9007199254740993'
  const added = (await a.run('setCartLine',{ ...line(cart),expectedUnitPrice:sku.unitPrice })).cart
  const edited = (await a.run('setCartLine',{ ...line(added),quantity:1,expectedUnitPrice:sku.unitPrice })).cart
  assert.equal(edited.lines.length,1)
  assert.equal(edited.lines[0].quantity,1)
  const combined = (await a.run('setCartLine',{ ...line(edited),skuId:'103',expectedUnitPrice:'110000' })).cart
  assert.equal(combined.subtotal,'9007199254960993')
  const remaining = (await a.run('removeCartLine',remove(combined))).cart
  assert.equal(remaining.subtotal,'220000')
  assert.equal(remaining.lines[0].skuId,'103')
})

test('T19 · FR-IAM-004 · switching buyers in one browser does not carry the cart over', async t => {
  const { join } = await fixture(t)
  const a = await join('switch.a')
  const { cart } = await a.run('ensureMyCart')
  const saved = (await a.run('setCartLine',line(cart))).cart
  await a.run('logout')
  const b = await join('switch.b')
  await a.run('login', b.input)
  const query = '{me{id} myCart{id subtotal}}'
  assert.deepEqual((await (await a.request(query)).json()).data, {me:{id:b.account.id},myCart:null})
  await a.run('removeCartLine',remove(saved),'FORBIDDEN')
  await a.run('logout')
  await a.run('login',a.input)
  assert.deepEqual((await a.run('ensureMyCart')).cart,saved)
})
