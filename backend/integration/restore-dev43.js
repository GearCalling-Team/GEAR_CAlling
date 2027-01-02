import {checkoutMetadata,reportCheckout,relatedMetadata,relatedNames} from './checkout-contract.js'
import {memberSchema} from './member-schema.js'
import {verifyWrites} from './be22f.js'
import {spawnSync} from 'node:child_process'
import {readFileSync} from 'node:fs'
import {randomBytes} from 'node:crypto'
import assert from 'node:assert/strict'
import {checkSeed,preflight,schemas,targetPort,verifyClone} from './be22e.js'

let step='local Docker and source', source, target, testing=false
const valid=id=>/^[0-9a-f]{64}$/.test(id)
function docker(args,input,options={}) {
  const r=spawnSync('docker',args,{input,encoding:'utf8',maxBuffer:32*1024*1024,timeout:120000,windowsHide:true,...options})
  if (r.status!==0) {
    const errno=r.stderr?.match(/(?:ERROR |Got error: )(\d+)/)?.[1]
    throw Object.assign(new Error(),{code:errno?'MYSQL_'+errno:'DOCKER_FAILED'})
  }
  return r.stdout.trim()
}

const mysql='mysql --no-defaults --protocol=socket -uroot -NB --default-character-set=utf8mb4'
function capture() {
  const password=readFileSync(0,'utf8').replace(/\r?\n$/,'')
  if (!password || /[\r\n\0]/.test(password)) throw Error()
  const read=(cmd,sql='')=>docker(['exec','-i',source,'sh','-ec',
    'IFS= read -r MYSQL_PWD; export MYSQL_PWD; exec '+cmd],password+'\n'+sql)
  step='read-only source, six schemas and BE-21B seed only'
  const before=read(mysql,preflight)
  const seed=checkSeed(before)
  if (process.argv.includes('--be22f')) {
    step='read-only Checkout and Order signatures'
    reportCheckout(memberSchema().sql,read(mysql,checkoutMetadata))
    console.log('INFO BE-22J related names only | '+relatedNames(read(mysql,relatedMetadata)))
  }
  step='logical export in memory'
  // Only the approved seed tables carry rows. Auxiliary schemas supply definitions.
  const options='mysqldump --no-defaults --protocol=socket -uroot --default-character-set=utf8mb4 '+
    '--single-transaction --skip-lock-tables --no-tablespaces --set-gtid-purged=OFF --hex-blob --skip-comments '
  const ddl=read(options+'--no-data --skip-triggers --routines --databases '+schemas.join(' '))
  const rows=read(options+'--no-create-info --skip-triggers --skip-add-locks gear_calling_dev '+
    'roles permissions role_permissions accounts brands categories products skus inventory stock_moves audit_events')
  const triggers=read(options+'--no-create-info --no-data --triggers --databases '+schemas.join(' '))
  assert.equal(read(mysql,preflight),before)
  return {seed,dump:[ddl,'USE gear_calling_dev;',rows,triggers].join('\n')}
}
function lab(cmd,input) {
  assert.ok(valid(target) && target!==source)
  return docker(['exec','-i',target,'sh','-ec','export MYSQL_PWD="$MYSQL_ROOT_PASSWORD"; '+cmd],input)
}
const root=sql=>lab('exec '+mysql+' --binary-mode',sql)
try {
  const endpoint=docker(['context','inspect','--format','{{.Endpoints.docker.Host}}'])
  if (process.env.DOCKER_HOST || !/^(npipe|unix):/.test(endpoint)) throw Error()
  source=docker(['inspect','--type','container','--format','{{.Id}}','gear-calling-mysql-dev43'])
  if (!valid(source) || docker(['port',source,'3306/tcp'])!=='127.0.0.1:3309') throw Error()
  const copy=capture()
  console.log('PASS BE-22E read-only seed and logical export')
  step='create isolated MySQL'
  target=docker(['run','--detach','--rm','--pull=never','--label','gear.task=be22e',
    '--tmpfs','/var/lib/mysql:rw,size=1g','--publish','127.0.0.1::3306',
    '--env','MYSQL_ROOT_PASSWORD','--env','MYSQL_ROOT_HOST=localhost','mysql:8.0.46',
    '--mysqlx=OFF','--event-scheduler=OFF','--local-infile=OFF','--skip-log-bin'],undefined,
    {env:{...process.env,MYSQL_ROOT_PASSWORD:randomBytes(32).toString('hex')}})
  const port=targetPort(docker(['port',target,'3306/tcp']))
  lab(`for i in $(seq 1 90); do
    if [ "$(${mysql} -e 'SELECT @@global.skip_networking' 2>/dev/null)" = 0 ]; then exit 0; fi
    sleep 1
  done
  exit 1`)
  const uuid=root('SELECT @@server_uuid;')
  assert.match(uuid,/^[a-f0-9-]{36}$/)
  assert.notEqual(uuid,copy.seed.uuid)
  step='restore definitions, seeded rows and triggers'
  root(copy.dump)
  copy.dump=null
  const ca=lab('cat /var/lib/mysql/ca.pem')
  await verifyClone({root,verifyWrites:process.argv.includes('--be22f')?verifyWrites:null,seed:copy.seed,port,ca,stage:name=>{
    step=name
    if (name.startsWith('install')) testing=true
  }})
} catch (e) {
  console.error((testing && !step.startsWith('BE-22F dependencies')?'FAIL':'BLOCKED')+' restore | '+step+' | '+(e.code??'CHECK_FAILED'))
  process.exitCode=1
} finally {
  if (valid(target) && target!==source) {
    try {
      docker(['rm','-f','-v',target])
      console.log('Temporary BE-22E container removed.')
    } catch {
      console.error('FAIL cleanup BE-22E '+target.slice(0,12))
      process.exitCode=1
    }
  }
}
