import { Unauthenticated } from '../self/service.js'
import { fail } from './payload.js'

const unsigned = s => typeof s === 'string' && /^[1-9][0-9]{0,19}$/.test(s) && BigInt(s)<=18446744073709551615n
const status = rows => Object.values(rows[0] ?? {})[0]

export function sqlCarts(call, session, catalog, menu, be22c=false, cartV2=false) {
  async function read() {
    const rows = await call('self',be22c ? 'CALL gear_service.be22c_cart(?)' : 'CALL gear_read_lab.my_cart_read(?)',[session()])
    const head = rows[0]
    if (head?.result === 'NO_CART') return null
    if (head?.result === 'UNAUTHENTICATED') throw new Unauthenticated()
    if (head?.result !== 'CART') throw new Error('Cart read denied')
    return {
      id:String(head.cart_id), version:String(head.cart_version), subtotal:String(head.subtotal),
      lines:rows.filter(row=>row.line_id != null).map(row=>({
        id:String(row.line_id),skuId:String(row.sku_id),quantity:row.quantity,
        seenPrice:String(row.seen_price),addedBy:{id:String(row.added_by)}
      }))
    }
  }
  async function current() {
    if (!session()?.length) fail('UNAUTHENTICATED')
    try { return await read() } catch (error) {
      if (error instanceof Unauthenticated) fail('UNAUTHENTICATED')
      throw error
    }
  }
  async function edit(input, remove, food=false) {
    const source = food ? menu : catalog
    const cart = await current()
    if (!cart || input.expectedRoomVersion != null || cart.id !== input.cartId) fail('FORBIDDEN')
    if (cart.version !== input.expectedCartVersion) fail('VERSION_CONFLICT','expectedCartVersion')
    const line = remove ? cart.lines.find(item=>item.id === input.lineId) : cart.lines.find(item=>item.skuId === input.skuId)
    if (remove && !line) fail('FORBIDDEN')
    const id = remove ? line.skuId : input.skuId
    const qty = remove ? 0 : input.quantity
    const price = input.expectedUnitPrice ?? null
    if (!unsigned(id) || qty < 0) fail('INVALID_INPUT')
    if (qty === 0 ? price !== null : typeof price !== 'string' || !/^(0|[1-9][0-9]{0,17})$/.test(price)) {
      fail('INVALID_INPUT','expectedUnitPrice')
    }
    if (qty > 0) {
      const sku = await source.sku(id)
      if (!sku) fail('NOT_FOUND','skuId')
      if (price !== sku.unitPrice) fail('PRICE_CHANGED','expectedUnitPrice',{currentUnitPrice:sku.unitPrice})
      if (!food) {
        const [stock] = be22c
          ? await call('cart','CALL gear_service.be22c_quantity(?,?,?)',[session(),id,qty])
          : await call('cart','CALL gear_service.check_quantity(?,?)',[id,qty])
        if (stock.result === 'UNAUTHENTICATED' || stock.result === 'FORBIDDEN') fail(stock.result)
        if (Number(stock.enough) !== 1) fail('OUT_OF_STOCK','quantity')
      }
      const others = cart.lines.reduce((sum,l)=>l===line ? sum : sum+BigInt(l.quantity)*BigInt(l.seenPrice),0n)
      if (others+BigInt(qty)*BigInt(price)>999999999999999999n) fail('INVALID_INPUT','quantity')
    }
    const rows = await call(food?'foodCart':'cart',
      food?'CALL gear_service.food_set_line(?,?,?,?,?,?)':
        cartV2?'CALL gear_service.cart_set_line_v2(?,?,?,?,?,?)':'CALL gear_service.cart_set_line(?,?,?,?,?,?)',
      [session(),cart.id,cart.version,id,String(qty),price])
    const code = status(rows)
    if (code === 'SHORT') fail('OUT_OF_STOCK','quantity')
    if (code === 'STALE_CART') fail('VERSION_CONFLICT','expectedCartVersion')
    if (code === 'PRICE_CHANGED') fail('PRICE_CHANGED','expectedUnitPrice',{currentUnitPrice:(await source.sku(id))?.unitPrice})
    if (code === 'UNAVAILABLE') fail('NOT_FOUND','skuId')
    if (!/^(CHANGED|UNCHANGED)\/[0-9]+$/.test(code)) fail('FORBIDDEN')
    return current()
  }
  return {
    read,
    async ensure() {
      if (await current() === null) {
        const rows = await call('cart','CALL gear_service.cart_open(?)',[session()])
        if (status(rows) !== 'CART') fail('FORBIDDEN')
      }
      return current()
    },
    setFood: input=>edit(input,false,true),
    set: (_,input) => edit(input,false),
    remove: (_,input) => edit(input,true)
  }
}
