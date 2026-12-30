stage=E8_audit
expect Total8 'SELECT SUM(on_hand) FROM inventory' 423
expect Ledger8 'SELECT COUNT(*) FROM stock_moves' 48
expect AuditMoves8 "SELECT COUNT(*) FROM stock_moves m JOIN audit_events a ON a.resource_key=CONCAT('stock_moves/',m.id) AND a.actor_id=m.actor_id AND a.action_code=IF(m.kind='RECEIPT','STOCK_RECEIVE',CONCAT('LAB_',m.kind)) WHERE a.id>$floor8 AND m.sku_id=$cpu" 5
for pair in COUPON_SAVE:3 RETAILER_SAVE:1 OFFER_SAVE:1 SOURCE_REVIEW:2 IAM_INVENTORY_GRANT:2 STOCK_RECEIVE:1 LAB_ADJUST:1 LAB_SALE:1 LAB_RETURN:2; do
 code=${pair%:*}
 expect "$code" "SELECT COUNT(*) FROM audit_events WHERE id>$floor8 AND action_code='$code'" "${pair#*:}"
done
expect Draft8 "SELECT COUNT(*) FROM skus WHERE status='DRAFT'" 22
for i in admin staff left8 right8; do
 check8 logout session-api LOGGED_OUT/1 "session_logout(${token[$i]},'CURRENT')"
done
check8 revoked e4 DENIED "coupon_save($A,'LAB8',2,'90000',$dates)"
expect Logout8 "SELECT COUNT(*) FROM audit_events WHERE id>$floor8 AND action_code='SESSION_LOGOUT'" 4
expect Closed8 'SELECT COUNT(*) FROM sessions WHERE revoked_at IS NULL' 0
expect Coupon8 "SELECT COUNT(*) FROM coupons WHERE code='LAB8' AND revision=2 AND amount=50000" 1
stage=E8_fk
sql </kit/verify/32_Orphans.sql >/tmp/once8/fk
check_rows /tmp/once8/fk 73
stage=E8_integrity
sql -e "CALL sp_check_database_integrity_43('GEAR_43V18_T7_R55_E7')" >/tmp/once8/sp
check_rows /tmp/once8/sp 41
echo 'E8 final PASS'
