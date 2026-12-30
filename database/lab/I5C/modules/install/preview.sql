USE gear_delivery_lab;

CREATE TABLE quote_cache(
 token_digest BINARY(32) PRIMARY KEY, actor_id BIGINT UNSIGNED NOT NULL,
 context_digest BINARY(32) NOT NULL, expires_at DATETIME(6) NOT NULL, used_at DATETIME(6) NULL, KEY(expires_at)
) ENGINE=InnoDB;
CREATE USER 'i4n_owner'@'localhost' ACCOUNT LOCK;
GRANT EXECUTE ON PROCEDURE gear_service.party_actor TO 'i4n_owner'@'localhost';
GRANT EXECUTE ON PROCEDURE gear_service.party_right TO 'i4n_owner'@'localhost';
GRANT SELECT ON gear_delivery_lab.demo_policy TO 'i4n_owner'@'localhost';
GRANT SELECT(id,account_id,room_id,version) ON gear_calling_dev.carts TO 'i4n_owner'@'localhost';
GRANT SELECT(cart_id,added_by) ON gear_calling_dev.cart_lines TO 'i4n_owner'@'localhost';
GRANT SELECT(id,host_id,state,version) ON gear_calling_dev.rooms TO 'i4n_owner'@'localhost';
GRANT SELECT(room_id,account_id) ON gear_calling_dev.room_members TO 'i4n_owner'@'localhost';
GRANT SELECT(id,sku_id,quantity,seen_price) ON gear_calling_dev.cart_lines TO 'i4n_owner'@'localhost';
GRANT SELECT(budget) ON gear_calling_dev.rooms TO 'i4n_owner'@'localhost';
GRANT SELECT(join_seq) ON gear_calling_dev.room_members TO 'i4n_owner'@'localhost';
GRANT SELECT(id,product_id,unit_price,status,version) ON gear_calling_dev.skus TO 'i4n_owner'@'localhost';
GRANT SELECT(id,kind) ON gear_calling_dev.products TO 'i4n_owner'@'localhost';
GRANT SELECT(sku_id,on_hand) ON gear_calling_dev.inventory TO 'i4n_owner'@'localhost';
GRANT SELECT(combo_id,part_id,quantity) ON gear_calling_dev.combo_parts TO 'i4n_owner'@'localhost';
GRANT SELECT(id,code,amount,valid_from,valid_until,revision) ON gear_calling_dev.coupons TO 'i4n_owner'@'localhost';
GRANT SELECT,INSERT ON gear_delivery_lab.quote_cache TO 'i4n_owner'@'localhost';
DELIMITER $$
CREATE DEFINER='i4n_owner'@'localhost' PROCEDURE checkout_preview(
 p_session VARBINARY(128),p_cart BIGINT UNSIGNED,p_recipient TEXT,p_phone TEXT,p_address TEXT,
 p_cv BIGINT UNSIGNED,p_rv BIGINT UNSIGNED,p_coupon VARCHAR(80),p_mode VARCHAR(12),
 p_token VARBINARY(128),p_total VARCHAR(64),p_fee VARCHAR(64))
MODIFIES SQL DATA SQL SECURITY DEFINER
BEGIN
 IF @@session.autocommit<>1 THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='AUTOCOMMIT_REQUIRED'; END IF;
 SET TRANSACTION ISOLATION LEVEL REPEATABLE READ;
 tx: BEGIN
 DECLARE actor_m,room_m,host_m,cv_m,rv_m BIGINT UNSIGNED;
 DECLARE expiry_m,start_m,end_m,now_m DATETIME(6);
 DECLARE ok_m INT;
 DECLARE state_m VARCHAR(24);
 DECLARE sub_n,disc_n,total_n,fee_n DECIMAL(40,0) DEFAULT 0;
 DECLARE coupon_n,revision_n,count_n,people_n,budget_n BIGINT UNSIGNED;
 DECLARE until_n,limit_n,stored_n,used_n DATETIME(6);
 DECLARE raw_n VARCHAR(64);
 DECLARE binding_n,reference_n BINARY(32);
 DECLARE EXIT HANDLER FOR SQLEXCEPTION BEGIN ROLLBACK; RESIGNAL; END;
 START TRANSACTION;
 CALL gear_service.party_actor(p_session,actor_m,expiry_m);
 IF actor_m IS NULL THEN ROLLBACK; SELECT 'DENIED'; LEAVE tx; END IF;
 CALL gear_service.party_right(actor_m,'order.own',ok_m);
 IF COALESCE(ok_m,0)<>1 THEN ROLLBACK; SELECT 'DENIED'; LEAVE tx; END IF;
 CALL gear_service.party_right(actor_m,'cart.own',ok_m);
 IF COALESCE(ok_m,0)<>1 THEN ROLLBACK; SELECT 'DENIED'; LEAVE tx; END IF;
 SELECT room_id INTO room_m FROM gear_calling_dev.carts WHERE id=p_cart;
 IF room_m IS NULL THEN
  SELECT version INTO cv_m FROM gear_calling_dev.carts WHERE id=p_cart AND account_id=actor_m AND room_id IS NULL FOR SHARE;
 ELSE
  CALL gear_service.party_right(actor_m,'room.create',ok_m);
  IF COALESCE(ok_m,0)<>1 THEN ROLLBACK; SELECT 'DENIED'; LEAVE tx; END IF;
  SELECT host_id,state,version,budget INTO host_m,state_m,rv_m,budget_n FROM gear_calling_dev.rooms WHERE id=room_m FOR SHARE;
  IF host_m IS NULL OR actor_m<>host_m OR NOT EXISTS(
    SELECT 1 FROM gear_calling_dev.room_members WHERE room_id=room_m AND account_id=actor_m FOR SHARE)
  THEN ROLLBACK; SELECT 'DENIED'; LEAVE tx; END IF;
  IF state_m<>'LOCKED' THEN ROLLBACK; SELECT 'ROOM_NOT_LOCKED'; LEAVE tx; END IF;
  SELECT version INTO cv_m FROM gear_calling_dev.carts WHERE id=p_cart AND account_id IS NULL AND room_id=room_m FOR SHARE;
 END IF;
 IF cv_m IS NULL THEN ROLLBACK; SELECT 'DENIED'; LEAVE tx; END IF;
 IF NOT (cv_m<=>p_cv) THEN ROLLBACK; SELECT 'STALE_CART'; LEAVE tx; END IF;
 IF NOT (rv_m<=>p_rv) THEN ROLLBACK; SELECT 'STALE_ROOM'; LEAVE tx; END IF;
 IF NOT EXISTS(SELECT 1 FROM gear_calling_dev.cart_lines WHERE cart_id=p_cart AND (room_m IS NOT NULL OR added_by=actor_m))
 THEN ROLLBACK; SELECT 'EMPTY_CART'; LEAVE tx; END IF;
 SET p_recipient=TRIM(p_recipient),p_phone=TRIM(p_phone),p_address=TRIM(p_address);
 IF COALESCE(CHAR_LENGTH(p_recipient),0) NOT BETWEEN 1 AND 120 OR COALESCE(CHAR_LENGTH(p_address),0) NOT BETWEEN 1 AND 500
 OR p_phone IS NULL OR NOT REGEXP_LIKE(p_phone,'^[+]?[0-9]{9,15}$')
 OR REGEXP_LIKE(CONCAT(p_recipient,p_phone,p_address),'[[:cntrl:]]')
 OR NOT REGEXP_LIKE(p_recipient,'[^[:space:]]') OR NOT REGEXP_LIKE(p_address,'[^[:space:]]')
 THEN ROLLBACK; SELECT 'INVALID_ADDRESS'; LEAVE tx; END IF;
 SELECT starts_at,ends_at INTO start_m,end_m FROM demo_policy WHERE route_key=BINARY p_address FOR SHARE;
 SET now_m=TIMESTAMPADD(SECOND,TIMESTAMPDIFF(SECOND,NOW(),UTC_TIMESTAMP()),SYSDATE(6));
 IF expiry_m IS NULL OR expiry_m<=now_m THEN ROLLBACK; SELECT 'DENIED'; LEAVE tx; END IF;
 IF start_m IS NULL THEN ROLLBACK; SELECT 'OUT_OF_ZONE'; LEAVE tx; END IF;
 IF now_m<start_m OR now_m>=end_m THEN ROLLBACK; SELECT 'POLICY_INACTIVE'; LEAVE tx; END IF;

 IF p_mode IS NULL OR BINARY p_mode NOT IN ('ISSUE','VERIFY') THEN ROLLBACK; SELECT 'INVALID'; LEAVE tx; END IF;
 IF EXISTS(SELECT 1 FROM gear_calling_dev.cart_lines l
  JOIN gear_calling_dev.skus s ON s.id=l.sku_id JOIN gear_calling_dev.products p ON p.id=s.product_id
  LEFT JOIN gear_calling_dev.room_members rm ON rm.room_id=room_m AND rm.account_id=l.added_by
  WHERE l.cart_id=p_cart AND (s.status<>'LIVE' OR s.unit_price IS NULL OR l.quantity<1
   OR (room_m IS NULL AND (l.added_by<>actor_m OR p.kind='RENTAL')) OR (room_m IS NOT NULL AND rm.account_id IS NULL)))
 THEN ROLLBACK; SELECT 'INVALID_LINE'; LEAVE tx; END IF;
 IF EXISTS(SELECT 1 FROM gear_calling_dev.cart_lines l JOIN gear_calling_dev.skus s ON s.id=l.sku_id
 WHERE l.cart_id=p_cart AND NOT(l.seen_price<=>s.unit_price))
 THEN ROLLBACK; SELECT 'PRICE_CHANGED'; LEAVE tx; END IF;
 WITH demand_n AS (
 SELECT IF(p.kind='COMBO',cp.part_id,l.sku_id) sku_n,
 CAST(l.quantity AS DECIMAL(20,0))*IF(p.kind='COMBO',cp.quantity,1) need_n,
 IF(p.kind='COMBO',IF(ps.status='LIVE' AND pp.kind IN ('GEAR','FOOD'),1,0),1) valid_n
 FROM gear_calling_dev.cart_lines l JOIN gear_calling_dev.skus s ON s.id=l.sku_id
 JOIN gear_calling_dev.products p ON p.id=s.product_id
 LEFT JOIN gear_calling_dev.combo_parts cp ON p.kind='COMBO' AND cp.combo_id=l.sku_id
 LEFT JOIN gear_calling_dev.skus ps ON ps.id=cp.part_id LEFT JOIN gear_calling_dev.products pp ON pp.id=ps.product_id
 WHERE l.cart_id=p_cart AND p.kind<>'RENTAL'
 ), grouped_n AS (SELECT sku_n,SUM(need_n) qty_n,MIN(valid_n) ok_n FROM demand_n GROUP BY sku_n)
 SELECT COUNT(*) INTO count_n FROM grouped_n g LEFT JOIN gear_calling_dev.inventory i ON i.sku_id=g.sku_n
 WHERE i.on_hand IS NULL OR g.qty_n IS NULL OR g.ok_n<>1 OR i.on_hand<g.qty_n;
 IF count_n>0 THEN ROLLBACK; SELECT 'SHORT'; LEAVE tx; END IF;
 SELECT SUM(l.quantity*l.seen_price) INTO sub_n FROM gear_calling_dev.cart_lines l WHERE l.cart_id=p_cart;
 SET p_coupon=UPPER(TRIM(COALESCE(p_coupon,'')));
 IF CHAR_LENGTH(p_coupon)>40 THEN ROLLBACK; SELECT 'COUPON_INVALID'; LEAVE tx; END IF;
 IF p_coupon<>'' THEN
  SELECT id,revision,amount,valid_until INTO coupon_n,revision_n,disc_n,until_n FROM gear_calling_dev.coupons
  WHERE code=p_coupon AND valid_from<=now_m AND valid_until>now_m FOR SHARE;
  IF coupon_n IS NULL THEN ROLLBACK; SELECT 'COUPON_INVALID'; LEAVE tx; END IF;
 END IF;
 SET disc_n=LEAST(sub_n,disc_n),fee_n=IF(room_m IS NULL,0,30000),total_n=sub_n+fee_n-disc_n;
 IF sub_n>999999999999999999 OR total_n>999999999999999999 THEN ROLLBACK; SELECT 'AMOUNT_RANGE'; LEAVE tx; END IF;
 IF room_m IS NOT NULL AND total_n>budget_n THEN ROLLBACK; SELECT 'BUDGET_EXCEEDED'; LEAVE tx; END IF;
 SET binding_n=UNHEX(SHA2(CAST(JSON_ARRAY('I4N','VND','FIXED',actor_m,p_cart,cv_m,room_m,rv_m,budget_n,
 p_recipient,p_phone,p_address,p_coupon,coupon_n,revision_n,sub_n,fee_n,disc_n,total_n,start_m,end_m) AS CHAR CHARACTER SET utf8mb4),256));
 BEGIN
  DECLARE done_n INT DEFAULT 0;
  DECLARE item_n TEXT;
  DECLARE lines_n CURSOR FOR
   SELECT CAST(JSON_ARRAY(l.id,l.added_by,l.sku_id,l.quantity,l.seen_price,s.version,p.kind,cp.part_id,cp.quantity) AS CHAR CHARACTER SET utf8mb4)
   FROM gear_calling_dev.cart_lines l JOIN gear_calling_dev.skus s ON s.id=l.sku_id
   JOIN gear_calling_dev.products p ON p.id=s.product_id LEFT JOIN gear_calling_dev.combo_parts cp ON cp.combo_id=s.id AND p.kind='COMBO'
   WHERE l.cart_id=p_cart ORDER BY l.id,cp.part_id;
  DECLARE members_n CURSOR FOR SELECT CAST(JSON_ARRAY(account_id,join_seq) AS CHAR CHARACTER SET utf8mb4)
   FROM gear_calling_dev.room_members WHERE room_id=room_m ORDER BY join_seq;
  DECLARE CONTINUE HANDLER FOR NOT FOUND SET done_n=1;
  OPEN lines_n;
  line_loop: LOOP
   FETCH lines_n INTO item_n;
   IF done_n THEN LEAVE line_loop; END IF;
   SET binding_n=UNHEX(SHA2(CONCAT(HEX(binding_n),'L',item_n),256));
  END LOOP;
  CLOSE lines_n;
  SET done_n=0,people_n=0;
  OPEN members_n;
  member_loop: LOOP
   FETCH members_n INTO item_n;
   IF done_n THEN LEAVE member_loop; END IF;
   SET people_n=people_n+1,binding_n=UNHEX(SHA2(CONCAT(HEX(binding_n),'M',item_n),256));
  END LOOP;
  CLOSE members_n;
 END;
 SET now_m=TIMESTAMPADD(SECOND,TIMESTAMPDIFF(SECOND,NOW(),UTC_TIMESTAMP()),SYSDATE(6));
 SET limit_n=LEAST(expiry_m,end_m,COALESCE(until_n,end_m),now_m+INTERVAL 5 MINUTE);
 IF limit_n<=now_m THEN ROLLBACK; SELECT 'EXPIRED'; LEAVE tx; END IF;
 IF BINARY p_mode='VERIFY' THEN
  IF COALESCE(OCTET_LENGTH(p_token),0)<>64 THEN ROLLBACK; SELECT 'INVALID_TOKEN'; LEAVE tx; END IF;
  SELECT context_digest,expires_at,used_at INTO reference_n,stored_n,used_n FROM quote_cache
   WHERE token_digest=UNHEX(SHA2(p_token,256)) AND actor_id=actor_m;
  IF reference_n IS NULL THEN ROLLBACK; SELECT 'INVALID_TOKEN'; LEAVE tx; END IF;
  IF used_n IS NOT NULL THEN ROLLBACK; SELECT 'QUOTE_USED'; LEAVE tx; END IF;
  IF stored_n<=now_m THEN ROLLBACK; SELECT 'EXPIRED'; LEAVE tx; END IF;
  IF binding_n<>reference_n THEN ROLLBACK; SELECT 'QUOTE_CHANGED'; LEAVE tx; END IF;
  IF NOT (BINARY p_total<=>BINARY CAST(total_n AS CHAR)) OR NOT (BINARY p_fee<=>BINARY CAST(fee_n AS CHAR))
  THEN ROLLBACK; SELECT 'APPROVAL_MISMATCH'; LEAVE tx; END IF;
  COMMIT; SELECT 'VERIFIED'; LEAVE tx;
 END IF;
 IF p_token IS NOT NULL OR p_total IS NOT NULL OR p_fee IS NOT NULL THEN ROLLBACK; SELECT 'INVALID'; LEAVE tx; END IF;
 SET raw_n=HEX(RANDOM_BYTES(32));
 INSERT INTO quote_cache(token_digest,actor_id,context_digest,expires_at) VALUES(UNHEX(SHA2(raw_n,256)),actor_m,binding_n,limit_n);
 SELECT raw_n AS quoteToken,p_cart AS cartId,cv_m AS cartVersion,rv_m AS roomVersion,
 sub_n AS subtotal,fee_n AS deliveryFee,disc_n AS discount,total_n AS total;
 IF room_m IS NOT NULL THEN
  SELECT account_id,(total_n DIV people_n)+IF(ROW_NUMBER() OVER(ORDER BY join_seq)<=MOD(total_n,people_n),1,0) AS amount
  FROM gear_calling_dev.room_members WHERE room_id=room_m ORDER BY join_seq;
 END IF;
 COMMIT;
 END tx;
END$$
DELIMITER ;
GRANT EXECUTE ON PROCEDURE gear_delivery_lab.checkout_preview TO 'i4n_owner'@'localhost','i4n_api'@'%';
