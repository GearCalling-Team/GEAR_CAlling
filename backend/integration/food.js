import assert from 'node:assert/strict'

// FR-FOD-001–005. Exercise the public projection and real personal-cart transactions.
export async function verifyFood({admin,staff,a,guest,fixture,audit,api,cancel}) {
  await fixture.query('CALL gear_service.seed_menu()')
  for (const pool of [api.food,api.foodCart,api.combo]) {
    await assert.rejects(pool.query('SELECT * FROM gear_calling_dev.skus LIMIT 0'),{errno:1142})
  }
  const menu = async (page,filter='')=>{
    const {data,errors} = await guest.post('query($i:PageInput!){foodMenu(page:$i,filter:{categoryId:"50" '+filter+
      '}){items{id skus{items{id available unitPrice specs}}} pageInfo{totalCount hasNextPage}}}',page)
    assert.equal(errors,undefined)
    return data.foodMenu
  }
  const first = await menu({size:9})
  const second = await menu({size:9,number:2})
  const ids = [...first.items,...second.items].map(p=>p.id).sort()
  assert.equal(first.items.length,9)
  assert.equal(first.pageInfo.totalCount,10)
  assert.deepEqual(ids,['501','502','503','504','505','506','507','508','510','512'])
  assert.deepEqual((await menu({size:12},'inStock:false')).items.map(p=>p.id).sort(),['503','512'])
  const cheap = await menu({size:12},'maxPrice:"35000"')
  assert.equal(cheap.items.length,8)
  assert.equal((await guest.post('{sku(id:"601"){id}}')).data.sku,null)
  assert.deepEqual((await guest.post('{foodMenu(filter:{search:"Shop SQL 11"}){items{skus{items{specs}}}}}')).data.foodMenu.items[0].skus.items[0].specs,{})
  console.log('PASS T76–T77 public food pages, price, availability, hidden dishes and Shop isolation')

  const read = async()=> (await staff.post('{myCart{id version subtotal lines{skuId quantity sku{id}}}}')).data.myCart
  const start = (await staff.run('ensureMyCart')).cart
  assert.equal(start.subtotal,'0')
  const edit = (cart,skuId,quantity)=>({cartId:cart.id,expectedCartVersion:cart.version,skuId,quantity,
    expectedUnitPrice:quantity===0?null:['610','612'].includes(skuId)?'75000':'35000'})
  const set = async (...args)=>(await staff.run('setFoodLine',edit(...args))).cart
  const two = edit(start,'601',2)
  await guest.run('setFoodLine',two,'UNAUTHENTICATED')
  await a.run('setFoodLine',two,'FORBIDDEN')
  await staff.run('setFoodLine',{...two,expectedRoomVersion:'1'},'FORBIDDEN')
  await staff.run('setFoodLine',{...two,expectedUnitPrice:'0'},'PRICE_CHANGED')
  await staff.run('setFoodLine',{...two,quantity:-1},'INVALID_INPUT')
  await staff.run('setFoodLine',edit(start,'101',1),'NOT_FOUND')
  await staff.run('setFoodLine',edit(start,'609',1),'NOT_FOUND')
  await staff.run('setFoodLine',edit(start,'603',1),'OUT_OF_STOCK')
  await staff.run('setFoodLine',edit(start,'101',0),'NOT_FOUND')
  await staff.run('setFoodLine',edit(start,'612',1),'OUT_OF_STOCK')
  const fraction = await staff.post('mutation($i:CartLineInput!){setFoodLine(input:$i){errors{code}}}',{...two,quantity:1.5},undefined,400)
  assert.ok(fraction.errors.length)
  const added = await set(start,'601',2)
  assert.equal(added.subtotal,'70000')
  assert.equal((await read()).lines[0].sku.id,'601')
  await staff.run('setFoodLine',two,'VERSION_CONFLICT')
  const one = await set(added,'601',1)
  assert.equal(one.subtotal,'35000')
  const removed = await set(one,'601',0)
  assert.equal(removed.subtotal,'0')
  assert.deepEqual(removed.lines,[])
  console.log('PASS T78–T79 owner, expected price, add, change, remove and stale cart')

  const stock = async()=> (await audit.query(
    'SELECT on_hand FROM gear_calling_dev.inventory WHERE sku_id IN (601,602,610) ORDER BY sku_id'))[0].map(r=>Number(r.on_hand))
  const combo = await set(removed,'610',1)
  await staff.run('setFoodLine',edit(combo,'601',2),'OUT_OF_STOCK')
  assert.equal((await read()).version,combo.version)
  const full = await set(combo,'601',1)
  assert.equal(full.subtotal,'110000')
  await staff.run('setFoodLine',edit(full,'610',2),'OUT_OF_STOCK')
  assert.equal((await read()).subtotal,'110000')
  assert.deepEqual(await stock(),[3,3])
  console.log('PASS T80–T81 combined serving demand, rollback and unchanged inventory')

  const recipe = {comboId:'611',expectedVersion:'1',parts:[{skuId:'601',quantity:2},{skuId:'602',quantity:1}]}
  await guest.run('saveCombo',recipe,'UNAUTHENTICATED')
  await a.run('saveCombo',recipe,'FORBIDDEN')
  await staff.run('saveCombo',recipe,'FORBIDDEN')
  await admin.run('saveCombo',{...recipe,comboId:'610'},'RECIPE_LOCKED')
  await admin.run('saveCombo',{...recipe,comboId:'501'},'NOT_FOUND')
  for (const skuId of ['601','101','609','610']) {
    await admin.run('saveCombo',{...recipe,parts:[recipe.parts[0],{skuId,quantity:1}]},'INVALID_INPUT')
  }
  const parts = async()=> (await audit.query(
    'SELECT part_id,quantity FROM gear_calling_dev.combo_parts WHERE combo_id=611 ORDER BY part_id'))[0]
    .map(r=>({skuId:String(r.part_id),quantity:Number(r.quantity)}))
  assert.deepEqual(await parts(),[])
  const writes = await Promise.all([1,2].map(()=>admin.post('mutation($i:ComboInput!){saveCombo(input:$i){ok errors{code}}}',recipe)))
  assert.deepEqual(writes.flatMap(r=>r.data.saveCombo.errors.map(e=>e.code)),['VERSION_CONFLICT'])
  assert.equal(writes.filter(r=>r.data.saveCombo.ok).length,1)
  assert.deepEqual(await parts(),recipe.parts)
  await admin.run('saveCombo',{...recipe,expectedVersion:'2',parts:[recipe.parts[1],recipe.parts[1]]},'INVALID_INPUT')
  assert.deepEqual(await parts(),recipe.parts)
  assert.equal((await menu({size:12})).pageInfo.totalCount,10)
  console.log('PASS T82–T83 Admin draft recipe, invalid parts, published lock and version race')

  const input = {cartId:full.id,expectedCartVersion:full.version,
    address:{recipient:'LAB',phone:'0000000000',address:'LAB-ZONE-A'}}
  const quote = await staff.post('query($i:CheckoutPreviewInput!){checkoutPreview(input:$i){quoteToken total deliveryFee}}',input)
  const {quoteToken,total,deliveryFee} = quote.data.checkoutPreview
  const placed = await staff.post('mutation($i:CheckoutInput!){checkout(input:$i){order{id version} errors{code}}}',
    {...input,approvedTotal:total,approvedDeliveryFee:deliveryFee,quoteToken,requestKey:'lab-combo'})
  assert.deepEqual(placed.data.checkout.errors,[])
  assert.deepEqual(await stock(),[0,2])
  assert.equal((await cancel(admin,placed.data.checkout.order)).order.state,'CANCELLED')
  assert.deepEqual(await stock(),[3,3])
  console.log('PASS T84 combo checkout consumes three servings once and cancellation restores them')
}
