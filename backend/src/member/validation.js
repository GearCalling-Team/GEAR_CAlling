import { GraphQLError } from 'graphql'

export function reject(code) {
  throw new GraphQLError(code,{extensions:{code}})
}

export function positive(value) {
  if (typeof value !== 'string' || !/^[1-9]\d{0,19}$/.test(value) || BigInt(value)>18446744073709551615n) {
    reject('INVALID_INPUT')
  }
  return value
}

// Preserve MySQL microseconds for half-open UTC ranges.
export function utc(value) {
  if (value==null) return null
  if (typeof value!=='string' || !/^[1-9]\d{3}-\d\d-\d\dT\d\d:\d\d:\d\d(?:\.\d{1,6})?Z$/.test(value)) {
    reject('INVALID_INPUT')
  }
  const seconds = value.slice(0,19)
  const date = new Date(seconds+'Z')
  if (!Number.isFinite(date.getTime()) || date.toISOString().slice(0,19)!==seconds) reject('INVALID_INPUT')
  return seconds.replace('T',' ')+'.'+value.slice(20,-1).padEnd(6,'0')
}
