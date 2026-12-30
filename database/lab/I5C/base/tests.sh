stage=I2D_fixture
sql </i2/fixtures.sql
rejections=0
reject(){
 local tag=$1 message=$2 query=$3
 if sql -e "START TRANSACTION; $query; ROLLBACK;" >/tmp/out 2>/tmp/error; then die "Accepted $tag"; fi
 if ! grep -q '^ERROR 1644 (45000)' /tmp/error || ! grep -Fq "$message" /tmp/error; then
   head -1 /tmp/error
   die "Wrong rejection $tag"
 fi
 echo "I2D rejected $tag"
 rejections=$((rejections+1))
}
stage=I2D_sku
reject NoPermit SKU_IDENTITY_LOCKED "UPDATE skus SET code='I2D-B' WHERE id=1"
sql -e "INSERT INTO ops005_lab.rename_permit VALUES(1,CONNECTION_ID(),1,'I2D-B');
 UPDATE skus SET code='I2D-B' WHERE id=1;
 DELETE FROM ops005_lab.rename_permit WHERE sku_id=1"
expect Rename "SELECT COUNT(*) FROM skus WHERE id=1 AND code='I2D-B' AND version=2 AND code_locked=0" 1
sql -e "UPDATE skus SET status='LIVE',unit_price=10000,approved_by=1,approved_at=UTC_TIMESTAMP(6) WHERE id=1"
expect Locked 'SELECT COUNT(*) FROM skus WHERE id=1 AND code_locked=1 AND version=3' 1
reject LiveRename SKU_IDENTITY_LOCKED "UPDATE skus SET code='I2D-C' WHERE id=1"
reject Unlock SKU_IDENTITY_LOCKED "UPDATE skus SET code_locked=0 WHERE id=1"
stage=I2D_moves
ins='INSERT INTO stock_moves(sku_id,order_id,order_line_id,actor_id,kind,before_qty,delta,after_qty,reason,request_key,source_ref,reason_code,expected_version) VALUES'
first="$ins (1,NULL,NULL,1,'ADJUST',5,2,7,'Fixture','a1','ref1','STOCKTAKE',1)"
sql -e "$first"
state(){
 sql -e "SELECT CONCAT_WS('/',on_hand,version,(SELECT COUNT(*) FROM stock_moves),(SELECT COUNT(*) FROM audit_events),(SELECT COUNT(*) FROM stock_sale_allocations)) FROM inventory WHERE sku_id=1"
}
[[ $(state) == 7/2/1/1/0 ]] || die 'ADJUST state'
expect Audit "SELECT COUNT(*) FROM audit_events WHERE actor_id=1 AND action_code='LAB_ADJUST' AND JSON_UNQUOTE(JSON_EXTRACT(before_data,'$.onHand'))='5' AND JSON_UNQUOTE(JSON_EXTRACT(after_data,'$.onHand'))='7'" 1
reject Stale STOCK_CONFLICT "$ins (1,NULL,NULL,1,'ADJUST',7,1,8,'Stale','a2','ref2','STOCKTAKE',1)"
reject BadSale SALE_LINE_MISMATCH "$ins (1,101,201,1,'SALE',7,-1,6,'Sale','s1','ref3','CHECKOUT',2)"
reject BadReturn RETURN_LIMIT_OR_SOURCE "$ins (1,101,201,1,'RETURN',7,1,8,'Return','r1','ref4','CUSTOMER_RETURN',2)"
reject LedgerUpdate LEDGER_IMMUTABLE 'UPDATE stock_moves SET delta=delta LIMIT 1'
reject LedgerDelete LEDGER_IMMUTABLE 'DELETE FROM stock_moves LIMIT 1'
reject AuditUpdate AUDIT_IMMUTABLE 'UPDATE audit_events SET action_code=action_code LIMIT 1'
reject AuditDelete AUDIT_IMMUTABLE 'DELETE FROM audit_events LIMIT 1'
[[ $rejections == 10 && $(state) == 7/2/1/1/0 ]] || die 'Guard drift'
stage=I2D_rollback
next="$ins (1,NULL,NULL,1,'ADJUST',7,-1,6,'Rollback','a3','ref5','DAMAGED',2)"
inside=$(sql -e "START TRANSACTION; $next;
 SELECT CONCAT_WS('/',on_hand,version,(SELECT COUNT(*) FROM stock_moves),(SELECT COUNT(*) FROM audit_events)) FROM inventory WHERE sku_id=1; ROLLBACK;")
[[ $inside == 6/3/2/2 && $(state) == 7/2/1/1/0 ]] || die 'Rollback mismatch'
expect PermitEmpty 'SELECT COUNT(*) FROM ops005_lab.rename_permit' 0
deny_app ReaderStock 'UPDATE stock_moves SET delta=delta WHERE FALSE'
echo 'I2D guards 10/10 and rollback PASS'
