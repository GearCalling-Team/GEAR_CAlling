-- Ephemeral source only, after E3 and export. Never apply directly to Dev.
USE gear_service;
CREATE USER 'e4_owner'@'localhost' ACCOUNT LOCK;
GRANT SELECT, INSERT, UPDATE(amount,valid_from,valid_until,revision) ON gear_calling_dev.coupons TO 'e4_owner'@'localhost';
GRANT SELECT(account_id,role_id) ON gear_calling_dev.account_roles TO 'e4_owner'@'localhost';
GRANT SELECT(id,code) ON gear_calling_dev.roles TO 'e4_owner'@'localhost';
GRANT INSERT(actor_id,action_code,resource_key,before_data,after_data) ON gear_calling_dev.audit_events TO 'e4_owner'@'localhost';
GRANT EXECUTE ON PROCEDURE gear_service.party_actor TO 'e4_owner'@'localhost';
DELIMITER $$
CREATE DEFINER='e4_owner'@'localhost' PROCEDURE coupon_save(
 IN p_session VARBINARY(128), IN p_code TEXT, IN p_rev BIGINT,
 IN p_vnd TEXT, IN p_start DATETIME(6), IN p_end DATETIME(6))
MODIFIES SQL DATA SQL SECURITY DEFINER
BEGIN
 DECLARE a,admin_id,cid,rev BIGINT UNSIGNED;
 DECLARE expiry DATETIME(6);
 DECLARE old_data JSON;
 IF @@session.autocommit<>1 THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='AUTOCOMMIT_REQUIRED'; END IF;
 SET TRANSACTION ISOLATION LEVEL READ COMMITTED;
 tx: BEGIN
 DECLARE EXIT HANDLER FOR SQLEXCEPTION BEGIN ROLLBACK; RESIGNAL; END;
 START TRANSACTION;
 CALL gear_service.party_actor(p_session,a,expiry);
 SELECT ar.account_id INTO admin_id FROM gear_calling_dev.account_roles ar JOIN gear_calling_dev.roles r ON r.id=ar.role_id
 WHERE ar.account_id=a AND r.code='ADMIN' FOR SHARE;
 IF admin_id IS NULL OR expiry IS NULL THEN ROLLBACK; SELECT 'DENIED'; LEAVE tx; END IF;
 SET p_code=TRIM(p_code);
 IF p_code IS NULL OR CHAR_LENGTH(p_code) NOT BETWEEN 1 AND 40 OR REGEXP_LIKE(p_code,'[^A-Za-z0-9_-]','c')
 OR p_vnd IS NULL OR CHAR_LENGTH(p_vnd) NOT BETWEEN 1 AND 18 OR LEFT(p_vnd,1)='0' OR REGEXP_LIKE(p_vnd,'[^0-9]')
 OR p_rev IS NULL OR p_rev<0 OR p_start IS NULL OR p_end IS NULL OR p_start>=p_end THEN
 ROLLBACK; SELECT 'INVALID'; LEAVE tx; END IF;
 SET p_code=UPPER(p_code);
 IF p_rev=0 THEN
   BEGIN
    DECLARE EXIT HANDLER FOR 1062 BEGIN ROLLBACK; SET cid=NULL; END;
    INSERT INTO gear_calling_dev.coupons(code,amount,valid_from,valid_until) VALUES(p_code,CAST(p_vnd AS UNSIGNED),p_start,p_end);
    SET cid=LAST_INSERT_ID();
   END;
   IF cid IS NULL THEN SELECT 'DUPLICATE_CODE'; LEAVE tx; END IF;
 ELSE
   SELECT id,revision,JSON_OBJECT('amount',CAST(amount AS UNSIGNED),'start',valid_from,'end',valid_until,'revision',revision) INTO cid,rev,old_data
   FROM gear_calling_dev.coupons WHERE code=p_code FOR UPDATE;
   IF cid IS NULL THEN ROLLBACK; SELECT 'NOT_FOUND'; LEAVE tx; END IF;
   IF rev<>p_rev THEN ROLLBACK; SELECT 'STALE_VERSION'; LEAVE tx; END IF;
   UPDATE gear_calling_dev.coupons SET amount=CAST(p_vnd AS UNSIGNED),valid_from=p_start,valid_until=p_end,revision=revision+1 WHERE id=cid AND revision=p_rev;
   IF ROW_COUNT()<>1 THEN ROLLBACK; SELECT 'STALE_VERSION'; LEAVE tx; END IF;
 END IF;
 INSERT INTO gear_calling_dev.audit_events(actor_id,action_code,resource_key,before_data,after_data)
 VALUES(a,'COUPON_SAVE',CONCAT('coupons/',cid),old_data,JSON_OBJECT('amount',CAST(p_vnd AS UNSIGNED),'code',p_code,'start',p_start,'end',p_end,'revision',p_rev+1));
 IF expiry<=TIMESTAMPADD(SECOND,TIMESTAMPDIFF(SECOND,NOW(),UTC_TIMESTAMP()),SYSDATE(6)) THEN ROLLBACK; SELECT 'DENIED'; LEAVE tx; END IF;
 COMMIT;
 SELECT CONCAT('SAVED/',p_rev+1);
 END tx;
END$$
DELIMITER ;
GRANT EXECUTE ON PROCEDURE gear_service.coupon_save TO 'e4_owner'@'localhost';
GRANT EXECUTE ON PROCEDURE gear_service.coupon_save TO 'e4_api'@'%';
