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
