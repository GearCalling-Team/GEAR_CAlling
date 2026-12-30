stage=I2I_catalog
e_login=$A
y_check(){
 local login
 case "$2" in
 y_client) login=y;;
 client_o) login=catalog-api;;
 api) login=receipt;;
 *) die 'Invalid service';;
 esac
 check8 "$1" "$login" "$4" "$3"
 if [[ $4 == CREATED ]]; then made_y=$created; fi
}
e_category() {
 e_ref=$(sql -e "SELECT id FROM categories WHERE slug='$1'")
 if [[ -z $e_ref ]]; then
   y_check Category y_client "category_save($e_login,'$1',NULL,$2)" CREATED
   e_ref=$made_y
 fi
 [[ $e_ref =~ ^[1-9][0-9]*$ ]] || die 'Category ambiguity'
}
e_brand() {
 e_ref=$(sql -e "SELECT id FROM brands WHERE BINARY LOWER(name)=BINARY LOWER($1)")
 if [[ -z $e_ref ]]; then
   y_check Brand y_client "brand_save($e_login,NULL,NULL,$1)" CREATED
   e_ref=$made_y
 fi
 [[ $e_ref =~ ^[1-9][0-9]*$ ]] || die 'Brand ambiguity'
}
e_receive() {
 local recv="receive_stock($e_login,$1,'s11-$2','LAB','SEED11','L$2','$3','sample')" move
 y_check "Stock$2" api "$recv" CREATED
 move=$made_y
 y_check "Retry$2" api "$recv" "REPLAY/$move"
}
e_scan() {
 stage=$1
 sql </kit/seed/verify.sql >/tmp/e_rows
 check_rows /tmp/e_rows 38
 expect EUnits "SELECT SUM(i.on_hand) FROM inventory i JOIN skus s ON s.id=i.sku_id JOIN products p ON p.id=s.product_id WHERE p.slug LIKE 's11-%'" 368
 expect EReceipts "SELECT COUNT(*) FROM stock_moves WHERE source_code='LAB' AND document_ref='SEED11' AND kind='RECEIPT'" 32
}
e_seed() {
 local n
 n=$(sql -e "SELECT COUNT(*) FROM products WHERE slug LIKE 's11-%'")
 if [[ $n == 38 ]]; then e_scan E_existing; return; fi
 [[ $n == 0 ]] || die 'Partial sample'
 stage=E_seed
 source /kit/seed/items.sh
 e_scan E_first
}
e_seed
e_seed
fa=$e_login
expect FEmpty "SELECT COUNT(*) FROM products WHERE slug LIKE 'f11-%'" 0
stage=F_seed
f_create() {
 local stmt="catalog_draft($fa,$2,$eb18,'GEAR','$3','$4','$5','Standard',$6)" recv move
 y_check "FCreate$1" client_o "$stmt" CREATED
 f_id=$made_y
 y_check "FLive$1" client_o "catalog_status($fa,$f_id,1,'LIVE','$7')" CHANGED/2
 recv="receive_stock($fa,$f_id,'f11-$1','LAB','F11','L$1','5','sample')"
 y_check "FStock$1" api "$recv" CREATED
 move=$made_y
 y_check "FReplay$1" api "$recv" "REPLAY/$move"
}
f_scan() {
 stage=$1
 sql </kit/crud/check.sql >/tmp/f_checks
 check_rows /tmp/f_checks 11
}
source /kit/crud/items.sh
f_scan F_seed
expect FDrafts "SELECT COUNT(*) FROM products p JOIN skus s ON s.product_id=p.id WHERE p.slug LIKE 's11-%' AND s.status='DRAFT'" 22
echo 'F fixtures verified PASS'

expect SeedStock 'SELECT SUM(on_hand) FROM inventory' 423
expect SeedMoves 'SELECT COUNT(*) FROM stock_moves' 43
expect SeedSKUs 'SELECT COUNT(*) FROM skus' 49
echo 'I2I catalog PASS'
