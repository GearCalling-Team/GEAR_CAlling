stage=I4N_access
[[ $(stat -f -c %T /var/lib/mysql) == tmpfs ]] || die 'Expected tmpfs'
pn='CALL gear_delivery_lab.checkout_preview'
personal_n="$hostc,$cid_j,$addr_m,$next_j,NULL"
room_n="$hostc,$cart_m,$addr_m,$cv_m,$rv_m"
issue_n="'ISSUE',NULL,NULL,NULL)"
expect OwnerN "SELECT COUNT(*) FROM mysql.user WHERE User='i4n_owner' AND account_locked='Y'" 1
expect NoTablesN "SELECT COUNT(*) FROM mysql.tables_priv WHERE User='i4n_api'" 0
block4 cacheN i4n 'SELECT token_digest FROM gear_delivery_lab.quote_cache LIMIT 0' '1142|1143'
block4 checkoutN i4n 'CALL gear_service.checkout_order(NULL,NULL,NULL,NULL,NULL,NULL,NULL)' 1370
block4 readN gear-reader "$pn($personal_n,NULL,$issue_n" 1370
baseline_n=$(snap_m)
ledger_n=$(ledger_g)
for invalid_n in NULL "${token[left8]}" "$coc" "$outc"; do
 assert4 deniedN i4n "$pn($invalid_n,$cart_m,$addr_m,$cv_m,$rv_m,NULL,$issue_n" DENIED
 assert4 cartDeniedN i4n "$pn($invalid_n,$cid_j,$addr_m,$next_j,NULL,NULL,$issue_n" DENIED
done
assert4 staleCartN i4n "$pn($hostc,$cid_j,$addr_m,0,NULL,NULL,$issue_n" STALE_CART
assert4 staleRoomN i4n "$pn($hostc,$cart_m,$addr_m,$cv_m,0,NULL,$issue_n" STALE_ROOM
assert4 missingRoomN i4n "$pn($hostc,$cart_m,$addr_m,$cv_m,NULL,NULL,$issue_n" STALE_ROOM
assert4 expiredCouponN i4n "$pn($personal_n,'OLD8',$issue_n" COUPON_INVALID
assert4 routeN i4n "$pn($hostc,$cid_j,'Lab','0123456789','LAB-OUTSIDE',$next_j,NULL,NULL,$issue_n" OUT_OF_ZONE
expect DeniedN 'SELECT COUNT(*) FROM gear_delivery_lab.quote_cache' 0
echo 'I4N access PASS'
stage=I4N_totals
line_n=$(client4 i4n "$pn($personal_n,' lab8 ',$issue_n")
pt_n=${line_n%%$'\t'*}
[[ $pt_n =~ ^[0-9A-F]{64}$ && $line_n == "$(printf '%s\t%s\t%s\tNULL\t15700000\t0\t50000\t15650000' "$pt_n" "$cid_j" "$next_j")" ]] || die 'Personal preview mismatch'
reply_n=$(client4 i4n "$pn($room_n,'LAB8',$issue_n")
rt_n=${reply_n%%$'\t'*}
[[ $rt_n =~ ^[0-9A-F]{64}$ && $pt_n != "$rt_n" ]] || die 'Token shape'
header_n=$(printf '%s\t%s\t%s\t%s\t105000\t30000\t50000\t85000' "$rt_n" "$cart_m" "$cv_m" "$rv_m")
shares_n=$(printf '%s\t28334\n%s\t28333\n%s\t28333' "${aidc[host]}" "${aidc[co]}" "${aidc[guest]}")
[[ $reply_n == "$header_n"$'\n'"$shares_n" ]] || die 'Room preview or shares'
free_n=$(client4 i4n "$pn($personal_n,NULL,$issue_n")
free_key_n=${free_n%%$'\t'*}
[[ $free_key_n =~ ^[0-9A-F]{64}$ && $free_n == "$(printf '%s\t%s\t%s\tNULL\t15700000\t0\t0\t15700000' "$free_key_n" "$cid_j" "$next_j")" ]] || die 'No coupon preview'
expect CacheN "SELECT COUNT(*) FROM gear_delivery_lab.quote_cache WHERE actor_id=${aidc[host]} AND expires_at>UTC_TIMESTAMP(6) AND expires_at<=UTC_TIMESTAMP(6)+INTERVAL 5 MINUTE" 3
echo 'I4N totals PASS'
stage=I4N_binding
vp_n="$pn($personal_n,'LAB8','VERIFY','$pt_n','15650000','0')"
vr_n="$pn($room_n,'LAB8','VERIFY','$rt_n','85000','30000')"
assert4 personalN i4n "$vp_n" VERIFIED
assert4 roomN i4n "$vr_n" VERIFIED
assert4 foreignN i4n "$pn($coc,$cart_m,$addr_m,$cv_m,$rv_m,'LAB8','VERIFY','$rt_n','85000','30000')" DENIED
assert4 crossN i4n "$pn($personal_n,'LAB8','VERIFY','$rt_n','15650000','0')" QUOTE_CHANGED
assert4 couponN i4n "$pn($personal_n,NULL,'VERIFY','$pt_n','15700000','0')" QUOTE_CHANGED
assert4 nameN i4n "${vp_n/LAB Receiver/Other}" QUOTE_CHANGED
assert4 phoneN i4n "$pn($hostc,$cid_j,'LAB Receiver','0987654321','LAB-ZONE-A',$next_j,NULL,'LAB8','VERIFY','$pt_n','15650000','0')" QUOTE_CHANGED
assert4 addressN i4n "${vp_n/LAB-ZONE-A/LAB-ZONE-B}" QUOTE_CHANGED
assert4 invalidN i4n "$pn($personal_n,'LAB8','VERIFY',REPEAT('Z',64),'15650000','0')" INVALID_TOKEN
assert4 totalN i4n "$pn($room_n,'LAB8','VERIFY','$rt_n','85001','30000')" APPROVAL_MISMATCH
assert4 feeN i4n "$pn($room_n,'LAB8','VERIFY','$rt_n','85000','0')" APPROVAL_MISMATCH
[[ $(snap_m) == "$baseline_n" ]] || die 'Preview business drift'
echo 'I4N binding PASS'
stage=I4N_changes
# LAB-only changes to test revalidation independently of version checks.
sql -e "UPDATE cart_lines SET seen_price=3199999 WHERE id=$line_j AND cart_id=$cid_j"
assert4 priceN i4n "$vp_n" PRICE_CHANGED
sql -e "UPDATE cart_lines SET seen_price=3200000,quantity=6 WHERE id=$line_j AND cart_id=$cid_j"
assert4 shortN i4n "$vp_n" SHORT
sql -e "UPDATE cart_lines SET quantity=1 WHERE id=$line_j AND cart_id=$cid_j"
assert4 lineN i4n "$vp_n" QUOTE_CHANGED
sql -e "UPDATE cart_lines SET quantity=2 WHERE id=$line_j AND cart_id=$cid_j"
assert4 restoredN i4n "$vp_n" VERIFIED
sql -e "UPDATE gear_delivery_lab.quote_cache SET expires_at=UTC_TIMESTAMP(6)-INTERVAL 1 SECOND WHERE token_digest=UNHEX(SHA2('$pt_n',256))"
assert4 expiredN i4n "$vp_n" EXPIRED
assert4 otherN i4n "$vr_n" VERIFIED
expect CountN 'SELECT COUNT(*) FROM gear_delivery_lab.quote_cache' 3
[[ $(snap_m) == "$baseline_n" && $(ledger_g) == "$ledger_n" ]] || die 'Fixture restoration'
echo 'I4N changes PASS'
stage=I4N_final
expect StockN 'SELECT SUM(on_hand) FROM inventory' 420
expect MovesN 'SELECT COUNT(*) FROM stock_moves' 49
expect OrdersN 'SELECT COUNT(*) FROM orders' 2
expect AttemptsN 'SELECT COUNT(*) FROM checkout_attempts' 5
sql </kit/verify/32_Orphans.sql >/tmp/nfk
check_rows /tmp/nfk 73
sql -e "CALL sp_check_database_integrity_43('GEAR_43V18_T7_R55_E7')" >/tmp/nsp
check_rows /tmp/nsp 41
proof
echo 'I4N final PASS'
