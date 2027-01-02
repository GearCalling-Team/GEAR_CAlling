import assert from 'node:assert/strict'
import {readFileSync} from 'node:fs'
import {targetPort} from './be22e.js'

const absent=`SELECT (SELECT COUNT(*) FROM information_schema.schemata WHERE schema_name='gear_delivery_lab'),
 (SELECT COUNT(*) FROM mysql.user WHERE User IN ('i4m_owner','i4n_owner'));`

// The logical export preserves trigger definitions but excludes mysql.user.
// Only recreate the known, non-login SKU definer inside the verified clone.
const skuState=`SELECT
 (SELECT COUNT(*) FROM mysql.user WHERE User='sku_owner'),
 (SELECT COUNT(*) FROM mysql.user WHERE User='sku_owner' AND Host='localhost' AND account_locked='Y'),
 (SELECT COUNT(*) FROM mysql.tables_priv WHERE User='sku_owner'),
 (SELECT COUNT(*) FROM mysql.columns_priv WHERE User='sku_owner');`
const skuAbsent='0\t0\t0\t0'
function installSkuOwner(root,stage) {
  stage('BE-22J SKU trigger and definer preflight')
  const triggers=root(`SELECT trigger_name,action_timing,definer FROM information_schema.triggers
    WHERE trigger_schema='gear_calling_dev' AND event_object_table='skus' AND event_manipulation='UPDATE';`)
  assert.equal(triggers,'trg_04_sku_identity\tBEFORE\tsku_owner@localhost')
  assert.equal(root(skuState),skuAbsent)
  stage('BE-22J rename_permit dependency')
  assert.equal(root(`SELECT COUNT(*) FROM information_schema.columns
    WHERE table_schema='ops005_lab' AND table_name='rename_permit'
    AND column_name IN ('sku_id','conn_id','from_version','next_code');`),'4')
  stage('BE-22J locked SKU trigger owner on clone')
  root(`CREATE USER 'sku_owner'@'localhost' ACCOUNT LOCK;
    GRANT SELECT,UPDATE(code_locked,version),TRIGGER ON gear_calling_dev.skus TO 'sku_owner'@'localhost';
    GRANT SELECT ON ops005_lab.rename_permit TO 'sku_owner'@'localhost';`)
  assert.equal(root(skuState),'1\t1\t2\t2')
  console.log('PASS BE-22J SKU trigger | locked clone definer and scoped grants')
}

// Called only after the restore and BE-22I checks on a disposable server.
export async function withPreview({root,port,seed,stage},run) {
  targetPort('127.0.0.1:'+port)
  stage('BE-22J isolated delivery schema')
  assert.match(seed.uuid,/^[0-9a-f-]{36}$/)
  const uuid=root('SELECT @@server_uuid;')
  assert.match(uuid,/^[0-9a-f-]{36}$/)
  assert.notEqual(uuid,seed.uuid)
  assert.equal(root(absent),'0\t0')
  installSkuOwner(root,stage)
  const modules=['delivery','preview'].map(name=>readFileSync(
    new URL('../../database/lab/I5C/modules/install/'+name+'.sql',import.meta.url),'utf8')
    .replaceAll(/,'i4[mn]_api'@'%'/g,''))
  root(modules.join('\n')+`
    INSERT INTO gear_delivery_lab.demo_policy VALUES
      ('LAB-ZONE-A',UTC_TIMESTAMP()-INTERVAL 1 DAY,UTC_TIMESTAMP()+INTERVAL 1 DAY),
      ('LAB-OLD',UTC_TIMESTAMP()-INTERVAL 2 DAY,UTC_TIMESTAMP()-INTERVAL 1 DAY);
    GRANT EXECUTE ON PROCEDURE gear_delivery_lab.delivery_quote TO 'be22f_delivery'@'%';
    GRANT EXECUTE ON PROCEDURE gear_delivery_lab.checkout_preview TO 'be22f_preview'@'%';`)
  try {
    await run()
  } finally {
    root("DROP USER 'sku_owner'@'localhost';")
    assert.equal(root(skuState),skuAbsent)
  }
  stage('BE-22J remove temporary routes')
  root(`REVOKE EXECUTE ON PROCEDURE gear_delivery_lab.delivery_quote FROM 'be22f_delivery'@'%';
    REVOKE EXECUTE ON PROCEDURE gear_delivery_lab.checkout_preview FROM 'be22f_preview'@'%';
    DROP DATABASE gear_delivery_lab;
    DROP USER 'i4m_owner'@'localhost','i4n_owner'@'localhost';`)
  assert.equal(root(absent),'0\t0')
  console.log('PASS BE-22J temporary policy, quotes and owners removed (including SKU definer)')
}

export async function verifyPreview({a,b,edited,root,stage,skuId,seed,owner}) {
  stage('BE-22J HTTP delivery and preview')
  for(const id of [skuId,owner,seed.price,seed.qty]) assert.match(String(id),/^\d+$/)
  const address={recipient:'LAB Buyer',phone:'0000000000',address:'LAB-ZONE-A'}
  const quote={cartId:edited.id,address}
  const input={...quote,expectedCartVersion:edited.version}
  const snapshot=()=>root(`SELECT COUNT(*) FROM gear_calling_dev.orders;
    SELECT COUNT(*) FROM gear_calling_dev.stock_moves;
    SELECT on_hand,version FROM gear_calling_dev.inventory WHERE sku_id=${skuId};`)
  const before=snapshot()
  await b('deliveryQuote',quote,'FORBIDDEN')
  await b('checkoutPreview',input,'FORBIDDEN')
  await a('deliveryQuote',{...quote,address:{...address,address:'LAB-OLD'}},'POLICY_INACTIVE')
  await a('deliveryQuote',{...quote,address:{...address,address:'UNKNOWN'}},'OUT_OF_ZONE')
  assert.deepEqual(await a('deliveryQuote',quote),{fee:'0',mode:'FIXED',requiresApproval:false})
  await a('checkoutPreview',{...input,expectedCartVersion:'1'},'STALE_CART')
  await a('checkoutPreview',{...input,couponCode:'UNKNOWN'},'COUPON_INVALID')
  const version=()=>BigInt(root('SELECT version FROM gear_calling_dev.skus WHERE id='+skuId+';'))
  const originalVersion=version()
  for(const [table,key,field,prior,value,error] of [
    ['skus','id','unit_price',seed.price,BigInt(seed.price)+1n,'PRICE_CHANGED'],
    ['inventory','sku_id','on_hand',seed.qty,1,'SHORT']
  ]) {
    stage('BE-22J change '+field)
    const set=n=>root(`UPDATE gear_calling_dev.${table} SET ${field}=${n} WHERE ${key}=${skuId};`)
    set(value)
    try { await a('checkoutPreview',input,error) } finally { set(prior) }
  }
  stage('BE-22J verify SKU trigger and restored price')
  assert.equal(version(),originalVersion+2n)
  assert.equal(root('SELECT unit_price FROM gear_calling_dev.skus WHERE id='+skuId+';'),String(seed.price))
  assert.equal(root('SELECT COUNT(*) FROM gear_delivery_lab.quote_cache;'),'0')
  stage('BE-22J quote lifetime and totals')
  const p=await a('checkoutPreview',input)
  assert.ok(/^[A-F0-9]{64}$/.test(p.quoteToken))
  assert.deepEqual([p.cartId,p.cartVersion,p.subtotal,p.deliveryFee,p.discount,p.total],
    [edited.id,edited.version,edited.subtotal,'0','0',edited.subtotal])
  assert.equal(root(`SELECT COUNT(*),SUM(actor_id=${owner} AND used_at IS NULL AND
    expires_at BETWEEN UTC_TIMESTAMP(6)+INTERVAL 1 SECOND AND UTC_TIMESTAMP(6)+INTERVAL 5 MINUTE
    AND token_digest=UNHEX(SHA2('${p.quoteToken}',256))) FROM gear_delivery_lab.quote_cache;`),'1\t1')
  assert.equal(snapshot(),before)
  assert.deepEqual(await a('myCart'),edited)
  console.log('PASS BE-22J deliveryQuote + checkoutPreview | owner, policy, cart, price, stock, totals and TTL')
}
