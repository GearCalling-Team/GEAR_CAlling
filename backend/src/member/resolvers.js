import { mutation } from './payload.js'

export const mutations = {
  register: mutation(async ({ identity }, input) => ({ account: await identity.register(input) })),
  login: mutation(async ({ identity }, input) => ({ account: await identity.login(input) })),
  logout: mutation(async ({ identity }) => {
    await identity.logout()
    return { ok: true }
  }),
  ensureMyCart: mutation(async ctx => ({ cart: await ctx.carts.ensure(ctx) })),
  setCartLine: mutation(async (ctx, input) => ({ cart: await ctx.carts.set(ctx, input) })),
  removeCartLine: mutation(async (ctx, input) => ({ cart: await ctx.carts.remove(ctx, input) }))
}
