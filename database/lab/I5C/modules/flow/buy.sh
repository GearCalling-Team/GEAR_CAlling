stage=E8_cart
for i in left8 right8; do
 t=${token[$i]}
 opened=$(call8 cart-api "cart_open($t)")
 IFS=$'\t' read -r result cid old <<<"$opened"
 [[ $result == CART && $cid =~ ^[1-9][0-9]*$ && $old =~ ^[1-9][0-9]*$ ]] || die 'Cart response'
 cart[$i]=$cid
 rev[$i]=$((old+1))
 check8 wrongPrice cart-api PRICE_CHANGED "cart_set_line($t,$cid,$old,$cpu,'5','640000')"
 check8 add cart-api "CHANGED/${rev[$i]}" "cart_set_line($t,$cid,$old,$cpu,'5','3200000')"
 check8 staleCart cart-api STALE_CART "cart_set_line($t,$cid,$old,$cpu,'0',NULL)"
 buy[$i]="checkout_order($t,$cid,${rev[$i]},'order-$i','LAB8',15950000,'SUCCESS')"
done
first="$M,${cart[left8]},${rev[left8]}"
check8 crossCart checkout-api DENIED "checkout_order($M,${cart[right8]},${rev[right8]},'cross','LAB8',15950000,'SUCCESS')"
check8 expiredCoupon checkout-api COUPON_INVALID "checkout_order($first,'old','OLD8',15950000,'SUCCESS')"
check8 wrongTotal checkout-api TOTAL_CHANGED "checkout_order($first,'wrong','LAB8',16000000,'SUCCESS')"
decline="checkout_order($first,'declined','LAB8',15950000,'FAILURE')"
check8 declined checkout-api PAYMENT_FAILED "$decline"
check8 replayDecline checkout-api PAYMENT_FAILED "$decline"
expect Decline8 "SELECT COUNT(*) FROM checkout_attempts WHERE state='FAILED'" 1
expect NoOrders8 'SELECT COUNT(*) FROM orders' 0
expect BothCarts8 'SELECT COUNT(*) FROM cart_lines WHERE quantity=5' 2
stock 5
stage=E8_race
call8 checkout-api "${buy[left8]}" >/tmp/once8/left & pa=$!
call8 checkout-api "${buy[right8]}" >/tmp/once8/right & pb=$!
rc=0
wait "$pa" || rc=1
wait "$pb" || rc=1
[[ $rc == 0 ]] || die 'Parallel SQL failed'
winner8 "$(cat /tmp/once8/left)" "$(cat /tmp/once8/right)"
stock 0
check8 replayOrder checkout-api "REPLAY/$order8" "${buy[$winner]}"
check8 conflict checkout-api REQUEST_CONFLICT "${buy[$winner]/15950000/15950001}"
expect Single8 'SELECT COUNT(*) FROM orders' 1
expect Paid8 "SELECT COUNT(*) FROM orders o JOIN coupons c ON c.id=o.coupon_id WHERE o.id=$order8 AND o.buyer_id=${actor[$winner]} AND o.state='PENDING' AND c.code='LAB8' AND o.subtotal=16000000 AND o.discount=50000 AND o.total=15950000" 1
expect Attempts8 'SELECT COUNT(*) FROM checkout_attempts' 2
expect Winner8 "SELECT COUNT(*) FROM cart_lines WHERE cart_id=${cart[$winner]}" 0
expect Loser8 "SELECT COUNT(*) FROM cart_lines WHERE cart_id=${cart[$loser]} AND sku_id=$cpu AND quantity=5" 1
echo 'E8 checkout PASS'
stage=E8_return
line8=$(sql -e "SELECT id FROM order_lines WHERE order_id=$order8 AND sku_id=$cpu AND quantity=5")
[[ $line8 =~ ^[1-9][0-9]*$ ]] || die 'Order line missing'
check8 crossCancel order-api DENIED "order_stock(${token[$loser]},'CANCEL',$order8,1,'not mine')"
ret="stock_change($A,'RETURN',$cpu,$order8,$line8,'1',$(version8),'ret-eight','r-eight','CUSTOMER_RETURN','partial return')"
check8 returnOne stock-api CREATED "$ret"
check8 replayReturn stock-api "REPLAY/$created" "$ret"
stock 1
check8 excessReturn stock-api RETURN_LIMIT_OR_SOURCE "stock_change($A,'RETURN',$cpu,$order8,$line8,'5',$(version8),'over-eight','over-eight','CUSTOMER_RETURN','excess return')"
stock 1
cancel="order_stock(${token[$winner]},'CANCEL',$order8,1,'cancel remaining')"
check8 cancel order-api CANCELLED "$cancel"
check8 cancelTwice order-api ORDER_CLOSED "$cancel"
stock 5
expect Allocation8 "SELECT COUNT(*) FROM stock_sale_allocations WHERE order_id=$order8 AND sold_qty=5 AND returned_qty=5" 1
expect Void8 "SELECT COUNT(*) FROM orders WHERE id=$order8 AND state='CANCELLED' AND sim_voided_at IS NOT NULL" 1
expect History8 "SELECT COUNT(*) FROM order_history WHERE order_id=$order8 AND to_state IN ('PENDING','CANCELLED')" 2
expect Movements8 "SELECT COUNT(*) FROM stock_moves WHERE order_id=$order8 AND ((kind='SALE' AND delta=-5) OR (kind='RETURN' AND reason_code='CUSTOMER_RETURN' AND delta=1) OR (kind='RETURN' AND reason_code='CANCEL' AND delta=4))" 3
echo 'E8 return PASS'
