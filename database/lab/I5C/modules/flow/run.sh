mkdir /tmp/once8
expect Baseline8 'SELECT (SELECT COUNT(*) FROM orders)+(SELECT COUNT(*) FROM carts)+(SELECT COUNT(*) FROM sessions)+(SELECT COUNT(*) FROM account_roles)' 0
source flow/helpers.sh
stage=E8_sessions
for i in admin staff left8 right8; do
 role=MEMBER
 if [[ $i == admin || $i == staff ]]; then role=${i^^}; fi
 raw=$(db -e 'SELECT HEX(RANDOM_BYTES(32))')
 [[ $raw =~ ^[0-9A-F]{64}$ ]] || die 'Session fixture'
 if [[ $i == admin ]]; then a5=$raw; elif [[ $i == staff ]]; then staff4=$raw; fi
 token[$i]="UNHEX('$raw')"
 actor[$i]=$(sql -e "START TRANSACTION;
 INSERT INTO accounts(email,display_name,status,email_verified_at) VALUES('e8-$i@example.invalid','E8 $i','ACTIVE',UTC_TIMESTAMP(6));
 SET @uid=LAST_INSERT_ID();
 INSERT INTO account_roles(account_id,role_id) SELECT @uid,id FROM roles WHERE code='$role';
 INSERT INTO sessions(account_id,token_hash,created_at,expires_at) VALUES(@uid,UNHEX(SHA2(${token[$i]},256)),UTC_TIMESTAMP(6),UTC_TIMESTAMP(6)+INTERVAL 1 HOUR);
 COMMIT; SELECT @uid;")
 [[ ${actor[$i]} =~ ^[1-9][0-9]*$ ]] || die 'Actor'
done
unset raw
A=${token[admin]}
S=${token[staff]}
M=${token[left8]}
staff=${actor[staff]}
source seed.sh
source market.sh
source mapping.sh
cpu=$(sql -e "SELECT id FROM skus WHERE code='LAB11-CPU' AND status='LIVE' AND unit_price=3200000")
[[ $cpu =~ ^[1-9][0-9]*$ ]] || die 'CPU'
floor8=$(sql -e 'SELECT MAX(id) FROM audit_events')
stock 5
check8 guest cart-api DENIED 'cart_open(NULL)'
stage=E8_services
dates="UTC_TIMESTAMP()-INTERVAL 1 DAY,UTC_TIMESTAMP()+INTERVAL 1 DAY"
for u in "$S" "$M" NULL; do
 check8 noCoupon e4 DENIED "coupon_save($u,'LAB8',0,'10000',$dates)"
done
check8 create e4 SAVED/1 "coupon_save($A,'lab8',0,'10000',$dates)"
check8 edit e4 SAVED/2 "coupon_save($A,'LAB8',1,'50000',$dates)"
check8 stale e4 STALE_VERSION "coupon_save($A,'LAB8',1,'60000',$dates)"
check8 expired e4 SAVED/1 "coupon_save($A,'OLD8',0,'50000',UTC_TIMESTAMP()-INTERVAL 3 DAY,UTC_TIMESTAMP()-INTERVAL 2 DAY)"
shop=$(sql -e "SELECT id FROM retailers WHERE name='Market' AND revision=2")
[[ $shop =~ ^[1-9][0-9]*$ ]] || die 'Restored retailer'
check8 shop e5 SAVED/3 "retailer_save($A,2,$shop,'Market Eight','https://store.example.invalid')"
offer8="3,$shop,$cpu,'2026-01-02 12:00:00','VND','640000','https://store.example.invalid/cpu'"
check8 deniedOffer e5 DENIED "offer_save($S,$offer8)"
check8 offer e5 SAVED/4 "offer_save($A,$offer8)"
check8 staleOffer e5 STALE_VERSION "offer_save($A,$offer8)"
expect history8 "SELECT COUNT(*) FROM audit_events a JOIN offers o ON a.resource_key=CONCAT('offers/',o.id) WHERE a.id>$floor8 AND a.action_code='OFFER_SAVE' AND o.revision=4 AND o.amount=640000 AND JSON_UNQUOTE(JSON_EXTRACT(a.before_data,'$.amount')) IN ('620000.0000','630000.0000') AND JSON_UNQUOTE(JSON_EXTRACT(a.after_data,'$.amount'))='640000.0000'" 1
check8 matchAgain e6 REPLAY "source_map_save($A,'MATCH','PC_PICKER','22583','99.99','USD','DEMO-PCP-PSU-022583')"
check8 held e6 REVIEW_REQUIRED "source_map_save($A,'MATCH','PC_PICKER','32591','23.99','USD','DEMO-PCP-SSD-032591')"
map8="'E6_DEMO','888888','700000','VND',NULL"
check8 submit e6 PENDING "source_map_save($A,'SUBMIT',$map8)"
check8 reject e6 REJECTED "source_map_save($A,'REJECT',$map8)"
check8 replay e6 REPLAY "source_map_save($A,'REJECT',$map8)"
expect mapping8 "SELECT COUNT(*) FROM source_map WHERE source_name='E6_DEMO' AND external_id='888888' AND state='REJECTED' AND sku_id IS NULL" 1
expect held8 "SELECT COUNT(*) FROM source_map WHERE source_name='PC_PICKER' AND state='PENDING'" 15
echo 'E8 services PASS'
stage=E8_inventory
receipt="receive_stock($S,$cpu,'e8-in','LAB','E8-IN','1','2','receive two')"
check8 ungranted receipt DENIED "$receipt"
check8 grant iam-api CHANGED/1 "set_inventory_grant($A,$staff,'inventory.receive','ALLOW','LAB E8',0,'e8-grant')"
check8 receive receipt CREATED "$receipt"
check8 replayReceipt receipt "REPLAY/$created" "$receipt"
stock 7
check8 revoke iam-api CHANGED/2 "set_inventory_grant($A,$staff,'inventory.receive','DENY','LAB E8',1,'e8-deny')"
check8 revokedReceipt receipt DENIED "$receipt"
v=$(version8)
check8 adjust stock-api CREATED "stock_change($A,'ADJUST',$cpu,NULL,NULL,'-2',$v,'e8-adj','e8-adj','STOCKTAKE','count correction')"
check8 staleStock stock-api STALE_VERSION "stock_change($A,'ADJUST',$cpu,NULL,NULL,'-1',$v,'e8-stale','e8-stale','OTHER','old version')"
stock 5
echo 'E8 inventory PASS'
source flow/buy.sh
source flow/final.sh
