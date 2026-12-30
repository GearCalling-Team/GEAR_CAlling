stage=I4J_access
[[ $(stat -f -c %T /var/lib/mysql) == tmpfs ]] || die 'Expected tmpfs'
add_j='CALL gear_write.build_to_cart'
prior_j=$(ledger_g)
opened_j=$(call8 cart-api "cart_open($hostc)")
IFS=$'\t' read -r rc_j cid_j cv_j <<<"$opened_j"
[[ $rc_j == CART && $cid_j =~ ^[1-9][0-9]*$ && $cv_j =~ ^[1-9][0-9]*$ ]] || die 'Open personal cart'
expect EmptyJ "SELECT COUNT(*) FROM cart_lines WHERE cart_id=$cid_j" 0
block4 readJ i4hr "$add_j(NULL,NULL,NULL,NULL)" 1370
block4 directJ s-builder 'DELETE FROM gear_calling_dev.cart_lines WHERE FALSE' '1142|1143'
assert4 guestJ s-builder "$add_j(NULL,$v2_h,$cid_j,$cv_j)" DENIED
assert4 foreignBuildJ s-builder "$add_j($hostc,$clone_v,$cid_j,$cv_j)" DENIED
assert4 foreignCartJ s-builder "$add_j($coc,$clone_v,$cid_j,$cv_j)" DENIED
assert4 roomCartJ s-builder "$add_j($hostc,$v2_h,$cartc,$cv_j)" DENIED
assert4 versionJ s-builder "$add_j($hostc,$v2_h,$cid_j,0)" STALE_CART
echo 'I4J access PASS'
stage=I4J_guards
bad_j=$(created_h s-builder "$save_h($hostc,NULL,0,'Overflow',$bad_h,'j-over')")
partial_j=$(created_h s-builder "$save_h($hostc,NULL,0,'Incomplete',JSON_ARRAY($one_h),'j-part')")
price_j=$(created_h s-builder "$save_h($hostc,NULL,0,'Earlier price',$b_h,'j-price')")
# Synthetic old reference on the disposable fixture, never edit live catalog prices.
sql -e "UPDATE build_items SET ref_price=ref_price-1 WHERE version_id=$price_j AND sku_id=$cpu"
expect RefJ "SELECT COUNT(*) FROM build_items WHERE version_id=$price_j AND sku_id=$cpu AND ref_price=3199999" 1
expect CostJ "SELECT SUM(ref_price*quantity) FROM build_items WHERE version_id=$v2_h" 12500000
versions_j=$(snap_h)
before_j=$(snapshot_d)
assert4 slotsJ s-builder "$add_j($hostc,$bad_j,$cid_j,$cv_j)" INCOMPATIBLE
assert4 incompleteJ s-builder "$add_j($hostc,$partial_j,$cid_j,$cv_j)" INCOMPATIBLE
assert4 priceJ s-builder "$add_j($hostc,$price_j,$cid_j,$cv_j)" PRICE_CHANGED
[[ $(snapshot_d) == "$before_j" ]] || die 'Rejected cart change'
check8 fullJ cart-api "CHANGED/$((cv_j+1))" "cart_set_line($hostc,$cid_j,$cv_j,$cpu,'5','3200000')"
cv_j=$((cv_j+1))
full_j=$(snapshot_d)
assert4 shortJ s-builder "$add_j($hostc,$v2_h,$cid_j,$cv_j)" SHORT
[[ $(snapshot_d) == "$full_j" ]] || die 'Partial add on shortage'
check8 reduceJ cart-api "CHANGED/$((cv_j+1))" "cart_set_line($hostc,$cid_j,$cv_j,$cpu,'1','3200000')"
cv_j=$((cv_j+1))
line_j=$(sql -e "SELECT id FROM cart_lines WHERE cart_id=$cid_j AND sku_id=$cpu AND quantity=1")
[[ $line_j =~ ^[1-9][0-9]*$ ]] || die 'CPU fixture'
echo 'I4J guards PASS'
stage=I4J_rollback
attempt_j="$add_j($hostc,$v2_h,$cid_j,$cv_j)"
pre_j=$(snapshot_d)
sql -e "CREATE TRIGGER i4j_abort BEFORE INSERT ON audit_events FOR EACH ROW SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='I4J_ABORT'"
if client4 s-builder "$attempt_j" >/tmp/outj 2>/tmp/errj; then die 'Expected rollback'; fi
grep -q '^ERROR 1644 .*I4J_ABORT' /tmp/errj || die 'Unexpected build cart error'
sql -e 'DROP TRIGGER i4j_abort'
[[ $(snapshot_d) == "$pre_j" ]] || die 'Audit rollback changed cart'
echo 'I4J rollback PASS'
stage=I4J_race
client4 s-builder "$attempt_j" >/tmp/ja & ja_pid=$!
client4 s-builder "$attempt_j" >/tmp/jb & jb_pid=$!
wait "$ja_pid"
wait "$jb_pid"
next_j=$((cv_j+1))
[[ $(sort /tmp/ja /tmp/jb) == "ADDED/$next_j"$'\nSTALE_CART' ]] || die 'Expected one build addition'
assert4 repeatJ s-builder "$attempt_j" STALE_CART
expect VersionJ "SELECT version FROM carts WHERE id=$cid_j" "$next_j"
expect CpuJ "SELECT COUNT(*) FROM cart_lines WHERE id=$line_j AND cart_id=$cid_j AND sku_id=$cpu AND quantity=2" 1
expect LinesJ "SELECT COUNT(*) FROM cart_lines WHERE cart_id=$cid_j" 6
expect MatchJ "SELECT COUNT(*) FROM cart_lines l JOIN build_items i ON i.sku_id=l.sku_id AND i.version_id=$v2_h WHERE l.cart_id=$cid_j AND l.added_by=${aidc[host]} AND l.quantity=i.quantity+IF(l.sku_id=$cpu,1,0) AND l.seen_price=i.ref_price" 6
expect TotalJ "SELECT SUM(quantity*seen_price) FROM cart_lines WHERE cart_id=$cid_j" 15700000
expect AuditJ "SELECT COUNT(*) FROM audit_events WHERE action_code='BUILD_TO_CART' AND resource_key='carts/$cid_j' AND actor_id=${aidc[host]}" 1
client4 self4 "$cart4($hostc)" >/tmp/cartj
[[ $(wc -l </tmp/cartj) == 6 && $(cut -f1-4 /tmp/cartj | sort -u) == "$(printf 'CART\t%s\t%s\t15700000' "$cid_j" "$next_j")" ]] || die 'myCart mismatch'
[[ $(ledger_g) == "$prior_j" && $(snap_h) == "$versions_j" ]] || die 'Ledger or build drift'
echo 'I4J cart PASS'
stage=I4J_final
expect StockJ 'SELECT SUM(on_hand) FROM inventory' 420
expect MovesJ 'SELECT COUNT(*) FROM stock_moves' 49
expect OrdersJ 'SELECT COUNT(*) FROM orders' 2
expect TriggersJ 'SELECT COUNT(*) FROM information_schema.triggers WHERE trigger_schema=DATABASE()' 7
sql </kit/verify/32_Orphans.sql >/tmp/jfk
check_rows /tmp/jfk 73
sql -e "CALL sp_check_database_integrity_43('GEAR_43V18_T7_R55_E7')" >/tmp/jsp
check_rows /tmp/jsp 41
proof
echo 'I4J final PASS'
