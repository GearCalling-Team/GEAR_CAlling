stage=I4C_setup
[[ $(stat -f -c %T /var/lib/mysql) == tmpfs ]] || die 'Expected tmpfs'
expect LockedC "SELECT COUNT(*) FROM mysql.user WHERE User IN ('i4c_read_owner','i4c_edit_owner') AND account_locked='Y'" 2
expect CallsC "SELECT COUNT(*) FROM mysql.procs_priv WHERE User IN ('i4c_read_api','i4c_edit_api') AND Db='gear_room_lab' AND Proc_priv='Execute'" 2
expect NoTableC "SELECT COUNT(*) FROM mysql.tables_priv WHERE User IN ('i4c_read_api','i4c_edit_api')" 0
rd='CALL gear_room_lab.room_read'
wr='CALL gear_room_lab.room_change'
poll='CALL gear_write.food_poll'
manage='CALL gear_write.room_manage'
block4 readWrite i4cr "$wr(NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL)" 1370
block4 editRead i4cw "$rd(NULL,1,'CART',1,9)" 1370
block4 readerC gear-reader "$rd(NULL,1,'POLLS',1,9)" 1370
block4 directC i4cw 'DELETE FROM gear_calling_dev.cart_lines WHERE FALSE' '1142|1143'
block4 oldPath i4cw "CALL gear_write.room_item(NULL,NULL,NULL,NULL,NULL,NULL)" 1370
echo 'I4C isolation PASS'
stage=I4C_fixtures
declare -A aidc tokc
for who_c in host co guest outsider; do
 role_c=MEMBER
 if [[ $who_c == outsider ]]; then role_c=ADMIN; fi
 rc4=$(db -e 'SELECT HEX(RANDOM_BYTES(32))')
 [[ $rc4 =~ ^[A-F0-9]{64}$ ]] || die 'Fixture token'
 tokc[$who_c]="UNHEX('$rc4')"
 aidc[$who_c]=$(sql -e "START TRANSACTION;
 INSERT INTO accounts(email,display_name,status,email_verified_at) VALUES('i4c-$who_c@example.invalid','Lab $who_c','ACTIVE',UTC_TIMESTAMP(6));
 SET @ac=LAST_INSERT_ID();
 INSERT INTO account_roles(account_id,role_id) SELECT @ac,id FROM roles WHERE code='$role_c';
 INSERT INTO sessions(account_id,token_hash,created_at,expires_at) VALUES(@ac,UNHEX(SHA2(${tokc[$who_c]},256)),UTC_TIMESTAMP(6),UTC_TIMESTAMP(6)+INTERVAL 1 HOUR);
 COMMIT; SELECT @ac;")
 [[ ${aidc[$who_c]} =~ ^[1-9][0-9]*$ ]] || die 'Fixture ID'
done
unset rc4
hostc=${tokc[host]}; coc=${tokc[co]}; memberc=${tokc[guest]}; outc=${tokc[outsider]}
create_room_c(){
 local ans
 ans=$(client4 s-social "CALL gear_write.room_create($1,'Lab $2',UTC_TIMESTAMP()+INTERVAL 2 DAY,'50000000','i4c-$2')") || return 1
 [[ $ans =~ ^CREATED/([1-9][0-9]*)$ ]] || return 1
 echo "${BASH_REMATCH[1]}"
}
roomc=$(create_room_c "$hostc" main)
awayc=$(create_room_c "$outc" away)
cartc=$(sql -e "SELECT id FROM carts WHERE room_id=$roomc")
awaycart=$(sql -e "SELECT id FROM carts WHERE room_id=$awayc")
foodc=$(sql -e "SELECT id FROM skus WHERE code='DEMO-FOOD-RICE-01' AND unit_price=35000")
[[ $foodc =~ ^[1-9][0-9]*$ && $cartc =~ ^[1-9][0-9]*$ && $awaycart =~ ^[1-9][0-9]*$ && $roomc != "$cartc" ]] || die 'Room/cart fixture'
sql -e "INSERT INTO room_members(room_id,account_id,join_seq) VALUES($roomc,${aidc[co]},2),($roomc,${aidc[guest]},3)"
sync_c(){
 local actual
 actual=$(sql -e "SELECT r.version,c.version FROM rooms r JOIN carts c ON c.room_id=r.id WHERE r.id=$roomc AND c.id=$cartc")
 IFS=$'\t' read -r rv_c cv_c <<<"$actual"
 [[ $rv_c =~ ^[1-9][0-9]*$ && $cv_c =~ ^[1-9][0-9]*$ ]] || die 'Version read'
}
sync_c
assert4 cohost s-social "$manage($hostc,$roomc,$rv_c,'COHOST','${aidc[co]}')" "COHOST/$((rv_c+1))"
sync_c
stage=I4C_lines
assert4 noSessionC i4cr "$rd(NULL,$roomc,'CART',1,9)" DENIED
assert4 outsideAdmin i4cr "$rd($outc,$roomc,'CART',1,9)" DENIED
assert4 wrongCart i4cw "$wr($memberc,'SET',$roomc,$awaycart,$rv_c,$cv_c,NULL,NULL,$foodc,'2','35000')" DENIED
assert4 personalCart i4cw "$wr($memberc,'SET',NULL,$cid4,$rv_c,$cv_c,NULL,NULL,$foodc,'2','35000')" DENIED
assert4 staleRoom i4cw "$wr($memberc,'SET',$roomc,$cartc,0,$cv_c,NULL,NULL,$foodc,'2','35000')" STALE_ROOM
assert4 staleCart i4cw "$wr($memberc,'SET',$roomc,$cartc,$rv_c,0,NULL,NULL,$foodc,'2','35000')" STALE_CART
assert4 wrongPriceC i4cw "$wr($memberc,'SET',$roomc,$cartc,$rv_c,$cv_c,NULL,NULL,$foodc,'2','34000')" PRICE_CHANGED
assert4 roomAdd i4cw "$wr($memberc,'SET',NULL,$cartc,$rv_c,$cv_c,NULL,NULL,$foodc,'2','35000')" "CHANGED/$((rv_c+1))/$((cv_c+1))/$roomc/$cartc"
sync_c
linec=$(sql -e "SELECT id FROM cart_lines WHERE cart_id=$cartc AND added_by=${aidc[guest]}")
[[ $linec =~ ^[1-9][0-9]*$ ]] || die 'Room line'
expectedc=$(printf 'CART\t%s\t%s\t%s\t70000\n%s\t%s\t%s\t2\t35000' "$rv_c" "$cartc" "$cv_c" "$linec" "$foodc" "${aidc[guest]}")
assert4 cartRead i4cr "$rd($hostc,$roomc,'CART',NULL,NULL)" "$expectedc"
assert4 sameSet i4cw "$wr($memberc,'SET',$roomc,$cartc,$rv_c,$cv_c,NULL,NULL,$foodc,'2','35000')" "UNCHANGED/$rv_c/$cv_c/$roomc/$cartc"
assert4 aggregateShort i4cw "$wr($hostc,'SET',$roomc,$cartc,$rv_c,$cv_c,NULL,NULL,$foodc,'23','35000')" SHORT
for who_c in "$coc" "$memberc" "$outc"; do
 assert4 hostOnly i4cw "$wr($who_c,'REMOVE_HOST',NULL,$cartc,$rv_c,$cv_c,$linec,NULL,NULL,NULL,NULL)" DENIED
done
assert4 ownOnly i4cw "$wr($coc,'REMOVE_OWN',$roomc,$cartc,$rv_c,$cv_c,$linec,NULL,NULL,NULL,NULL)" DENIED
assert4 otherLine i4cw "$wr($hostc,'REMOVE_HOST',$roomc,$cartc,$rv_c,$cv_c,$line4,NULL,NULL,NULL,NULL)" DENIED
assert4 lockC party-api "CALL gear_service.room_lock($hostc,$roomc,$rv_c,'LOCKED')" LOCKED
sync_c
assert4 lockedC i4cw "$wr($hostc,'REMOVE_HOST',$roomc,$cartc,$rv_c,$cv_c,$linec,NULL,NULL,NULL,NULL)" ROOM_CLOSED
assert4 unlockC party-api "CALL gear_service.room_lock($hostc,$roomc,$rv_c,'OPEN')" OPEN
sync_c
assert4 cartOld i4cw "$wr($hostc,'REMOVE_HOST',$roomc,$cartc,$rv_c,$((cv_c-1)),$linec,NULL,NULL,NULL,NULL)" STALE_CART
assert4 hostDelete i4cw "$wr($hostc,'REMOVE_HOST',NULL,$cartc,$rv_c,$cv_c,$linec,NULL,NULL,NULL,NULL)" "CHANGED/$((rv_c+1))/$((cv_c+1))/$roomc/$cartc"
sync_c
expect LineRemoved "SELECT COUNT(*) FROM cart_lines WHERE id=$linec" 0
expect PersonalUnchanged "SELECT COUNT(*) FROM cart_lines WHERE id=$line4 AND cart_id=$cid4 AND quantity=5" 1
assert4 ownAdd i4cw "$wr($coc,'SET',$roomc,$cartc,$rv_c,$cv_c,NULL,NULL,$foodc,'1','35000')" "CHANGED/$((rv_c+1))/$((cv_c+1))/$roomc/$cartc"
sync_c
ownc=$(sql -e "SELECT id FROM cart_lines WHERE cart_id=$cartc AND added_by=${aidc[co]}")
assert4 ownRemove i4cw "$wr($coc,'REMOVE_OWN',$roomc,$cartc,$rv_c,$cv_c,$ownc,NULL,NULL,NULL,NULL)" "CHANGED/$((rv_c+1))/$((cv_c+1))/$roomc/$cartc"
sync_c
echo 'I4C room cart PASS'
stage=I4C_poll
assert4 emptyPoll i4cr "$rd($hostc,$roomc,'POLLS',1,9)" "$(printf 'POLLS\t%s\t0' "$rv_c")"
assert4 outsidePoll i4cr "$rd($outc,$roomc,'POLLS',1,9)" DENIED
assert4 badPage i4cr "$rd($memberc,$roomc,'POLLS',0,9)" INVALID_PAGE
assert4 coOpen s-social "$poll($coc,$roomc,$rv_c,'OPEN',NULL,NULL,NULL)" DENIED
open_c(){
 local ans
 ans=$(client4 s-social "$poll($hostc,$roomc,$rv_c,'OPEN',NULL,NULL,NULL)")
 [[ $ans =~ ^OPENED/([1-9][0-9]*)$ ]] || die 'Poll open'
 pollc=${BASH_REMATCH[1]}
 sync_c
}
for ((pc=0;pc<9;pc++)); do
 open_c
 assert4 closeHistory s-social "$poll($hostc,$roomc,$rv_c,'CLOSE',$pollc,NULL,NULL)" "CLOSE/$((rv_c+1))"
 sync_c
done
open_c
assert4 voteC s-social "$poll($memberc,$roomc,$rv_c,'VOTE',$pollc,$foodc,NULL)" "VOTE/$((rv_c+1))"
sync_c
for who_c in "$memberc" "$coc"; do
 client4 i4cr "$rd($who_c,$roomc,'POLLS',1,9)" >/tmp/pageC
 client4 i4cr "$rd($who_c,$roomc,'POLLS',2,9)" >/tmp/restC
 [[ $(head -1 /tmp/pageC) == "$(printf 'POLLS\t%s\t10' "$rv_c")" && $(wc -l </tmp/pageC) == 10 && $(wc -l </tmp/restC) == 2 ]] || die 'Page sizes'
 sql -e "SELECT id FROM food_polls WHERE room_id=$roomc ORDER BY id DESC" >/tmp/refC
 [[ $({ tail -n +2 /tmp/pageC; tail -n +2 /tmp/restC; } | cut -f1 | sha256sum) == "$(sha256sum </tmp/refC)" ]] || die 'Page order'
 vote_c=NULL
 if [[ $who_c == "$memberc" ]]; then vote_c=$foodc; fi
 [[ $(sed -n '2p' /tmp/pageC) == "$(printf '%s\tNULL\tNULL\t%s' "$pollc" "$vote_c")" ]] || die 'Vote privacy'
done
assert4 earlyApprove i4cw "$wr($hostc,'APPROVE',$roomc,NULL,$rv_c,$cv_c,NULL,$pollc,$foodc,'3','35000')" POLL_OPEN
assert4 closeC s-social "$poll($hostc,$roomc,$rv_c,'CLOSE',$pollc,NULL,NULL)" "CLOSE/$((rv_c+1))"
sync_c
echo 'I4C polls PASS'
stage=I4C_approval
assert4 coApprove i4cw "$wr($coc,'APPROVE',$roomc,NULL,$rv_c,$cv_c,NULL,$pollc,$foodc,'3','35000')" DENIED
assert4 noVote i4cw "$wr($hostc,'APPROVE',$roomc,NULL,$rv_c,$cv_c,NULL,$pollc,$cpu,'3','3200000')" NOT_VOTED
assert4 oldPrice i4cw "$wr($hostc,'APPROVE',$roomc,NULL,$rv_c,$cv_c,NULL,$pollc,$foodc,'3','34000')" PRICE_CHANGED
assert4 oldCart i4cw "$wr($hostc,'APPROVE',$roomc,NULL,$rv_c,0,NULL,$pollc,$foodc,'3','35000')" STALE_CART
assert4 noStock i4cw "$wr($hostc,'APPROVE',$roomc,NULL,$rv_c,$cv_c,NULL,$pollc,$foodc,'25','35000')" SHORT
approval="$wr($hostc,'APPROVE',$roomc,NULL,$rv_c,$cv_c,NULL,$pollc,$foodc,'3','35000')"
sql -e "CREATE TRIGGER i4c_abort BEFORE INSERT ON audit_events FOR EACH ROW SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='I4C_ABORT'"
if client4 i4cw "$approval" >/tmp/aoC 2>/tmp/aeC; then die 'Audit failure ignored'; fi
grep -q '^ERROR 1644 .*I4C_ABORT' /tmp/aeC || die 'Unexpected approval error'
sql -e 'DROP TRIGGER i4c_abort'
expect RollbackC "SELECT COUNT(*) FROM food_polls f JOIN rooms r ON r.id=f.room_id JOIN carts c ON c.room_id=r.id WHERE f.id=$pollc AND f.approved_sku IS NULL AND r.version=$rv_c AND c.version=$cv_c AND NOT EXISTS(SELECT 1 FROM cart_lines WHERE cart_id=c.id)" 1
echo 'I4C rollback PASS'
stage=I4C_race
client4 i4cw "$approval" >/tmp/c1 & cpid1=$!
client4 i4cw "$approval" >/tmp/c2 & cpid2=$!
wait "$cpid1"
wait "$cpid2"
[[ $(sort /tmp/c1 /tmp/c2) == "CHANGED/$((rv_c+1))/$((cv_c+1))/$roomc/$cartc"$'\nSTALE_ROOM' ]] || die 'Expected one approval'
sync_c
assert4 repeatApproval i4cw "$wr($hostc,'APPROVE',$roomc,NULL,$rv_c,$cv_c,NULL,$pollc,$foodc,'3','35000')" ALREADY_APPROVED
expect OneApproval "SELECT COUNT(*) FROM audit_events WHERE actor_id=${aidc[host]} AND action_code='ROOM_APPROVE' AND resource_key='rooms/$roomc'" 1
expect HostRemoval "SELECT COUNT(*) FROM audit_events WHERE actor_id=${aidc[host]} AND action_code='ROOM_REMOVE_HOST' AND resource_key='rooms/$roomc'" 1
expect ApprovedPoll "SELECT COUNT(*) FROM food_polls WHERE id=$pollc AND approved_sku=$foodc AND closed_at IS NOT NULL" 1
expect ThreeOnly "SELECT COUNT(*) FROM cart_lines WHERE cart_id=$cartc AND added_by=${aidc[host]} AND sku_id=$foodc AND quantity=3 AND seen_price=35000" 1
expect RoomSubtotal "SELECT SUM(quantity*seen_price) FROM cart_lines WHERE cart_id=$cartc" 105000
assert4 leaveC s-social "$manage($memberc,$roomc,$rv_c,'LEAVE',NULL)" "LEAVE/$((rv_c+1))"
assert4 formerMember i4cr "$rd($memberc,$roomc,'POLLS',1,12)" DENIED
assert4 formerCart i4cr "$rd($memberc,$roomc,'CART',NULL,NULL)" DENIED
echo 'I4C approval PASS'
stage=I4C_final
expect UnitsC 'SELECT SUM(on_hand) FROM inventory' 423
expect RiceC "SELECT on_hand FROM inventory WHERE sku_id=$foodc" 24
expect MovesC 'SELECT COUNT(*) FROM stock_moves' 48
expect OrdersC 'SELECT COUNT(*) FROM orders' 1
expect NoTriggerDrift "SELECT COUNT(*) FROM information_schema.triggers WHERE trigger_schema=DATABASE()" 7
sql </kit/verify/32_Orphans.sql >/tmp/i4cfk
check_rows /tmp/i4cfk 73
sql -e "CALL sp_check_database_integrity_43('GEAR_43V18_T7_R55_E7')" >/tmp/i4csp
check_rows /tmp/i4csp 41
proof
echo 'I4C final PASS' 
