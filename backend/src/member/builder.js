import { randomBytes } from 'node:crypto'
import { GraphQLError } from 'graphql'
import { positive, reject } from './validation.js'
import { mutation, fail } from './payload.js'

function lines(items) {
  if (!items.length || items.length>64 || new Set(items.map(i=>i.skuId)).size!==items.length) reject('INVALID_INPUT')
  // The procedure requires integer JSON tokens, including IDs above Number.MAX_SAFE_INTEGER.
  return '['+items.map(({skuId,quantity})=>{
    if (!/^[1-9]\d{0,17}$/.test(skuId) || quantity<1 || quantity>999999) reject('INVALID_INPUT')
    return '{"sku":'+skuId+',"qty":'+quantity+'}'
  }).join(',')+']'
}

const list = s => !s || s==='-' ? [] : s.split(',')
const int = n => n!=null && Number(n)>=-2147483648 && Number(n)<=2147483647 ? Number(n) : null
function report(row,changed,hidden) {
  const issues = []
  function issue(rule,state,skuIds=[],missingFields=[],blocking=true) {
    issues.push({rule,state,skuIds,missingFields,blocking,messageKey:'pcb.'+rule})
  }
  const faults = list(row.issues)
  const missing = list(row.missing_fields)
  for (const rule of faults) issue(rule,'INCOMPATIBLE')
  if (missing.length) issue('MISSING_FIELDS','UNKNOWN',[],missing)
  if (row.system_check && row.system_check!=='SYSTEM_OK') {
    issue(row.system_check,['UNKNOWN','INCOMPLETE'].includes(row.system_check)?'UNKNOWN':'INCOMPATIBLE')
  }
  const state = issues.some(i=>i.state==='INCOMPATIBLE') ? 'INCOMPATIBLE'
    : row.verdict==='CORE_OK' && row.system_check==='SYSTEM_OK' ? 'COMPATIBLE' : 'UNKNOWN'
  const unavailable = list(row.unavailable_skus)
  if (hidden.length || row.verdict==='UNAVAILABLE') issue('UNAVAILABLE','UNKNOWN',hidden)
  if (unavailable.length) issue('STOCK',state,unavailable)
  if (changed.length) issue('PRICE_CHANGED',state,changed)
  if (row.ram_hint==='SUGGEST_16GB') issue(row.ram_hint,state,[],[],false)
  return {state,issues,canAddToCart:state==='COMPATIBLE' && !issues.some(i=>i.blocking),
    ramSlotsUsed:int(row.modules_used),ramSlotsTotal:int(row.slots_total),
    ramSlotsFree:int(row.free_slots),ramTotalGb:int(row.ram_gb)}
}

function decodeLink(value) {
  if (!/^[A-Za-z0-9_-]{43}$/.test(value)) return null
  const bytes = Buffer.from(value,'base64url')
  return bytes.toString('base64url')===value ? bytes : null
}

function problem(status) {
  if (status==='REQUEST_CONFLICT') reject(status)
  if (status==='DENIED') reject('FORBIDDEN')
  if (status==='STALE_BUILD' || status==='STALE_CART') reject('VERSION_CONFLICT')
  if (['UNAVAILABLE','PRICE_CHANGED','SHORT','INCOMPATIBLE','AMOUNT_RANGE'].includes(status)) reject(status)
  reject('INVALID_INPUT')
}

export function builderService(pools,session,catalog,carts,requestKey) {
  async function call(pool,sql,...params) {
    const token = session()
    if (token?.length!==32) reject('UNAUTHENTICATED')
    const [sets] = await pools[pool].execute(sql,[token,...params])
    return sets
  }
  async function check(items,changed=[]) {
    const [[row]] = await call('builds','CALL gear_pc_lab.inspect_build(?,NULL,NULL,?)',lines(items))
    const status = row.verdict ?? Object.values(row)[0]
    if (status==='UNAVAILABLE') {
      const visible = await Promise.all(items.map(i=>catalog.sku(i.skuId)))
      return report({verdict:status},changed,items.filter((_,i)=>!visible[i]).map(i=>i.skuId))
    }
    if (!row.verdict) problem(status)
    return report(row,changed,[])
  }

  function versions(rows) {
    const groups = new Map()
    for (const row of rows) {
      const id = String(row.id)
      if (!groups.has(id)) groups.set(id,{id,createdAt:row.createdAt,items:[],changed:[]})
      const group = groups.get(id)
      const skuId = String(row.sku_id)
      if (Number(row.changed)) group.changed.push(skuId)
      group.items.push({skuId,quantity:Number(row.quantity),sku:()=>catalog.sku(skuId)})
    }
    return [...groups.values()].map(v=>({...v,compatibility:()=>check(v.items,v.changed)}))
  }
  async function page(mode,id,{number=1,size=12}={}) {
    if (number<1 || size<1 || size>100) reject('INVALID_INPUT')
    const [[head],rows] = await call('builds','CALL gear_pc_lab.build_page(?,?,?,?,?)',mode,id,(number-1)*size,size)
    if (mode==='DETAIL' && head.problem==='NOT_FOUND') return null
    if (head.problem) problem(head.problem)
    const totalCount = Number(head.total), totalPages = Math.ceil(totalCount/size)
    const items = mode==='VERSIONS' ? versions(rows) : rows.map(r=>({
      id:String(r.id),name:r.title,owner:{id:String(r.owner_id)},
      versions:args=>page('VERSIONS',String(r.id),args.page ?? undefined)
    }))
    if (mode==='SAVED' || mode==='DETAIL') return items[0]
    return {items,pageInfo:{page:number,pageSize:size,totalCount,totalPages,hasNextPage:number<totalPages,hasPreviousPage:number>1}}
  }
  return {
    check, list:input=>page('LIST',null,input ?? undefined), detail:id=>page('DETAIL',positive(id)),
    async share({versionId}) {
      const token = randomBytes(32)
      const [[row]] = await call('shareWrite','CALL gear_pc_lab.manage_share(?,?,?)',positive(versionId),token)
      if (row.result!=='OK') problem(row.result)
      return {share:{id:String(row.share_id),token:token.toString('base64url')}}
    },
    async revoke({id}) {
      const [[row]] = await call('shareWrite','CALL gear_pc_lab.manage_share(?,?,NULL)',positive(id))
      if (row.result!=='OK') problem(row.result)
      return {ok:true}
    },
    async shared(value) {
      const token = decodeLink(value)
      if (!token) return null
      const [[rows]] = await pools.shareRead.execute('CALL gear_pc_lab.public_build(?)',[token])
      if (!rows.length) return null
      return {name:rows[0].title,items:rows.map(row=>({
        label:row.label_text,quantity:Number(row.quantity),indicativePrice:String(row.unit_price)
      }))}
    },
    async clone({token}) {
      const bytes = decodeLink(token)
      if (!bytes) reject('FORBIDDEN')
      // The SQL request table scopes retries by actor and operation.
      if (requestKey!=null && !/^[A-Za-z0-9._:-]{1,96}$/.test(requestKey)) reject('INVALID_INPUT')
      const key = requestKey ?? 'link/'+token
      const [[row]] = await call('cloneBuild','CALL gear_pc_lab.clone_draft(?,?,?)',bytes,key)
      const result = Object.values(row)[0]
      if (!/^(CREATED|REPLAY)\/[0-9]+$/.test(result)) problem(result)
      return {build:await page('SAVED',result.split('/')[1])}
    },
    async save({name,buildId,baseVersionId,items}) {
      if ((buildId==null)!==(baseVersionId==null) || !name.trim() || [...name.trim()].length>180) reject('INVALID_INPUT')
      const [[row]] = await call('buildSave','CALL gear_write.build_save(?,?,?,?,?,?)',
        buildId==null?null:positive(buildId),baseVersionId==null?'0':positive(baseVersionId),name.trim(),lines(items),randomBytes(32))
      const result = Object.values(row)[0]
      if (!/^(CREATED|REPLAY)\/[0-9]+$/.test(result)) problem(result)
      return {build:await page('SAVED',result.split('/')[1])}
    },
    async add({versionId,cartId,expectedCartVersion,expectedRoomVersion}) {
      if (expectedRoomVersion!=null) reject('FORBIDDEN')
      const [[row]] = await call('buildCart','CALL gear_write.build_to_cart(?,?,?,?)',
        positive(versionId),positive(cartId),positive(expectedCartVersion))
      const result = Object.values(row)[0]
      if (row.failed_sku!=null) fail(row.problem,'versionId',{skuId:String(row.failed_sku)})
      if (!/^ADDED\/[0-9]+$/.test(result)) problem(result)
      return {cart:await carts.read()}
    }
  }
}

const write = name=>mutation(async ({builder},input)=>{
  try { return await builder[name](input) }
  catch (e) {
    if (e instanceof GraphQLError) fail(e.extensions.code)
    throw e
  }
})
export const builderQueries = {
  myBuilds:(_,args,ctx)=>ctx.builder.list(args.page),
  build:(_,args,ctx)=>ctx.builder.detail(args.id),
  checkBuild:(_,args,ctx)=>ctx.builder.check(args.items)
}
export const builderMutations = {saveBuild:write('save'),addBuildToCart:write('add')}

const revoke = write('revoke')
const clone = write('clone')
export const socialMutations = {
  shareBuild:write('share'),
  revokeShare:(_,args,ctx)=>revoke(_,{input:args},ctx),
  cloneSharedBuild:(_,args,ctx)=>clone(_,{input:args},ctx)
}
