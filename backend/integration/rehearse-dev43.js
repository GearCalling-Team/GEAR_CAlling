import {spawnSync} from 'node:child_process'
import {readFileSync} from 'node:fs'
import {randomBytes} from 'node:crypto'
import {sourceSQL,snapshot,rehearse} from './be22d.js'

let stage='local Docker Desktop', target, source
const valid = id=>/^[0-9a-f]{64}$/.test(id)
function docker(args,input,options={}) {
  const result=spawnSync('docker',args,{input,encoding:'utf8',timeout:90000,windowsHide:true,...options})
  if (result.status!==0) {
    const errno=result.stderr?.match(/ERROR (\d+) \(/)?.[1]
    throw Object.assign(new Error(),{code:errno==='1142'?'TABLE_DENIED':errno?'MYSQL_'+errno:'DOCKER_FAILED'})
  }
  return result.stdout.trim()
}

// The only SQL accepted by the source is the fixed read-only batch.
function readSource() {
  const password=readFileSync(0,'utf8').replace(/\r?\n$/,'')
  if (!password || /[\r\n\0]/.test(password)) throw Error()
  return docker(['exec','-i',source,'sh','-ec',
    'IFS= read -r MYSQL_PWD; export MYSQL_PWD; exec mysql --no-defaults --protocol=socket -uroot -NB --default-character-set=utf8mb4'],
    password+'\n'+sourceSQL)
}
function isolated(sql,password) {
  if (!valid(target) || target===source) throw Error()
  const auth=password?'IFS= read -r MYSQL_PWD; export MYSQL_PWD;':'export MYSQL_PWD="$MYSQL_ROOT_PASSWORD";'
  return docker(['exec','-i',target,'sh','-ec',auth+
    ' exec mysql --no-defaults --protocol=socket -NB --default-character-set=utf8mb4 -u'+(password?'gc22d_reader':'root')],
    password?password+'\n'+sql:sql)
}
try {
  const endpoint=docker(['context','inspect','--format','{{.Endpoints.docker.Host}}'])
  if (process.env.DOCKER_HOST || !/^(npipe|unix):/.test(endpoint)) throw Error()
  source=docker(['inspect','--type','container','--format','{{.Id}}','gear-calling-mysql-dev43'])
  if (!valid(source) || docker(['port',source,'3306/tcp'])!=='127.0.0.1:3309') throw Error()
  stage='Dev43 read-only, GC21-CPU-A and MEMBER cart.own'
  const data=readSource()
  snapshot(data)
  console.log('PASS BE-22D source read-only | 43 tables, sample SKU and role')
  stage='new isolated MySQL 8.0.46'
  target=docker(['run','--detach','--rm','--pull=never','--network=none','--label','gear.task=be22d',
    '--tmpfs','/var/lib/mysql:rw,size=1g','--env','MYSQL_ROOT_PASSWORD','--env','MYSQL_ROOT_HOST=localhost',
    'mysql:8.0.46','--mysqlx=OFF'],undefined,{env:{...process.env,MYSQL_ROOT_PASSWORD:randomBytes(32).toString('hex')}})
  if (!valid(target) || target===source) throw Error()
  docker(['exec',target,'sh','-ec',`export MYSQL_PWD="$MYSQL_ROOT_PASSWORD"
    for i in $(seq 1 75); do
      if [ "$(mysql --no-defaults --protocol=socket -uroot -NBe 'SELECT VERSION() LIKE "8.0.46%" AND @@global.skip_networking=0' 2>/dev/null)" = 1 ]; then exit 0; fi
      sleep 1
    done
    exit 1`])
  stage='compare columns, party_actor, party_right and direct column grants'
  const next={contract:'install and check two owners, cart and stock',ownership:'revoked session',revocation:'rollback'}
  rehearse(data,sql=>isolated(sql),(password,sql)=>isolated(sql,password),step=>{
    console.log('PASS BE-22D '+step)
    stage=next[step]
  })
} catch (e) {
  const detail = ['SERVER_GUARD','SEED_MISSING','MEMBER_GRANT_MISSING'].includes(e.message)?e.message:e.code
  console.error((stage?.startsWith('compare') || !target?'BLOCKED':'FAIL')+' BE-22D | '+stage+' | '+(detail??'CHECK_FAILED'))
  process.exitCode=1
} finally {
  if (valid(target) && target!==source) {
    try {
      docker(['rm','-f','-v',target])
      console.log('Temporary BE-22D container removed.')
    } catch {
      console.error('FAIL cleanup BE-22D '+target.slice(0,12))
      process.exitCode=1
    }
  }
}
