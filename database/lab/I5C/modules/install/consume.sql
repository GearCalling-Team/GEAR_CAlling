USE gear_delivery_lab;
GRANT UPDATE(used_at) ON gear_delivery_lab.quote_cache TO 'i4n_owner'@'localhost';
GRANT INSERT(order_id,recipient,phone,address_text,fee_mode) ON gear_calling_dev.delivery_snapshots TO 'checkout_owner'@'localhost';
DELIMITER $$
CREATE DEFINER='i4n_owner'@'localhost' PROCEDURE claim_quote(
 p_session VARBINARY(128),p_cart BIGINT UNSIGNED,p_recipient TEXT,p_phone TEXT,p_address TEXT,
 p_cv BIGINT UNSIGNED,p_rv BIGINT UNSIGNED,p_coupon VARCHAR(80),p_mode VARCHAR(12),
 p_token VARBINARY(128),p_total VARCHAR(64),p_fee VARCHAR(64), OUT p_deadline DATETIME(6))
MODIFIES SQL DATA SQL SECURITY DEFINER
BEGIN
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

 CALL gear_service.party_actor(p_session,actor_m,expiry_m);
 IF actor_m IS NULL THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='DENIED'; END IF;
 CALL gear_service.party_right(actor_m,'order.own',ok_m);
 IF COALESCE(ok_m,0)<>1 THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='DENIED'; END IF;
 CALL gear_service.party_right(actor_m,'cart.own',ok_m);
 IF COALESCE(ok_m,0)<>1 THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='DENIED'; END IF;
  IF COALESCE(OCTET_LENGTH(p_token),0)<>64 THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='INVALID_TOKEN'; END IF;
  SELECT context_digest,expires_at,used_at INTO reference_n,stored_n,used_n FROM quote_cache
   WHERE token_digest=UNHEX(SHA2(p_token,256)) AND actor_id=actor_m FOR UPDATE;
  IF reference_n IS NULL THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='INVALID_TOKEN'; END IF;
  IF used_n IS NOT NULL THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='QUOTE_USED'; END IF;
 SELECT room_id INTO room_m FROM gear_calling_dev.carts WHERE id=p_cart;
 IF room_m IS NULL THEN
  SELECT version INTO cv_m FROM gear_calling_dev.carts WHERE id=p_cart AND account_id=actor_m AND room_id IS NULL FOR SHARE;
 ELSE
  CALL gear_service.party_right(actor_m,'room.create',ok_m);
  IF COALESCE(ok_m,0)<>1 THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='DENIED'; END IF;
  SELECT host_id,state,version,budget INTO host_m,state_m,rv_m,budget_n FROM gear_calling_dev.rooms WHERE id=room_m FOR SHARE;
  IF host_m IS NULL OR actor_m<>host_m OR NOT EXISTS(
    SELECT 1 FROM gear_calling_dev.room_members WHERE room_id=room_m AND account_id=actor_m FOR SHARE)
  THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='DENIED'; END IF;
  IF state_m<>'LOCKED' THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='ROOM_NOT_LOCKED'; END IF;
  SELECT version INTO cv_m FROM gear_calling_dev.carts WHERE id=p_cart AND account_id IS NULL AND room_id=room_m FOR SHARE;
 END IF;
 IF cv_m IS NULL THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='DENIED'; END IF;
 IF NOT (cv_m<=>p_cv) THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='STALE_CART'; END IF;
 IF NOT (rv_m<=>p_rv) THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='STALE_ROOM'; END IF;
 IF NOT EXISTS(SELECT 1 FROM gear_calling_dev.cart_lines WHERE cart_id=p_cart AND (room_m IS NOT NULL OR added_by=actor_m))
 THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='EMPTY_CART'; END IF;
 SET p_recipient=TRIM(p_recipient),p_phone=TRIM(p_phone),p_address=TRIM(p_address);
 IF COALESCE(CHAR_LENGTH(p_recipient),0) NOT BETWEEN 1 AND 120 OR COALESCE(CHAR_LENGTH(p_address),0) NOT BETWEEN 1 AND 500
 OR p_phone IS NULL OR NOT REGEXP_LIKE(p_phone,'^[+]?[0-9]{9,15}$')
 OR REGEXP_LIKE(CONCAT(p_recipient,p_phone,p_address),'[[:cntrl:]]')
 OR NOT REGEXP_LIKE(p_recipient,'[^[:space:]]') OR NOT REGEXP_LIKE(p_address,'[^[:space:]]')
 THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='INVALID_ADDRESS'; END IF;
 SELECT starts_at,ends_at INTO start_m,end_m FROM demo_policy WHERE route_key=BINARY p_address FOR SHARE;
 SET now_m=TIMESTAMPADD(SECOND,TIMESTAMPDIFF(SECOND,NOW(),UTC_TIMESTAMP()),SYSDATE(6));
 IF expiry_m IS NULL OR expiry_m<=now_m THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='DENIED'; END IF;
 IF start_m IS NULL THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='OUT_OF_ZONE'; END IF;
 IF now_m<start_m OR now_m>=end_m THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='POLICY_INACTIVE'; END IF;

 IF p_mode IS NULL OR BINARY p_mode NOT IN ('ISSUE','VERIFY') THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='INVALID'; END IF;
 IF EXISTS(SELECT 1 FROM gear_calling_dev.cart_lines l
  JOIN gear_calling_dev.skus s ON s.id=l.sku_id JOIN gear_calling_dev.products p ON p.id=s.product_id
  LEFT JOIN gear_calling_dev.room_members rm ON rm.room_id=room_m AND rm.account_id=l.added_by
  WHERE l.cart_id=p_cart AND (s.status<>'LIVE' OR s.unit_price IS NULL OR l.quantity<1
   OR (room_m IS NULL AND (l.added_by<>actor_m OR p.kind='RENTAL')) OR (room_m IS NOT NULL AND rm.account_id IS NULL)))
 THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='INVALID_LINE'; END IF;
 IF EXISTS(SELECT 1 FROM gear_calling_dev.cart_lines l JOIN gear_calling_dev.skus s ON s.id=l.sku_id
 WHERE l.cart_id=p_cart AND NOT(l.seen_price<=>s.unit_price))
 THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='PRICE_CHANGED'; END IF;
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
 IF count_n>0 THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='SHORT'; END IF;
 SELECT SUM(l.quantity*l.seen_price) INTO sub_n FROM gear_calling_dev.cart_lines l WHERE l.cart_id=p_cart;
 SET p_coupon=UPPER(TRIM(COALESCE(p_coupon,'')));
 IF CHAR_LENGTH(p_coupon)>40 THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='COUPON_INVALID'; END IF;
 IF p_coupon<>'' THEN
  SELECT id,revision,amount,valid_until INTO coupon_n,revision_n,disc_n,until_n FROM gear_calling_dev.coupons
  WHERE code=p_coupon AND valid_from<=now_m AND valid_until>now_m FOR SHARE;
  IF coupon_n IS NULL THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='COUPON_INVALID'; END IF;
 END IF;
 SET disc_n=LEAST(sub_n,disc_n),fee_n=IF(room_m IS NULL,0,30000),total_n=sub_n+fee_n-disc_n;
 IF sub_n>999999999999999999 OR total_n>999999999999999999 THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='AMOUNT_RANGE'; END IF;
 IF room_m IS NOT NULL AND total_n>budget_n THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='BUDGET_EXCEEDED'; END IF;
 SET binding_n=UNHEX(SHA2(CAST(JSON_ARRAY('I4N','VND','FIXED',actor_m,p_cart,cv_m,room_m,rv_m,budget_n,
 p_recipient,p_phone,p_address,p_coupon,coupon_n,revision_n,sub_n,fee_n,disc_n,total_n,start_m,end_m) AS CHAR CHARACTER SET utf8mb4),256));
 BEGIN
  DECLARE done_n INT DEFAULT 0;
  DECLARE item_n TEXT;
  DECLARE lines_n CURSOR FOR
   SELECT CAST(JSON_ARRAY(l.id,l.added_by,l.sku_id,l.quantity,l.seen_price,s.version,p.kind,cp.part_id,cp.quantity) AS CHAR CHARACTER SET utf8mb4)
   FROM gear_calling_dev.cart_lines l JOIN gear_calling_dev.skus s ON s.id=l.sku_id
   JOIN gear_calling_dev.products p ON p.id=s.product_id LEFT JOIN gear_calling_dev.combo_parts cp ON cp.combo_id=s.id AND p.kind='COMBO'
   WHERE l.cart_id=p_cart ORDER BY l.id,cp.part_id FOR SHARE;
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
 IF limit_n<=now_m THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='EXPIRED'; END IF;
  IF stored_n<=now_m THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='EXPIRED'; END IF;
  IF binding_n<>reference_n THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='QUOTE_CHANGED'; END IF;
  IF NOT (BINARY p_total<=>BINARY CAST(total_n AS CHAR)) OR NOT (BINARY p_fee<=>BINARY CAST(fee_n AS CHAR))
  THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='APPROVAL_MISMATCH'; END IF;
 SET p_deadline=LEAST(limit_n,stored_n);
 UPDATE quote_cache SET used_at=now_m WHERE token_digest=UNHEX(SHA2(p_token,256)) AND actor_id=actor_m AND used_at IS NULL;
 IF ROW_COUNT()<>1 THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='QUOTE_USED'; END IF;
 END tx;
END$$
DELIMITER ;
GRANT EXECUTE ON PROCEDURE gear_delivery_lab.claim_quote TO 'i4n_owner'@'localhost','checkout_owner'@'localhost','party_owner'@'localhost';
USE gear_service;
DELIMITER $$
CREATE DEFINER='checkout_owner'@'localhost' PROCEDURE quoted_order(
 IN p_session VARBINARY(128), IN p_cart BIGINT UNSIGNED, IN p_version BIGINT UNSIGNED,
 IN p_request VARBINARY(128), IN p_coupon VARCHAR(80), IN p_total DECIMAL(22,2), IN p_sim VARCHAR(16), IN p_recipient VARCHAR(180), IN p_phone VARCHAR(48), IN p_address VARCHAR(600), IN p_fee DECIMAL(22,2), IN p_token VARBINARY(128))
MODIFIES SQL DATA SQL SECURITY DEFINER
BEGIN
 IF @@session.autocommit<>1 THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='AUTOCOMMIT_REQUIRED'; END IF;
 SET TRANSACTION ISOLATION LEVEL READ COMMITTED;
 checkout_tx: BEGIN
 DECLARE v_deadline DATETIME(6);
 DECLARE v_actor,v_bound,v_owner,v_cart_ver,v_attempt,v_order,v_coupon BIGINT UNSIGNED DEFAULT NULL;
 DECLARE v_expiry,v_until,v_now DATETIME(6);
 DECLARE v_login,v_state VARCHAR(20);
 DECLARE v_hash,v_key,v_payload,v_old BINARY(32);
 DECLARE v_allow,v_rows INT DEFAULT 0;
 DECLARE v_subtotal,v_discount,v_total DECIMAL(38,0) DEFAULT 0;
 DECLARE v_msg TEXT;
 DECLARE v_sku,v_added,v_qty BIGINT UNSIGNED;
 DECLARE v_name VARCHAR(255);
 DECLARE v_kind,v_status VARCHAR(20);
 DECLARE v_price,v_seen DECIMAL(18,0);
 DECLARE finished BOOLEAN DEFAULT FALSE;
 DECLARE items CURSOR FOR
   SELECT cl.added_by,cl.sku_id,cl.quantity,cl.seen_price,s.unit_price,s.status,p.name,p.kind
   FROM gear_calling_dev.cart_lines cl
   JOIN gear_calling_dev.skus s ON s.id=cl.sku_id
   JOIN gear_calling_dev.products p ON p.id=s.product_id
   WHERE cl.cart_id=p_cart ORDER BY cl.sku_id,cl.id FOR SHARE;
 DECLARE CONTINUE HANDLER FOR NOT FOUND SET finished=TRUE;
 DECLARE EXIT HANDLER FOR SQLSTATE '45000'
 BEGIN
   GET DIAGNOSTICS CONDITION 1 v_msg=MESSAGE_TEXT;
   ROLLBACK;
   IF v_msg IN ('AMOUNT_RANGE','APPROVAL_MISMATCH','BUDGET_EXCEEDED','COUPON_INVALID','DENIED','EMPTY_CART','EXPIRED','INVALID','INVALID_ADDRESS','INVALID_LINE','INVALID_TOKEN','OUT_OF_ZONE','POLICY_INACTIVE','PRICE_CHANGED','QUOTE_CHANGED','QUOTE_USED','ROOM_NOT_LOCKED','SHORT','STALE_CART','STALE_ROOM','INVALID_LINE','PRICE_CHANGED','TOTAL_CHANGED','STOCK_RANGE','MISSING_SKU',
      'EMPTY_CART','COUPON_INVALID','DENIED','AMOUNT_RANGE') THEN SELECT v_msg;
   ELSE RESIGNAL; END IF;
 END;
 DECLARE EXIT HANDLER FOR SQLEXCEPTION BEGIN ROLLBACK; RESIGNAL; END;
 START TRANSACTION;
 SET p_coupon=UPPER(TRIM(COALESCE(p_coupon,''))), p_sim=UPPER(TRIM(p_sim));
 IF COALESCE(OCTET_LENGTH(p_session),0)<>32 THEN ROLLBACK; SELECT 'DENIED'; LEAVE checkout_tx; END IF;
 SET v_hash=UNHEX(SHA2(p_session,256));
 SELECT account_id INTO v_actor FROM gear_calling_dev.sessions WHERE token_hash=v_hash LIMIT 1;
 IF v_actor IS NULL THEN ROLLBACK; SELECT 'DENIED'; LEAVE checkout_tx; END IF;
 SELECT IF(email_verified_at IS NULL,'LOCKED',status) INTO v_login FROM gear_calling_dev.accounts WHERE id=v_actor FOR SHARE;
 SELECT account_id,expires_at INTO v_bound,v_expiry FROM gear_calling_dev.sessions
 WHERE token_hash=v_hash AND account_id=v_actor AND revoked_at IS NULL AND created_at<=UTC_TIMESTAMP(6)
 AND expires_at>UTC_TIMESTAMP(6) FOR SHARE;
 IF v_bound IS NULL OR COALESCE(v_login,'LOCKED')<>'ACTIVE' THEN
   ROLLBACK; SELECT 'DENIED'; LEAVE checkout_tx;
 END IF;
 SELECT 1 INTO v_allow FROM gear_calling_dev.account_roles ar
 JOIN gear_calling_dev.permissions p ON p.code='order.own'
 LEFT JOIN gear_calling_dev.role_permissions rp ON rp.role_id=ar.role_id AND rp.permission_id=p.id
 LEFT JOIN gear_calling_dev.account_permissions ap ON ap.account_id=ar.account_id AND ap.permission_id=p.id
 WHERE ar.account_id=v_actor AND COALESCE(ap.effect,IF(rp.permission_id IS NULL,'DENY','ALLOW'))='ALLOW'
 LIMIT 1 FOR SHARE;
 IF v_allow<>1 THEN ROLLBACK; SELECT 'DENIED'; LEAVE checkout_tx; END IF;
 SET v_allow=0;
 SELECT 1 INTO v_allow FROM gear_calling_dev.account_roles ar
 JOIN gear_calling_dev.permissions p ON p.code='cart.own'
 LEFT JOIN gear_calling_dev.role_permissions rp ON rp.role_id=ar.role_id AND rp.permission_id=p.id
 LEFT JOIN gear_calling_dev.account_permissions ap ON ap.account_id=ar.account_id AND ap.permission_id=p.id
 WHERE ar.account_id=v_actor AND COALESCE(ap.effect,IF(rp.permission_id IS NULL,'DENY','ALLOW'))='ALLOW'
 LIMIT 1 FOR SHARE;
 IF v_allow<>1 THEN ROLLBACK; SELECT 'DENIED'; LEAVE checkout_tx; END IF;
 IF COALESCE(p_cart,0)=0 OR COALESCE(p_version,0)=0 OR COALESCE(OCTET_LENGTH(p_request),0) NOT BETWEEN 1 AND 96
 OR OCTET_LENGTH(TRIM(p_request))=0 OR CHAR_LENGTH(p_coupon)>40 OR p_total IS NULL OR p_total<>FLOOR(p_total)
 OR p_total NOT BETWEEN 0 AND 999999999999999999 OR p_sim IS NULL OR BINARY p_sim NOT IN ('SUCCESS','FAILURE') THEN
   ROLLBACK; SELECT 'INVALID'; LEAVE checkout_tx;
 END IF;
 SET v_key=UNHEX(SHA2(p_request,256)),
     v_payload=UNHEX(SHA2(JSON_ARRAY('E1',p_cart,p_version,p_coupon,p_total,p_sim),256));
 IF p_fee IS NULL OR p_fee<0 OR p_fee<>FLOOR(p_fee) OR p_fee>999999999999999999 THEN ROLLBACK; SELECT 'INVALID'; LEAVE checkout_tx; END IF;
 SET p_recipient=TRIM(p_recipient),p_phone=TRIM(p_phone),p_address=TRIM(p_address);
 SET v_payload=UNHEX(SHA2(JSON_ARRAY('I5A',HEX(v_payload),HEX(p_token),p_recipient,p_phone,p_address,p_fee),256));

 -- Serialize retries on the personal cart before looking up the buyer-scoped key.
 SELECT account_id,version INTO v_owner,v_cart_ver FROM gear_calling_dev.carts
 WHERE id=p_cart AND room_id IS NULL FOR UPDATE;
 SET v_now=TIMESTAMPADD(SECOND,TIMESTAMPDIFF(SECOND,NOW(),UTC_TIMESTAMP()),SYSDATE(6));
 IF v_owner IS NULL OR v_owner<>v_actor OR v_expiry<=v_now THEN
   ROLLBACK; SELECT 'DENIED'; LEAVE checkout_tx;
 END IF;
 SELECT id,payload_hash,state INTO v_attempt,v_old,v_state FROM gear_calling_dev.checkout_attempts
 WHERE buyer_id=v_actor AND request_key=v_key FOR SHARE;
 IF v_attempt IS NOT NULL THEN
   IF v_old<>v_payload THEN ROLLBACK; SELECT 'REQUEST_CONFLICT'; LEAVE checkout_tx; END IF;
   IF v_state='FAILED' THEN ROLLBACK; SELECT 'PAYMENT_FAILED'; LEAVE checkout_tx; END IF;
   SELECT id INTO v_order FROM gear_calling_dev.orders WHERE attempt_id=v_attempt AND buyer_id=v_actor;
   IF v_order IS NULL OR v_state<>'COMMITTED' THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='ATTEMPT_INCONSISTENT'; END IF;
   ROLLBACK; SELECT CONCAT('REPLAY/',v_order); LEAVE checkout_tx;
 END IF;
 CALL gear_delivery_lab.claim_quote(p_session,p_cart,p_recipient,p_phone,p_address,p_version,NULL,p_coupon,'VERIFY',p_token,
 CAST(CAST(p_total AS DECIMAL(18,0)) AS CHAR),CAST(CAST(p_fee AS DECIMAL(18,0)) AS CHAR),v_deadline);
 IF v_cart_ver<>p_version THEN ROLLBACK; SELECT 'STALE_CART'; LEAVE checkout_tx; END IF;
 IF p_coupon<>'' THEN
   SELECT id,amount,valid_until INTO v_coupon,v_discount,v_until FROM gear_calling_dev.coupons
    WHERE code=p_coupon AND valid_from<=v_now AND valid_until>v_now FOR SHARE;
   IF v_coupon IS NULL THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='COUPON_INVALID'; END IF;
 END IF;
 -- First pass locks the cart lines, product kinds and prices. No order exists yet.
 SET finished=FALSE;
 OPEN items;
 price_rows: LOOP
   FETCH items INTO v_added,v_sku,v_qty,v_seen,v_price,v_status,v_name,v_kind;
   IF finished THEN LEAVE price_rows; END IF;
   IF v_added<>v_actor OR v_status<>'LIVE' OR v_price IS NULL OR v_qty=0 OR v_kind NOT IN ('GEAR','FOOD','COMBO') THEN
     SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='INVALID_LINE';
   END IF;
   IF v_price<>v_seen THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='PRICE_CHANGED'; END IF;
   SET v_subtotal=v_subtotal+v_price*v_qty,v_rows=v_rows+1;
   IF v_subtotal>999999999999999999 THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='AMOUNT_RANGE'; END IF;
 END LOOP;
 CLOSE items;
 IF v_rows=0 THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='EMPTY_CART'; END IF;
 SET v_discount=LEAST(v_discount,v_subtotal),v_total=v_subtotal-v_discount;
 IF v_total<>p_total THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='TOTAL_CHANGED'; END IF;
 -- An explicit simulated decline retains only a failed idempotency record.
 INSERT INTO gear_calling_dev.checkout_attempts
   (buyer_id,request_key,payload_hash,cart_id,cart_version,state,sim_result,failure_code,created_at,completed_at,retain_until)
 VALUES(v_actor,v_key,v_payload,p_cart,p_version,IF(p_sim='FAILURE','FAILED','COMMITTED'),p_sim,
    IF(p_sim='FAILURE','PAYMENT_FAILED',NULL),v_now,v_now,v_now+INTERVAL 25 HOUR);
 SET v_attempt=LAST_INSERT_ID();
 IF p_sim='FAILURE' THEN IF v_deadline IS NULL OR v_deadline<=TIMESTAMPADD(SECOND,TIMESTAMPDIFF(SECOND,NOW(),UTC_TIMESTAMP()),SYSDATE(6)) THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='EXPIRED'; END IF;
 COMMIT; SELECT 'PAYMENT_FAILED'; LEAVE checkout_tx; END IF;
 INSERT INTO gear_calling_dev.orders(attempt_id,buyer_id,coupon_id,subtotal,delivery_fee,discount,total,state)
 VALUES(v_attempt,v_actor,v_coupon,v_subtotal,0,v_discount,v_total,'PENDING');
 SET v_order=LAST_INSERT_ID();
 INSERT INTO gear_calling_dev.delivery_snapshots(order_id,recipient,phone,address_text,fee_mode)
 VALUES(v_order,p_recipient,p_phone,p_address,'FIXED');
 INSERT INTO gear_calling_dev.order_lines(order_id,sku_id,line_name,kind,quantity,unit_price,rental_time)
 SELECT v_order,cl.sku_id,p.name,p.kind,cl.quantity,s.unit_price,NULL
 FROM gear_calling_dev.cart_lines cl JOIN gear_calling_dev.skus s ON s.id=cl.sku_id
 JOIN gear_calling_dev.products p ON p.id=s.product_id WHERE cl.cart_id=p_cart ORDER BY cl.sku_id,cl.id;
 IF ROW_COUNT()<>v_rows THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='CART_CHANGED'; END IF;
 CALL gear_service.checkout_sale(v_actor,v_order);
 INSERT INTO gear_calling_dev.order_history(order_id,version,actor_id,from_state,to_state,reason)
 VALUES(v_order,1,v_actor,NULL,'PENDING','Simulated checkout');
 DELETE FROM gear_calling_dev.cart_lines WHERE cart_id=p_cart;
 IF ROW_COUNT()<>v_rows THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='CART_CHANGED'; END IF;
 UPDATE gear_calling_dev.carts SET version=version+1 WHERE id=p_cart AND version=p_version;
 IF ROW_COUNT()<>1 THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='CART_CHANGED'; END IF;
 SET v_now=TIMESTAMPADD(SECOND,TIMESTAMPDIFF(SECOND,NOW(),UTC_TIMESTAMP()),SYSDATE(6));
 IF v_expiry<=v_now THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='DENIED'; END IF;
 IF v_until IS NOT NULL AND v_until<=v_now THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='COUPON_INVALID'; END IF;
 IF v_deadline IS NULL OR v_deadline<=TIMESTAMPADD(SECOND,TIMESTAMPDIFF(SECOND,NOW(),UTC_TIMESTAMP()),SYSDATE(6)) THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='EXPIRED'; END IF;
 COMMIT;
 SELECT CONCAT('CREATED/',v_order);
 END checkout_tx;
END$$
DELIMITER ;
GRANT EXECUTE ON PROCEDURE gear_service.quoted_order TO 'checkout_owner'@'localhost','i5a_api'@'%';
DELIMITER $$
CREATE DEFINER='party_owner'@'localhost' PROCEDURE quoted_room(
 IN p_session VARBINARY(128), IN p_room BIGINT UNSIGNED, IN p_rv BIGINT UNSIGNED, IN p_cart BIGINT UNSIGNED, IN p_version BIGINT UNSIGNED,
 IN p_request VARBINARY(128), IN p_coupon VARCHAR(80), IN p_total DECIMAL(22,2), IN p_sim VARCHAR(16),
 IN p_recipient VARCHAR(180), IN p_phone VARCHAR(48), IN p_address VARCHAR(600), IN p_fee DECIMAL(22,2), IN p_token VARBINARY(128))
MODIFIES SQL DATA SQL SECURITY DEFINER
BEGIN
 IF @@session.autocommit<>1 THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='AUTOCOMMIT_REQUIRED'; END IF;
 SET TRANSACTION ISOLATION LEVEL READ COMMITTED;
 checkout_tx: BEGIN
 DECLARE v_deadline DATETIME(6);
 DECLARE v_actor,v_bound,v_owner,v_cart_ver,v_attempt,v_order,v_coupon BIGINT UNSIGNED DEFAULT NULL;
 DECLARE v_expiry,v_until,v_now DATETIME(6);
 DECLARE v_login,v_state VARCHAR(20);
 DECLARE v_hash,v_key,v_payload,v_old BINARY(32);
 DECLARE v_allow,v_rows INT DEFAULT 0;
 DECLARE v_subtotal,v_discount,v_total DECIMAL(38,0) DEFAULT 0;
 DECLARE v_room_state VARCHAR(20);
 DECLARE v_room_ver,v_member,v_people BIGINT UNSIGNED DEFAULT 0;
 DECLARE v_budget DECIMAL(18,0);
 DECLARE v_start DATETIME(6);
 DECLARE v_fee DECIMAL(18,0) DEFAULT 30000;
 DECLARE v_failure VARCHAR(64);

 DECLARE v_msg TEXT;
 DECLARE v_sku,v_added,v_qty BIGINT UNSIGNED;
 DECLARE v_name VARCHAR(255);
 DECLARE v_kind,v_status VARCHAR(20);
 DECLARE v_price,v_seen DECIMAL(18,0);
 DECLARE finished BOOLEAN DEFAULT FALSE;
 DECLARE members_f CURSOR FOR
   SELECT account_id FROM gear_calling_dev.room_members WHERE room_id=p_room ORDER BY join_seq FOR SHARE;
 DECLARE items CURSOR FOR
   SELECT cl.added_by,cl.sku_id,cl.quantity,cl.seen_price,s.unit_price,s.status,p.name,p.kind,rm.account_id
   FROM gear_calling_dev.cart_lines cl
   JOIN gear_calling_dev.skus s ON s.id=cl.sku_id
   JOIN gear_calling_dev.products p ON p.id=s.product_id
   LEFT JOIN gear_calling_dev.room_members rm ON rm.account_id=cl.added_by AND rm.room_id=p_room
   WHERE cl.cart_id=p_cart ORDER BY cl.sku_id,cl.id FOR SHARE;
 DECLARE CONTINUE HANDLER FOR NOT FOUND SET finished=TRUE;
 DECLARE EXIT HANDLER FOR SQLSTATE '45000'
 BEGIN
   GET DIAGNOSTICS CONDITION 1 v_msg=MESSAGE_TEXT;
   ROLLBACK;
   IF v_msg IN ('AMOUNT_RANGE','APPROVAL_MISMATCH','BUDGET_EXCEEDED','COUPON_INVALID','DENIED','EMPTY_CART','EXPIRED','INVALID','INVALID_ADDRESS','INVALID_LINE','INVALID_TOKEN','OUT_OF_ZONE','POLICY_INACTIVE','PRICE_CHANGED','QUOTE_CHANGED','QUOTE_USED','ROOM_NOT_LOCKED','SHORT','STALE_CART','STALE_ROOM','INVALID_LINE','PRICE_CHANGED','TOTAL_CHANGED','STOCK_RANGE','MISSING_SKU',
      'ROOM_HISTORY_FAILURE','EMPTY_CART','COUPON_INVALID','DENIED','AMOUNT_RANGE') THEN SELECT v_msg;
   ELSE RESIGNAL; END IF;
 END;
 DECLARE EXIT HANDLER FOR SQLEXCEPTION BEGIN ROLLBACK; RESIGNAL; END;
 START TRANSACTION;
 SET p_coupon=UPPER(TRIM(COALESCE(p_coupon,''))), p_sim=UPPER(TRIM(p_sim));
 CALL gear_service.party_actor(p_session,v_actor,v_expiry);
 IF v_actor IS NULL THEN ROLLBACK; SELECT 'DENIED'; LEAVE checkout_tx; END IF;
 CALL gear_service.party_right(v_actor,'order.own',v_allow);
 IF v_allow<>1 THEN ROLLBACK; SELECT 'DENIED'; LEAVE checkout_tx; END IF;
 CALL gear_service.party_right(v_actor,'cart.own',v_allow);
 IF v_allow<>1 THEN ROLLBACK; SELECT 'DENIED'; LEAVE checkout_tx; END IF;
 CALL gear_service.party_right(v_actor,'room.create',v_allow);
 IF v_allow<>1 THEN ROLLBACK; SELECT 'DENIED'; LEAVE checkout_tx; END IF;
 IF COALESCE(p_room,0)=0 OR COALESCE(p_rv,0)=0 OR COALESCE(p_fee,-1)<0 OR p_fee<>FLOOR(p_fee)
 OR COALESCE(p_recipient,'')='' OR COALESCE(p_address,'')='' OR p_phone IS NULL
 THEN ROLLBACK; SELECT 'INVALID'; LEAVE checkout_tx; END IF;
 SET p_recipient=TRIM(p_recipient),p_phone=TRIM(p_phone),p_address=TRIM(p_address);
 IF CHAR_LENGTH(p_recipient) NOT BETWEEN 1 AND 120 OR CHAR_LENGTH(p_address) NOT BETWEEN 1 AND 500
 OR REGEXP_LIKE(CONCAT(p_recipient,p_phone,p_address),'[[:cntrl:]]')
 OR NOT REGEXP_LIKE(p_recipient,'[^[:space:]]') OR NOT REGEXP_LIKE(p_address,'[^[:space:]]')
 OR NOT REGEXP_LIKE(p_phone,'^[+]?[0-9]{9,15}$')
 THEN ROLLBACK; SELECT 'INVALID'; LEAVE checkout_tx; END IF;
 IF COALESCE(p_cart,0)=0 OR COALESCE(p_version,0)=0 OR COALESCE(OCTET_LENGTH(p_request),0) NOT BETWEEN 1 AND 96
 OR OCTET_LENGTH(TRIM(p_request))=0 OR CHAR_LENGTH(p_coupon)>40 OR p_total IS NULL OR p_total<>FLOOR(p_total)
 OR p_total NOT BETWEEN 0 AND 999999999999999999 OR p_sim IS NULL OR BINARY p_sim NOT IN ('SUCCESS','FAILURE') THEN
   ROLLBACK; SELECT 'INVALID'; LEAVE checkout_tx;
 END IF;
 SET v_key=UNHEX(SHA2(p_request,256)),
     v_payload=UNHEX(SHA2(JSON_ARRAY('F1',p_room,p_rv,p_cart,p_version,p_coupon,p_total,p_sim,p_recipient,p_phone,p_address,p_fee),256));
 IF p_fee IS NULL OR p_fee<0 OR p_fee<>FLOOR(p_fee) OR p_fee>999999999999999999 THEN ROLLBACK; SELECT 'INVALID'; LEAVE checkout_tx; END IF;
 SET p_recipient=TRIM(p_recipient),p_phone=TRIM(p_phone),p_address=TRIM(p_address);
 SET v_payload=UNHEX(SHA2(JSON_ARRAY('I5A',HEX(v_payload),HEX(p_token),p_recipient,p_phone,p_address,p_fee),256));

 -- Lock the room before its cart. Current Host can have any join_seq.
 SELECT host_id,state,version,budget,starts_at INTO v_owner,v_room_state,v_room_ver,v_budget,v_start
 FROM gear_calling_dev.rooms WHERE id=p_room FOR UPDATE;
 IF v_owner IS NULL OR v_owner<>v_actor THEN ROLLBACK; SELECT 'DENIED'; LEAVE checkout_tx; END IF;
 SET finished=FALSE;
 OPEN members_f;
 member_loop: LOOP
   FETCH members_f INTO v_member;
   IF finished THEN LEAVE member_loop; END IF;
   SET v_people=v_people+1;
   IF v_member=v_actor THEN SET v_bound=v_actor; END IF;
 END LOOP;
 CLOSE members_f;
 IF v_bound IS NULL OR v_people=0 THEN ROLLBACK; SELECT 'DENIED'; LEAVE checkout_tx; END IF;
 SELECT version INTO v_cart_ver FROM gear_calling_dev.carts
 WHERE id=p_cart AND room_id=p_room AND account_id IS NULL FOR UPDATE;
 IF v_cart_ver IS NULL THEN ROLLBACK; SELECT 'DENIED'; LEAVE checkout_tx; END IF;
 SET v_now=TIMESTAMPADD(SECOND,TIMESTAMPDIFF(SECOND,NOW(),UTC_TIMESTAMP()),SYSDATE(6));
 IF v_owner IS NULL OR v_owner<>v_actor OR v_expiry<=v_now THEN
   ROLLBACK; SELECT 'DENIED'; LEAVE checkout_tx;
 END IF;
 SELECT id,payload_hash,state,failure_code INTO v_attempt,v_old,v_state,v_failure FROM gear_calling_dev.checkout_attempts
 WHERE buyer_id=v_actor AND request_key=v_key FOR SHARE;
 IF v_attempt IS NOT NULL THEN
   IF v_old<>v_payload THEN ROLLBACK; SELECT 'REQUEST_CONFLICT'; LEAVE checkout_tx; END IF;
   IF v_state='PENDING' THEN ROLLBACK; SELECT 'CHECKOUT_PENDING'; LEAVE checkout_tx; END IF;
   IF v_state='FAILED' THEN ROLLBACK; SELECT COALESCE(v_failure,'FAILED'); LEAVE checkout_tx; END IF;
   SELECT id INTO v_order FROM gear_calling_dev.orders WHERE attempt_id=v_attempt AND buyer_id=v_actor;
   IF v_order IS NULL OR v_state<>'COMMITTED' THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='ATTEMPT_INCONSISTENT'; END IF;
   ROLLBACK; SELECT CONCAT('REPLAY/',v_order); LEAVE checkout_tx;
 END IF;
 CALL gear_delivery_lab.claim_quote(p_session,p_cart,p_recipient,p_phone,p_address,p_version,p_rv,p_coupon,'VERIFY',p_token,
 CAST(CAST(p_total AS DECIMAL(18,0)) AS CHAR),CAST(CAST(p_fee AS DECIMAL(18,0)) AS CHAR),v_deadline);
 IF v_room_state='ORDERED' THEN ROLLBACK; SELECT 'ROOM_ORDERED'; LEAVE checkout_tx; END IF;
 IF v_room_state<>'LOCKED' THEN ROLLBACK; SELECT 'ROOM_NOT_LOCKED'; LEAVE checkout_tx; END IF;
 IF v_room_ver<>p_rv THEN ROLLBACK; SELECT 'STALE_ROOM'; LEAVE checkout_tx; END IF;
 IF p_fee<>v_fee THEN ROLLBACK; SELECT 'FEE_CHANGED'; LEAVE checkout_tx; END IF;
 IF v_cart_ver<>p_version THEN ROLLBACK; SELECT 'STALE_CART'; LEAVE checkout_tx; END IF;
 IF p_coupon<>'' THEN
   SELECT id,amount,valid_until INTO v_coupon,v_discount,v_until FROM gear_calling_dev.coupons
    WHERE code=p_coupon AND valid_from<=v_now AND valid_until>v_now FOR SHARE;
   IF v_coupon IS NULL THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='COUPON_INVALID'; END IF;
 END IF;
 -- First pass locks the cart lines, product kinds and prices. No order exists yet.
 SET finished=FALSE;
 OPEN items;
 price_rows: LOOP
   FETCH items INTO v_added,v_sku,v_qty,v_seen,v_price,v_status,v_name,v_kind,v_member;
   IF finished THEN LEAVE price_rows; END IF;
   IF v_member IS NULL OR v_status<>'LIVE' OR v_price IS NULL OR v_qty=0 OR v_kind NOT IN ('GEAR','FOOD','COMBO','RENTAL') THEN
     SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='INVALID_LINE';
   END IF;
   IF v_price<>v_seen THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='PRICE_CHANGED'; END IF;
   SET v_subtotal=v_subtotal+v_price*v_qty,v_rows=v_rows+1;
   IF v_subtotal>999999999999999999 THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='AMOUNT_RANGE'; END IF;
 END LOOP;
 CLOSE items;
 IF v_rows=0 THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='EMPTY_CART'; END IF;
 SET v_discount=LEAST(v_discount,v_subtotal),v_total=v_subtotal+v_fee-v_discount;
 IF v_total>v_budget THEN ROLLBACK; SELECT 'BUDGET_EXCEEDED'; LEAVE checkout_tx; END IF;
 IF v_total<>p_total THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='TOTAL_CHANGED'; END IF;
 -- Reservation and final writes are local to this call. Old PENDING keys are never re-executed.
 INSERT INTO gear_calling_dev.checkout_attempts
   (buyer_id,request_key,payload_hash,cart_id,cart_version,state,sim_result,failure_code,created_at,completed_at,retain_until)
 VALUES(v_actor,v_key,v_payload,p_cart,p_version,IF(p_sim='FAILURE','FAILED','PENDING'),IF(p_sim='FAILURE','FAILURE',NULL),
    IF(p_sim='FAILURE','PAYMENT_FAILED',NULL),v_now,IF(p_sim='FAILURE',v_now,NULL),IF(p_sim='FAILURE',v_now+INTERVAL 25 HOUR,NULL));
 SET v_attempt=LAST_INSERT_ID();
 IF p_sim='FAILURE' THEN IF v_deadline IS NULL OR v_deadline<=TIMESTAMPADD(SECOND,TIMESTAMPDIFF(SECOND,NOW(),UTC_TIMESTAMP()),SYSDATE(6)) THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='EXPIRED'; END IF;
 COMMIT; SELECT 'PAYMENT_FAILED'; LEAVE checkout_tx; END IF;

 INSERT INTO gear_calling_dev.orders(attempt_id,buyer_id,room_id,room_version,coupon_id,subtotal,delivery_fee,discount,total,state)
 VALUES(v_attempt,v_actor,p_room,p_rv,v_coupon,v_subtotal,v_fee,v_discount,v_total,'PENDING');
 SET v_order=LAST_INSERT_ID();
 INSERT INTO gear_calling_dev.order_lines(order_id,sku_id,line_name,kind,quantity,unit_price,rental_time)
 SELECT v_order,cl.sku_id,p.name,p.kind,cl.quantity,s.unit_price,IF(p.kind='RENTAL',v_start,NULL)
 FROM gear_calling_dev.cart_lines cl JOIN gear_calling_dev.skus s ON s.id=cl.sku_id
 JOIN gear_calling_dev.products p ON p.id=s.product_id WHERE cl.cart_id=p_cart ORDER BY cl.sku_id,cl.id;
 IF ROW_COUNT()<>v_rows THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='CART_CHANGED'; END IF;
 INSERT INTO gear_calling_dev.delivery_snapshots(order_id,recipient,phone,address_text,fee_mode)
 VALUES(v_order,p_recipient,p_phone,p_address,'FIXED');
 INSERT INTO gear_calling_dev.order_shares(order_id,account_id,join_seq,amount)
 SELECT v_order,account_id,join_seq,(v_total DIV v_people)+IF(ROW_NUMBER() OVER(ORDER BY join_seq)<=MOD(v_total,v_people),1,0)
 FROM gear_calling_dev.room_members WHERE room_id=p_room;
 IF ROW_COUNT()<>v_people OR (SELECT SUM(amount) FROM gear_calling_dev.order_shares WHERE order_id=v_order)<>v_total
 THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='SHARE_MISMATCH'; END IF;
 CALL gear_service.room_sale(v_actor,v_order);
 UPDATE gear_calling_dev.rooms SET state='ORDERED',version=version+1 WHERE id=p_room AND state='LOCKED' AND version=p_rv;
 IF ROW_COUNT()<>1 THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='ROOM_CHANGED'; END IF;
 INSERT INTO gear_calling_dev.order_history(order_id,version,actor_id,from_state,to_state,reason)
 VALUES(v_order,1,v_actor,NULL,'PENDING','Simulated checkout');
 DELETE FROM gear_calling_dev.cart_lines WHERE cart_id=p_cart;
 IF ROW_COUNT()<>v_rows THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='CART_CHANGED'; END IF;
 UPDATE gear_calling_dev.carts SET version=version+1 WHERE id=p_cart AND version=p_version;
 IF ROW_COUNT()<>1 THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='CART_CHANGED'; END IF;
 SET v_now=TIMESTAMPADD(SECOND,TIMESTAMPDIFF(SECOND,NOW(),UTC_TIMESTAMP()),SYSDATE(6));
 IF v_expiry<=v_now THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='DENIED'; END IF;
 IF v_until IS NOT NULL AND v_until<=v_now THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='COUPON_INVALID'; END IF;
 UPDATE gear_calling_dev.checkout_attempts SET state='COMMITTED',sim_result='SUCCESS',
  completed_at=v_now,retain_until=v_now+INTERVAL 25 HOUR WHERE id=v_attempt AND state='PENDING';
 IF ROW_COUNT()<>1 THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='ATTEMPT_CHANGED'; END IF;
 IF v_deadline IS NULL OR v_deadline<=TIMESTAMPADD(SECOND,TIMESTAMPDIFF(SECOND,NOW(),UTC_TIMESTAMP()),SYSDATE(6)) THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='EXPIRED'; END IF;
 COMMIT;
 SELECT CONCAT('CREATED/',v_order);
 END checkout_tx;
END$$
DELIMITER ;
GRANT EXECUTE ON PROCEDURE gear_service.quoted_room TO 'party_owner'@'localhost','i5a_api'@'%';
