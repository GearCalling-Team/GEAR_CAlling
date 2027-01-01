import { GraphQLError } from 'graphql'
import { positive, reject } from './validation.js'
import { mutation, fail } from './payload.js'

function project(row) {
  return {id:String(row.id),player:{id:String(row.player_id)},averageMs:Number(row.average_ms),
    finishedAt:row.finished_at,rank:row.place_no==null ? null : Number(row.place_no)}
}

export function gameService(pools,session) {
  async function play(room,op,key=null,ms=null,page=null,size=null) {
    const token = session()
    if (token?.length!==32) reject('UNAUTHENTICATED')
    const [sets] = await pools.game.execute('CALL gear_game_lab.play(?,?,?,?,?,?,?)',
      [token,positive(room),op,key,ms,page,size])
    const head = sets[0][0]
    const status = Object.values(head)[0]
    if (status==='DENIED') reject('FORBIDDEN')
    if (status==='INVALID' || status==='INVALID_PAGE') reject('INVALID_INPUT')
    if (['ACTIVE','ROOM_CLOSED','EXPIRED','REQUEST_CONFLICT'].includes(status)) reject(status)
    if (op==='START' && /^STARTED\/[A-F0-9]{32}\/5$/.test(status)) {
      return {game:{gameId:status.split('/')[1],requiredAttempts:5}}
    }
    if (op==='FINISH' && head.id!=null) return {result:project(head)}
    if (op==='BOARD' && status==='BOARD') {
      const totalCount = Number(head.total_i)
      const totalPages = Math.ceil(totalCount/size)
      return {items:sets[1].map(project),pageInfo:{page,pageSize:size,totalCount,totalPages,
        hasNextPage:page<totalPages,hasPreviousPage:page>1}}
    }
    throw new Error('Unexpected game response')
  }
  return {
    start:({roomId})=>play(roomId,'START'),
    finish({roomId,gameId,attemptsMs}) {
      if (!/^[A-F0-9]{32}$/.test(gameId) || attemptsMs.length!==5 || attemptsMs.some(n=>n<=0)) reject('INVALID_INPUT')
      return play(roomId,'FINISH',gameId,JSON.stringify(attemptsMs))
    },
    board({roomId,page}) {
      const {number=1,size=12} = page ?? {}
      if (number<1 || ![9,12].includes(size)) reject('INVALID_INPUT')
      return play(roomId,'BOARD',null,null,number,size)
    }
  }
}

const write = method=>mutation(async ({game},input)=>{
  try { return await game[method](input) }
  catch (error) {
    if (error instanceof GraphQLError) fail(error.extensions.code)
    throw error
  }
})
const start = write('start')
export const gameMutations = {
  startGame:(_,args,ctx)=>start(_,{input:args},ctx),
  finishGame:write('finish')
}
