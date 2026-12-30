import {readFileSync} from 'node:fs'
import assert from 'node:assert/strict'
const read = path => readFileSync(new URL(path, import.meta.url),'utf8').trim().replaceAll('\r','')
const fields = new Set()
const sdl = read('../../docs/08-API/schema.graphql')
// The repository SDL declares one root field per line. Do not parse nested input defaults as types.
for (const root of ['Query','Mutation']) {
  const body = sdl.split('type '+root+' {\n')[1]?.split('\n}')[0]
  assert(body, 'Missing root '+root)
  for (const [,name] of body.matchAll(/^\s*(\w+)\s*[:(]/gm)) fields.add(root+'.'+name)
}
const keys = path => read(path).split('\n').slice(1).map(line => line.split(',').slice(0,3).join(',')).sort()
const rows = keys('API_PROGRESS.csv')
assert.deepEqual(rows, keys('../API-I6I/Operations60.csv'), 'Progress and I6I differ')
assert.equal(rows.length,60)
assert.equal(new Set(rows.map(x=>x.split(',')[0])).size,60)
for (const row of rows) {
  const [,root,name] = row.split(',')
  assert(fields.delete(root+'.'+name),row)
}
assert.equal(fields.size,0)
console.log('60 operation IDs and root names MATCH | SDL + I6I + progress')
