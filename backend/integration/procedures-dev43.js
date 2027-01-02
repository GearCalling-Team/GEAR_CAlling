// BE-22A/B. Only mysql inside the container handles the password prompt.
import {execFileSync} from 'node:child_process'
import {readFileSync} from 'node:fs'
const detail=process.argv[2]==='--details'
const task=detail?'BE-22B':'BE-22A'
const name='gear-calling-mysql-dev43'
const docker=(...args)=>execFileSync('docker',args,{encoding:'utf8',timeout:10000,stdio:'pipe'}).trim()
try {
  const endpoint=docker('context','inspect','--format','{{.Endpoints.docker.Host}}')
  if (process.env.DOCKER_HOST || !/^(npipe|unix):/.test(endpoint)) throw Error()
  const id=docker('inspect','--type','container','--format','{{.Id}}',name)
  if (!/^[a-f0-9]{64}$/.test(id) || docker('port',id,'3306/tcp')!=='127.0.0.1:3309') throw Error()
  const sql=readFileSync(new URL('../../handoff/I7A/'+task+'.sql',import.meta.url),'utf8')
    .replace(/^--.*$/gm,'').replace(/\s+/g,' ').trim()
  console.log('Dev43 | MySQL root |',detail?'parameter metadata only':'23 procedure signatures only')
  execFileSync('docker',['exec','-it',id,'mysql','--no-defaults','--protocol=socket','-uroot','-p',
    '--batch','--execute','START TRANSACTION READ ONLY; '+sql+' ROLLBACK;'],{stdio:'inherit'})
} catch {
  console.error('BLOCKED '+task+' | check Docker Desktop, port, terminal and MySQL login')
  process.exitCode=1
}
