// Fixed source query. Compare names, input modes, order and SQL types only.
const targets=[
  'gear_delivery_lab.delivery_quote','gear_delivery_lab.checkout_preview',
  'gear_service.quoted_order','gear_service.quoted_room','gear_status_lab.checkout_status',
  'gear_status_lab.host_room','gear_status_lab.receipt','gear_status_lab.orders_page',
  'gear_status_lab.cancel_order','gear_ops_lab.advance_order'
]
export const checkoutMetadata=`START TRANSACTION READ ONLY;
SELECT CONCAT(r.routine_schema,'.',r.routine_name),p.ordinal_position,p.parameter_mode,p.parameter_name,p.dtd_identifier
FROM information_schema.routines r LEFT JOIN information_schema.parameters p
 ON p.specific_schema=r.routine_schema AND p.specific_name=r.routine_name AND p.routine_type='PROCEDURE'
WHERE r.routine_type='PROCEDURE' AND CONCAT(r.routine_schema,'.',r.routine_name) IN (${targets.map(t=>"'"+t+"'").join(',')})
ORDER BY 1,2;
ROLLBACK;`

export function assessCheckout(sql,output) {
  const rows=output.trim().split(/\r?\n/).map(line=>line.split('\t'))
  return targets.map(target=>{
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
  const result=assessCheckout(sql,output)
  const missing=result.filter(([,state])=>state!=='MATCH')
  console.log('INFO Checkout/Order signatures | '+(result.length-missing.length)+'/10 match | execution NOT RUN')
  if (missing.length) console.log('REVIEW '+missing.map(([target,state])=>target+'='+state).join(' '))
}
