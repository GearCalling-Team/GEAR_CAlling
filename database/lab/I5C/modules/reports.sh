stage=I4F_roles
[[ $(stat -f -c %T /var/lib/mysql) == tmpfs ]] || die 'Expected tmpfs'
fp='CALL gear_reports_lab.admin_page'
expect LockedF "SELECT COUNT(*) FROM mysql.user WHERE User='i4f_owner' AND account_locked='Y'" 1
expect ColumnsF "SELECT COUNT(*) FROM mysql.columns_priv WHERE User='i4f_owner' AND Table_name IN ('stock_moves','audit_events')" 10
expect NoTablesF "SELECT COUNT(*) FROM mysql.tables_priv WHERE User='i4f_api'" 0
block4 readerF gear-reader "$fp(NULL,'AUDIT',NULL,1,9)" 1370
block4 writeF i4cw "$fp(NULL,'STOCK',$cpu,1,9)" 1370
block4 rawF i4f 'SELECT after_data FROM gear_calling_dev.audit_events LIMIT 0' '1142|1143'
block4 directF i4f 'SELECT request_key FROM gear_calling_dev.stock_moves LIMIT 0' '1142|1143'
block4 editF i4f 'DELETE FROM gear_calling_dev.stock_moves WHERE FALSE' '1142|1143'
declare -A session_f
for who_f in admin staff; do
 raw_f=$(db -e 'SELECT HEX(RANDOM_BYTES(32))')
 [[ $raw_f =~ ^[A-F0-9]{64}$ ]] || die 'Session fixture'
 session_f[$who_f]="UNHEX('$raw_f')"
 sql -e "INSERT INTO sessions(account_id,token_hash,created_at,expires_at) VALUES(${actor[$who_f]},UNHEX(SHA2(${session_f[$who_f]},256)),UTC_TIMESTAMP(6),UTC_TIMESTAMP(6)+INTERVAL 1 HOUR)"
done
unset raw_f
admin_f=${session_f[admin]}
for tok_f in NULL "${token[admin]}" "${session_f[staff]}" "$hostc" "$coc"; do
 assert4 auditDeniedF i4f "$fp($tok_f,'AUDIT',NULL,1,9)" DENIED
 assert4 stockDeniedF i4f "$fp($tok_f,'STOCK',$cpu,1,12)" DENIED
done
assert4 badPageF i4f "$fp($admin_f,'AUDIT',NULL,0,9)" INVALID_PAGE
assert4 badSizeF i4f "$fp($admin_f,'STOCK',$cpu,1,13)" INVALID_PAGE
assert4 skuF i4f "$fp($admin_f,'STOCK',NULL,1,12)" INVALID
assert4 mixF i4f "$fp($admin_f,'AUDIT',$cpu,1,12)" INVALID
echo 'I4F roles PASS'
stage=I4F_pages
sql -e "INSERT INTO audit_events(actor_id,action_code,resource_key,before_data,after_data,occurred_at)
 SELECT ${actor[admin]},'LAB_REPORT',CONCAT('HIDDEN_I4F/',id),JSON_OBJECT('nested',JSON_OBJECT('token','HIDDEN_I4F')),JSON_OBJECT('address','HIDDEN_I4F'),UTC_TIMESTAMP(6)
 FROM stock_moves ORDER BY id LIMIT 13"
expect TieF "SELECT COUNT(*) FROM audit_events WHERE action_code='LAB_REPORT' AND JSON_UNQUOTE(JSON_EXTRACT(before_data,'$.nested.token'))='HIDDEN_I4F'" 13
expect OneTimeF "SELECT COUNT(DISTINCT occurred_at) FROM audit_events WHERE action_code='LAB_REPORT'" 1
before_f=$(snapshot_d)
page_f(){
 local mode=$1 sku=$2 size=$3 count pages page more prev header got rows
 if [[ $mode == AUDIT ]]; then
  sql -e 'SELECT id,action_code,occurred_at,NULL FROM audit_events ORDER BY occurred_at DESC,id DESC' >/tmp/refF
 else
  sql -e "SELECT id,sku_id,order_id,before_qty,after_qty,kind,created_at FROM stock_moves WHERE sku_id=$sku ORDER BY created_at DESC,id DESC" >/tmp/refF
 fi
 count=$(wc -l </tmp/refF)
 pages=$(((count+size-1)/size))
 : >/tmp/allF
 for ((page=1;page<=pages+1;page++)); do
  client4 i4f "$fp($admin_f,'$mode',$sku,$page,$size)" >/tmp/gotF
  more=$((page<pages)); prev=$((page>1))
  header=$(printf '%s\t%d\t%d\t%d\t%d\t%d\t%d' "$mode" "$page" "$size" "$count" "$pages" "$more" "$prev")
  [[ $(head -1 /tmp/gotF) == "$header" ]] || die "Header $mode $page"
  rows=$((count-(page-1)*size))
  if ((rows>size)); then rows=$size; elif ((rows<0)); then rows=0; fi
  [[ $(wc -l </tmp/gotF) == $((rows+1)) ]] || die "Rows $mode $page"
  if grep -q HIDDEN_I4F /tmp/gotF; then die 'Hidden field exposed'; fi
  tail -n +2 /tmp/gotF >>/tmp/allF
 done
 [[ $(sha256sum </tmp/allF) == "$(sha256sum </tmp/refF)" ]] || die "Projection $mode"
}
page_f AUDIT NULL 9
page_f AUDIT NULL 12
expect MovesF 'SELECT COUNT(*) FROM stock_moves' 49
expect CPUF "SELECT COUNT(*)>0 FROM stock_moves WHERE sku_id=$cpu" 1
expect FoodF "SELECT COUNT(*)>0 FROM stock_moves WHERE sku_id=$foodc" 1
sql -e 'SELECT DISTINCT sku_id FROM stock_moves ORDER BY sku_id' >/tmp/skusF
[[ -s /tmp/skusF ]] || die 'No stock history'
for sku_f in $(cat /tmp/skusF); do
 page_f STOCK "$sku_f" 9
done
page_f STOCK "$foodc" 12
empty_f=$(sql -e 'SELECT MAX(id)+1 FROM skus')
page_f STOCK "$empty_f" 9
[[ $(snapshot_d) == "$before_f" ]] || die 'Read mutated business tables'
echo 'I4F pages PASS'
stage=I4F_final
for who_f in admin staff; do
 check8 logoutF session-api LOGGED_OUT/1 "session_logout(${session_f[$who_f]},'CURRENT')"
done
assert4 closedF i4f "$fp($admin_f,'AUDIT',NULL,1,9)" DENIED
expect OrdersF 'SELECT COUNT(*) FROM orders' 2
expect StockF 'SELECT SUM(on_hand) FROM inventory' 420
sql </kit/verify/32_Orphans.sql >/tmp/ffk
check_rows /tmp/ffk 73
sql -e "CALL sp_check_database_integrity_43('GEAR_43V18_T7_R55_E7')" >/tmp/fsp
check_rows /tmp/fsp 41
proof
echo 'I4F final PASS'
