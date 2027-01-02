// Explicit, local-only Dev43 bootstrap. Pass the local MySQL administrator password on stdin.
import {execFileSync} from 'node:child_process'
import {homedir} from 'node:os'
import {join} from 'node:path'
import {mkdirSync,readFileSync,writeFileSync} from 'node:fs'

const name='gear-calling-mysql-dev43'
const options={encoding:'utf8',stdio:['pipe','pipe','pipe'],maxBuffer:64*1024*1024}
const docker=(args,input='')=>execFileSync('docker',args,{...options,input})
const auth=`set -eu
IFS= read -r MYSQL_PWD
export MYSQL_PWD
db() { mysql --no-defaults --protocol=socket -uroot --default-character-set=utf8mb4 --batch --skip-column-names --skip-reconnect "$@"; }
`
const flags="SELECT CONCAT(@@global.read_only,@@global.super_read_only)"
// Report only fixed labels. Never print input, mysql stderr, SQL or server data.
const checks = [
  ['MYSQL_VERSION', "VERSION()='8.0.46'"],
  ['INTERNAL_PORT', '@@port=3306'],
  ['EVENT_SCHEDULER', "@@global.event_scheduler='OFF'"],
  ['READ_ONLY', '@@global.read_only=1'],
  ['SUPER_READ_ONLY', '@@global.super_read_only=1'],
  ['CORE_TABLES', "(SELECT COUNT(*) FROM information_schema.tables WHERE table_schema='gear_calling_dev' AND table_type='BASE TABLE' AND engine='InnoDB')=43"],
  ['TRIGGERS', "(SELECT COUNT(*) FROM information_schema.triggers WHERE trigger_schema='gear_calling_dev')=7"],
  ['SCHEMAS', "(SELECT COUNT(*) FROM information_schema.schemata WHERE schema_name IN ('gear_calling_dev','gear_frame','gear_identity','gear_service','gear_write','ops005_lab'))=6"],
  ...['products','skus','categories','brands','inventory','stock_moves'].map(table=>
    ['NONEMPTY_'+table.toUpperCase(),'NOT EXISTS(SELECT 1 FROM gear_calling_dev.'+table+')']),
  ['SEED_ACTOR_EXISTS', "NOT EXISTS(SELECT 1 FROM gear_calling_dev.accounts WHERE email='be21b@seed.invalid')"]
]
const before = "SELECT CONCAT_WS(','," + checks.map(([label,condition])=>
  "IF("+condition+",NULL,'"+label+"')").join(',') + ")"
const dump='mysqldump --no-defaults --protocol=socket -uroot --single-transaction --quick --no-tablespaces --set-gtid-purged=OFF --hex-blob --routines --triggers --events --databases gear_calling_dev gear_frame gear_identity gear_service gear_write ops005_lab'
const apply=`
failed=$(db -e "${before}") || exit 12
[ -z "$failed" ] || exit 12
restore() {
  db -e 'SET GLOBAL super_read_only=ON' || exit 15
  [ "$(db -e '${flags}')" = 11 ] || exit 15
}
trap restore EXIT
trap 'exit 14' HUP INT TERM
db -e 'SET GLOBAL super_read_only=OFF'
db
`
let stage='local Docker target'
try {
  if (!['--apply','--check'].includes(process.argv[2]) || process.stdin.isTTY) throw Error()
  const endpoint=docker(['context','inspect','--format','{{.Endpoints.docker.Host}}']).trim()
  if (process.env.DOCKER_HOST || !/^(npipe|unix):/.test(endpoint)) throw Error()
  const id=docker(['inspect','--format','{{.Id}}',name]).trim()
  if (!/^[a-f0-9]{64}$/.test(id) || docker(['port',id,'3306/tcp']).trim()!=='127.0.0.1:3309') throw Error()
  stage='password input'
  const password=readFileSync(0,'utf8').replace(/\r?\n$/,'')
  if(!password || /[\r\n\0]/.test(password)) throw Error()
  const run=(cmd,input='')=>docker(['exec','-i',id,'sh','-c',auth+cmd],password+'\n'+input)
  stage='MySQL root login via container socket'
  if (run('db -e "SELECT 1"').trim()!=='1') throw Error()
  console.log('PASS root login')
  stage='metadata or catalog query'
  const failed=run('db -e "'+before+'"').trim()
  if (failed) {
    const labels=checks.map(([name])=>name).filter(name=>failed.split(',').includes(name))
    if (labels.length) stage='preflight: '+labels.join(', ')
    throw Error()
  }
  if (process.argv[2]==='--check') {
    console.log('PASS BE-21B preflight | read-only check, no import')
    process.exit(0)
  }
  stage='backup'
  const backup=run(dump)
  if(!backup.includes('-- Dump completed on ') || !backup.includes('CREATE TABLE `skus`')) throw Error()
  const dir=join(homedir(),'GEAR-private-backups')
  mkdirSync(dir,{recursive:true,mode:0o700})
  const path=join(dir,'BE21B-'+Date.now()+'.sql')
  writeFileSync(path,backup,{flag:'wx',mode:0o600})
  if(readFileSync(path,'utf8')!==backup) throw Error()
  console.log('Backup saved in GEAR-private-backups under your home directory.')
  const sql=readFileSync(new URL('./shop.sql',import.meta.url),'utf8').replaceAll('\r','')
  stage='transaction or verification'
  try {
    run(apply,sql+'\nCOMMIT;\n')
  } finally {
    stage='restore read-only flags: verify both flags immediately'
    if(run("db -e '"+flags+"'").trim()!=='11') {
      run("db -e 'SET GLOBAL super_read_only=ON'")
      if(run("db -e '"+flags+"'").trim()!=='11') throw Error()
    }
    stage='transaction or verification'
  }
  const counts=run('db gear_calling_dev -e "SELECT (SELECT COUNT(*) FROM products),(SELECT COUNT(*) FROM skus),(SELECT SUM(on_hand) FROM inventory),(SELECT COUNT(*) FROM stock_moves)"')
  if(counts.trim()!=='15\t18\t103\t14') throw Error()
  console.log('PASS BE-21B | 15 products, 18 SKUs, 103 units, 14 receipts | read-only 1/1')
} catch (error) {
  const code=String(error.stderr??'').match(/\bERROR (\d{4})\b/)?.[1]
  const detail=code==='1045'?' | ER_ACCESS_DENIED_ERROR (1045)':code?' | MySQL '+code:''
  console.error('STOP BE-21B |',stage+detail)
  process.exitCode=1
}
