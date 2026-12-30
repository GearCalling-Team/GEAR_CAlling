stage=I4E_pending
[[ $(stat -f -c %T /var/lib/mysql) == tmpfs ]] || die 'Expected tmpfs'
sync_c
expect PeopleE "SELECT COUNT(*) FROM room_members WHERE room_id=$roomc" 2
assert4 lockE party-api "CALL gear_service.room_lock($hostc,$roomc,$rv_c,'LOCKED')" LOCKED
sync_c
eh=${aidc[host]}
eprefix="checkout_room($hostc,$roomc,$rv_c,$cartc,$cv_c"
etail="'Lab E','0000000000','Room Lab',30000)"
sale_e="$eprefix,'e-sale','',135000,'SUCCESS',$etail"
check8 coDeniedE party-api DENIED "${sale_e/$hostc/$coc}"
check8 wrongFeeE party-api FEE_CHANGED "${sale_e/30000)/30001)}"
check8 totalE party-api TOTAL_CHANGED "${sale_e/,135000,/,135001,}"
expect PreE 'SELECT COUNT(*) FROM checkout_attempts' 2
# A persisted pending row is synthetic and independent from the real sale.
sql -e "INSERT INTO checkout_attempts(buyer_id,request_key,payload_hash,cart_id,cart_version,state,sim_result,created_at)
 VALUES($eh,UNHEX(SHA2('e-wait',256)),UNHEX(SHA2('fixture',256)),$cartc,$cv_c,'PENDING',NULL,UTC_TIMESTAMP(6))"
wait_e=$(snapshot_d)
assert4 waitE i4d "$dcall($hostc,'e-wait')" $'PENDING\tNULL\tNULL'
assert4 privateE i4d "$dcall($coc,'e-wait')" NOT_FOUND
[[ $(snapshot_d) == "$wait_e" ]] || die 'PENDING mutated'
sql -e "DELETE FROM checkout_attempts WHERE buyer_id=$eh AND request_key=UNHEX(SHA2('e-wait',256)) AND state='PENDING'"
expect CleanE 'SELECT COUNT(*) FROM checkout_attempts' 2
echo 'I4E pending PASS'
stage=I4E_failure
failed_e="$eprefix,'e-fail','',135000,'FAILURE',$etail"
check8 payE party-api PAYMENT_FAILED "$failed_e"
assert4 failureE i4d "$dcall($hostc,'e-fail')" $'FAILED\tNULL\tPAYMENT_FAILED'
sql -e "CREATE TRIGGER i4e_abort BEFORE INSERT ON order_history FOR EACH ROW SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='ROOM_HISTORY_FAILURE'"
abort_e="${sale_e/e-sale/e-rollback}"
check8 failE party-api ROOM_HISTORY_FAILURE "$abort_e"
sql -e 'DROP TRIGGER i4e_abort'
check8 failReplayE party-api ROOM_HISTORY_FAILURE "$abort_e"
assert4 safeE i4d "$dcall($hostc,'e-rollback')" $'FAILED\tNULL\tCHECKOUT_FAILED'
expect AttemptE "SELECT COUNT(*) FROM checkout_attempts WHERE buyer_id=$eh AND state='FAILED'" 2
expect RoomUndoE "SELECT COUNT(*) FROM rooms r JOIN carts c ON c.room_id=r.id JOIN cart_lines l ON l.cart_id=c.id WHERE r.id=$roomc AND r.state='LOCKED' AND r.version=$rv_c AND c.version=$cv_c AND l.quantity=3 AND l.sku_id=$foodc" 1
expect UndoOrdersE 'SELECT COUNT(*) FROM orders' 1
expect UndoStockE "SELECT on_hand FROM inventory WHERE sku_id=$foodc" 24
expect UndoMovesE 'SELECT COUNT(*) FROM stock_moves' 48
echo 'I4E rollback PASS'
stage=I4E_race
call8 party-api "$sale_e" >/tmp/ea & pea=$!
call8 party-api "$sale_e" >/tmp/eb & peb=$!
wait "$pea"
wait "$peb"
eid=$(sql -e "SELECT id FROM orders WHERE room_id=$roomc AND buyer_id=$eh AND state='PENDING' AND subtotal=105000 AND delivery_fee=30000 AND total=135000")
[[ $eid =~ ^[1-9][0-9]*$ ]] || die 'Room order'
[[ $(sort /tmp/ea /tmp/eb) == "CREATED/$eid"$'\n'"REPLAY/$eid" ]] || die 'Expected CREATE and REPLAY'
check8 conflictE party-api REQUEST_CONFLICT "${sale_e/,135000,/,135001,}"
check8 duplicateE party-api ROOM_ORDERED "${sale_e/e-sale/e-new}"
assert4 committedE i4d "$dcall($hostc,'e-sale')" "$(printf 'COMMITTED\t%s\tNULL' "$eid")"
assert4 coStatusE i4d "$dcall($coc,'e-sale')" NOT_FOUND
expect SharesE "SELECT COUNT(*) FROM order_shares WHERE order_id=$eid AND account_id IN ($eh,${aidc[co]}) AND amount=67500" 2
expect ShareTotalE "SELECT SUM(amount) FROM order_shares WHERE order_id=$eid" 135000
expect RoomE "SELECT COUNT(*) FROM rooms WHERE id=$roomc AND state='ORDERED' AND version=$rv_c+1" 1
expect CartE "SELECT COUNT(*) FROM carts WHERE id=$cartc AND version=$cv_c+1 AND NOT EXISTS(SELECT 1 FROM cart_lines WHERE cart_id=$cartc)" 1
expect MoveE "SELECT COUNT(*) FROM stock_moves WHERE order_id=$eid AND sku_id=$foodc AND kind='SALE' AND delta=-3" 1
expect RiceE "SELECT on_hand FROM inventory WHERE sku_id=$foodc" 21
echo 'I4E sale PASS'
stage=I4E_final
expect AttemptsE 'SELECT COUNT(*) FROM checkout_attempts' 5
expect OrdersE 'SELECT COUNT(*) FROM orders' 2
expect StockE 'SELECT SUM(on_hand) FROM inventory' 420
expect MovesE 'SELECT COUNT(*) FROM stock_moves' 49
expect TriggersE 'SELECT COUNT(*) FROM information_schema.triggers WHERE trigger_schema=DATABASE()' 7
sql </kit/verify/32_Orphans.sql >/tmp/efk
check_rows /tmp/efk 73
sql -e "CALL sp_check_database_integrity_43('GEAR_43V18_T7_R55_E7')" >/tmp/esp
check_rows /tmp/esp 41
proof
echo 'I4E final PASS'
