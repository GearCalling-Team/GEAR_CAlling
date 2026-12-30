stage=I4M_setup
db </kit/zones.sql
[[ $(stat -f -c %T /var/lib/mysql) == tmpfs ]] || die 'Expected tmpfs'
quote_m='CALL gear_delivery_lab.delivery_quote'
addr_m="'LAB Receiver','0123456789','LAB-ZONE-A'"
expect OwnerM "SELECT COUNT(*) FROM mysql.user WHERE User='i4m_owner' AND account_locked='Y'" 1
expect NoTableM "SELECT COUNT(*) FROM mysql.tables_priv WHERE User='i4m_api'" 0
block4 readerM gear-reader "$quote_m(NULL,NULL,NULL,NULL,NULL)" 1370
block4 policyM i4m 'SELECT * FROM gear_delivery_lab.demo_policy LIMIT 0' '1142|1143'
block4 addressM i4m 'SELECT address_text FROM gear_calling_dev.delivery_snapshots LIMIT 0' '1142|1143'
block4 writeM i4m 'DELETE FROM gear_calling_dev.cart_lines WHERE FALSE' '1142|1143'
expect RoomFeeM "SELECT COUNT(*) FROM orders o JOIN delivery_snapshots d ON d.order_id=o.id WHERE o.id=$eid AND o.delivery_fee=30000 AND d.fee_mode='FIXED'" 1
expect PersonalFeeM "SELECT COUNT(*) FROM orders o LEFT JOIN delivery_snapshots d ON d.order_id=o.id WHERE o.id=$order8 AND o.room_id IS NULL AND o.delivery_fee=0 AND d.order_id IS NULL" 1
room_m=$(create_room_c "$hostc" quotem)
cart_m=$(sql -e "SELECT id FROM carts WHERE room_id=$room_m")
sql -e "INSERT INTO room_members(room_id,account_id,join_seq) VALUES($room_m,${aidc[co]},2),($room_m,${aidc[guest]},3)"
rv_m=$(sql -e "SELECT version FROM rooms WHERE id=$room_m")
cv_m=$(sql -e "SELECT version FROM carts WHERE id=$cart_m")
assert4 coM s-social "CALL gear_write.room_manage($hostc,$room_m,$rv_m,'COHOST','${aidc[co]}')" "COHOST/$((rv_m+1))"
rv_m=$((rv_m+1))
assert4 emptyM i4m "$quote_m($hostc,$cart_m,$addr_m)" EMPTY_CART
assert4 lineM i4cw "CALL gear_room_lab.room_change($memberc,'SET',$room_m,$cart_m,$rv_m,$cv_m,NULL,NULL,$foodc,'3','35000')" "CHANGED/$((rv_m+1))/$((cv_m+1))/$room_m/$cart_m"
rv_m=$((rv_m+1))
cv_m=$((cv_m+1))
snap_m(){
 sql -e 'SELECT * FROM carts ORDER BY id; SELECT * FROM cart_lines ORDER BY id; SELECT * FROM rooms ORDER BY id; SELECT * FROM orders ORDER BY id; SELECT * FROM delivery_snapshots ORDER BY order_id; SELECT * FROM checkout_attempts ORDER BY id; SELECT * FROM inventory ORDER BY sku_id; SELECT * FROM stock_moves ORDER BY id; SELECT * FROM audit_events ORDER BY id' | sha256sum
}
initial_m=$(snap_m)
stage=I4M_access
for denied_m in NULL "${token[left8]}" "$coc" "$memberc" "$outc"; do
 assert4 roomDeniedM i4m "$quote_m($denied_m,$cart_m,$addr_m)" DENIED
 assert4 ownerDeniedM i4m "$quote_m($denied_m,$cid_j,$addr_m)" DENIED
done
assert4 closedM i4m "$quote_m($hostc,$cartc,$addr_m)" ROOM_CLOSED
assert4 unknownM i4m "$quote_m($hostc,0,$addr_m)" DENIED
echo 'I4M access PASS'
stage=I4M_address
for invalid_m in "NULL,'0123456789','LAB-ZONE-A'" "'   ','0123456789','LAB-ZONE-A'" "REPEAT('X',121),'0123456789','LAB-ZONE-A'" "'Lab','12345678','LAB-ZONE-A'" "'Lab','1234567890123456','LAB-ZONE-A'" "'Lab','12345678A','LAB-ZONE-A'" "'Lab','0123456789',' '" "'Lab','0123456789',REPEAT('X',501)" "'Lab','0123456789',CONCAT('LAB-ZONE-A',CHAR(10))"; do
 assert4 invalidM i4m "$quote_m($hostc,$cid_j,$invalid_m)" INVALID_ADDRESS
done
for key_m in "$cid_j" "$cart_m"; do
 assert4 outsideM i4m "$quote_m($hostc,$key_m,'Lab','0123456789','LAB-OUTSIDE')" OUT_OF_ZONE
 for route_m in LAB-FUTURE LAB-EXPIRED; do
  assert4 inactiveM i4m "$quote_m($hostc,$key_m,'Lab','0123456789','$route_m')" POLICY_INACTIVE
 done
done
echo 'I4M address PASS'
stage=I4M_fees
personal_m=$(printf '0\tFIXED\t0\t%s\tNULL' "$next_j")
open_m=$(printf '30000\tFIXED\t0\t%s\t%s' "$cv_m" "$rv_m")
assert4 personalM i4m "$quote_m($hostc,$cid_j,$addr_m)" "$personal_m"
assert4 phoneM i4m "$quote_m($hostc,$cid_j,'Lab','+123456789012345',' LAB-ZONE-A ')" "$personal_m"
assert4 openM i4m "$quote_m($hostc,$cart_m,$addr_m)" "$open_m"
[[ $(snap_m) == "$initial_m" ]] || die 'Quote changed business rows'
assert4 lockM party-api "CALL gear_service.room_lock($hostc,$room_m,$rv_m,'LOCKED')" LOCKED
rv_m=$((rv_m+1))
locked_m=$(printf '30000\tFIXED\t0\t%s\t%s' "$cv_m" "$rv_m")
snapshot_m=$(snap_m)
for j_m in 1 2; do
 assert4 lockedM i4m "$quote_m($hostc,$cart_m,$addr_m)" "$locked_m"
done
assert4 lockedCoM i4m "$quote_m($coc,$cart_m,$addr_m)" DENIED
[[ $(snap_m) == "$snapshot_m" ]] || die 'Locked quote changed rows'
echo 'I4M fees PASS'
stage=I4M_final
expect StockM 'SELECT SUM(on_hand) FROM inventory' 420
expect MovesM 'SELECT COUNT(*) FROM stock_moves' 49
expect OrdersM 'SELECT COUNT(*) FROM orders' 2
sql </kit/verify/32_Orphans.sql >/tmp/mfk
check_rows /tmp/mfk 73
sql -e "CALL sp_check_database_integrity_43('GEAR_43V18_T7_R55_E7')" >/tmp/msp
check_rows /tmp/msp 41
proof
echo 'I4M final PASS'
