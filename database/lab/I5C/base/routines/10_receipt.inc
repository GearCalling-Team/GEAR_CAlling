-- Disposable lab only. Requires the upgraded 43-table profile.
CREATE DATABASE gear_service CHARACTER SET utf8mb4 COLLATE utf8mb4_0900_ai_ci;
USE gear_service;
DELIMITER $$
CREATE DEFINER='receipt_owner'@'localhost' PROCEDURE receive_stock(
 IN p_session VARBINARY(128),
 IN p_sku BIGINT UNSIGNED, IN p_req VARCHAR(128),
 IN p_source VARCHAR(100), IN p_doc VARCHAR(150), IN p_line VARCHAR(80),
 IN p_quantity VARCHAR(64), IN p_note VARCHAR(300))
MODIFIES SQL DATA
SQL SECURITY DEFINER
BEGIN
 -- The caller must not have an active transaction. MySQL rejects SET TRANSACTION
 -- in that case, before START TRANSACTION or our own rollback handler can run.
 IF @@session.autocommit<>1 THEN
   SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='AUTOCOMMIT_REQUIRED';
 END IF;
 SET TRANSACTION ISOLATION LEVEL READ COMMITTED;
 receipt: BEGIN
 DECLARE v_hash BINARY(32);
 DECLARE v_bound BIGINT UNSIGNED DEFAULT NULL;
 DECLARE p_qty BIGINT;
 DECLARE p_actor BIGINT UNSIGNED;
 DECLARE v_expiry DATETIME(6);
 DECLARE v_physical BIGINT UNSIGNED DEFAULT NULL;
 DECLARE v_allowed INT DEFAULT 0;
 DECLARE v_old BIGINT DEFAULT NULL;
 DECLARE v_ver BIGINT UNSIGNED;
 DECLARE v_status VARCHAR(16) DEFAULT NULL;
 DECLARE v_seen INT DEFAULT 0;
 DECLARE v_match INT DEFAULT 0;
 DECLARE v_id BIGINT UNSIGNED;
 DECLARE v_duplicate BOOLEAN DEFAULT FALSE;
 DECLARE EXIT HANDLER FOR SQLEXCEPTION
 BEGIN
   ROLLBACK;
   RESIGNAL;
 END;
 IF COALESCE(OCTET_LENGTH(p_session),0)<>32 THEN SELECT 'DENIED'; LEAVE receipt; END IF;
 SET v_hash=UNHEX(SHA2(p_session,256));
 START TRANSACTION;
 -- Initial lookup finds the account. Lock the account before the session
 -- so the order agrees with account locking and session revocation.
 SELECT account_id INTO p_actor FROM gear_calling_dev.sessions
  WHERE token_hash=v_hash LIMIT 1;
 IF p_actor IS NULL THEN ROLLBACK; SELECT 'DENIED'; LEAVE receipt; END IF;
 SELECT IF(email_verified_at IS NULL,'LOCKED',status) INTO v_status FROM gear_calling_dev.accounts WHERE id=p_actor FOR SHARE;
 SELECT account_id,expires_at INTO v_bound,v_expiry FROM gear_calling_dev.sessions
  WHERE account_id=p_actor AND token_hash=v_hash AND revoked_at IS NULL
    AND created_at<=UTC_TIMESTAMP(6) AND expires_at>UTC_TIMESTAMP(6) FOR SHARE;
 IF v_bound IS NULL OR COALESCE(v_status,'LOCKED')<>'ACTIVE' THEN
   ROLLBACK; SELECT 'DENIED'; LEAVE receipt;
 END IF;
 SELECT 1 INTO v_allowed
 FROM gear_calling_dev.account_roles ar
 JOIN gear_calling_dev.roles r ON ar.role_id=r.id
 JOIN gear_calling_dev.permissions p ON p.code='inventory.receive'
 LEFT JOIN gear_calling_dev.role_permissions rp ON rp.role_id=r.id AND rp.permission_id=p.id
 LEFT JOIN gear_calling_dev.account_permissions ap ON ap.account_id=ar.account_id AND ap.permission_id=p.id
 WHERE ar.account_id=p_actor AND r.code IN ('ADMIN','STAFF')
   AND COALESCE(ap.effect,IF(r.code='ADMIN' AND rp.permission_id IS NOT NULL,'ALLOW','DENY'))='ALLOW' LIMIT 1 FOR SHARE;
 IF v_allowed=0 THEN
   ROLLBACK;
   SELECT 'DENIED';
   LEAVE receipt;
 END IF;
 IF p_quantity IS NULL OR OCTET_LENGTH(p_quantity) NOT BETWEEN 1 AND 10
    OR REGEXP_LIKE(p_quantity,'[^0-9]') THEN
   ROLLBACK; SELECT 'INVALID'; LEAVE receipt;
 END IF;
 SET p_qty=CAST(p_quantity AS UNSIGNED);
 SET p_req=TRIM(p_req),p_source=UPPER(TRIM(p_source)),p_doc=TRIM(p_doc),p_line=TRIM(p_line),p_note=TRIM(p_note);
 IF COALESCE(p_qty,0) NOT BETWEEN 1 AND 2147483647 OR COALESCE(p_sku,0)=0
   OR COALESCE(OCTET_LENGTH(p_req),0) NOT BETWEEN 1 AND 64
   OR COALESCE(OCTET_LENGTH(p_source),0) NOT BETWEEN 1 AND 48
   OR COALESCE(OCTET_LENGTH(p_doc),0) NOT BETWEEN 1 AND 96
   OR COALESCE(OCTET_LENGTH(p_line),0) NOT BETWEEN 1 AND 48
   OR COALESCE(CHAR_LENGTH(p_note),0) NOT BETWEEN 1 AND 255
   OR NOT REGEXP_LIKE(p_req,'[^[:space:]]')
   OR NOT REGEXP_LIKE(p_source,'[^[:space:]]')
   OR NOT REGEXP_LIKE(p_doc,'[^[:space:]]')
   OR NOT REGEXP_LIKE(p_line,'[^[:space:]]')
   OR NOT REGEXP_LIKE(p_note,'[^[:space:]]')
   OR REGEXP_LIKE(CONCAT(p_req,p_source,p_doc,p_line),'[[:cntrl:]]') THEN
   ROLLBACK;
   SELECT 'INVALID';
   LEAVE receipt;
 END IF;
 -- 17.9.4N. Lock the SKU and product kind before touching inventory.
 -- Receiving physical goods does not approve the SKU for sale.
 SELECT s.id INTO v_physical FROM gear_calling_dev.skus s
 JOIN gear_calling_dev.products p ON p.id=s.product_id
 WHERE s.id=p_sku AND p.kind IN ('GEAR','FOOD') FOR SHARE;
 IF v_physical IS NULL THEN ROLLBACK; SELECT 'INVALID'; LEAVE receipt; END IF;
 SELECT on_hand,version INTO v_old,v_ver FROM gear_calling_dev.inventory WHERE sku_id=p_sku FOR UPDATE;
 IF v_old IS NULL THEN
   -- Defaults on_hand=0 and version=1. The loser of a simultaneous first
   -- receipt must retain the winner's values and read the row again.
   INSERT INTO gear_calling_dev.inventory(sku_id) VALUES(p_sku)
   ON DUPLICATE KEY UPDATE version=version;
   SELECT on_hand,version INTO v_old,v_ver FROM gear_calling_dev.inventory WHERE sku_id=p_sku FOR UPDATE;
 END IF;
 IF v_expiry IS NULL OR v_expiry<=TIMESTAMPADD(SECOND,TIMESTAMPDIFF(SECOND,NOW(),UTC_TIMESTAMP()),SYSDATE(6)) THEN
   ROLLBACK; SELECT 'DENIED'; LEAVE receipt;
 END IF;
 SELECT COUNT(*),COALESCE(SUM(sku_id=p_sku AND source_code=BINARY p_source AND document_ref=BINARY p_doc
   AND document_line=BINARY p_line AND delta=p_qty AND BINARY reason=BINARY p_note),0),MAX(id)
 INTO v_seen,v_match,v_id FROM gear_calling_dev.stock_moves
 WHERE actor_id=p_actor AND kind='RECEIPT' AND request_key=BINARY p_req;
 IF v_seen>0 THEN
   ROLLBACK;
   SELECT IF(v_match=1,CONCAT('REPLAY/',v_id),'REQUEST_CONFLICT');
   LEAVE receipt;
 END IF;
 IF v_old IS NULL OR v_old+p_qty>4294967295 THEN
   ROLLBACK;
   SELECT 'INVALID';
   LEAVE receipt;
 END IF;
 -- Recheck the winning request under READ COMMITTED after a unique-key conflict.
 BEGIN
   DECLARE CONTINUE HANDLER FOR 1062 SET v_duplicate=TRUE;
   INSERT INTO gear_calling_dev.stock_moves
    (sku_id,actor_id,kind,before_qty,delta,after_qty,reason,request_key,source_code,document_ref,document_line,receipt_version_after)
   VALUES(p_sku,p_actor,'RECEIPT',v_old,p_qty,v_old+p_qty,p_note,p_req,p_source,p_doc,p_line,v_ver+1);
 END;
 IF v_duplicate THEN
 SELECT COUNT(*),COALESCE(SUM(sku_id=p_sku AND source_code=BINARY p_source AND document_ref=BINARY p_doc
   AND document_line=BINARY p_line AND delta=p_qty AND BINARY reason=BINARY p_note),0),MAX(id)
 INTO v_seen,v_match,v_id FROM gear_calling_dev.stock_moves
 WHERE actor_id=p_actor AND kind='RECEIPT' AND request_key=BINARY p_req;
 IF v_seen>0 THEN
   ROLLBACK;
   SELECT IF(v_match=1,CONCAT('REPLAY/',v_id),'REQUEST_CONFLICT');
   LEAVE receipt;
 END IF;
   ROLLBACK;
   IF EXISTS (SELECT 1 FROM gear_calling_dev.stock_moves WHERE source_code=BINARY p_source
     AND document_ref=BINARY p_doc AND document_line=BINARY p_line) THEN
     SELECT 'DUPLICATE_DOCUMENT';
     LEAVE receipt;
   END IF;
   SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='UNCLASSIFIED_DUPLICATE';
 END IF;
 SET v_id=LAST_INSERT_ID();
 UPDATE gear_calling_dev.inventory SET on_hand=v_old+p_qty,version=v_ver+1 WHERE sku_id=p_sku AND version=v_ver;
 IF ROW_COUNT()<>1 THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='INVENTORY_CHANGED'; END IF;
 INSERT INTO gear_calling_dev.audit_events(actor_id,action_code,resource_key,before_data,after_data)
 VALUES(p_actor,'STOCK_RECEIVE',CONCAT('stock_moves/',v_id),JSON_OBJECT('onHand',v_old,'version',v_ver),
    JSON_OBJECT('onHand',v_old+p_qty,'version',v_ver+1,'sku',p_sku,'quantity',p_qty));
 IF v_expiry IS NULL OR v_expiry<=TIMESTAMPADD(SECOND,TIMESTAMPDIFF(SECOND,NOW(),UTC_TIMESTAMP()),SYSDATE(6)) THEN
   ROLLBACK; SELECT 'DENIED'; LEAVE receipt;
 END IF;
 COMMIT;
 SELECT CONCAT('CREATED/',v_id);
END receipt;
END$$
DELIMITER ;
