import { createApp } from './app.js'
import { demoOptions } from './self/memory.js'

const port = Number(process.env.PORT ?? 4018)
if (!Number.isInteger(port) || port < 1 || port > 65535 || port === 4017) {
  throw new Error('Use PORT 1–65535, excluding the I7A mock port 4017')
}

const preview = process.argv.includes('--shop')
const base = 'http://127.0.0.1:' + port
const profile = process.argv.slice(2).find(arg => arg.startsWith('--session='))?.slice('--session='.length)
const { app, stop } = await createApp(undefined, profile === undefined ? {} : demoOptions(profile))
const http = app.listen(port, '127.0.0.1', async error => {
  if (error) {
    await stop()
    if (!preview || error.code !== 'EADDRINUSE') {
      console.error('Backend startup failed', error.code)
      process.exitCode = 1
      return
    }
    console.log('Port in use. Checking existing server at ' + base)
  } else {
    console.log(profile === undefined ? 'Local cookie sessions' : 'Read-only demo: ' + profile)
    console.log('GEAR_CAlling · local fixtures · ' + base + '/graphql')
  }
  if (!preview) return
  try {
    const { checkShop } = await import('./check-shop.js')
    await checkShop(base)
  } catch (failure) {
    console.error('FAIL', failure.message, 'Check PORT and the local backend.')
    process.exitCode = 1
  } finally {
    if (!error) {
      await new Promise(resolve => http.close(resolve))
      await stop()
      console.log('Local check finished. Temporary server stopped.')
    } else {
      console.log('Local check finished. Existing server left running.')
    }
  }
})
for (const signal of ['SIGINT', 'SIGTERM']) {
  process.once(signal, () => http.close(() => stop()))
}
