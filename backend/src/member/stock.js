import { GraphQLError } from 'graphql'
import { positive, reject, utc } from './validation.js'

// Proposed LAB fields only. Require the original version and stable identifiers on retries.
export const stockExtension = `
  extend type Inventory { version: Version! }
  extend input StockInput {
    expectedVersion: Version!
    requestKey: String!
    sourceRef: String!
    reasonCode: String!
  }
`

const problems = new Map([
  ['DENIED','FORBIDDEN'],['INVALID','INVALID_INPUT'],['INVALID_PAGE','INVALID_INPUT'],
  ['INVALID_DATE_RANGE','INVALID_INPUT'],['STALE_VERSION','VERSION_CONFLICT'],
  ['MISSING_SKU','NOT_FOUND'],['REQUEST_CONFLICT','REQUEST_CONFLICT'],
  ['DUPLICATE_SOURCE','DUPLICATE_SOURCE'],['STOCK_RANGE','STOCK_RANGE']
])

function int(value) {
  const n = Number(value)
  if (value==null || !Number.isInteger(n) || n<0 || n>2147483647) reject('OUT_OF_RANGE')
  return n
}

function reference(value,max) {
  if (!value.isWellFormed() || !value || value.trim()!==value ||
      /[\x00-\x1f\x7f]/.test(value) || Buffer.byteLength(value)>max) reject('INVALID_INPUT')
  return value
}

export function stockService(pools,session) {
  async function call(pool,sql,args) {
    const token = session()
    if (token?.length!==32) reject('UNAUTHENTICATED')
    const [sets] = await pools[pool].execute(sql,[token,...args])
    const head = sets[0][0]
    const result = Object.values(head)[0]
    if (problems.has(result)) reject(problems.get(result))
    return {head,rows:sets[1],result}
  }

  async function list(mode,{page,skuId}) {
    const {number=1,size=12} = page ?? {}
    if (number<1 || ![9,12].includes(size)) reject('INVALID_INPUT')
    const {head,rows} = mode==='inventory'
      ? await call('stockRead','CALL gear_reports_lab.inventory_page(?,?,?)',[number,size])
      : await call('reports','CALL gear_reports_lab.admin_page(?,?,?,?,?)',
        [mode,mode==='STOCK' ? positive(skuId) : null,number,size])
    const totalCount = int(head.totalCount)
    const totalPages = Math.ceil(totalCount/size)
    const items = rows.map(row=>{
      if (mode==='inventory') return {skuId:row.skuId,onHand:int(row.onHand),version:String(row.version)}
      const at = row.at.replace(' ','T')+'Z'
      if (mode==='AUDIT') return {id:row.id,action:row.action,at,correlationId:null}
      return {id:row.id,skuId:row.skuId,orderId:row.orderId,
        before:int(row.before),after:int(row.after),reason:row.reason,at}
    })
    return {items,pageInfo:{page:number,pageSize:size,totalCount,totalPages,
      hasNextPage:number<totalPages,hasPreviousPage:number>1}}
  }

  async function sales({from,to}) {
    const start = utc(from)
    const end = utc(to)
    if (!start || !end || start>=end) reject('INVALID_INPUT')
    const {head} = await call('sales','CALL gear_ops_lab.sales_summary(?,?,?)',[start,end])
    if (!/^\d{1,18}$/.test(head.total)) reject('OUT_OF_RANGE')
    return {completedCount:int(head.completedCount),total:String(head.total)}
  }

  async function adjust(input) {
    const {skuId,delta,expectedVersion,requestKey,sourceRef,reasonCode,reason} = input
    const note = reason.trim()
    if (!delta || !note || [...note].length>255 ||
      !['DAMAGED','LOST','EXPIRED','STOCKTAKE','DATA_CORRECTION','OTHER'].includes(reasonCode)) {
      reject('INVALID_INPUT')
    }
    const {result} = await call('adjust','CALL gear_reports_lab.adjust_only(?,?,?,?,?,?,?,?)',
      [positive(skuId),delta,positive(expectedVersion),reference(requestKey,60),
        reference(sourceRef,90),reasonCode,note])
    if (!/^(CREATED|REPLAY)\/[1-9]\d*$/.test(result)) throw new Error('Unexpected adjustment result')
  }
  return {list,sales,adjust}
}

export const stockQueries = {
  inventory: (_,args,{stock})=>stock.list('inventory',args),
  stockMoves: (_,args,{stock})=>stock.list('STOCK',args),
  auditEvents: (_,args,{stock})=>stock.list('AUDIT',args),
  salesSummary: (_,args,{stock})=>stock.sales(args)
}

export async function adjustStock(_, {input}, {stock}) {
  try {
    await stock.adjust(input)
    return {ok:true,errors:[]}
  } catch (error) {
    if (!(error instanceof GraphQLError)) throw error
    const code = error.extensions.code
    return {ok:false,errors:[{code,messageKey:'api.'+code,retryable:false}]}
  }
}
