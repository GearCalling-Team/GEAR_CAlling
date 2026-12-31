class UserFailure extends Error {
  constructor(code, field, details) {
    super(code)
    this.error = { code, field, details, messageKey: 'api.' + code, retryable: false }
  }
}

export function fail(code, field, details) {
  throw new UserFailure(code, field, details)
}

export function mutation(action) {
  return async (_, { input }, context) => {
    try {
      if (!context.identity) fail('FORBIDDEN')
      return { ...await action(context, input), errors: [] }
    } catch (error) {
      if (!(error instanceof UserFailure)) throw error
      return { ok: false, errors: [error.error] }
    }
  }
}
