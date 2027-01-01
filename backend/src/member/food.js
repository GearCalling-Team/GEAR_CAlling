import { fail, mutation } from './payload.js'

function id(value) {
  if (typeof value!=='string' || !/^[1-9]\d{0,19}$/.test(value) || BigInt(value)>18446744073709551615n) fail('INVALID_INPUT')
  return value
}

export function comboService(call,session) {
  return async ({comboId,expectedVersion,parts})=>{
    if (session()?.length!==32) fail('UNAUTHENTICATED')
    if (!parts.length || parts.length>64) fail('INVALID_INPUT','parts')
    // SQL checks the integer JSON type. Preserve large IDs without rounding to JS numbers.
    const recipe = '['+parts.map(({skuId,quantity})=>{
      if (quantity<=0) fail('INVALID_INPUT','parts')
      return '{"sku_id":'+id(skuId)+',"quantity":'+quantity+'}'
    }).join(',')+']'
    const [row] = await call('combo','CALL gear_service.combo_draft(?,?,?,?)',
      [session(),id(comboId),id(expectedVersion),recipe])
    const status = Object.values(row)[0]
    if (status==='DENIED') fail('FORBIDDEN')
    if (status==='STALE_SKU') fail('VERSION_CONFLICT','expectedVersion')
    if (status==='NO_DATA') fail('NOT_FOUND','comboId')
    if (status==='RECIPE_LOCKED') fail('RECIPE_LOCKED','comboId')
    if (status!=='CHANGED/'+comboId) fail('INVALID_INPUT','parts')
    return {ok:true}
  }
}

export const foodMutations = {
  setFoodLine:mutation(async ({carts},input)=>({cart:await carts.setFood(input)})),
  saveCombo:mutation(({saveCombo},input)=>saveCombo(input))
}
