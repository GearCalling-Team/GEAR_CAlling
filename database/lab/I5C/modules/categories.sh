stage=I4K_access
[[ $(stat -f -c %T /var/lib/mysql) == tmpfs ]] || die 'Expected tmpfs'
vk=gear_read_lab.public_categories
expect OwnerK "SELECT COUNT(*) FROM mysql.user WHERE User='i4k_owner' AND account_locked='Y'" 1
expect ScopeK "SELECT COUNT(*) FROM mysql.tables_priv WHERE User='i4k_api' AND Db='gear_read_lab' AND Table_name='public_categories' AND Table_priv='Select'" 1
block4 baseK i4k 'SELECT id FROM gear_calling_dev.categories LIMIT 0' '1142|1143'
block4 skusK i4k 'SELECT code FROM gear_calling_dev.skus LIMIT 0' '1142|1143'
block4 writeK i4k 'UPDATE gear_calling_dev.categories SET name=name WHERE FALSE' '1142|1143'
block4 privateK i4k 'CALL gear_read_lab.my_cart_read(NULL)' 1370
echo 'I4K access PASS'
stage=I4K_catalog
before_k(){
 sql -e 'SELECT * FROM categories ORDER BY id; SELECT * FROM products ORDER BY id; SELECT * FROM skus ORDER BY id; SELECT * FROM inventory ORDER BY sku_id; SELECT * FROM stock_moves ORDER BY id; SELECT * FROM orders ORDER BY id; SELECT * FROM audit_events ORDER BY id' | sha256sum
}
initial_k=$(before_k)
query_k="SELECT id,slug,name FROM $vk ORDER BY name,id"
shop_k=$(client4 shop4 "SELECT DISTINCT category_id,category_slug,category_name FROM gear_read_lab.shop_live ORDER BY category_name,category_id")
food_k=$(sql -e 'SELECT c.id,c.slug,c.name FROM categories c WHERE EXISTS(SELECT 1 FROM vw_food_menu m WHERE m.category_id=c.id) ORDER BY c.name,c.id')
global_k=$(sql -e "SELECT c.id,c.slug,c.name FROM categories c WHERE EXISTS(SELECT 1 FROM vw_product_catalog p WHERE p.category_id=c.id AND p.kind IN ('GEAR','FOOD','COMBO')) ORDER BY c.name,c.id")
[[ -n $food_k && -n $shop_k && -n $global_k ]] || die 'No category reference'
assert4 shopK i4k "SELECT id,slug,name FROM $vk WHERE in_shop=1 ORDER BY name,id" "$shop_k"
assert4 foodK i4k "SELECT id,slug,name FROM $vk WHERE in_food=1 ORDER BY name,id" "$food_k"
assert4 allK i4k "PREPARE q FROM '$query_k'; EXECUTE q" "$global_k"
assert4 noRepeatK i4k "SELECT COUNT(*)=COUNT(DISTINCT id) FROM $vk" 1
echo 'I4K catalog PASS'
stage=I4K_cases
expect NoFixtureK "SELECT COUNT(*) FROM categories WHERE slug LIKE 'i4k-%'" 0
{ echo "SET @approver=${actor[admin]};"; cat /kit/category_cases.sql; } | sql >/tmp/fixture_k
expected_k=$(printf '8\n9\ni4k-a\t1\t0\ni4k-b\t0\t1\ni4k-combo\t0\t1\ni4k-mix\t1\t1\n2\n1\n0')
[[ $(cat /tmp/fixture_k) == "$expected_k" ]] || die 'Category fixtures mismatch'
[[ $(before_k) == "$initial_k" ]] || die 'Catalog drift'
assert4 restoredK i4k "$query_k" "$global_k"
echo 'I4K cases PASS'
stage=I4K_final
expect StockK 'SELECT SUM(on_hand) FROM inventory' 420
expect MovesK 'SELECT COUNT(*) FROM stock_moves' 49
expect OrdersK 'SELECT COUNT(*) FROM orders' 2
sql </kit/verify/32_Orphans.sql >/tmp/kfk
check_rows /tmp/kfk 73
sql -e "CALL sp_check_database_integrity_43('GEAR_43V18_T7_R55_E7')" >/tmp/ksp
check_rows /tmp/ksp 41
proof
echo 'I4K final PASS'
