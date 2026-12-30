stage=I4G_access
[[ $(stat -f -c %T /var/lib/mysql) == tmpfs ]] || die 'Expected tmpfs'
expect OwnersG "SELECT COUNT(*) FROM mysql.user WHERE User IN ('i4g_flow','i4g_read') AND account_locked='Y'" 2
expect NoTablesG "SELECT COUNT(*) FROM mysql.tables_priv WHERE User IN ('i4g_write_api','i4g_read_api')" 0
adv='CALL gear_ops_lab.advance_order'
sales='CALL gear_ops_lab.sales_summary'
whole="'2000-01-01','2100-01-01'"
block4 readWriteG i4gr "$adv(NULL,NULL,NULL,NULL)" 1370
block4 writeReadG i4gw "$sales(NULL,NULL,NULL)" 1370
block4 directG i4gw "UPDATE gear_calling_dev.orders SET state='COMPLETED' WHERE FALSE" '1142|1143'
block4 directReadG i4gr 'SELECT total FROM gear_calling_dev.orders LIMIT 0' '1142|1143'
block4 readerG gear-reader "$adv(NULL,NULL,NULL,NULL)" 1370
declare -A session_g
for who_g in admin staff; do
 raw_g=$(db -e 'SELECT HEX(RANDOM_BYTES(32))')
 [[ $raw_g =~ ^[A-F0-9]{64}$ ]] || die 'Session fixture'
 session_g[$who_g]="UNHEX('$raw_g')"
 sql -e "INSERT INTO sessions(account_id,token_hash,created_at,expires_at) VALUES(${actor[$who_g]},UNHEX(SHA2(${session_g[$who_g]},256)),UTC_TIMESTAMP(6),UTC_TIMESTAMP(6)+INTERVAL 1 HOUR)"
done
unset raw_g
admin_g=${session_g[admin]}
staff_g=${session_g[staff]}
for tg in NULL "$admin_f" "$hostc"; do
 assert4 deniedAdvG i4gw "$adv($tg,$eid,1,'PREPARING')" DENIED
 assert4 deniedReadG i4gr "$sales($tg,$whole)" DENIED
done
assert4 staffReadG i4gr "$sales($staff_g,$whole)" DENIED
assert4 badRangeG i4gr "$sales($admin_g,'2026-01-01','2026-01-01')" INVALID_DATE_RANGE
assert4 emptyG i4gr "$sales($admin_g,$whole)" $'0\t0'
expect InitialG "SELECT COUNT(*) FROM orders WHERE id=$eid AND version=1 AND state='PENDING'" 1
cancel_v=$(sql -e "SELECT version FROM orders WHERE id=$order8 AND state='CANCELLED'")
assert4 cancelledG i4gw "$adv($admin_g,$order8,$cancel_v,'PREPARING')" ORDER_CLOSED
assert4 missingG i4gw "$adv($admin_g,0,1,'PREPARING')" NOT_FOUND
echo 'I4G access PASS'
stage=I4G_rollback
ledger_g(){
 sql -e 'SELECT * FROM inventory ORDER BY sku_id; SELECT * FROM stock_moves ORDER BY id; SELECT * FROM stock_sale_allocations ORDER BY order_line_id,sku_id; SELECT * FROM checkout_attempts ORDER BY id; SELECT * FROM order_shares ORDER BY order_id,account_id' | sha256sum
}
base_g=$(ledger_g)
for target_g in SHIPPING COMPLETED CANCELLED PENDING preparing; do
 assert4 invalidG i4gw "$adv($staff_g,$eid,1,'$target_g')" INVALID_TRANSITION
done
attempt_g="$adv($staff_g,$eid,1,'PREPARING')"
sql -e "CREATE TRIGGER i4g_abort BEFORE INSERT ON audit_events FOR EACH ROW SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='I4G_ABORT'"
if client4 i4gw "$attempt_g" >/tmp/gout 2>/tmp/gerr; then die 'Audit failure ignored'; fi
grep -q '^ERROR 1644 .*I4G_ABORT' /tmp/gerr || die 'Unexpected advance error'
sql -e 'DROP TRIGGER i4g_abort'
expect UndoG "SELECT COUNT(*) FROM orders WHERE id=$eid AND version=1 AND state='PENDING' AND completed_at IS NULL" 1
expect UndoHistG "SELECT COUNT(*) FROM order_history WHERE order_id=$eid" 1
echo 'I4G rollback PASS'
stage=I4G_race
client4 i4gw "$attempt_g" >/tmp/g1 & gp1=$!
client4 i4gw "$attempt_g" >/tmp/g2 & gp2=$!
wait "$gp1"
wait "$gp2"
[[ $(sort /tmp/g1 /tmp/g2) == "CHANGED/$eid/2/PREPARING"$'\nSTALE_ORDER' ]] || die 'Version race'
assert4 reverseG i4gw "$adv($admin_g,$eid,2,'PENDING')" INVALID_TRANSITION
assert4 skipG i4gw "$adv($admin_g,$eid,2,'COMPLETED')" INVALID_TRANSITION
assert4 shipG i4gw "$adv($admin_g,$eid,2,'SHIPPING')" "CHANGED/$eid/3/SHIPPING"
assert4 openG i4gr "$sales($admin_g,$whole)" $'0\t0'
assert4 staleG i4gw "$adv($staff_g,$eid,2,'COMPLETED')" STALE_ORDER
assert4 doneG i4gw "$adv($staff_g,$eid,3,'COMPLETED')" "CHANGED/$eid/4/COMPLETED"
assert4 closedG i4gw "$adv($admin_g,$eid,4,'SHIPPING')" ORDER_CLOSED
expect StepsG "SELECT GROUP_CONCAT(to_state ORDER BY version) FROM order_history WHERE order_id=$eid" PENDING,PREPARING,SHIPPING,COMPLETED
expect AuditG "SELECT COUNT(*) FROM audit_events WHERE resource_key='orders/$eid' AND action_code='ORDER_ADVANCE'" 3
expect ActorsG "SELECT COUNT(*) FROM order_history WHERE order_id=$eid AND ((version IN (2,4) AND actor_id=${actor[staff]}) OR (version=3 AND actor_id=${actor[admin]}))" 3
[[ $(ledger_g) == "$base_g" ]] || die 'Order flow changed ledger'
echo 'I4G progression PASS'
stage=I4G_sales
instant_g=$(sql -e "SELECT DATE_FORMAT(completed_at,'%Y-%m-%d %H:%i:%s.%f') FROM orders WHERE id=$eid AND version=4 AND state='COMPLETED'")
[[ $instant_g =~ ^[0-9]{4}-[0-9]{2}-[0-9]{2}\ [0-9]{2}:[0-9]{2}:[0-9]{2}\.[0-9]{6}$ ]] || die 'Completion time'
t_g="'$instant_g'"
assert4 leftG i4gr "$sales($admin_g,DATE_SUB($t_g,INTERVAL 1 MICROSECOND),$t_g)" $'0\t0'
assert4 rightG i4gr "$sales($admin_g,$t_g,DATE_ADD($t_g,INTERVAL 1 MICROSECOND))" $'1\t135000'
assert4 allG i4gr "$sales($admin_g,$whole)" $'1\t135000'
expect RefG "CALL gear_frame.sp_get_sales_report($whole)" $'1\t105000\t30000\t0\t135000'
expect ViewG "SELECT COUNT(*) FROM vw_daily_sales_summary WHERE business_date_vn=DATE(DATE_ADD($t_g,INTERVAL 7 HOUR)) AND completed_orders=1 AND simulated_sales_vnd=135000" 1
echo 'I4G sales PASS'
stage=I4G_final
for who_g in admin staff; do
 check8 logoutG session-api LOGGED_OUT/1 "session_logout(${session_g[$who_g]},'CURRENT')"
done
expect StockG 'SELECT SUM(on_hand) FROM inventory' 420
expect MovesG 'SELECT COUNT(*) FROM stock_moves' 49
expect OrdersG 'SELECT COUNT(*) FROM orders' 2
expect TriggersG 'SELECT COUNT(*) FROM information_schema.triggers WHERE trigger_schema=DATABASE()' 7
sql </kit/verify/32_Orphans.sql >/tmp/gfk
check_rows /tmp/gfk 73
sql -e "CALL sp_check_database_integrity_43('GEAR_43V18_T7_R55_E7')" >/tmp/gsp
check_rows /tmp/gsp 41
proof
echo 'I4G final PASS'
