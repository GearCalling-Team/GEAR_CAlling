import test from 'node:test'
import assert from 'node:assert/strict'
import { readFileSync } from 'node:fs'
import { memberSchema } from '../integration/member-schema.js'

test('BE-22A / FR-IAM-005 · procedure inventories cover all LAB API grants',()=>{
  const {sql}=memberSchema()
  const all=[...new Set(Array.from(sql.matchAll(/GRANT EXECUTE ON PROCEDURE (\w+\.\w+) TO 'be05_(\w+)'/g))
    .filter(([, ,role])=>!['verify','fixture','audit'].includes(role)).map(([,name])=>name))].sort()
  const core=all.filter(name=>!name.includes('_lab.'))
  assert.equal(all.length,49)
  assert.equal(core.length,23)
  for (const [file,expected] of [['BE-20-readonly',all],['BE-20B-dev43',core],['BE-22A',core]]) {
    const text=readFileSync(new URL('../../handoff/I7A/'+file+'.sql',import.meta.url),'utf8')
    const actual=Array.from(text.matchAll(/'(gear_\w+)' AS db_name, '(\w+)' AS (?:object_name|proc_name)/g))
      .filter(m=>!m.input.slice(0,m.index).endsWith("'VIEW' AS kind, ")).map(([,s,n])=>s+'.'+n).sort()
    assert.deepEqual(actual,expected,file)
  }
})

test('BE-22B · all nine Dev43 gaps and eleven supporting procedures are checked read-only',()=>{
  const text=readFileSync(new URL('../../handoff/I7A/BE-22B.sql',import.meta.url),'utf8').replace(/^--.*$/gm,'')
  const ids=Array.from(text.matchAll(/SELECT '(gear_\w+)'(?: AS db_name)?,\s*'(\w+)'(?: AS proc_name)?,\s*'(\w+)'/g))
  assert.equal(ids.length,20)
  assert.equal(new Set(ids.map(([,s,p])=>s+'.'+p)).size,20)
  assert.deepEqual(ids.filter(m=>['DELTA','UNRESOLVED'].includes(m[3])).map(m=>m[2]).sort(),
    ['catalog_edit','check_quantity','combo_draft','food_set_line','invite_reply','quoted_order','quoted_room','room_control','room_invite'])
  assert.doesNotMatch(text,/\b(CALL|ALTER|INSERT|UPDATE|DELETE|DROP|CREATE|GRANT|REVOKE|ROUTINE_DEFINITION)\b/i)
  assert.equal(text.split(';').length,2)
})
