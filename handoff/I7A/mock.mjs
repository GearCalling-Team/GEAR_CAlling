import {readFileSync} from 'node:fs'
import {createServer} from 'node:http'
import {pathToFileURL} from 'node:url'

const names=['ShopFirstPage','CurrentBuyer','PersonalCart','ProductDetail','SkuDetail']
const clean=s=>s.replace(/#[^\n\r]*/g,'').replace(/[\s,]+/g,'')
export const docs=Object.fromEntries(names.map(n=>[n,readFileSync(new URL('./contracts/'+n+'.graphql',import.meta.url),'utf8')]))
const items=Array.from({length:10},(_,i)=>({
  id:String(i+1), name:'GEAR Demo '+(i+1),
  skus:{items:[{id:String(i+101),code:'DEMO-'+(i+101),status:'LIVE',unitPrice:String(100000+5000*i),available:i!==1}],
    pageInfo:{totalCount:1,hasNextPage:false}}
}))
const fail=code=>({errors:[{message:code,extensions:{code}}]})
export function reply(body,mode='guest'){
 const name=body?.operationName
 if(!names.includes(name)||typeof body.query!=='string'||clean(body.query)!==clean(docs[name])) return fail('MOCK_DOCUMENT_MISMATCH')
 if(!['guest','member','empty','revoked'].includes(mode)) return fail('MOCK_MODE_INVALID')
 const id=body.variables?.id
 if(['ProductDetail','SkuDetail'].includes(name)&&!['string','number'].includes(typeof id))return fail('MOCK_ID_REQUIRED')
 const data=x=>({data:x})
 if(name==='ShopFirstPage')return data({products:{items:items.slice(0,9),pageInfo:{page:1,pageSize:9,totalCount:10,totalPages:2,hasNextPage:true}}})
 if(name==='ProductDetail')return data({product:items.find(x=>x.id===String(id))??null})
 if(name==='SkuDetail')return data({sku:items.flatMap(x=>x.skus.items).find(x=>x.id===String(id))??null})
 if(mode==='revoked')return fail('UNAUTHENTICATED')
 if(name==='CurrentBuyer')return data({me:mode==='guest'?null:{id:'21',displayName:'Demo Member',roles:['MEMBER']}})
 if(mode==='guest')return fail('UNAUTHENTICATED')
 return data({myCart:mode==='empty'?null:{id:'31',version:'1',subtotal:'100000'}})
}
export const app=createServer(async(req,res)=>{
 const send=(code,obj)=>{res.writeHead(code,{'content-type':'application/json','cache-control':'no-store'});res.end(JSON.stringify(obj))}
 const origin=req.headers.origin
 if(origin&&!/^http:\/\/(localhost|127\.0\.0\.1):5173$/.test(origin))return send(403,fail('ORIGIN'))
 if(origin)res.setHeader('Access-Control-Allow-Origin',origin)
 res.setHeader('Access-Control-Allow-Headers','Content-Type, X-Mock-Mode')
 res.setHeader('Access-Control-Allow-Methods','POST, OPTIONS')
 if(req.method==='OPTIONS')return send(204,null)
 if(req.url!=='/graphql'||req.method!=='POST')return send(404,fail('POST_GRAPHQL_ONLY'))
 if(req.headers.authorization||req.headers.cookie)return send(400,fail('NO_CREDENTIALS'))
 try{
  let buf=''
  req.setEncoding('utf8')
  for await(const chunk of req){buf+=chunk;if(buf.length>32768)return send(413,fail('TOO_LARGE'))}
  send(200,reply(JSON.parse(buf),req.headers['x-mock-mode']))
 }catch{send(400,fail('BAD_REQUEST'))}
})
if(process.argv[1]&&import.meta.url===pathToFileURL(process.argv[1]).href)
 app.listen(4017,'127.0.0.1',()=>console.log('I7 MOCK ONLY http://127.0.0.1:4017/graphql'))
