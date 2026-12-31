import { mutation } from './payload.js'

export const mutations = {
  register: mutation(async ({ identity }, input) => ({ account: await identity.register(input) })),
  login: mutation(async ({ identity }, input) => ({ account: await identity.login(input) })),
  logout: mutation(({ identity }) => {
    identity.logout()
    return { ok: true }
  }),
  ensureMyCart: mutation(ctx => ({ cart: ctx.carts.ensure(ctx) })),
  setCartLine: mutation(async (ctx, input) => ({ cart: await ctx.carts.set(ctx, input) })),
  removeCartLine: mutation((ctx, input) => ({ cart: ctx.carts.remove(ctx, input) }))
}
