import { gameService } from './game.js'
import { partyService } from './party.js'
import { pollService } from './polls.js'
import { mysqlCatalog } from '../catalog/mysql.js'
import { comboService } from './food.js'
import { builderService } from './builder.js'
import { catalogAdmin } from '../catalog/admin.js'
import { adminService } from './admin.js'
import { stockService } from './stock.js'
import { orderService } from './orders.js'
import { checkoutService } from './checkout.js'
import crypto from 'node:crypto'
import { promisify } from 'node:util'
import { fail } from './payload.js'
import { Unauthenticated } from '../self/service.js'
import { sqlCarts } from './mysql-cart.js'

// SQL fixture format is pinned. Never accept arbitrary resource parameters from stored data.
const prefix = '$argon2id$v=19$m=19456,t=2,p=1$'
const encode = data => data.toString('base64').replace(/=+$/, '')
export async function digest(password, nonce) {
  const hash = await promisify(crypto.argon2)('argon2id', {
    message:Buffer.from(password), nonce, memory:19456, passes:2, parallelism:1, tagLength:32
  })
  return prefix + encode(nonce) + '$' + encode(hash)
}

async function matches(password, stored) {
  const suffix = stored?.startsWith(prefix) ? stored.slice(prefix.length) : ''
  const valid = /^[a-zA-Z0-9+/]{22}\$[a-zA-Z0-9+/]{43}$/.test(suffix)
  const nonce = valid ? Buffer.from(suffix.slice(0,22),'base64') : crypto.randomBytes(16)
  const candidate = await digest(password, nonce)
  return valid && crypto.timingSafeEqual(Buffer.from(candidate),Buffer.from(stored))
}

function marker(rows) {
  return Object.values(rows[0] ?? {})[0]
}

const options = { path:'/graphql', httpOnly:true, sameSite:'strict' }
const cookieName = 'gear_sql_sid'
function readCookie(req) {
  const parts = (req.get('Cookie') ?? '').split(';').map(s=>s.trim()).filter(s=>s.startsWith(cookieName+'='))
  if (!parts.length) return null
  const value = parts[0].slice(cookieName.length+1)
  return parts.length === 1 && /^[a-f0-9]{64}$/.test(value) ? Buffer.from(value,'hex') : Buffer.alloc(0)
}

// Deliver is a private test mailbox callback. No HTTP route returns a verification token.
export function mysqlMember(pools, deliver, simulate = () => 'SUCCESS', {be22c=false,cartV2=false} = {}) {
  async function call(key, statement, params) {
    const [sets] = await pools[key].execute(statement,params)
    return sets[0]
  }
  let attempts = 0
  let resetAt = Date.now()+60000
  function validate(input) {
    if (Date.now() >= resetAt) {
      attempts = 0
      resetAt = Date.now()+60000
    }
    if (++attempts > 30) fail('RATE_LIMITED')
    if (!input.password.trim() || input.password.length < 8 || input.password.length > 128) fail('INVALID_INPUT','password')
    const email = input.email.trim().toLowerCase()
    if (email.length > 74 || !/^[a-z0-9]+(?:\.[a-z0-9]+)*@gmail\.com$/.test(email)) fail('INVALID_INPUT','email')
    return email
  }

  function forRequest(req,res,catalog) {
    let token = readCookie(req)
    async function me() {
      if (token === null) return null
      const rows = await call('self',be22c ? 'CALL gear_service.be22c_me(?)' : 'CALL gear_read_lab.me_read(?)',[token])
      const first = rows[0]
      if (first?.result !== 'ME') throw new Unauthenticated()
      return {id:String(first.id),email:first.email,displayName:first.display_name,
        roles:rows.map(row=>row.role_code).filter(Boolean)}
    }
    async function revoke() {
      if (!token?.length) return false
      const rows = await call('logout','CALL gear_service.session_logout(?,?)',[token,'CURRENT'])
      return marker(rows) === 'LOGGED_OUT/1'
    }
    const identity = {
      async register(input) {
        const email = validate(input)
        const name = input.displayName?.trim()
        if (!name || name.length > 100) fail('INVALID_INPUT','displayName')
        const phc = await digest(input.password,crypto.randomBytes(16))
        const ticket = crypto.randomBytes(32)
        const rows = await call('enroll','CALL gear_identity.enroll_member(?,?,?,?)',[email,name,phc,ticket])
        const code = marker(rows)
        if (code === 'DISPATCH_VERIFY') await deliver(email,ticket)
        else if (code !== 'ACCEPTED') fail('INVALID_INPUT')
        return null
      },
      async login(input) {
        const email = validate(input)
        const [record] = await call('auth','CALL gear_identity.credential_snapshot(?)',[email])
        if (!await matches(input.password,record?.password_hash)) fail('INVALID_CREDENTIALS')
        await revoke()
        const next = crypto.randomBytes(32)
        const issued = await call('auth','CALL gear_identity.open_session(?,?,?)',[record.id,record.status_version,next])
        if (marker(issued) !== 'ISSUED') fail('INVALID_CREDENTIALS')
        token = next
        const account = await me()
        res.cookie(cookieName,token.toString('hex'),{...options,maxAge:8*3600000})
        return account
      },
      async logout() {
        const ok = await revoke()
        token = null
        res.clearCookie(cookieName,options)
        if (!ok) fail('UNAUTHENTICATED')
      }
    }
    const menu = pools.food && mysqlCatalog(pools.food,true)
    const carts = sqlCarts(call, () => token, catalog, menu, be22c, cartV2)
    const orders = checkoutService(pools, () => token, simulate)
    const lifecycle = orderService(pools, () => token)
    const stock = stockService(pools, () => token)
    const admin = adminService(call, () => token)
    const polls = pollService(pools,()=>token)
    return { game:gameService(pools,()=>token), party:partyService(pools,()=>token,polls), polls, menu, saveCombo:comboService(call,()=>token), builder:builderService(pools,()=>token,catalog,carts,req.get('Idempotency-Key')), identity, orders, lifecycle, stock, admin, catalogAdmin:catalogAdmin(pools,call,() => token), self:{me,myCart:carts.read}, carts, catalog }
  }
  const checkoutEnabled = ['delivery','preview','submit','status'].every(name=>pools[name])
  const ordersEnabled = ['orderRead','cancel','advance'].every(name=>pools[name])
  const stockEnabled = ['stockRead','reports','adjust','sales'].every(name=>pools[name])
  const adminEnabled = Boolean(pools.roleAdmin && pools.receive)
  const catalogEnabled = Boolean(pools.categories && pools.catalogEdit)
  const partyEnabled = ["party","roomCreate","invite","reply","leave","pollRead","roomLock","roomControl","roomRemove","budget"].every(k=>pools[k])
  const socialEnabled = Boolean(pools.shareWrite && pools.shareRead && pools.cloneBuild)
  return { socialEnabled, gameEnabled:Boolean(pools.game), partyEnabled, pollsEnabled:Boolean(pools.pollRead && pools.pollWrite && pools.pollApprove), foodEnabled:Boolean(pools.food && pools.foodCart && pools.combo), builderEnabled:Boolean(pools.builds && pools.buildSave && pools.buildCart), catalogEnabled, adminEnabled, stockEnabled, ordersEnabled, checkoutEnabled, forRequest, check: () => Promise.all(Object.values(pools).map(pool=>pool.query('SELECT 1'))) }
}
