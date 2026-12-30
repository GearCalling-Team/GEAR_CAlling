-- 17.9.4D / disposable clone only. The caller supplies no actor id.
USE gear_service;
DELIMITER $$
CREATE DEFINER='order_owner'@'localhost' PROCEDURE order_stock(
 IN p_session VARBINARY(128), IN p_action VARCHAR(16), IN p_order BIGINT UNSIGNED,
 IN p_version BIGINT UNSIGNED, IN p_note VARCHAR(300))
MODIFIES SQL DATA SQL SECURITY DEFINER
BEGIN
 IF @@session.autocommit<>1 THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='AUTOCOMMIT_REQUIRED'; END IF;
 SET TRANSACTION ISOLATION LEVEL READ COMMITTED;
 work_d: BEGIN
 DECLARE v_actor,v_bound,v_buyer,v_attempt,v_ver,v_line,v_sku,v_inv,v_move BIGINT UNSIGNED DEFAULT NULL;
 DECLARE v_hash BINARY(32);
 DECLARE v_login,v_state VARCHAR(20);
 DECLARE v_expiry DATETIME(6);
 DECLARE v_own,v_process,v_ok,v_ready,v_count INT DEFAULT 0;
 DECLARE v_qty DECIMAL(21,0);
 DECLARE v_key VARBINARY(64);
 DECLARE v_msg TEXT;
 DECLARE finished BOOLEAN DEFAULT FALSE;
 -- Materialize in stock-key order. Check the line kind against the catalog too.
 DECLARE sale_rows CURSOR FOR
   SELECT ol.id,IF(ol.kind='COMBO',cp.part_id,ol.sku_id),
      CAST(ol.quantity AS DECIMAL(20,0))*IF(ol.kind='COMBO',cp.quantity,1),
      (p.kind=ol.kind AND s.status='LIVE' AND
        (ol.kind<>'COMBO' OR (part.status='LIVE' AND pp.kind IN ('GEAR','FOOD'))))
   FROM gear_calling_dev.order_lines ol
   JOIN gear_calling_dev.skus s ON s.id=ol.sku_id
   JOIN gear_calling_dev.products p ON p.id=s.product_id
   LEFT JOIN gear_calling_dev.combo_parts cp ON ol.kind='COMBO' AND cp.combo_id=ol.sku_id
   LEFT JOIN gear_calling_dev.skus part ON part.id=cp.part_id
   LEFT JOIN gear_calling_dev.products pp ON pp.id=part.product_id
   WHERE ol.order_id=p_order AND (ol.kind<>'RENTAL' OR p.kind<>'RENTAL')
   ORDER BY 2,1 FOR SHARE;
 -- Only the quantities originally sold matter, even if the catalog changed.
 DECLARE rest_rows CURSOR FOR
   SELECT order_line_id,sku_id,sold_qty-returned_qty
   FROM gear_calling_dev.stock_sale_allocations
   WHERE order_id=p_order AND sold_qty>returned_qty ORDER BY sku_id,order_line_id;
 DECLARE CONTINUE HANDLER FOR NOT FOUND SET finished=TRUE;
 DECLARE EXIT HANDLER FOR SQLSTATE '45000'
 BEGIN
   GET DIAGNOSTICS CONDITION 1 v_msg=MESSAGE_TEXT;
   ROLLBACK;
   IF v_msg IN ('STOCK_RANGE','MISSING_SKU','INVALID_LINE') THEN SELECT v_msg;
   ELSE RESIGNAL; END IF;
 END;
 DECLARE EXIT HANDLER FOR SQLEXCEPTION BEGIN ROLLBACK; RESIGNAL; END;
 START TRANSACTION;
 SET p_action=UPPER(TRIM(p_action)),p_note=TRIM(p_note);
 IF COALESCE(OCTET_LENGTH(p_session),0)<>32 THEN ROLLBACK; SELECT 'DENIED'; LEAVE work_d; END IF;
 SET v_hash=UNHEX(SHA2(p_session,256));
 SELECT account_id INTO v_actor FROM gear_calling_dev.sessions WHERE token_hash=v_hash LIMIT 1;
 IF v_actor IS NULL THEN ROLLBACK; SELECT 'DENIED'; LEAVE work_d; END IF;
 SELECT IF(email_verified_at IS NULL,'LOCKED',status) INTO v_login FROM gear_calling_dev.accounts WHERE id=v_actor FOR SHARE;
 SELECT account_id,expires_at INTO v_bound,v_expiry FROM gear_calling_dev.sessions
 WHERE account_id=v_actor AND token_hash=v_hash AND revoked_at IS NULL
 AND created_at<=UTC_TIMESTAMP(6) AND expires_at>UTC_TIMESTAMP(6) FOR SHARE;
 IF v_bound IS NULL OR COALESCE(v_login,'LOCKED')<>'ACTIVE' THEN
   ROLLBACK; SELECT 'DENIED'; LEAVE work_d;
 END IF;
 IF p_action IS NULL OR BINARY p_action NOT IN ('SALE','CANCEL') OR COALESCE(p_order,0)=0
 OR COALESCE(p_version,0)=0 OR COALESCE(CHAR_LENGTH(p_note),0) NOT BETWEEN 1 AND 255
 OR NOT REGEXP_LIKE(p_note,'[^[:space:]]') THEN ROLLBACK; SELECT 'INVALID'; LEAVE work_d; END IF;
 SELECT 1 INTO v_own FROM gear_calling_dev.account_roles ar
 JOIN gear_calling_dev.permissions p ON p.code='order.own'
 LEFT JOIN gear_calling_dev.role_permissions rp ON rp.role_id=ar.role_id AND rp.permission_id=p.id
 LEFT JOIN gear_calling_dev.account_permissions ap ON ap.account_id=ar.account_id AND ap.permission_id=p.id
 WHERE ar.account_id=v_actor AND COALESCE(ap.effect,IF(rp.permission_id IS NULL,'DENY','ALLOW'))='ALLOW'
 LIMIT 1 FOR SHARE;
 SELECT 1 INTO v_process FROM gear_calling_dev.account_roles ar
 JOIN gear_calling_dev.roles r ON r.id=ar.role_id
 JOIN gear_calling_dev.permissions p ON p.code='order.process'
 LEFT JOIN gear_calling_dev.role_permissions rp ON rp.role_id=ar.role_id AND rp.permission_id=p.id
 LEFT JOIN gear_calling_dev.account_permissions ap ON ap.account_id=ar.account_id AND ap.permission_id=p.id
 WHERE ar.account_id=v_actor AND r.code IN ('STAFF','ADMIN')
 AND COALESCE(ap.effect,IF(rp.permission_id IS NULL,'DENY','ALLOW'))='ALLOW'
 LIMIT 1 FOR SHARE;
 -- Exclusive order lock conflicts with both another order_stock and C's shared RETURN lock.
 SELECT buyer_id,attempt_id,state,version INTO v_buyer,v_attempt,v_state,v_ver
 FROM gear_calling_dev.orders WHERE id=p_order FOR UPDATE;
 IF v_buyer IS NULL OR (v_process=0 AND (v_own=0 OR v_buyer<>v_actor))
 OR v_expiry<=TIMESTAMPADD(SECOND,TIMESTAMPDIFF(SECOND,NOW(),UTC_TIMESTAMP()),SYSDATE(6)) THEN
   ROLLBACK; SELECT 'DENIED'; LEAVE work_d;
 END IF;
 IF v_state='CANCELLED' THEN ROLLBACK; SELECT 'ORDER_CLOSED'; LEAVE work_d; END IF;
 IF v_ver<>p_version THEN ROLLBACK; SELECT 'STALE_ORDER'; LEAVE work_d; END IF;
 IF v_state<>'PENDING' AND NOT (v_state='PREPARING' AND p_action='CANCEL' AND v_process=1) THEN
   ROLLBACK; SELECT 'STATE_DENIED'; LEAVE work_d;
 END IF;
 SELECT 1 INTO v_ready FROM gear_calling_dev.checkout_attempts
 WHERE id=v_attempt AND buyer_id=v_buyer AND state='COMMITTED' AND sim_result='SUCCESS' FOR SHARE;
 IF v_ready=0 THEN ROLLBACK; SELECT 'CHECKOUT_REQUIRED'; LEAVE work_d; END IF;
 IF EXISTS(SELECT 1 FROM gear_calling_dev.stock_sale_allocations WHERE order_id=p_order) THEN
    IF p_action='SALE' THEN ROLLBACK; SELECT 'ALREADY_SOLD'; LEAVE work_d; END IF;
 ELSEIF p_action='CANCEL' THEN ROLLBACK; SELECT 'NOT_SOLD'; LEAVE work_d;
 END IF;
 SET finished=FALSE;
 IF p_action='SALE' THEN OPEN sale_rows; ELSE OPEN rest_rows; END IF;
 rows_d: LOOP
   IF p_action='SALE' THEN FETCH sale_rows INTO v_line,v_sku,v_qty,v_ok;
   ELSE FETCH rest_rows INTO v_line,v_sku,v_qty; SET v_ok=1; END IF;
   IF finished THEN LEAVE rows_d; END IF;
   IF v_sku IS NULL OR COALESCE(v_ok,0)<>1 OR COALESCE(v_qty,0) NOT BETWEEN 1 AND 4294967295 THEN
     SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='INVALID_LINE';
   END IF;
   SET v_inv=NULL;
   SELECT version INTO v_inv FROM gear_calling_dev.inventory WHERE sku_id=v_sku FOR UPDATE;
   IF v_inv IS NULL THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='MISSING_SKU'; END IF;
   SET v_key=CONCAT(p_action,'/',v_line,'/',v_sku);
   CALL gear_service.post_move(v_actor,IF(p_action='SALE','SALE','RETURN'),v_sku,p_order,v_line,
      IF(p_action='SALE',-v_qty,v_qty),v_inv,v_key,v_key,IF(p_action='SALE','CHECKOUT','CANCEL'),p_note,v_move);
   SET v_count=v_count+1;
 END LOOP;
 IF p_action='SALE' THEN
   CLOSE sale_rows;
   IF v_count=0 THEN ROLLBACK; SELECT 'NO_STOCK_ITEMS'; LEAVE work_d; END IF;
 ELSE
   CLOSE rest_rows;
   UPDATE gear_calling_dev.orders SET state='CANCELLED',sim_voided_at=UTC_TIMESTAMP(6),version=version+1
    WHERE id=p_order AND version=p_version;
   IF ROW_COUNT()<>1 THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='ORDER_CONFLICT'; END IF;
   INSERT INTO gear_calling_dev.order_history(order_id,version,actor_id,from_state,to_state,reason)
   VALUES(p_order,p_version+1,v_actor,v_state,'CANCELLED',p_note);
 END IF;
 IF v_expiry<=TIMESTAMPADD(SECOND,TIMESTAMPDIFF(SECOND,NOW(),UTC_TIMESTAMP()),SYSDATE(6)) THEN
   ROLLBACK; SELECT 'DENIED'; LEAVE work_d;
 END IF;
 COMMIT;
 SELECT IF(p_action='SALE','SOLD','CANCELLED');
 END work_d;
END$$
DELIMITER ;
