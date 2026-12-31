import { randomBytes, scrypt, timingSafeEqual } from 'node:crypto'
import { promisify } from 'node:util'
import { fail } from './payload.js'

const derive = promisify(scrypt)
const params = { N: 32768, r: 8, p: 3, maxmem: 64 * 1024 * 1024 }
const lifetime = 8 * 60 * 60 * 1000
const cookieName = 'gear_local_sid'
const cookie = { httpOnly: true, sameSite: 'strict', path: '/graphql' }

function credentials(input) {
  const email = input.email.trim().toLowerCase()
  if (email.length > 74 || !/^[a-z0-9]+(?:\.[a-z0-9]+)*@gmail\.com$/.test(email)) {
    fail('INVALID_INPUT', 'email')
  }
  if (!input.password.trim() || input.password.length < 8 || input.password.length > 128) {
    fail('INVALID_INPUT', 'password')
  }
  return email
}

// In-memory adapter for the loopback server only. Credentials never enter MyAccount.
export function identityStore(accounts, now) {
  const credentialsByEmail = new Map()
  const sessions = new Map()
  const dummySalt = randomBytes(16)
  let nextId = 100
  let attempts = 0
  let resetAt = now() + 60000

  function throttle() {
    if (now() >= resetAt) {
      resetAt = now() + 60000
      attempts = 0
    }
    if (++attempts > 30) fail('RATE_LIMITED')
  }

  async function register(input) {
    throttle()
    const email = credentials(input)
    const displayName = input.displayName?.trim() || null
    if (displayName && displayName.length > 100) fail('INVALID_INPUT', 'displayName')
    const salt = randomBytes(16)
    const hash = await derive(input.password, salt, 64, params)
    // No yield between the uniqueness check and insertion.
    if (credentialsByEmail.has(email)) fail('EMAIL_EXISTS', 'email')
    const id = String(nextId++)
    const account = { id, email, displayName, roles: ['MEMBER'] }
    credentialsByEmail.set(email, { id, salt, hash })
    accounts.set(id, account)
    return account
  }

  function forRequest(req, res) {
    const values = (req.get('Cookie') ?? '').split(';')
      .map(s => s.trim()).filter(s => s.startsWith(cookieName + '='))
    let key = values.length === 1 ? values[0].slice(cookieName.length + 1) : null
    let presented = values.length > 0
    function session() {
      if (!presented) return 'guest'
      const entry = sessions.get(key)
      if (!entry || now() >= entry.expires || accounts.get(entry.id)?.locked) {
        sessions.delete(key)
        return 'invalid'
      }
      return entry.id
    }
    return {
      session,
      register,
      async login(input) {
        throttle()
        const email = credentials(input)
        const record = credentialsByEmail.get(email)
        const hash = await derive(input.password, record?.salt ?? dummySalt, 64, params)
        if (!record || !timingSafeEqual(hash, record.hash)) fail('INVALID_CREDENTIALS')
        const account = accounts.get(record.id)
        if (account.locked) fail('ACCOUNT_LOCKED')
        for (const [id, entry] of sessions) if (entry.expires <= now()) sessions.delete(id)
        sessions.delete(key)
        key = randomBytes(32).toString('hex')
        presented = true
        sessions.set(key, { id: record.id, expires: now() + lifetime })
        res.cookie(cookieName, key, { ...cookie, maxAge: lifetime })
        return account
      },
      logout() {
        const current = session()
        sessions.delete(key)
        presented = false
        res.clearCookie(cookieName, cookie)
        if (current === 'guest' || current === 'invalid') fail('UNAUTHENTICATED')
      }
    }
  }
  return { forRequest }
}
