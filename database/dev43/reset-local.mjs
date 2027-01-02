// Owner-operated Dev43 only. https://dev.mysql.com/doc/refman/8.0/en/resetting-permissions.html
import {execFileSync} from 'node:child_process'
import {readFileSync} from 'node:fs'
import {randomUUID} from 'node:crypto'
import {setTimeout as wait} from 'node:timers/promises'

const original = 'gear-calling-mysql-dev43'
const backup = process.argv[2]
const recovery = 'gear-dev43-maintenance'
const docker = (args,input='') => execFileSync('docker',args,{
  stdio:['pipe','pipe','pipe'],input,encoding:'utf8',windowsHide:true
}).trim()
const inspect = (id,format)=>docker(['inspect','--type','container','--format',format,id])
const mount = (name,path,ro=false)=>['--mount','type=volume,source='+name+',target='+path+(ro?',readonly':'')]
const active = volume=>docker(['ps','--no-trunc','-q','--filter','volume='+volume])
const requireOk = ok=>{ if (!ok) throw Error() }
let stage='password confirmation or backup name'
let interrupted=false
for (const signal of ['SIGINT','SIGTERM']) process.on(signal,()=>{interrupted=true})

async function main() {
  requireOk(/^gear_dev43_backup_\d{8}_\d{6}$/.test(backup) && !process.stdin.isTTY)
  const lines=readFileSync(0,'utf8').replace(/\r?\n$/,'').split(/\r?\n/)
  const pw=lines[0]
  requireOk(lines.length===2 && pw===lines[1] && pw.length>=12 && Buffer.byteLength(pw)<=72 && !/[\x00-\x1f\x7f]/.test(pw))
  stage='local container, port and volume'
  requireOk(!process.env.DOCKER_HOST && /^(npipe|unix):/.test(docker(['context','inspect','--format','{{.Endpoints.docker.Host}}'])))
  const id=inspect(original,'{{.Id}}')
  const image=inspect(id,'{{.Image}}')
  const mounts=JSON.parse(inspect(id,'{{json .Mounts}}'))
  requireOk(mounts.length===1 && mounts[0].Type==='volume' && mounts[0].Destination==='/var/lib/mysql')
  const data=mounts[0].Name
  requireOk(data!==backup && /^[\w.-]+$/.test(data) && /^sha256:[a-f0-9]{64}$/.test(image))
  requireOk(docker(['port',id,'3306/tcp'])==='127.0.0.1:3309' && active(data)===id)
  requireOk(docker(['volume','inspect','--format','{{.Name}}',backup])===backup && !active(backup))
  const run=['run','--rm','--network','none','--pull=never','--log-driver=none']
  stage='backup identity or image version'
  docker([...run,...mount(data,'/live',true),...mount(backup,'/backup',true),'--entrypoint','sh',image,'-ec',`
    mysqld --version | grep -F '8.0.46' >/dev/null
    test -s /backup/ibdata1 && test -s /backup/mysql.ibd && test -d /backup/gear_calling_dev
    test -s /live/auto.cnf && test "$(cat /live/auto.cnf)" = "$(cat /backup/auto.cnf)"
  `])
  // The only copy of the init file lives in the isolated helper's tmpfs.
  const sql="SET SESSION sql_mode='NO_BACKSLASH_ESCAPES';\nALTER USER 'root'@'localhost' IDENTIFIED BY '"+pw.replaceAll("'","''")+"';\n"
  const helper=readFileSync(new URL('maintenance.sh',import.meta.url),'utf8').replaceAll('\r','')
  function reset(volume) {
    requireOk(!active(volume) && !interrupted)
    const out=docker([...run,'-i','--name',recovery,'--user','mysql',
      '--tmpfs','/recovery:rw,noexec,nosuid,nodev,size=16m,mode=1777',
      ...mount(volume,'/var/lib/mysql'),'--entrypoint','sh',image,'-ec',helper],sql+pw+'\n')
    requireOk(out==='VERIFIED' && !active(volume))
  }
  stage='isolated backup rehearsal'
  const trial='gear-dev43-rehearsal-'+randomUUID()
  requireOk(docker(['volume','create',trial])===trial)
  try {
    docker([...run,...mount(backup,'/backup',true),...mount(trial,'/var/lib/mysql'),'--entrypoint','sh',image,'-ec',
      'cp -a /backup/. /var/lib/mysql/'])
    reset(trial)
  } finally {
    docker(['volume','rm',trial])
  }
  console.log('PASS isolated backup rehearsal')
  stage='stop original'
  requireOk(!interrupted && active(data)===id && inspect(original,'{{.Id}}')===id)
  docker(['stop','-t','120',id])
  try {
    stage='offline root update'
    requireOk(inspect(id,'{{.State.ExitCode}}')==='0')
    reset(data)
  } finally {
    const prior=stage
    stage='verify exclusive mount before restart'
    requireOk(!active(data))
    docker(['start',id])
    stage=prior
  }
  stage='restart verification'
  for(let i=0;i<45;i++) {
    try {
      const output=docker(['exec','-i',id,'sh','-ec',`
        IFS= read -r MYSQL_PWD
        export MYSQL_PWD
        mysql --no-defaults --protocol=socket -uroot -NBe "SELECT CURRENT_USER(),@@global.read_only,@@global.super_read_only,@@global.event_scheduler"
      `],pw+'\n')
      requireOk(output==='root@localhost\t1\t1\tOFF')
      console.log('PASS Dev43 root@localhost | read-only 1/1 | scheduler OFF')
      return
    } catch (e) {
      if (/ERROR (1045|1044)/.test(e.stderr??'') || !e.stderr || interrupted) throw e
      await wait(1000)
    }
  }
  throw Error()
}
main().catch(()=>{console.error('STOP Dev43 |',stage);process.exitCode=1})
