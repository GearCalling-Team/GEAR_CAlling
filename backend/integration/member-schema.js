import { gearCartProcedure } from './gear-cart.js'
import { readFileSync } from 'node:fs'
import { randomBytes } from 'node:crypto'

const read = file => readFileSync(new URL('../../database/lab/I5C/' + file, import.meta.url), 'utf8').replaceAll('\r','')
const routines = file => read('base/routines/' + file)
const contract = read('modules/install/candidate.sql')

// Copy only reviewed procedures from the project into the new, disposable BE-04 container.
function select(source, names) {
  const parts = source.match(/^CREATE DEFINER=.*? PROCEDURE [\s\S]*?^END\$\$/gm) ?? []
  return names.map(name => {
    const sql = parts.find(block => block.includes(' PROCEDURE ' + name + '('))
    if (!sql) throw new Error('Missing SQL procedure ' + name)
    return sql
  }).join('\n')
}

const permissions = {
  game: ['gear_game_lab.play'],
  roomLock: ['gear_service.room_lock'], roomControl: ['gear_write.room_control'],
  roomRemove: ['gear_room_lab.host_remove'], budget: ['gear_room_lab.budget_read'],
  party: ["gear_room_lab.party_read"], roomCreate: ["gear_write.room_create"], invite: ["gear_write.room_invite"],
  reply: ["gear_write.invite_reply"], leave: ["gear_write.room_manage"],
  pollRead: ["gear_room_lab.room_read"], pollWrite: ["gear_write.food_poll"], pollApprove: ["gear_room_lab.room_change"],
  shareWrite: ['gear_pc_lab.manage_share'],
  shareRead: ['gear_pc_lab.public_build'],
  cloneBuild: ['gear_pc_lab.clone_draft'],
  builds: ['gear_pc_lab.build_page','gear_pc_lab.inspect_build'],
  buildSave: ['gear_write.build_save'],
  buildCart: ['gear_write.build_to_cart'],
  categories: [],
  catalogEdit: ['gear_service.catalog_edit','gear_service.catalog_status'],
  roleAdmin: ['gear_iam_lab.role_action'],
  receive: ['gear_service.receive_stock'],
  stockRead: ['gear_reports_lab.inventory_page'],
  adjust: ['gear_reports_lab.adjust_only'],
  reports: ['gear_reports_lab.admin_page'],
  sales: ['gear_ops_lab.sales_summary'],
  orderRead: ['gear_status_lab.orders_page'],
  cancel: ['gear_status_lab.cancel_order'],
  advance: ['gear_ops_lab.advance_order'],
  delivery: ['gear_delivery_lab.delivery_quote'],
  preview: ['gear_delivery_lab.checkout_preview'],
  submit: ['gear_service.quoted_order','gear_service.quoted_room','gear_status_lab.host_room','gear_status_lab.receipt'],
  status: ['gear_status_lab.checkout_status'],
  fixture: ['gear_service.seed_menu'], food: [], foodCart: ['gear_service.food_set_line'], combo: ['gear_service.combo_draft'],
  audit: [],
  enroll: ['gear_identity.enroll_member'],
  verify: ['gear_identity.redeem_link'],
  auth: ['gear_identity.credential_snapshot','gear_identity.open_session'],
  logout: ['gear_service.session_logout'],
  self: ['gear_read_lab.me_read','gear_read_lab.my_cart_read'],
  cart: ['gear_service.cart_open','gear_service.cart_set_line','gear_service.check_quantity']
}

export function memberSchema() {
  const owners = ['party_owner','cart_owner','session_owner','u_member_owner','u_auth_owner','i4_self_owner']
  const grants = [
    "GRANT SELECT(sku_id,on_hand) ON gear_calling_dev.inventory TO 'cart_owner'@'localhost';",
    routines('identity-grants.inc'), routines('15_cart_grants.inc'),
    routines('17_sessions_grants.inc'), routines('14_party_grants.inc'), contract
  ].join('\n').split('\n').filter(line => {
    if (!line.startsWith('GRANT ') || !owners.some(owner => line.endsWith(" TO '" + owner + "'@'localhost';"))) return false
    if (line.includes("'party_owner'")) return line.includes('PROCEDURE gear_service.party_') || /^GRANT SELECT .* ON gear_calling_dev\.(sessions|accounts|account_roles|roles|permissions|role_permissions|account_permissions) /.test(line)
    return !line.includes('session_list') && !line.includes('request_link')
  })
  const logins = {}
  const sql = [
    routines('iam.sql'),
    ...owners.map(name => "CREATE USER '" + name + "'@'localhost' ACCOUNT LOCK;"),
    'CREATE DATABASE gear_service CHARACTER SET utf8mb4;',
    'CREATE DATABASE gear_identity CHARACTER SET utf8mb4;',
    'USE gear_service;', 'DELIMITER $$',
    select(routines('14_party.inc'), ['party_actor','party_right']),
    select(routines('15_cart.inc'), ['cart_open']), gearCartProcedure(),
    select(routines('17_sessions.inc'), ['session_logout']),
    // shop_live exposes only a boolean. Check quantity without exposing precise inventory to GraphQL.
    `CREATE DEFINER='gear_view_owner'@'localhost' PROCEDURE check_quantity(IN sku BIGINT UNSIGNED, IN qty INT)
     READS SQL DATA SQL SECURITY DEFINER
     SELECT EXISTS(SELECT 1 FROM gear_calling_dev.inventory WHERE sku_id=sku AND on_hand>=qty) AS enough$$`,
    'DELIMITER ;','USE gear_identity;','DELIMITER $$',
    select(routines('identity.sql'), ['enroll_member','redeem_link','credential_snapshot','open_session']),
    'DELIMITER ;','USE gear_read_lab;','DELIMITER $$',
    select(contract,['me_read','my_cart_read']),
    'DELIMITER ;', "GRANT EXECUTE ON PROCEDURE gear_service.check_quantity TO 'gear_view_owner'@'localhost';", ...grants, checkoutSchema(), orderSchema(), stockSchema(), adminSchema(), catalogSchema(), builderSchema(), foodSchema(), pollSchema(), partySchema(), gameSchema()
  ]
  for (const [key,names] of Object.entries(permissions)) {
    const user = 'be05_' + key
    const password = randomBytes(32).toString('hex')
    logins[key] = { user,password, ...(key==='reports' ? {dateStrings:true} : {}) }
    sql.push(`CREATE USER '${user}'@'%' IDENTIFIED BY '${password}' REQUIRE SSL;`)
    if (key === 'food') sql.push(`GRANT SELECT ON gear_read_lab.food_live TO '${user}'@'%';`)
    if (key === 'categories') sql.push(`GRANT SELECT ON gear_read_lab.public_categories TO '${user}'@'%';`)
    if (key === 'audit') {
      for (const table of ['orders','stock_moves','order_history','order_shares','checkout_attempts',
        'delivery_snapshots','inventory','audit_events','cart_lines','combo_parts','game_results','game_attempts']) {
        sql.push(`GRANT SELECT ON gear_calling_dev.${table} TO '${user}'@'%';`)
      }
    }
    if (key === 'fixture') {
      const access = {
        'gear_calling_dev.account_roles':'INSERT',
        'gear_calling_dev.permissions':'SELECT(id,code)',
        'gear_calling_dev.account_permissions':'INSERT,SELECT(account_id,permission_id),UPDATE(effect)',
        'gear_calling_dev.roles':'SELECT(id,code)',
        'gear_status_lab.fault':'UPDATE,SELECT',
        'gear_delivery_lab.quote_cache':'SELECT,UPDATE(expires_at)',
        'gear_calling_dev.checkout_attempts':'SELECT,UPDATE(created_at,completed_at,retain_until)',
        'gear_calling_dev.rooms':'SELECT,INSERT,UPDATE(state,budget)',
        'gear_calling_dev.cart_lines':'SELECT,INSERT,UPDATE(seen_price)',
        'gear_calling_dev.room_cohosts':'INSERT',
        'gear_calling_dev.room_invites':'SELECT(id,created_at,expires_at,status),UPDATE(created_at,expires_at)',
        'gear_calling_dev.notifications':'SELECT(invite_id,recipient_id)',
        'gear_calling_dev.room_members':'INSERT,SELECT,DELETE',
        'gear_calling_dev.carts':'SELECT,INSERT'
      }
      for (const [table,rights] of Object.entries(access)) {
        sql.push(`GRANT ${rights} ON ${table} TO '${user}'@'%';`)
      }
    }
    for (const name of names) sql.push(`GRANT EXECUTE ON PROCEDURE ${name} TO '${user}'@'%';`)
  }
  return { sql:sql.join('\n') + '\n', logins }
}

// Install only checkout dependencies into the new empty test server.
function checkoutSchema() {
  const owners = ['movement_owner','checkout_owner','c_owner','guard_owner']
  const grants = ['11_movement','13_checkout','14_party'].map(name =>
    routines(name+'_grants.inc').replaceAll(/\n +ON /g,' ON ').split('\n')
      .filter(s=>s.startsWith('GRANT ') && s.endsWith("@'localhost';") &&
        !/\.(stock_change|checkout_order|checkout_room|room_delivery|room_lock) /.test(s)).join('\n'))
  const modules = ['delivery','preview','consume','status'].map(name =>
    read('modules/install/'+name+'.sql').replaceAll(/,'i\d[a-z]_api'@'%'/g,''))
  return [
    ...owners.map(name => "CREATE USER '" + name + "'@'localhost' ACCOUNT LOCK;"),
    'USE gear_calling_dev;',
    read('base/03_trigger_grants.inc').split('\n').filter(s=>!s.includes('sku_owner')).join('\n'),
    read('base/04_triggers.inc').split("CREATE DEFINER='sku_owner'")[0],
    'DELIMITER ;','USE gear_service;', 'DELIMITER $$',
    select(routines('11_movement.inc'),['post_move']),
    select(routines('13_checkout.inc'),['checkout_sale']),
    select(routines('14_party.inc'),['room_sale','room_lock']),
    'DELIMITER ;', "GRANT EXECUTE ON PROCEDURE gear_service.room_lock TO 'party_owner'@'localhost';", ...grants, ...modules,
    readFileSync(new URL('./checkout.sql',import.meta.url),'utf8')
  ].join('\n')
}

function orderSchema() {
  const flow = read('modules/install/orders.sql')
  return [
    "CREATE USER 'order_owner'@'localhost' ACCOUNT LOCK;",
    'USE gear_service;', 'DELIMITER $$',
    select(routines('12_orders.inc'),['order_stock']),
    'DELIMITER ;',
    routines('12_orders_grants.inc').split('\n').filter(s=>s.endsWith("@'localhost';")).join('\n'),
    'CREATE DATABASE gear_ops_lab CHARACTER SET utf8mb4;',
    'USE gear_ops_lab;',
    ...flow.split('\n').filter(s=>/^(CREATE USER|GRANT )/.test(s) && !s.includes("@'%'")),
    'DELIMITER $$', select(flow,['advance_order','sales_summary']), 'DELIMITER ;',
    "GRANT EXECUTE ON PROCEDURE gear_ops_lab.sales_summary TO 'i4g_read'@'localhost';",
    "GRANT EXECUTE ON PROCEDURE gear_ops_lab.advance_order TO 'i4g_flow'@'localhost';",
    readFileSync(new URL('./orders.sql',import.meta.url),'utf8')
  ].join('\n')
}

function stockSchema() {
  // The 050 contract is Admin only, even when a Staff account has an individual grant.
  const role = "r.code IN ('ADMIN','STAFF')"
  const change = select(routines('11_movement.inc'),['stock_change'])
  if (change.split(role).length!==2) throw new Error('Review stock_change role predicate')
  return [
    'USE gear_service;', 'DELIMITER $$', change.replace(role,"r.code='ADMIN'"), 'DELIMITER ;',
    "GRANT EXECUTE ON PROCEDURE gear_service.stock_change TO 'movement_owner'@'localhost';",
    read('modules/install/reports.sql').replace(",'i4f_api'@'%'",''),
    readFileSync(new URL('./stock.sql',import.meta.url),'utf8')
  ].join('\n')
}

function adminSchema() {
  // Keep receipt balance representable in the GraphQL Int returned by inventory.
  const receipt = select(routines('10_receipt.inc'),['receive_stock'])
  const ceiling = 'v_old+p_qty>4294967295'
  if (!receipt.includes(ceiling)) throw new Error('Review receipt balance bound')
  return [
    read('modules/install/roles.sql').replace(",'i4l_api'@'%'",''),
    "CREATE USER 'receipt_owner'@'localhost' ACCOUNT LOCK;",
    'USE gear_service;', 'DELIMITER $$',
    receipt.replace(ceiling,'v_old+p_qty>2147483647'),
    'DELIMITER ;',
    routines('10_receipt_grants.inc').split('\n').filter(line=>!line.includes("@'%'")).join('\n')
  ].join('\n')
}

function catalogSchema() {
  const status = select(routines('16_catalog.inc'),['catalog_status'])
  const scope = "v_kind NOT IN ('GEAR','FOOD')"
  if (!status.includes(scope)) throw new Error('Review catalog scope')
  const trigger = read('base/04_triggers.inc').split("CREATE DEFINER='sku_owner'")[1]
  if (!trigger?.includes('trg_04_sku_identity')) throw new Error('Review SKU trigger')
  return [
    read('modules/install/categories.sql').split('GRANT SELECT ON gear_read_lab.public_categories')[0],
    "CREATE USER 'sku_owner'@'localhost' ACCOUNT LOCK;",
    "CREATE USER 'catalog_owner'@'localhost' ACCOUNT LOCK;",
    // Empty by design. No login can grant a code rename.
    'CREATE DATABASE ops005_lab;',
    'CREATE TABLE ops005_lab.rename_permit(sku_id BIGINT UNSIGNED,conn_id BIGINT UNSIGNED,from_version BIGINT UNSIGNED,next_code VARBINARY(96));',
    read('base/03_trigger_grants.inc').split('\n').filter(s=>s.includes('sku_owner')).join('\n'),
    'USE gear_calling_dev;', 'DELIMITER $$', "CREATE DEFINER='sku_owner'"+trigger,
    'USE gear_service;', 'DELIMITER $$', status.replace(scope,"v_kind<>'GEAR'"), 'DELIMITER ;',
    routines('16_catalog_grants.inc').split('\n').filter(s=>s.endsWith("@'localhost';") && !s.includes('catalog_draft')).join('\n'),
    readFileSync(new URL('./catalog.sql',import.meta.url),'utf8')
  ].join('\n')
}

function builderSchema() {
  const write = routines('writes.sql')
  const inspect = read('modules/install/builder.sql')
  const save = select(write,['build_save'])
  const add = select(write,['build_to_cart'])
  const baseCheck = 'IF rev<>p_prev THEN'
  const insertPoint = 'UPDATE gear_calling_dev.cart_lines l JOIN'
  if (!save.includes(baseCheck) || !add.includes(insertPoint)) throw new Error('Review builder transaction')
  // Check the public baseVersionId while holding the parent's write lock.
  const byId = save.replace(baseCheck,`IF NOT EXISTS(SELECT 1 FROM gear_calling_dev.build_versions
    WHERE build_id=bid AND version_no=rev AND id=p_prev) THEN`)
  // Identify a failing line while the same version, cart and stock are locked.
  const diagnostic = add.replace(/ROLLBACK; SELECT '(UNAVAILABLE|PRICE_CHANGED|SHORT)'; LEAVE tx;/g, (_,code)=>{
    const condition = {
      UNAVAILABLE:"s.status<>'LIVE' OR s.unit_price IS NULL OR t.on_hand IS NULL OR t.on_hand<i.quantity",
      PRICE_CHANGED:'NOT(i.ref_price<=>s.unit_price) OR l.seen_price<>s.unit_price',
      SHORT:'i.quantity+l.quantity>t.on_hand'
    }[code]
    return `SELECT '${code}' AS problem,MIN(i.sku_id) AS failed_sku
      FROM gear_calling_dev.build_items i JOIN gear_calling_dev.skus s ON s.id=i.sku_id
      LEFT JOIN gear_calling_dev.inventory t ON t.sku_id=i.sku_id
      LEFT JOIN gear_calling_dev.cart_lines l ON l.sku_id=i.sku_id AND l.cart_id=p_cart AND l.added_by=who
      WHERE i.version_id=p_ver AND (${condition});
      ROLLBACK; LEAVE tx;`
  })
  const bounded = diagnostic.replace(insertPoint,`IF
    (SELECT COALESCE(SUM(gear_frame.fn_line_total(seen_price,quantity)),0) FROM gear_calling_dev.cart_lines WHERE cart_id=p_cart)
    + (SELECT SUM(gear_frame.fn_line_total(ref_price,quantity)) FROM gear_calling_dev.build_items WHERE version_id=p_ver)
      >999999999999999999 THEN ROLLBACK; SELECT 'AMOUNT_RANGE'; LEAVE tx; END IF;
  UPDATE gear_calling_dev.cart_lines l JOIN`)
  return [
    read('base/05_functions.sql'),
    "CREATE USER 's_builder_owner'@'localhost' ACCOUNT LOCK;",
    write.split('DELIMITER $$')[0],
    'DELIMITER $$',byId,bounded,'DELIMITER ;',
    ...routines('writes-grants.inc').split('\n').filter(s=>s.includes("'s_builder_owner'") && !s.includes('share')),
    ...inspect.split('\n').filter(s=>s.startsWith('GRANT EXECUTE ON FUNCTION') && s.includes('i4h_read'))
      .map(s=>s.replace('i4h_read','s_builder_owner')),
    ...inspect.split('DELIMITER $$')[0].split('\n')
      .filter(s=>s.startsWith('CREATE DATABASE') || s.startsWith('USE ') || s.includes("'i4h_read'"))
      .map(s=>s.replace(",'i4h_clone'@'localhost'",'')),
    'DELIMITER $$',select(inspect,['inspect_build']).replace('END AS verdict,','END AS verdict,slots_n AS slots_total,'),'DELIMITER ;',
    readFileSync(new URL('./builder.sql',import.meta.url),'utf8'),
    ...inspect.split('DELIMITER $$')[0].split('\n').filter(s=>s.includes("'i4h_clone'"))
      .map(s=>s.replace("'i4h_read'@'localhost',",'')),
    'DELIMITER $$',select(inspect,['clone_draft']),'DELIMITER ;',
    "GRANT EXECUTE ON PROCEDURE gear_pc_lab.clone_draft TO 'i4h_clone'@'localhost';",
    readFileSync(new URL('./social.sql',import.meta.url),'utf8')
  ].join('\n')
}

function foodSchema() {
  const local = name=>readFileSync(new URL('./'+name,import.meta.url),'utf8')
  const cart = select(routines('15_cart.inc'),['cart_set_line'])
  const combo = select(routines('catalog.sql'),['combo_draft'])
  const guard = 'IF v_ver=18446744073709551615'
  const start = combo.indexOf(' SET p_name=TRIM')
  const end = combo.indexOf('  SELECT JSON_ARRAYAGG',start)
  if (start<0 || end<=start || !cart.includes(guard)) throw new Error('Review food procedures')
  // The SDL supplies a combo SKU ID, never a product ID or new product metadata.
  const draft = combo.slice(0,start)
    .replace("'y_catalog_owner'","'catalog_owner'")
    .replace(/IN p_category .* IN p_version/,'IN p_combo BIGINT UNSIGNED, IN p_version')+
    ` IF p_version IS NULL OR p_version=0 OR JSON_VALID(p_parts)<>1 THEN ROLLBACK; SELECT 'INVALID'; LEAVE tx; END IF;
      SET v_parts=CAST(p_parts AS JSON);
      IF JSON_TYPE(v_parts)<>'ARRAY' OR JSON_LENGTH(v_parts) NOT BETWEEN 1 AND 64 THEN ROLLBACK; SELECT 'INVALID'; LEAVE tx; END IF;
      SELECT s.id,s.status,s.version INTO v_id,v_state,v_version
        FROM gear_calling_dev.skus s JOIN gear_calling_dev.products p ON p.id=s.product_id
        WHERE s.id=p_combo AND p.kind='COMBO' FOR UPDATE;
      IF v_id IS NULL THEN ROLLBACK; SELECT 'NO_DATA'; LEAVE tx; END IF;
      IF v_version<>p_version THEN ROLLBACK; SELECT 'STALE_SKU'; LEAVE tx; END IF;
      IF v_state<>'DRAFT' THEN ROLLBACK; SELECT 'RECIPE_LOCKED'; LEAVE tx; END IF;
    `+combo.slice(end).replace(' END IF;\n WHILE v_pos',' WHILE v_pos')
      .replace("p.kind='FOOD' FOR SHARE","p.kind='FOOD' AND s.unit_price IS NOT NULL FOR SHARE")
  const edit = cart.replace('PROCEDURE cart_set_line','PROCEDURE food_set_line')
    .replace("p.kind IN ('GEAR','FOOD','COMBO')","p.kind IN ('FOOD','COMBO')")
    .replace(' IF v_qty=0 THEN',` IF v_qty=0 AND NOT EXISTS(
      SELECT 1 FROM gear_calling_dev.skus s JOIN gear_calling_dev.products p ON p.id=s.product_id
      WHERE s.id=p_sku AND p.kind IN ('FOOD','COMBO'))
      THEN ROLLBACK; SELECT 'UNAVAILABLE'; LEAVE edit_tx; END IF;
 IF v_qty=0 THEN`)
    .replace(guard,local('food-demand.sql')+'\n'+guard)
  if (!draft.includes('IN p_combo BIGINT UNSIGNED') || draft.includes('IF p_version=0 THEN') ||
      !edit.includes('IF v_qty=0 AND NOT EXISTS') || edit.includes("'GEAR'")) throw new Error('Review Food SQL scope')
  return [local('food.sql'),'DELIMITER $$',draft,edit,'DELIMITER ;',
    "GRANT EXECUTE ON PROCEDURE gear_service.combo_draft TO 'catalog_owner'@'localhost';",
    "GRANT EXECUTE ON PROCEDURE gear_service.food_set_line TO 'cart_owner'@'localhost';"].join('\n')
}

// I4C on a fresh LAB instance only. Never enable the old single-version APPROVE path.
function pollSchema() {
  const room = read('modules/install/room.sql')
  const vote = select(routines('writes.sql'),['food_poll'])
  const oldActions = "('OPEN','VOTE','UNVOTE','CLOSE','APPROVE')"
  const editActions = "('SET','REMOVE_OWN','REMOVE_HOST','APPROVE')"
  const projection = 'SELECT f.id,f.closed_at,f.approved_sku,v.sku_id AS my_vote'
  if (!vote.includes(oldActions) || !room.includes(editActions) || !room.includes(projection)) {
    throw new Error('Review I4C poll scope')
  }
  const readRoom = select(room,['room_read'])
    .replace('p_size INT)','p_size INT,p_focus BIGINT UNSIGNED)')
    .replace('WHERE f.room_id=p_room ORDER','WHERE f.room_id=p_room AND (p_focus IS NULL OR f.id=p_focus) ORDER')
    .replace('total_n AS total_count',`total_n AS total_count,
      (SELECT version FROM gear_calling_dev.carts WHERE room_id=p_room AND account_id IS NULL) AS cart_version`)
    .replace(projection,`SELECT f.id,DATE_FORMAT(f.closed_at,'%Y-%m-%dT%H:%i:%s.%fZ') AS closed_at,
      f.approved_sku,v.sku_id AS my_vote,a AS viewer`)
    .replace('LIMIT skip_n,p_size;',`LIMIT skip_n,p_size;
      SELECT votes.poll_id,votes.sku_id,COUNT(*) AS tally FROM
        (SELECT id FROM gear_calling_dev.food_polls WHERE room_id=p_room AND (p_focus IS NULL OR id=p_focus) ORDER BY id DESC LIMIT skip_n,p_size) page_ids
        JOIN gear_calling_dev.food_votes votes ON votes.poll_id=page_ids.id
        JOIN gear_calling_dev.room_members members ON members.room_id=p_room AND members.account_id=votes.account_id
        GROUP BY votes.poll_id,votes.sku_id ORDER BY votes.poll_id,votes.sku_id;`)
  const remove = select(room,['room_change']).replace(editActions,"('REMOVE_HOST')")
    .replace('PROCEDURE room_change','PROCEDURE host_remove')
  const approve = select(room,['room_change']).replace(editActions,"('APPROVE')")
    .replace('IF q>999999 OR q*price_v>999999999999999999',`IF q>999999 OR q*price_v+
      (SELECT COALESCE(SUM(quantity*seen_price),0) FROM gear_calling_dev.cart_lines
        WHERE cart_id=cid AND (target_line IS NULL OR id<>target_line))>999999999999999999`)
  return [
    room.split('DELIMITER $$')[0],
    "GRANT INSERT(room_id),UPDATE(closed_at) ON gear_calling_dev.food_polls TO 'i4c_edit_owner'@'localhost';",
    "GRANT INSERT,UPDATE(sku_id),DELETE ON gear_calling_dev.food_votes TO 'i4c_edit_owner'@'localhost';",
    'DELIMITER $$',readRoom,approve,remove,'DELIMITER ;',"GRANT EXECUTE ON PROCEDURE gear_room_lab.host_remove TO 'i4c_edit_owner'@'localhost';",'USE gear_write;','DELIMITER $$',
    vote.replace("'s_social_owner'","'i4c_edit_owner'").replace(oldActions,"('OPEN','VOTE','UNVOTE','CLOSE')"),
    'DELIMITER ;',
    "GRANT EXECUTE ON PROCEDURE gear_room_lab.room_read TO 'i4c_read_owner'@'localhost';",
    "GRANT EXECUTE ON PROCEDURE gear_room_lab.room_change TO 'i4c_edit_owner'@'localhost';",
    "GRANT EXECUTE ON PROCEDURE gear_write.food_poll TO 'i4c_edit_owner'@'localhost';"
  ].join('\n')
}

// I6F. Serialize membership and invitation writes on the same room lock.
function partySchema() {
  const source = routines('writes.sql')
  const proc = name=>select(source,[name])
  const replace = (sql,anchor,value)=>{
    if (!sql.includes(anchor)) throw new Error('Review Party Room routines')
    return sql.replace(anchor,()=>value)
  }
  const stale = "IF NOT(rv<=>p_rv) THEN ROLLBACK; SELECT 'STALE_ROOM'; LEAVE tx; END IF;"
  const bump = 'UPDATE gear_calling_dev.rooms SET version=version+1 WHERE id=p_room;'
  let issue = replace(proc('room_invite'),'p_to BIGINT UNSIGNED','p_rv BIGINT UNSIGNED, p_to BIGINT UNSIGNED')
  issue = replace(issue,' SET d=UNHEX', ' '+stale+'\n SET d=UNHEX')
  issue = replace(issue," SET response_code=CONCAT('INVITED/',ref_id);",` ${bump}
 SET response_code=CONCAT('INVITED/',ref_id);`)
  issue = replace(issue,'SELECT response_code;',`SELECT response_code,
    DATE_FORMAT(IF(p_to IS NULL,issued+INTERVAL 24 HOUR,issued+INTERVAL 5 MINUTE),'%Y-%m-%dT%H:%i:%s.%fZ') expires_at;`)
  let reply = replace(proc('invite_reply'),'p_inv BIGINT UNSIGNED','p_rv BIGINT UNSIGNED, p_inv BIGINT UNSIGNED')
  // Resolve LINK by hash only. DIRECT IDs can be resolved only by their recipient.
  reply = replace(reply,' SELECT r.host_id',` IF p_action IN ('JOIN','DECLINE') THEN
    SET p_room=NULL;
    IF p_token IS NOT NULL AND OCTET_LENGTH(p_token)=32 AND p_action='JOIN' THEN
      SELECT room_id,id INTO p_room,p_inv FROM gear_calling_dev.room_invites
       WHERE invite_type='LINK' AND token_hash=UNHEX(SHA2(p_token,256));
    ELSE
      SELECT room_id INTO p_room FROM gear_calling_dev.room_invites
       WHERE id=p_inv AND invite_type='DIRECT' AND recipient_id=who;
    END IF;
    IF p_room IS NULL THEN ROLLBACK; SELECT 'DENIED'; LEAVE tx; END IF;
 END IF;
 SELECT r.host_id`)
  const hostCheck = "IF who<>host_uid THEN ROLLBACK; SELECT 'DENIED'; LEAVE tx; END IF;"
  reply = replace(reply,hostCheck,hostCheck+'\n  '+stale)
  reply = replace(reply," SET response_code='REVOKED';",` ${bump} SET response_code='REVOKED';`)
  reply = replace(reply," SET response_code='DECLINED';",` ${bump} SET response_code='DECLINED';`)
  reply = replace(reply,'SELECT response_code;', 'SELECT response_code,p_room AS room_id;')
  const control = replace(proc('room_manage'),"('BUDGET','COHOST','CLEAR','LEAVE','CANCEL')","('BUDGET','CANCEL')")
    .replace('PROCEDURE room_manage','PROCEDURE room_control')
  const leave = replace(proc('room_manage').replace("'room.create'","'room.join'"),"('BUDGET','COHOST','CLEAR','LEAVE','CANCEL')","('LEAVE')")
  const grants = routines('writes-grants.inc').split('\n').filter(line=>
    line.endsWith(" TO 's_social_owner'@'localhost';") &&
    /\.(party_actor|party_right|audit_events|create_requests|accounts|rooms|room_members|room_cohosts|room_invites|notifications|carts|cart_lines|food_polls|food_votes|room_create|room_invite|invite_reply|room_manage) TO /.test(line))
  return ["CREATE USER 's_social_owner'@'localhost' ACCOUNT LOCK;",'USE gear_write;','DELIMITER $$',
    proc('room_create'),issue,reply,leave,control,'DELIMITER ;',...grants,
    "GRANT EXECUTE ON PROCEDURE gear_write.room_control TO 's_social_owner'@'localhost';",
    readFileSync(new URL('./budget.sql',import.meta.url),'utf8'),
    readFileSync(new URL('./party.sql',import.meta.url),'utf8')].join('\n')
}

// Project the immutable result for both the original finish and its retries.
function gameSchema() {
  const time = "DATE_FORMAT(finished_at,'%Y-%m-%dT%H:%i:%s.%fZ') AS finished_at"
  const result = `SELECT id,player_id,total_reaction_ms/5.0 AS average_ms,${time}
    FROM gear_calling_dev.game_results WHERE id=ref_i AND player_id=who_i AND room_id=p_room;`
  let sql = read('modules/install/game.sql')
  for (const [from,to] of [
    [",'i4i_api'@'%'",''],
    ['id,finished_at FROM places', 'id,'+time+' FROM places'],
    ["SELECT CONCAT('SAVED/',ref_i);",result],
    ["SELECT CONCAT('REPLAY/',ref_i);",result]
  ]) {
    if (!sql.includes(from)) throw new Error('Unexpected game SQL')
    sql = sql.replace(from,to)
  }
  return sql
}
