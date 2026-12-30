import { createApp } from './app.js'

const port = Number(process.env.PORT ?? 4018)
if (!Number.isInteger(port) || port < 1 || port > 65535 || port === 4017) {
  throw new Error('Use PORT 1–65535, excluding the I7A mock port 4017')
}

const { app, stop } = await createApp()
const http = app.listen(port, '127.0.0.1', error => {
  if (error) {
    console.error('Backend startup failed', error.code)
    process.exitCode = 1
    void stop()
    return
  }
  console.log('GEAR_CAlling · local fixtures · http://127.0.0.1:' + port + '/graphql')
})
for (const signal of ['SIGINT', 'SIGTERM']) {
  process.once(signal, () => http.close(() => stop()))
}
