stage=I4D_setup
[[ $(stat -f -c %T /var/lib/mysql) == tmpfs ]] || die 'Expected tmpfs'
dcall='CALL gear_status_lab.checkout_status'
expect LockedD "SELECT COUNT(*) FROM mysql.user WHERE User='i4d_owner' AND account_locked='Y'" 1
expect OnlyD "SELECT COUNT(*) FROM mysql.procs_priv WHERE User='i4d_api' AND Proc_priv='Execute' AND Db='gear_status_lab'" 1
expect NoTablesD "SELECT COUNT(*) FROM mysql.tables_priv WHERE User='i4d_api'" 0
block4 readerD gear-reader "$dcall(NULL,NULL)" 1370
block4 attemptsD i4d 'SELECT id FROM gear_calling_dev.checkout_attempts LIMIT 0' '1142|1143'
block4 ordersD i4d 'SELECT id FROM gear_calling_dev.orders LIMIT 0' '1142|1143'
block4 checkoutD i4d "CALL gear_service.checkout_order(NULL,NULL,NULL,NULL,NULL,NULL,NULL)" 1370
assert4 revokedD i4d "$dcall(${token[$winner]},'order-$winner')" DENIED
assert4 guestD i4d "$dcall(NULL,'declined')" DENIED
declare -A live_d
for who_d in left8 right8; do
 raw_d=$(db -e 'SELECT HEX(RANDOM_BYTES(32))')
 [[ $raw_d =~ ^[A-F0-9]{64}$ ]] || die 'Session fixture'
 live_d[$who_d]="UNHEX('$raw_d')"
 sql -e "INSERT INTO sessions(account_id,token_hash,created_at,expires_at) VALUES(${actor[$who_d]},UNHEX(SHA2(${live_d[$who_d]},256)),UTC_TIMESTAMP(6),UTC_TIMESTAMP(6)+INTERVAL 1 HOUR)"
done
unset raw_d
echo 'I4D isolation PASS'
stage=I4D_status
win_d=${live_d[$winner]}
lose_d=${live_d[$loser]}
key_d="'order-$winner'"
ok_d=$(printf 'COMMITTED\t%s\tNULL' "$order8")
snapshot_d(){
 sql -e 'SELECT * FROM checkout_attempts ORDER BY id; SELECT * FROM orders ORDER BY id; SELECT * FROM carts ORDER BY id; SELECT * FROM cart_lines ORDER BY id; SELECT * FROM inventory ORDER BY sku_id; SELECT * FROM stock_moves ORDER BY id; SELECT * FROM audit_events ORDER BY id' | sha256sum
}
before_d=$(snapshot_d)
expect CancelD "SELECT COUNT(*) FROM orders WHERE id=$order8 AND state='CANCELLED'" 1
assert4 successD i4d "$dcall($win_d,$key_d)" "$ok_d"
assert4 declineD i4d "$dcall(${live_d[left8]},'declined')" $'FAILED\tNULL\tPAYMENT_FAILED'
assert4 crossDeclineD i4d "$dcall(${live_d[right8]},'declined')" NOT_FOUND
assert4 crossOrderD i4d "$dcall($lose_d,$key_d)" NOT_FOUND
assert4 absentD i4d "$dcall($lose_d,'order-$loser')" NOT_FOUND
assert4 caseD i4d "$dcall($win_d,UPPER($key_d))" NOT_FOUND
assert4 trailingD i4d "$dcall($win_d,CONCAT($key_d,' '))" NOT_FOUND
assert4 maxD i4d "$dcall($win_d,REPEAT('a',96))" NOT_FOUND
for bad_d in NULL "''" "'   '" "REPEAT('a',97)" "REPEAT(0xC3A9,49)"; do
 assert4 invalidD i4d "$dcall($win_d,$bad_d)" INVALID_KEY
done
client4 i4d "$dcall($win_d,$key_d)" >/tmp/d1 & d1=$!
client4 i4d "$dcall($win_d,$key_d)" >/tmp/d2 & d2=$!
wait "$d1"
wait "$d2"
[[ $(cat /tmp/d1) == "$ok_d" && $(cat /tmp/d2) == "$ok_d" ]] || die 'Concurrent status'
after_d=$(snapshot_d)
[[ $before_d == "$after_d" ]] || die 'Business changes'
echo 'I4D status PASS'
stage=I4D_final
for who_d in left8 right8; do
 check8 logoutD session-api LOGGED_OUT/1 "session_logout(${live_d[$who_d]},'CURRENT')"
done
assert4 loggedOutD i4d "$dcall($win_d,$key_d)" DENIED
expect AttemptsD 'SELECT COUNT(*) FROM checkout_attempts' 2
expect OrdersD 'SELECT COUNT(*) FROM orders' 1
expect StockD 'SELECT SUM(on_hand) FROM inventory' 423
expect MovesD 'SELECT COUNT(*) FROM stock_moves' 48
sql </kit/verify/32_Orphans.sql >/tmp/dfk
check_rows /tmp/dfk 73
sql -e "CALL sp_check_database_integrity_43('GEAR_43V18_T7_R55_E7')" >/tmp/dsp
check_rows /tmp/dsp 41
proof
echo 'I4D final PASS'
