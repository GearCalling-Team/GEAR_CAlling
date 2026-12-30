-- MySQL 8.0.46. Disposable 17.9.4B clone only.
USE gear_service;
DELIMITER $$
-- Only trusted procedures/fixture administrator may call this. The caller owns the transaction.
CREATE DEFINER='movement_owner'@'localhost' PROCEDURE post_move(
 IN a BIGINT UNSIGNED, IN k VARCHAR(12), IN s BIGINT UNSIGNED,
 IN o BIGINT UNSIGNED, IN l BIGINT UNSIGNED, IN d BIGINT, IN ver BIGINT UNSIGNED,
 IN req VARBINARY(64), IN src VARBINARY(96), IN rc VARBINARY(24),
 IN detail VARCHAR(255), OUT move_id BIGINT UNSIGNED)
MODIFIES SQL DATA SQL SECURITY DEFINER
BEGIN
 DECLARE qty BIGINT DEFAULT NULL;
 DECLARE current_ver BIGINT UNSIGNED;
 SET move_id=NULL;
 IF k IS NULL OR BINARY k NOT IN ('ADJUST','RETURN','SALE') OR ver IS NULL OR ver=0 THEN
   SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='INVALID_INTERNAL_MOVE';
 END IF;
 SELECT on_hand,version INTO qty,current_ver FROM gear_calling_dev.inventory WHERE sku_id=s FOR UPDATE;
 IF qty IS NULL THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='MISSING_SKU'; END IF;
 IF current_ver<>ver THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='STALE_VERSION'; END IF;
 IF d IS NULL OR d=0 OR d < -qty OR d>4294967295-qty THEN
   SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='STOCK_RANGE';
 END IF;
 -- trg_c_limit handles allocation. trg_c_post owns balance, version and audit.
 INSERT INTO gear_calling_dev.stock_moves
 (sku_id,order_id,order_line_id,actor_id,kind,before_qty,delta,after_qty,
  reason,request_key,source_ref,reason_code,expected_version)
 VALUES(s,o,l,a,k,qty,d,qty+d,detail,req,src,rc,current_ver);
 SET move_id=LAST_INSERT_ID();
END$$

CREATE DEFINER='movement_owner'@'localhost' PROCEDURE stock_change(
 IN p_session VARBINARY(128), IN p_kind VARCHAR(16), IN p_sku BIGINT UNSIGNED,
 IN p_order BIGINT UNSIGNED, IN p_line BIGINT UNSIGNED, IN p_quantity VARCHAR(64),
 IN p_version BIGINT UNSIGNED, IN p_key VARCHAR(128), IN p_ref VARCHAR(150),
 IN p_code VARCHAR(48), IN p_note VARCHAR(300))
MODIFIES SQL DATA SQL SECURITY DEFINER
BEGIN
 IF @@session.autocommit<>1 THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='AUTOCOMMIT_REQUIRED'; END IF;
 -- Reject a nested transaction before a rollback handler could touch caller state.
 SET TRANSACTION ISOLATION LEVEL READ COMMITTED;
 change_op: BEGIN
 DECLARE v_actor BIGINT UNSIGNED DEFAULT NULL;
 DECLARE v_bound BIGINT UNSIGNED DEFAULT NULL;
 DECLARE v_expiry DATETIME(6);
 DECLARE v_hash BINARY(32);
 DECLARE v_login VARCHAR(16);
 DECLARE v_allow INT DEFAULT 0;
 DECLARE v_permission VARCHAR(64);
 DECLARE v_state VARCHAR(20) DEFAULT NULL;
 DECLARE v_balance BIGINT UNSIGNED DEFAULT NULL;
 DECLARE v_id BIGINT UNSIGNED;
 DECLARE v_delta BIGINT;
 DECLARE v_same INT DEFAULT 0;
 DECLARE v_duplicate INT DEFAULT 0;
 DECLARE v_message TEXT;
 DECLARE EXIT HANDLER FOR SQLSTATE '45000'
 BEGIN
   GET DIAGNOSTICS CONDITION 1 v_message=MESSAGE_TEXT;
   ROLLBACK;
   IF v_message IN ('STOCK_RANGE','STALE_VERSION','MISSING_SKU','RETURN_LIMIT_OR_SOURCE') THEN
     SELECT v_message;
   ELSE RESIGNAL;
   END IF;
 END;
 DECLARE EXIT HANDLER FOR SQLEXCEPTION BEGIN ROLLBACK; RESIGNAL; END;
 START TRANSACTION;
 SET p_kind=UPPER(TRIM(p_kind)),p_code=UPPER(TRIM(p_code)),p_key=TRIM(p_key),p_ref=TRIM(p_ref),p_note=TRIM(p_note);
 SET v_permission=CASE BINARY p_kind WHEN 'ADJUST' THEN 'inventory.adjust' WHEN 'RETURN' THEN 'inventory.return' ELSE NULL END;
 IF v_permission IS NULL OR COALESCE(OCTET_LENGTH(p_session),0)<>32 THEN
   ROLLBACK; SELECT 'DENIED'; LEAVE change_op;
 END IF;
 SET v_hash=UNHEX(SHA2(p_session,256));
 SELECT account_id INTO v_actor FROM gear_calling_dev.sessions WHERE token_hash=v_hash LIMIT 1;
 IF v_actor IS NULL THEN ROLLBACK; SELECT 'DENIED'; LEAVE change_op; END IF;
 SELECT IF(email_verified_at IS NULL,'LOCKED',status) INTO v_login FROM gear_calling_dev.accounts WHERE id=v_actor FOR SHARE;
 SELECT account_id,expires_at INTO v_bound,v_expiry FROM gear_calling_dev.sessions
 WHERE account_id=v_actor AND token_hash=v_hash AND revoked_at IS NULL
 AND created_at<=UTC_TIMESTAMP(6) AND expires_at>UTC_TIMESTAMP(6) FOR SHARE;
 IF v_bound IS NULL OR COALESCE(v_login,'LOCKED')<>'ACTIVE' THEN
   ROLLBACK; SELECT 'DENIED'; LEAVE change_op;
 END IF;
 SELECT 1 INTO v_allow
 FROM gear_calling_dev.account_roles ar
 JOIN gear_calling_dev.roles r ON r.id=ar.role_id
 JOIN gear_calling_dev.permissions p ON p.code=v_permission
 LEFT JOIN gear_calling_dev.role_permissions rp ON rp.role_id=r.id AND rp.permission_id=p.id
 LEFT JOIN gear_calling_dev.account_permissions ap ON ap.account_id=ar.account_id AND ap.permission_id=p.id
 WHERE ar.account_id=v_actor AND r.code IN ('ADMIN','STAFF')
   AND COALESCE(ap.effect,IF(r.code='ADMIN' AND rp.permission_id IS NOT NULL,'ALLOW','DENY'))='ALLOW'
 LIMIT 1 FOR SHARE;
 IF v_allow<>1 THEN ROLLBACK; SELECT 'DENIED'; LEAVE change_op; END IF;
 IF COALESCE(p_sku,0)=0 OR COALESCE(p_version,0)=0 OR p_quantity IS NULL
   OR NOT REGEXP_LIKE(p_quantity,'^-?[0-9]{1,10}$') OR REGEXP_LIKE(p_quantity,'[[:cntrl:]]')
   OR COALESCE(OCTET_LENGTH(p_key),0) NOT BETWEEN 1 AND 60
   OR COALESCE(OCTET_LENGTH(p_ref),0) NOT BETWEEN 1 AND 90
   OR COALESCE(CHAR_LENGTH(p_note),0) NOT BETWEEN 1 AND 255
   OR NOT REGEXP_LIKE(p_note,'[^[:space:]]') OR NOT REGEXP_LIKE(p_key,'[^[:space:]]')
   OR NOT REGEXP_LIKE(p_ref,'[^[:space:]]') OR REGEXP_LIKE(CONCAT(p_key,p_ref),'[[:cntrl:]]')
   OR p_code IS NULL
   OR (p_kind='ADJUST' AND (p_order IS NOT NULL OR p_line IS NOT NULL OR BINARY p_code NOT IN
       ('DAMAGED','LOST','EXPIRED','STOCKTAKE','DATA_CORRECTION','OTHER')))
   OR (p_kind='RETURN' AND (COALESCE(p_order,0)=0 OR COALESCE(p_line,0)=0 OR BINARY p_code<>'CUSTOMER_RETURN'))
 THEN ROLLBACK; SELECT 'INVALID'; LEAVE change_op; END IF;
 SET v_delta=CAST(p_quantity AS SIGNED);
 IF v_delta=0 OR v_delta NOT BETWEEN -4294967295 AND 4294967295 OR (p_kind='RETURN' AND v_delta<0) THEN
   ROLLBACK; SELECT 'INVALID'; LEAVE change_op;
 END IF;
 SET p_key=CONCAT('C/',p_key), p_ref=CONCAT('DOC/',p_ref);
 -- Shared order lock allows two returns but excludes a concurrent cancellation.
 IF p_kind='RETURN' THEN
   SELECT state INTO v_state FROM gear_calling_dev.orders WHERE id=p_order FOR SHARE;
 END IF;
 SELECT on_hand INTO v_balance FROM gear_calling_dev.inventory WHERE sku_id=p_sku FOR UPDATE;
 -- UTC_TIMESTAMP is fixed during a CALL. Check wall clock again after the lock wait.
 IF v_expiry<=TIMESTAMPADD(SECOND,TIMESTAMPDIFF(SECOND,NOW(),UTC_TIMESTAMP()),SYSDATE(6)) THEN
   ROLLBACK; SELECT 'DENIED'; LEAVE change_op;
 END IF;
 -- Recheck after locking the row and after a competing key on a different SKU.
 resolve_move: LOOP
   SELECT MAX(id),COALESCE(MAX(sku_id=p_sku AND (order_id<=>p_order) AND (order_line_id<=>p_line)
    AND delta=v_delta AND expected_version=p_version AND source_ref=BINARY p_ref
    AND reason_code=BINARY p_code AND BINARY reason=BINARY p_note),0)
   INTO v_id,v_same FROM gear_calling_dev.stock_moves
   WHERE actor_id=v_actor AND kind=p_kind AND request_key=BINARY p_key;
   IF v_id IS NOT NULL THEN
     ROLLBACK; SELECT IF(v_same,CONCAT('REPLAY/',v_id),'REQUEST_CONFLICT'); LEAVE change_op;
   END IF;
   IF v_duplicate=1 THEN
     IF EXISTS(SELECT 1 FROM gear_calling_dev.stock_moves WHERE kind=p_kind AND source_ref=BINARY p_ref) THEN
       ROLLBACK; SELECT 'DUPLICATE_SOURCE'; LEAVE change_op;
     END IF;
     SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='UNCLASSIFIED_DUPLICATE';
   END IF;
   IF p_kind='RETURN' AND (v_state IS NULL OR v_state='CANCELLED') THEN
      ROLLBACK; SELECT 'ORDER_CLOSED'; LEAVE change_op;
   END IF;
   IF v_balance IS NULL THEN ROLLBACK; SELECT 'MISSING_SKU'; LEAVE change_op; END IF;
   BEGIN
     DECLARE CONTINUE HANDLER FOR 1062 SET v_duplicate=1;
     CALL gear_service.post_move(v_actor,p_kind,p_sku,p_order,p_line,v_delta,p_version,
       p_key,p_ref,p_code,p_note,v_id);
   END;
   IF v_duplicate=0 THEN LEAVE resolve_move; END IF;
 END LOOP;
 COMMIT;
 SELECT CONCAT('CREATED/',v_id);
 END change_op;
END$$
DELIMITER ;
