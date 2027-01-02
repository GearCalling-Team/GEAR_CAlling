import { spawnSync } from 'node:child_process'
import crypto, { randomBytes } from 'node:crypto'
import { setTimeout as delay } from 'node:timers/promises'
import { bootstrap, verifyShop } from './shop.js'
import { memberSchema } from './member-schema.js'
import { verifyMember } from './member.js'

import { installCandidate, rollbackCandidate } from './be22c.js'

const be22c = process.argv.includes('--be22c')
const image = 'mysql:8.0.46'
const secret = () => randomBytes(32).toString('hex')
let stage = 'Docker Desktop'
let id
let cancelled = false
for (const signal of ['SIGINT','SIGTERM']) process.on(signal, () => { cancelled = true })

function docker(args, options = {}) {
  const result = spawnSync('docker', args, {
    encoding:'utf8', timeout:30000, windowsHide:true, ...options
  })
  // Never forward CLI stderr or SQL text: it may include generated credentials.
  if (result.status !== 0) throw new Error(result.error?.code ?? 'DOCKER_COMMAND_FAILED')
  return result.stdout.trim()
}

try {
  if (!crypto.argon2) throw new Error('Node.js 24.7+ required for SQL Argon2id')
  if (docker(['info','--format','{{.OSType}}']) !== 'linux') throw new Error('LINUX_CONTAINERS_REQUIRED')
  stage = 'mysql:8.0.46 (docker pull mysql:8.0.46)'
  docker(['image','inspect',image,'--format','{{.Id}}'])
  stage = 'start disposable MySQL'
  id = docker(['run','--detach','--rm','--pull=never',
    '--label','gear.task=be04-shop','--tmpfs','/var/lib/mysql:rw,size=1g',
    '--publish','127.0.0.1::3306','--env','MYSQL_ROOT_PASSWORD','--env','MYSQL_ROOT_HOST=localhost',
    image,'--mysqlx=OFF'], { env: { ...process.env, MYSQL_ROOT_PASSWORD:secret() }, timeout:90000 })
  if (!/^[a-f0-9]{64}$/.test(id)) throw new Error('UNKNOWN_CONTAINER')
  console.log('Temporary Shop MySQL:', id.slice(0,12))
  stage = 'wait for authenticated MySQL 8.0.46'
  let ready = false
  for (let attempt = 0; attempt < 90 && !cancelled; attempt++) {
    try {
      // The image starts a socket-only server during initialization.
      const status = docker(['exec',id,'sh','-c',
        'MYSQL_PWD="$MYSQL_ROOT_PASSWORD" exec mysql --protocol=socket -uroot -NBe "SELECT VERSION(), @@GLOBAL.skip_networking"'],
        {timeout:5000})
      if (/^8\.0\.46\b\S*\s+0$/.test(status)) {
        ready = true
        break
      }
    } catch { /* MySQL may still be initializing. */ }
    await delay(1000)
  }
  if (!ready || cancelled) throw new Error('NOT_READY')
  const address = docker(['port', id, '3306/tcp'])
  if (!/^127\.0\.0\.1:\d+$/.test(address)) throw new Error('INVALID_BIND')
  const port = Number(address.split(':')[1])
  stage = 'install isolated core, Shop view and member procedures'
  const password = secret()
  const member = memberSchema()
  const execute = input => docker(['exec','-i',id,'sh','-c',
    'MYSQL_PWD="$MYSQL_ROOT_PASSWORD" exec mysql --protocol=socket --default-character-set=utf8mb4 -uroot -NB'],
    { input, timeout:90000 })
  execute(bootstrap(password) + "\n" + member.sql)
  if (be22c) {
    stage = 'BE-22C install, rollback and reinstall'
    installCandidate(execute)
    rollbackCandidate(execute)
    installCandidate(execute)
  }
  const ca = docker(['exec',id,'cat','/var/lib/mysql/ca.pem'])
  stage = 'verify Shop over HTTP and TLS'
  if (cancelled) throw new Error('CANCELLED')
  await verifyShop(port, password, ca)
  stage = 'verify SQL member, orders, stock, roles, catalog, builder, food, rooms, budget and game'
  if (cancelled) throw new Error('CANCELLED')
  await verifyMember(port, ca, password, member.logins, be22c)
  if (be22c) {
    stage = 'BE-22C restore LAB grants and remove candidates'
    rollbackCandidate(execute)
  }
} catch (error) {
  console.error('FAIL', stage, error.code ?? error.message.split('\n')[0].slice(0,80))
  if (stage === 'Docker Desktop' && error.message === 'ENOENT') {
    console.error('Docker CLI not found. Check PATH with docker --version before retrying npm run check:db.')
  } else if (stage === 'Docker Desktop' && error.message === 'DOCKER_COMMAND_FAILED') {
    console.error("Start Docker Desktop, then check docker info --format '{{.OSType}}' and retry npm run check:db when it returns linux.")
  }
  process.exitCode = 1
} finally {
  if (id && /^[a-f0-9]{64}$/.test(id)) {
    try {
      docker(['rm','-f',id])
      console.log('Temporary Shop container removed.')
    } catch {
      console.error('Check temporary container', id.slice(0,12))
      process.exitCode = 1
    }
  }
  if (cancelled) process.exitCode = 1
}
