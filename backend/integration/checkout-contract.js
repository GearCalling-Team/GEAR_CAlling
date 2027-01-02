import {readFileSync} from 'node:fs'

// Fixed source query. Compare names, input modes, order and SQL types only.
const targets=[
  'gear_delivery_lab.delivery_quote','gear_delivery_lab.checkout_preview',
  'gear_service.quoted_order','gear_service.quoted_room','gear_status_lab.checkout_status',
  'gear_status_lab.host_room','gear_status_lab.receipt','gear_status_lab.orders_page',
  'gear_status_lab.cancel_order','gear_ops_lab.advance_order'
]
const legacy=['gear_service.checkout_order','gear_service.checkout_room']
export const checkoutMetadata=`START TRANSACTION READ ONLY;
SELECT CONCAT(r.routine_schema,'.',r.routine_name),p.ordinal_position,p.parameter_mode,p.parameter_name,p.dtd_identifier
FROM information_schema.routines r LEFT JOIN information_schema.parameters p
 ON p.specific_schema=r.routine_schema AND p.specific_name=r.routine_name AND p.routine_type='PROCEDURE'
WHERE r.routine_type='PROCEDURE' AND CONCAT(r.routine_schema,'.',r.routine_name) IN (${[...targets,...legacy].map(t=>"'"+t+"'").join(',')})
ORDER BY 1,2;
ROLLBACK;`

export function assessCheckout(sql,output) {
  return compare(sql,output,targets)
}

export function legacyCheckout(output) {
  const sql=['13_checkout','14_party'].map(name=>readFileSync(
    new URL('../../database/lab/I5C/base/routines/'+name+'.inc',import.meta.url),'utf8')).join('\n')
  return compare(sql,output,legacy).map(([name,state])=>{
    const count=output.split(/\r?\n/).filter(row=>row.startsWith(name+'\t')).length
    return name+'('+count+')='+state
  }).join(' ')
}

function compare(sql,output,names) {
  const rows=output.trim().split(/\r?\n/).map(line=>line.split('\t'))
  return names.map(target=>{
    const name=target.split('.')[1]
    const begin=' PROCEDURE '+name+'('
    const parts=sql.split(begin)
    if (parts.length!==2) throw Error('Review LAB routine '+name)
    const signature=parts[1].split(/\)\s*(?:READS SQL DATA|MODIFIES SQL DATA|SQL SECURITY|BEGIN)/i)[0]
    const params=signature.split(/,\s*(?=(?:IN\s+)?p_)/i).map((s,i)=>{
      const spec=s.trim().replace(/^IN\s+/i,'').replace(/\s+/g,' ').replace(/BOOLEAN$/i,'tinyint(1)')
      return (i+1)+' in '+spec.toLowerCase()
    })
    const found=rows.filter(row=>row[0]===target).map(row=>row.slice(1).join(' ').toLowerCase())
    if (!found.length) return [target,'UNSEEN']
    const delta=params.findIndex((s,i)=>found[i]!==s)
    if (delta!==-1 || found.length!==params.length) return [target,'DELTA@'+(delta===-1?params.length+1:delta+1)]
    return [target,'MATCH']
  })
}

export function reportCheckout(sql,output) {
  console.log('INFO BE-22K legacy signatures only | '+legacyCheckout(output))
  const result=assessCheckout(sql,output)
  const missing=result.filter(([,state])=>state!=='MATCH')
  console.log('INFO Checkout/Order signatures | '+(result.length-missing.length)+'/10 match | execution NOT RUN')
  if (missing.length) console.log('REVIEW '+missing.map(([target,state])=>target+'='+state).join(' '))
}

// Names only. A related procedure is never an automatic substitute.
export const relatedMetadata=`START TRANSACTION READ ONLY;
SELECT CONCAT(routine_schema,'.',routine_name)
FROM information_schema.routines
WHERE routine_type='PROCEDURE'
AND routine_schema IN ('gear_service','gear_write','gear_frame','gear_calling_dev','ops005_lab','gear_identity')
AND routine_name REGEXP 'checkout|delivery|order|quote|receipt|room_sale'
ORDER BY 1;
ROLLBACK;`

export function relatedNames(output) {
  const names=output.trim().split(/\r?\n/).filter(n=>n && !targets.includes(n))
  if(names.some(n=>!/^\w+\.\w+$/.test(n))) throw Error('Invalid routine name')
  return names.join(' ') || 'none'
}
