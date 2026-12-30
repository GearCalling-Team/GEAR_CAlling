stage=I5A_access
[[ $(stat -f -c %T /var/lib/mysql) == tmpfs ]] || die 'Expected tmpfs'
issue5(){
 local x
 x=$(client4 i4n "$pn($1,'LAB8',$issue_n") || return 1
 x=${x%%$'\t'*}
 [[ $x =~ ^[0-9A-F]{64}$ ]] || return 1
 printf '%s' "$x"
}
p5=$(issue5 "$personal_n")
r5=$(issue5 "$room_n")
f5=$(issue5 "$personal_n")
pc5="CALL gear_service.quoted_order($hostc,$cid_j,$next_j,'p5','LAB8',15650000,'SUCCESS',$addr_m,0,'$p5')"
rc5="CALL gear_service.quoted_room($hostc,$room_m,$rv_m,$cart_m,$cv_m,'r5','LAB8',85000,'SUCCESS',$addr_m,30000,'$r5')"
fc5="CALL gear_service.quoted_order($hostc,$cid_j,$next_j,'f5','LAB8',15650000,'FAILURE',$addr_m,0,'$f5')"
used5='SELECT COUNT(*) FROM gear_delivery_lab.quote_cache WHERE used_at IS NOT NULL'
block4 private5 i5a 'CALL gear_delivery_lab.claim_quote(NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,@deadline)' 1370
block4 cache5 i5a 'SELECT used_at FROM gear_delivery_lab.quote_cache' '1142|1143'
block4 legacy5 i5a 'CALL gear_service.checkout_order(NULL,NULL,NULL,NULL,NULL,NULL,NULL)' 1370
block4 reader5 gear-reader "$pc5" 1370
assert4 expired5 i5a "${pc5/$p5/$pt_n}" EXPIRED
assert4 amount5 i5a "${pc5/15650000/15650001}" APPROVAL_MISMATCH
assert4 addr5 i5a "${pc5/LAB-ZONE-A/LAB-ZONE-B}" QUOTE_CHANGED
assert4 fee5 i5a "${rc5/,30000,/,30001,}" APPROVAL_MISMATCH
assert4 cohost5 i5a "CALL gear_service.quoted_room($coc,$room_m,$rv_m,$cart_m,$cv_m,'r5','LAB8',85000,'SUCCESS',$addr_m,30000,'$r5')" DENIED
expect Empty5 "$used5" 0
[[ $(snap_m) == "$baseline_n" ]] || die 'Invalid calls changed business rows'
echo 'I5A access PASS'
stage=I5A_rollback
sql -e "CREATE TRIGGER i5a_abort BEFORE INSERT ON order_history FOR EACH ROW SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='I5A_ABORT'"
for call5 in "$pc5" "$rc5"; do
 if client4 i5a "$call5" >/tmp/res5 2>/tmp/err5; then die 'Forced failure ignored'; fi
 grep -q '^ERROR 1644 .*I5A_ABORT' /tmp/err5 || die 'Unexpected rollback cause'
 expect Unused5 "$used5" 0
 [[ $(snap_m) == "$baseline_n" ]] || die 'Rollback drift'
done
sql -e 'DROP TRIGGER i5a_abort'
echo 'I5A rollback PASS'
stage=I5A_declined
assert4 failed5 i5a "$fc5" PAYMENT_FAILED
assert4 retry5 i5a "$fc5" PAYMENT_FAILED
assert4 reuse5 i5a "${fc5/\'f5\'/\'f6\'}" QUOTE_USED
expect Decline5 "$used5" 1
expect Attempts5 'SELECT COUNT(*) FROM checkout_attempts' 6
expect Unsold5 'SELECT SUM(on_hand) FROM inventory' 420
expect Orders5 'SELECT COUNT(*) FROM orders' 2
echo 'I5A declined PASS'
stage=I5A_races
race5(){
 local a b
 client4 i5a "$1" >/tmp/left5 & a=$!
 client4 i5a "$2" >/tmp/right5 & b=$!
 wait "$a" || die 'Race A failed'
 wait "$b" || die 'Race B failed'
 [[ $(wc -l </tmp/left5) == 1 && $(wc -l </tmp/right5) == 1 ]] || die 'Unexpected result count'
 mapfile -t pair5 < <(LC_ALL=C sort /tmp/left5 /tmp/right5)
 [[ ${pair5[0]} =~ ^CREATED/([1-9][0-9]*)$ ]] || die 'Expected creation'
 oid5=${BASH_REMATCH[1]}
}
race5 "$pc5" "$pc5"
pid5=$oid5
[[ ${pair5[1]} == "REPLAY/$pid5" ]] || die 'Personal replay mismatch'
assert4 conflict5 i5a "${pc5/15650000/15650001}" REQUEST_CONFLICT
assert4 tokenConflict5 i5a "${pc5/$p5/$f5}" REQUEST_CONFLICT
assert4 personalUsed5 i5a "${pc5/\'p5\'/\'p6\'}" QUOTE_USED
alt5="${rc5/\'r5\'/\'r6\'}"
race5 "$rc5" "$alt5"
rid5=$oid5
[[ ${pair5[1]} == QUOTE_USED ]] || die 'Room token reused'
winner5=$rc5
if [[ $(cat /tmp/right5) == "CREATED/$rid5" ]]; then winner5=$alt5; fi
sql -e "UPDATE gear_delivery_lab.quote_cache SET expires_at=UTC_TIMESTAMP(6)-INTERVAL 1 SECOND WHERE used_at IS NOT NULL"
assert4 personalReplay5 i5a "$pc5" "REPLAY/$pid5"
assert4 roomReplay5 i5a "$winner5" "REPLAY/$rid5"
expect Used5 "$used5" 3
expect Personal5 "SELECT COUNT(*) FROM orders WHERE id=$pid5 AND total=15650000 AND delivery_fee=0 AND discount=50000" 1
expect Room5 "SELECT COUNT(*) FROM orders WHERE id=$rid5 AND room_id=$room_m AND total=85000 AND delivery_fee=30000 AND discount=50000" 1
expect Shares5 "SELECT GROUP_CONCAT(amount ORDER BY join_seq) FROM order_shares WHERE order_id=$rid5" '28334,28333,28333'
expect Delivery5 "SELECT COUNT(*) FROM delivery_snapshots WHERE order_id IN ($pid5,$rid5) AND address_text='LAB-ZONE-A' AND recipient='LAB Receiver' AND phone='0123456789'" 2
echo 'I5A races PASS'
stage=I5A_final
expect Stock5 'SELECT SUM(on_hand) FROM inventory' 409
expect Moves5 'SELECT COUNT(*) FROM stock_moves' 56
expect OrdersFinal5 'SELECT COUNT(*) FROM orders' 4
expect AttemptsFinal5 'SELECT COUNT(*) FROM checkout_attempts' 8
sql </kit/verify/32_Orphans.sql >/tmp/fk5
check_rows /tmp/fk5 73
sql -e "CALL sp_check_database_integrity_43('GEAR_43V18_T7_R55_E7')" >/tmp/sp5
check_rows /tmp/sp5 41
proof
echo 'I5A final PASS'
