import { readFileSync } from 'node:fs'
import { createRequire } from 'node:module'
import assert from 'node:assert/strict'

const require = createRequire(new URL('../../../backend/package.json', import.meta.url))
const { parse, buildSchema, validate } = require('graphql')
const read = path => readFileSync(new URL(path, import.meta.url),'utf8')
const schema = buildSchema(read('../../../docs/08-API/schema.graphql'))
const doc = parse(read('./A3.graphql'))
assert.deepEqual(validate(schema,doc).map(e=>e.message),[])
const roots = read('../../API-I6I/Operations60.csv').split(/\r?\n/).map(l=>l.split(',',3))
for (const [i,id] of ['API-DEL-040','API-ORD-041','API-ORD-042','API-ORD-043'].entries()) {
  const op = doc.definitions[i]
  const [,kind,name] = roots.find(r=>r[0]===id)
  assert.equal(op.operation,kind.toLowerCase())
  assert.equal(op.selectionSet.selections.length,1)
  assert.equal(op.selectionSet.selections[0].name.value,name)
  console.log('VALID',id,name)
}
assert.equal(doc.definitions.length,4)
console.log('A3 documents match SDL and I6I. Static check only. Run npm run check:db for resolvers and SQL.')
