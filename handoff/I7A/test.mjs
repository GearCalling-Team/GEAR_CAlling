import './check.mjs'
import {app,docs} from './mock.mjs'
import assert from 'node:assert/strict'
import {once} from 'node:events'
app.listen(0,'127.0.0.1')
await once(app,'listening')
let count=0
try{
 async function call(operationName,mode='guest',id,query=docs[operationName]){
 const r=await fetch('http://127.0.0.1:'+app.address().port+'/graphql',{method:'POST',headers:{'Content-Type':'application/json','X-Mock-Mode':mode,Origin:'http://localhost:5173'},body:JSON.stringify({operationName,query,variables:{id}})})
 assert.equal(r.status,200)
 count++
 return r.json()
 }
 const shop=(await call('ShopFirstPage')).data.products
 assert.equal(shop.items.length,9)
 assert.equal(shop.pageInfo.totalCount,10)
 assert(shop.items.every(i=>i.skus.items.every(k=>k.status==='LIVE')))
 assert.deepEqual((await call('ProductDetail','guest','1')).data.product,shop.items[0])
 assert.equal((await call('SkuDetail','guest','102')).data.sku.available,false)
 assert.equal((await call('ProductDetail','guest','999')).data.product,null)
 assert.equal((await call('SkuDetail','guest','999')).data.sku,null)
 assert.equal((await call('CurrentBuyer')).data.me,null)
 assert.equal((await call('CurrentBuyer','member')).data.me.id,'21')
 assert.equal((await call('PersonalCart')).errors[0].message,'UNAUTHENTICATED')
 assert.equal((await call('PersonalCart','empty')).data.myCart,null)
 assert.equal((await call('PersonalCart','member')).data.myCart.subtotal,'100000')
 for(const n of ['CurrentBuyer','PersonalCart'])assert.equal((await call(n,'revoked')).errors[0].message,'UNAUTHENTICATED')
 assert.equal((await call('SkuDetail')).errors[0].message,'MOCK_ID_REQUIRED')
 assert.equal((await call('CurrentBuyer','member',null,'query CurrentBuyer { me { email } }')).errors[0].message,'MOCK_DOCUMENT_MISMATCH')
 console.log(count+' HTTP mock checks PASS | GraphQL resolvers NOT RUN | Dev untouched')
}finally{app.close()}
