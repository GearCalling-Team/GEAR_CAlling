-- 17.9.4F. Only installed in the isolated clone. Room carts with simulated rental.
USE gear_service;
DELIMITER $$
-- Internal routine. The checkout transaction owns rollback, including trigger effects.
CREATE DEFINER='party_owner'@'localhost' PROCEDURE room_sale(
 IN p_buyer BIGINT UNSIGNED, IN p_order BIGINT UNSIGNED)
MODIFIES SQL DATA SQL SECURITY DEFINER
BEGIN
 DECLARE v_line,v_sku,v_version,v_move BIGINT UNSIGNED;
 DECLARE v_qty DECIMAL(22,0);
 DECLARE v_key VARBINARY(64);
 DECLARE v_ok,v_count INT DEFAULT 0;
 DECLARE finished BOOLEAN DEFAULT FALSE;
 DECLARE parts CURSOR FOR
   SELECT ol.id,IF(ol.kind='COMBO',cp.part_id,ol.sku_id),
     CAST(ol.quantity AS DECIMAL(20,0))*IF(ol.kind='COMBO',cp.quantity,1),
     (ol.kind IN ('GEAR','FOOD') OR
        (ol.kind='COMBO' AND s.status='LIVE' AND p.kind IN ('GEAR','FOOD')))
   FROM gear_calling_dev.order_lines ol
   LEFT JOIN gear_calling_dev.combo_parts cp ON ol.kind='COMBO' AND cp.combo_id=ol.sku_id
   LEFT JOIN gear_calling_dev.skus s ON s.id=cp.part_id
   LEFT JOIN gear_calling_dev.products p ON p.id=s.product_id
   WHERE ol.order_id=p_order AND ol.kind<>'RENTAL' ORDER BY 2,1 FOR SHARE;
 DECLARE CONTINUE HANDLER FOR NOT FOUND SET finished=TRUE;
 OPEN parts;
 post_rows: LOOP
   FETCH parts INTO v_line,v_sku,v_qty,v_ok;
   IF finished THEN LEAVE post_rows; END IF;
   IF v_sku IS NULL OR COALESCE(v_ok,0)<>1 OR COALESCE(v_qty,0) NOT BETWEEN 1 AND 4294967295 THEN
     SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='INVALID_LINE';
   END IF;
   SET v_version=NULL;
   SELECT version INTO v_version FROM gear_calling_dev.inventory WHERE sku_id=v_sku FOR UPDATE;
   IF v_version IS NULL THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='MISSING_SKU'; END IF;
   SET v_key=CONCAT('SALE/',v_line,'/',v_sku);
   CALL gear_service.post_move(p_buyer,'SALE',v_sku,p_order,v_line,-v_qty,v_version,
     v_key,v_key,'CHECKOUT','Simulated group checkout',v_move);
   SET v_count=v_count+1;
 END LOOP;
 CLOSE parts;
 IF v_count=0 THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='EMPTY_CART'; END IF;
END$$


CREATE DEFINER='party_owner'@'localhost' PROCEDURE party_actor(
 IN p_session VARBINARY(128), OUT v_actor BIGINT UNSIGNED, OUT v_expiry DATETIME(6))
READS SQL DATA SQL SECURITY DEFINER
BEGIN
 DECLARE v_hash BINARY(32);
 DECLARE v_login VARCHAR(20);
 DECLARE v_bound BIGINT UNSIGNED DEFAULT NULL;
 DECLARE CONTINUE HANDLER FOR NOT FOUND SET v_actor=NULL;
 SET v_actor=NULL,v_expiry=NULL;
 IF OCTET_LENGTH(p_session)=32 THEN
   SET v_hash=UNHEX(SHA2(p_session,256));
   SELECT account_id INTO v_actor FROM gear_calling_dev.sessions WHERE token_hash=v_hash LIMIT 1;
   SELECT status INTO v_login FROM gear_calling_dev.accounts
    WHERE id=v_actor AND email_verified_at IS NOT NULL FOR SHARE;
   SELECT account_id,expires_at INTO v_bound,v_expiry FROM gear_calling_dev.sessions
    WHERE token_hash=v_hash AND account_id=v_actor AND revoked_at IS NULL AND created_at<=UTC_TIMESTAMP(6)
    AND expires_at>UTC_TIMESTAMP(6) FOR SHARE;
   IF v_bound IS NULL OR COALESCE(v_login,'LOCKED')<>'ACTIVE' THEN SET v_actor=NULL; END IF;
 END IF;
END$$

CREATE DEFINER='party_owner'@'localhost' PROCEDURE party_right(
 IN p_who BIGINT UNSIGNED, IN p_code VARCHAR(64), OUT p_ok INT)
READS SQL DATA SQL SECURITY DEFINER
BEGIN
 DECLARE CONTINUE HANDLER FOR NOT FOUND SET p_ok=0;
 SET p_ok=0;
 SELECT 1 INTO p_ok FROM gear_calling_dev.account_roles ar
 JOIN gear_calling_dev.roles r ON r.id=ar.role_id
 JOIN gear_calling_dev.permissions p ON p.code=p_code
 LEFT JOIN gear_calling_dev.role_permissions rp ON rp.role_id=ar.role_id AND rp.permission_id=p.id
 LEFT JOIN gear_calling_dev.account_permissions ap ON ap.account_id=ar.account_id AND ap.permission_id=p.id
 WHERE ar.account_id=p_who AND COALESCE(ap.effect,IF(rp.permission_id IS NULL,'DENY','ALLOW'))='ALLOW'
 AND (p_code<>'order.process' OR r.code IN ('STAFF','ADMIN')) LIMIT 1 FOR SHARE;
END$$

CREATE DEFINER='party_owner'@'localhost' PROCEDURE room_lock(
 IN p_session VARBINARY(128), IN p_room BIGINT UNSIGNED, IN p_rv BIGINT UNSIGNED, IN p_target VARCHAR(20))
MODIFIES SQL DATA SQL SECURITY DEFINER
BEGIN
 IF @@session.autocommit<>1 THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='AUTOCOMMIT_REQUIRED'; END IF;
 SET TRANSACTION ISOLATION LEVEL READ COMMITTED;
 lock_tx: BEGIN
 DECLARE a,h,rv BIGINT UNSIGNED;
 DECLARE st VARCHAR(20);
 DECLARE expiry DATETIME(6);
 DECLARE ok INT;
 DECLARE EXIT HANDLER FOR SQLEXCEPTION BEGIN ROLLBACK; RESIGNAL; END;
 START TRANSACTION;
 CALL gear_service.party_actor(p_session,a,expiry);
 CALL gear_service.party_right(a,'room.create',ok);
 SELECT host_id,state,version INTO h,st,rv FROM gear_calling_dev.rooms WHERE id=p_room FOR UPDATE;
 IF a IS NULL OR h IS NULL OR a<>h OR ok<>1 OR expiry<=TIMESTAMPADD(SECOND,TIMESTAMPDIFF(SECOND,NOW(),UTC_TIMESTAMP()),SYSDATE(6))
    OR NOT EXISTS(SELECT 1 FROM gear_calling_dev.room_members WHERE room_id=p_room AND account_id=a FOR SHARE)
 THEN ROLLBACK; SELECT 'DENIED'; LEAVE lock_tx; END IF;
 IF st IN ('ORDERED','CANCELLED') THEN ROLLBACK; SELECT 'ROOM_CLOSED'; LEAVE lock_tx; END IF;
 IF p_rv IS NULL OR p_rv<>rv THEN ROLLBACK; SELECT 'STALE_ROOM'; LEAVE lock_tx; END IF;
 IF p_target IS NULL OR NOT ((st='OPEN' AND BINARY p_target='LOCKED') OR (st='LOCKED' AND BINARY p_target='OPEN'))
 THEN ROLLBACK; SELECT 'INVALID_STATE'; LEAVE lock_tx; END IF;
 UPDATE gear_calling_dev.rooms SET state=p_target,version=version+1 WHERE id=p_room;
 COMMIT;
 SELECT p_target;
 END lock_tx;
END$$

CREATE DEFINER='party_owner'@'localhost' PROCEDURE room_delivery(
 IN p_session VARBINARY(128), IN p_order BIGINT UNSIGNED)
READS SQL DATA SQL SECURITY DEFINER
BEGIN
 IF @@session.autocommit<>1 THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='AUTOCOMMIT_REQUIRED'; END IF;
 SET TRANSACTION ISOLATION LEVEL READ COMMITTED;
 read_tx: BEGIN
 DECLARE a,b BIGINT UNSIGNED;
 DECLARE expiry DATETIME(6);
 DECLARE ok INT;
 DECLARE EXIT HANDLER FOR SQLEXCEPTION BEGIN ROLLBACK; RESIGNAL; END;
 START TRANSACTION;
 CALL gear_service.party_actor(p_session,a,expiry);
 SELECT buyer_id INTO b FROM gear_calling_dev.orders WHERE id=p_order AND room_id IS NOT NULL FOR SHARE;
 CALL gear_service.party_right(a,IF(a=b,'order.own','order.process'),ok);
 IF a IS NULL OR b IS NULL OR ok<>1 OR expiry<=TIMESTAMPADD(SECOND,TIMESTAMPDIFF(SECOND,NOW(),UTC_TIMESTAMP()),SYSDATE(6))
 THEN ROLLBACK; SELECT 'DENIED'; LEAVE read_tx; END IF;
 SELECT recipient,phone,address_text,fee_mode FROM gear_calling_dev.delivery_snapshots WHERE order_id=p_order;
 COMMIT;
 END read_tx;
END$$

CREATE DEFINER='party_owner'@'localhost' PROCEDURE checkout_room(
 IN p_session VARBINARY(128), IN p_room BIGINT UNSIGNED, IN p_rv BIGINT UNSIGNED, IN p_cart BIGINT UNSIGNED, IN p_version BIGINT UNSIGNED,
 IN p_request VARBINARY(128), IN p_coupon VARCHAR(80), IN p_total DECIMAL(22,2), IN p_sim VARCHAR(16),
 IN p_recipient VARCHAR(180), IN p_phone VARCHAR(48), IN p_address VARCHAR(600), IN p_fee DECIMAL(22,2))
MODIFIES SQL DATA SQL SECURITY DEFINER
BEGIN
 IF @@session.autocommit<>1 THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='AUTOCOMMIT_REQUIRED'; END IF;
 SET TRANSACTION ISOLATION LEVEL READ COMMITTED;
 checkout_tx: BEGIN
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
 DECLARE v_ready BOOLEAN DEFAULT FALSE;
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
   IF v_ready AND v_msg IN ('STOCK_RANGE','MISSING_SKU','INVALID_LINE','ROOM_HISTORY_FAILURE') THEN
     ROLLBACK TO SAVEPOINT f_attempt;
     UPDATE gear_calling_dev.checkout_attempts SET state='FAILED',failure_code=v_msg,
       completed_at=UTC_TIMESTAMP(6),retain_until=UTC_TIMESTAMP(6)+INTERVAL 25 HOUR WHERE id=v_attempt;
     COMMIT;
   ELSE ROLLBACK;
   END IF;
   IF v_msg IN ('INVALID_LINE','PRICE_CHANGED','TOTAL_CHANGED','STOCK_RANGE','MISSING_SKU',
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
 IF p_sim='FAILURE' THEN COMMIT; SELECT 'PAYMENT_FAILED'; LEAVE checkout_tx; END IF;
 SAVEPOINT f_attempt;
 SET v_ready=TRUE;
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
 COMMIT;
 SELECT CONCAT('CREATED/',v_order);
 END checkout_tx;
END$$
DELIMITER ;
