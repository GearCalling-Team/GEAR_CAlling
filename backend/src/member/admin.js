import { mutation, fail } from './payload.js'
import { positive, reject } from './validation.js'

// Only the disposable SQL server advertises these drafts. No new baseline API IDs.
export const adminExtension = `
  extend input RoleInput { expectedVersion: Version! }
  type AccountRoles { accountId: ID! version: Version! roles: [String!]! }
  extend type Query { accountRoles(accountId: ID!): AccountRoles! }
  input ReceiptInput {
    skuId: ID!
    requestKey: String!
    source: String!
    document: String!
    line: String!
    quantity: Int!
    reason: String!
  }
  extend type Mutation { receiveStock(input: ReceiptInput!): ActionPayload! }
`

function digits(value) {
  try { return positive(value) }
  catch { fail('INVALID_INPUT') }
}

function identifier(value,max) {
  if (!value.isWellFormed() || !value || value.trim()!==value ||
      /[\x00-\x1f\x7f]/.test(value) || Buffer.byteLength(value)>max) fail('INVALID_INPUT')
  return value
}

export function adminService(call,session) {
  const roles = 'CALL gear_iam_lab.role_action(?,?,?,?,?)'
  async function read(id) {
    if (session()?.length!==32) reject('UNAUTHENTICATED')
    const [row] = await call('roleAdmin',roles,[session(),positive(id),'READ',null,null])
    const result = Object.values(row)[0]
    if (result==='DENIED') reject('FORBIDDEN')
    const match = /^ROLES\/([1-9]\d*)\/([A-Z,]*)$/.exec(result)
    if (!match) throw new Error('Unexpected role snapshot')
    return {accountId:id,version:match[1],roles:match[2].split(',').filter(Boolean)}
  }

  async function change({accountId,role,grant,expectedVersion}) {
    if (session()?.length!==32) fail('UNAUTHENTICATED')
    if (!['ADMIN','STAFF','MEMBER'].includes(role)) fail('INVALID_INPUT','role')
    const [row] = await call('roleAdmin',roles,
      [session(),digits(accountId),grant ? 'GRANT':'REVOKE',role,digits(expectedVersion)])
    const code = Object.values(row)[0]
    if (code==='DENIED') fail('FORBIDDEN')
    if (code==='STALE_ACCOUNT') fail('VERSION_CONFLICT','expectedVersion')
    if (code==='LAST_ROLE' || code==='REVIEW_OVERRIDES') fail(code)
    if (!/^(CHANGED|UNCHANGED)\/[1-9]\d*$/.test(code)) throw new Error('Unexpected role result')
    return {ok:true}
  }

  async function receive({skuId,requestKey,source,document,line,quantity,reason}) {
    if (session()?.length!==32) fail('UNAUTHENTICATED')
    const note = reason.trim()
    if (quantity<1 || !note || [...note].length>255 || !note.isWellFormed()) fail('INVALID_INPUT')
    const [row] = await call('receive','CALL gear_service.receive_stock(?,?,?,?,?,?,?,?)',
      [session(),digits(skuId),identifier(requestKey,64),identifier(source.toUpperCase(),48),
        identifier(document,96),identifier(line,48),String(quantity),note])
    const code = Object.values(row)[0]
    if (code==='DENIED') fail('FORBIDDEN')
    if (code==='INVALID') fail('INVALID_INPUT')
    if (code==='REQUEST_CONFLICT' || code==='DUPLICATE_DOCUMENT') fail(code)
    if (!/^(CREATED|REPLAY)\/[1-9]\d*$/.test(code)) throw new Error('Unexpected receipt result')
    return {ok:true}
  }
  return {read,change,receive}
}

export const adminQueries = {accountRoles: (_, {accountId},ctx)=>ctx.admin.read(accountId)}
export const adminMutations = {
  setAccountRole:mutation((ctx,input)=>ctx.admin.change(input)),
  receiveStock:mutation((ctx,input)=>ctx.admin.receive(input))
}
