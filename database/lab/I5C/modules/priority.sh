stage=I4B_overlay
[[ $(stat -f -c %T /var/lib/mysql) == tmpfs && ! -e /kit/recovery ]] || die 'Expected disposable instance'
expect Locked4 "SELECT COUNT(*) FROM mysql.user WHERE User IN ('i4_shop_owner','i4_self_owner') AND account_locked='Y'" 2
expect Grants4 "SELECT COUNT(*) FROM mysql.procs_priv WHERE Db='gear_read_lab' AND User='i4_self_api' AND Proc_priv='Execute'" 2
expect NoChange4 "SELECT COUNT(*) FROM mysql.procs_priv WHERE Db='gear_read_lab' AND User NOT IN ('root','i4_self_api','i4_self_owner')" 0
client4(){ mysql --defaults-file="/tmp/$1.cnf" -BNr --default-character-set=utf8mb4 <<<"$2;"; }
assert4(){
 local answer
 answer=$(client4 "$2" "$3") || die "$1 SQL error"
 [[ $answer == "$4" ]] || die "$1 result mismatch"
 echo "${stage%%_*} $1 PASS"
}
block4(){
 if client4 "$2" "$3" >/tmp/blocked4 2>/tmp/err4; then die "Unexpected access $1"; fi
 grep -Eq "^ERROR ($4) " /tmp/err4 || die "Unexpected error $1"
 echo "${stage%%_*} $1 PASS"
}
block4 publicMe shop4 'CALL gear_read_lab.me_read(NULL)' 1370
block4 readerCart gear-reader 'CALL gear_read_lab.my_cart_read(NULL)' 1370
block4 privateWrite self4 'CALL gear_service.cart_open(NULL)' 1370
block4 privateDirect self4 'SELECT email FROM gear_calling_dev.accounts LIMIT 0' '1142|1143'
block4 publicDirect shop4 'SELECT id FROM gear_calling_dev.skus LIMIT 0' '1142|1143'
block4 publicWrite shop4 'UPDATE gear_calling_dev.skus SET version=version WHERE FALSE' '1142|1143'
echo 'I4B isolation PASS'
stage=I4B_catalog
v4=gear_read_lab.shop_live
pid4=$(sql -e "SELECT product_id FROM skus WHERE code='LAB11-CPU'")
[[ $pid4 =~ ^[1-9][0-9]*$ ]] || die 'Missing product'
assert4 live shop4 "SELECT COUNT(DISTINCT product_id) FROM $v4" 19
assert4 hidden shop4 "SELECT COUNT(*) FROM $v4 WHERE status<>'LIVE' OR code LIKE 'DEMO-PCP-%' OR code LIKE 'DEMO-FOOD-%'" 0
assert4 categories shop4 "SELECT COUNT(DISTINCT category_id) FROM $v4" "$(sql -e "SELECT COUNT(DISTINCT p.category_id) FROM products p JOIN skus s ON s.product_id=p.id WHERE p.kind='GEAR' AND s.status='LIVE' AND s.unit_price IS NOT NULL")"
assert4 product shop4 "SELECT CONCAT_WS('/',sku_id,unit_price,status,available) FROM $v4 WHERE product_id=$pid4" "$cpu/3200000/LIVE/1"
assert4 draftProduct shop4 "SELECT COUNT(*) FROM $v4 WHERE product_id=$(sql -e "SELECT product_id FROM skus WHERE code='DEMO-PCP-SSD-032591'")" 0
assert4 noProduct shop4 "SELECT COUNT(*) FROM $v4 WHERE product_id=0" 0
for size4 in 9 12; do
 : >/tmp/pages4
 for ((offset4=0;offset4<19;offset4+=size4)); do
  client4 shop4 "SELECT DISTINCT product_id FROM $v4 ORDER BY product_id DESC LIMIT $size4 OFFSET $offset4" >>/tmp/pages4
 done
 sql -e "SELECT DISTINCT p.id FROM products p JOIN skus s ON p.id=s.product_id WHERE p.kind='GEAR' AND s.status='LIVE' AND s.unit_price IS NOT NULL ORDER BY p.id DESC" >/tmp/all4
 [[ $(sha256sum </tmp/pages4) == "$(sha256sum </tmp/all4)" ]] || die 'Page order mismatch'
done
echo 'I4B shop PASS'
stage=I4B_prepared
q04=$(cat <<'SQL4'
SELECT DISTINCT category_id, category_slug, category_name
FROM gear_read_lab.shop_live ORDER BY category_name, category_id
SQL4
)
q14=$(cat <<'SQL4'
WITH args AS (
 SELECT CAST(? AS CHAR CHARACTER SET utf8mb4) COLLATE utf8mb4_0900_ai_ci AS term,
 CAST(? AS UNSIGNED) cat, CAST(? AS UNSIGNED) brand,
 CAST(? AS DECIMAL(18,0)) lo, CAST(? AS DECIMAL(18,0)) hi,
 CAST(? AS UNSIGNED) stock_filter, CAST(? AS CHAR) ordering
), filtered AS (
 SELECT v.* FROM gear_read_lab.shop_live v CROSS JOIN args a
 WHERE (a.term IS NULL OR LOCATE(a.term,v.product_name)>0)
 AND (a.cat IS NULL OR v.category_id=a.cat) AND (a.brand IS NULL OR v.brand_id=a.brand)
 AND (a.lo IS NULL OR v.unit_price>=a.lo) AND (a.hi IS NULL OR v.unit_price<=a.hi)
 AND (a.stock_filter IS NULL OR v.available=a.stock_filter)
), grouped AS (
 SELECT product_id,MIN(product_name) product_name,MIN(unit_price) lowest FROM filtered GROUP BY product_id
), ranked AS (
 SELECT g.product_id,ROW_NUMBER() OVER (ORDER BY
 CASE WHEN a.ordering=''PRICE_ASC'' THEN g.lowest END ASC,
 CASE WHEN a.ordering=''PRICE_DESC'' THEN g.lowest END DESC,
 CASE WHEN a.ordering=''NAME_ASC'' THEN g.product_name END ASC,g.product_id DESC) AS pos
 FROM grouped g CROSS JOIN args a
), paged AS (SELECT * FROM ranked ORDER BY pos LIMIT ? OFFSET ?)
SELECT totals.total_count,p.pos,f.* FROM (SELECT COUNT(*) AS total_count FROM grouped) totals
LEFT JOIN paged p ON TRUE LEFT JOIN filtered f ON f.product_id=p.product_id ORDER BY p.pos,f.sku_id
SQL4
)
q24=$(cat <<'SQL4'
SELECT * FROM gear_read_lab.shop_live WHERE product_id=? ORDER BY sku_id LIMIT ? OFFSET ?
SQL4
)
q34=$(cat <<'SQL4'
SELECT COUNT(*) AS sku_count FROM gear_read_lab.shop_live WHERE product_id=?
SQL4
)
client4 shop4 "PREPARE st FROM '$q04'; EXECUTE st" >/tmp/categories4
[[ -s /tmp/categories4 ]] || die 'Category list'
list4(){
 client4 shop4 "PREPARE st FROM '$q14'; SET @a=$1,@b=NULL,@c=NULL,@d=NULL,@e=NULL,@f=NULL,@g='$2',@h=$3,@i=$4; EXECUTE st USING @a,@b,@c,@d,@e,@f,@g,@h,@i"
}
list4 NULL NEWEST 12 0 >/tmp/page4
[[ $(wc -l </tmp/page4) == 12 && $(cut -f1 </tmp/page4 | sort -u) == 19 ]] || die 'Page 1'
list4 NULL NEWEST 12 12 >/tmp/last4
[[ $(wc -l </tmp/last4) == 7 ]] || die 'Page 2'
[[ $(cat /tmp/page4 /tmp/last4 | cut -f3 | sha256sum) == "$(sha256sum </tmp/all4)" ]] || die 'Prepared order'
for sort4 in PRICE_ASC PRICE_DESC NAME_ASC; do
 list4 NULL "$sort4" 9 0 >/tmp/sort4
 [[ $(wc -l </tmp/sort4) == 9 ]] || die 'Sort page'
done
list4 "'i4b-no-such-product-987654321'" NEWEST 12 0 >/tmp/none4
[[ $(cut -f1-3 </tmp/none4) == $'0\tNULL\tNULL' ]] || die 'Empty search'
client4 shop4 "PREPARE st FROM '$q24'; SET @id=$pid4,@n=12,@off=0; EXECUTE st USING @id,@n,@off" >/tmp/detail4
[[ $(cut -f1 </tmp/detail4) == "$pid4" ]] || die 'Detail page'
assert4 detailCount shop4 "PREPARE st FROM '$q34'; SET @id=$pid4; EXECUTE st USING @id" 1
echo 'I4B prepared PASS'
stage=I4B_identity
declare -A id4 tok4
for who4 in alice bob staff locked expired; do
 role4=MEMBER
 if [[ $who4 == staff ]]; then role4=STAFF; fi
 state4=ACTIVE
 if [[ $who4 == locked ]]; then state4=LOCKED; fi
 age4=0
 if [[ $who4 == expired ]]; then age4=2; fi
 raw4=$(db -e 'SELECT HEX(RANDOM_BYTES(32))')
 [[ $raw4 =~ ^[0-9A-F]{64}$ ]] || die 'Fixture'
 tok4[$who4]="UNHEX('$raw4')"
 id4[$who4]=$(sql -e "START TRANSACTION;
 INSERT INTO accounts(email,display_name,status,email_verified_at) VALUES('i4-$who4@example.invalid','I4 $who4','$state4',UTC_TIMESTAMP(6));
 SET @aid=LAST_INSERT_ID();
 INSERT INTO account_roles(account_id,role_id) SELECT @aid,id FROM roles WHERE code='$role4';
 SET @when4=UTC_TIMESTAMP(6)-INTERVAL $age4 HOUR;
 INSERT INTO sessions(account_id,token_hash,created_at,expires_at) VALUES(@aid,UNHEX(SHA2(${tok4[$who4]},256)),@when4,@when4+INTERVAL 1 HOUR);
 COMMIT; SELECT @aid;")
 [[ ${id4[$who4]} =~ ^[1-9][0-9]*$ ]] || die 'Fixture account'
done
unset raw4
ta=${tok4[alice]}
tb4=${tok4[bob]}
me4='CALL gear_read_lab.me_read'
cart4='CALL gear_read_lab.my_cart_read'
assert4 guest self4 "$me4(NULL)" GUEST
assert4 noSession self4 "$cart4(NULL)" UNAUTHENTICATED
for invalid4 in "UNHEX('00')" "$M" "${tok4[locked]}" "${tok4[expired]}"; do
 assert4 invalidMe self4 "$me4($invalid4)" UNAUTHENTICATED
 assert4 invalidCart self4 "$cart4($invalid4)" UNAUTHENTICATED
done
for who4 in alice bob; do
 expected4=$(printf 'ME\t%s\ti4-%s@example.invalid\tI4 %s\tMEMBER' "${id4[$who4]}" "$who4" "$who4")
 assert4 ownMe self4 "$me4(${tok4[$who4]})" "$expected4"
done
assert4 staffNoCart self4 "$cart4(${tok4[staff]})" FORBIDDEN
echo 'I4B me PASS'
stage=I4B_cart
before4=$(sql -e 'SELECT COUNT(*) FROM carts')
assert4 absent self4 "$cart4($ta)" NO_CART
assert4 stillAbsent self4 "$cart4($ta)" NO_CART
expect NoInsert4 'SELECT COUNT(*) FROM carts' "$before4"
opened4=$(call8 cart-api "cart_open($ta)")
IFS=$'\t' read -r result4 cid4 ver4 <<<"$opened4"
[[ $result4 == CART && $cid4 =~ ^[1-9][0-9]*$ && $ver4 =~ ^[1-9][0-9]*$ ]] || die 'Open cart shape'
assert4 repeatOpen cart-api "CALL gear_service.cart_open($ta)" "$opened4"
expect OneCart4 'SELECT COUNT(*) FROM carts' "$((before4+1))"
empty4=$(client4 self4 "$cart4($ta)")
[[ $empty4 == CART$'\t'"$cid4"$'\t'"$ver4"$'\t0\tNULL\t'* && $empty4 == *$'\tEMPTY' ]] || die 'Empty cart response'
check8 crossOwner cart-api DENIED "cart_set_line($tb4,$cid4,$ver4,$cpu,'5','3200000')"
check8 noPrice cart-api INVALID "cart_set_line($ta,$cid4,$ver4,$cpu,'5',NULL)"
check8 wrongPrice4 cart-api PRICE_CHANGED "cart_set_line($ta,$cid4,$ver4,$cpu,'5','640000')"
check8 noLine cart-api "UNCHANGED/$ver4" "cart_set_line($ta,$cid4,$ver4,$cpu,'0',NULL)"
expect NoLine4 "SELECT COUNT(*) FROM cart_lines WHERE cart_id=$cid4" 0
next4=$((ver4+1))
check8 changed4 cart-api "CHANGED/$next4" "cart_set_line($ta,$cid4,$ver4,$cpu,'5','3200000')"
check8 stale4 cart-api STALE_CART "cart_set_line($ta,$cid4,$ver4,$cpu,'0',NULL)"
check8 replay4 cart-api "UNCHANGED/$next4" "cart_set_line($ta,$cid4,$next4,$cpu,'5','3200000')"
line4=$(sql -e "SELECT id FROM cart_lines WHERE cart_id=$cid4 AND sku_id=$cpu AND added_by=${id4[alice]}")
[[ $line4 =~ ^[1-9][0-9]*$ ]] || die 'Line identity'
prefix4=$(printf 'CART\t%s\t%s\t16000000\t%s\t%s\t5\t3200000\t%s' "$cid4" "$next4" "$line4" "$cpu" "${id4[alice]}")
row4=$(client4 self4 "$cart4($ta)")
[[ $row4 == "$prefix4"$'\t'* && $row4 == *$'\t1\tOK' && $row4 != *$'\n'* ]] || die 'Line projection mismatch'
assert4 bobIsolated self4 "$cart4($tb4)" NO_CART
assert4 stableRead self4 "$cart4($ta)" "$row4"
expect StableVersion "SELECT version FROM carts WHERE id=$cid4" "$next4"
expect NoReserve "SELECT on_hand FROM inventory WHERE sku_id=$cpu" 5
check8 revokeAlice session-api LOGGED_OUT/1 "session_logout($ta,'CURRENT')"
assert4 revokedMe self4 "$me4($ta)" UNAUTHENTICATED
assert4 revokedCart self4 "$cart4($ta)" UNAUTHENTICATED
echo 'I4B cart PASS'
stage=I4B_final
expect Stock4 'SELECT SUM(on_hand) FROM inventory' 423
expect Moves4 'SELECT COUNT(*) FROM stock_moves' 48
sql </kit/verify/32_Orphans.sql >/tmp/fk4
check_rows /tmp/fk4 73
sql -e "CALL sp_check_database_integrity_43('GEAR_43V18_T7_R55_E7')" >/tmp/sp4
check_rows /tmp/sp4 41
echo 'I4B final PASS'
