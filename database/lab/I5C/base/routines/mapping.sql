-- LAB only, installed on tmpfs after clean export
USE gear_service;
CREATE TABLE source_candidates (
 source_name VARCHAR(48) NOT NULL,external_id VARCHAR(96) NOT NULL,
 expected_sku BIGINT UNSIGNED NOT NULL, eligible TINYINT NOT NULL, expected_usd DECIMAL(19,4) NOT NULL,
 PRIMARY KEY(source_name,external_id)
) ENGINE=InnoDB;
CREATE USER 'e6_owner'@'localhost' ACCOUNT LOCK;
GRANT SELECT ON gear_service.source_candidates TO 'e6_owner'@'localhost';
GRANT SELECT(id,code) ON gear_calling_dev.skus TO 'e6_owner'@'localhost';
GRANT SELECT,INSERT(source_name,external_id,raw_price,currency),UPDATE(state,sku_id,reviewer_id,reviewed_at) ON gear_calling_dev.source_map TO 'e6_owner'@'localhost';
GRANT SELECT(account_id,role_id) ON gear_calling_dev.account_roles TO 'e6_owner'@'localhost';
GRANT SELECT(id,code) ON gear_calling_dev.roles TO 'e6_owner'@'localhost';
GRANT INSERT(actor_id,action_code,resource_key,before_data,after_data) ON gear_calling_dev.audit_events TO 'e6_owner'@'localhost';
GRANT EXECUTE ON PROCEDURE gear_service.party_actor TO 'e6_owner'@'localhost';
DELIMITER $$
CREATE DEFINER='e6_owner'@'localhost' PROCEDURE source_map_save(
 p_session VARBINARY(128),p_action TEXT,p_source TEXT,p_ext TEXT,p_price TEXT,p_ccy TEXT,p_code TEXT)
MODIFIES SQL DATA SQL SECURITY DEFINER
BEGIN
 DECLARE a,admin_id,cid,rev BIGINT UNSIGNED;
 DECLARE expiry DATETIME(6);
 DECLARE prev_state VARCHAR(12);
 DECLARE old_price DECIMAL(19,4);
 DECLARE old_ccy VARCHAR(3);
 DECLARE permitted,dup_key INT DEFAULT 0;
 DECLARE old_sku,expected_id BIGINT UNSIGNED;
 DECLARE next_state VARCHAR(12);
 IF @@session.autocommit<>1 THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='AUTOCOMMIT_REQUIRED'; END IF;
 SET TRANSACTION ISOLATION LEVEL READ COMMITTED;
 tx: BEGIN
 DECLARE EXIT HANDLER FOR SQLEXCEPTION BEGIN ROLLBACK; RESIGNAL; END;
 START TRANSACTION;
 CALL gear_service.party_actor(p_session,a,expiry);
 SELECT ar.account_id INTO admin_id FROM gear_calling_dev.account_roles ar JOIN gear_calling_dev.roles r ON r.id=ar.role_id
 WHERE ar.account_id=a AND r.code='ADMIN' FOR SHARE;
 IF admin_id IS NULL OR expiry IS NULL THEN ROLLBACK; SELECT 'DENIED'; LEAVE tx; END IF;
 SET p_source=UPPER(TRIM(p_source)),p_action=UPPER(TRIM(p_action)),p_ccy=UPPER(TRIM(p_ccy));
 IF p_action IS NULL OR BINARY p_action NOT IN ('SUBMIT','MATCH','REJECT')
 OR p_source IS NULL OR BINARY p_source NOT IN ('PC_PICKER','E6_DEMO')
 OR p_ext IS NULL OR CHAR_LENGTH(p_ext) NOT BETWEEN 1 AND 96 OR REGEXP_LIKE(p_ext,'[^0-9]')
 OR p_price IS NULL OR CHAR_LENGTH(p_price)>20 OR REGEXP_LIKE(p_price,'[^0-9.]')
 OR NOT REGEXP_LIKE(p_price,'^(0|[1-9][0-9]{0,14})([.][0-9]{1,4})?$')
 OR p_ccy IS NULL OR BINARY p_ccy NOT IN ('USD','VND') OR (p_source='PC_PICKER' AND p_ccy<>'USD')
 OR (p_ccy='VND' AND LOCATE('.',p_price)>0)
 OR (p_action='MATCH' AND (p_code IS NULL OR CHAR_LENGTH(p_code) NOT BETWEEN 1 AND 96))
 OR (p_action<>'MATCH' AND p_code IS NOT NULL)
 THEN ROLLBACK; SELECT 'INVALID'; LEAVE tx; END IF;
 IF CAST(p_price AS DECIMAL(19,4))<=0 THEN ROLLBACK; SELECT 'INVALID'; LEAVE tx; END IF;
 IF p_action='SUBMIT' AND p_source='PC_PICKER' AND NOT EXISTS(
   SELECT 1 FROM gear_service.source_candidates WHERE source_name=p_source AND external_id=p_ext AND expected_usd=CAST(p_price AS DECIMAL(19,4))
 ) THEN ROLLBACK; SELECT 'CONFLICT'; LEAVE tx; END IF;
 IF p_action='SUBMIT' THEN
   BEGIN
     DECLARE CONTINUE HANDLER FOR 1062 SET dup_key=1;
     INSERT INTO gear_calling_dev.source_map(source_name,external_id,raw_price,currency)
     VALUES(p_source,p_ext,p_price,p_ccy);
   END;
 END IF;
 SELECT state,raw_price,currency,sku_id INTO prev_state,old_price,old_ccy,old_sku
 FROM gear_calling_dev.source_map WHERE source_name=p_source AND external_id=p_ext FOR UPDATE;
 IF prev_state IS NULL THEN ROLLBACK; SELECT 'NOT_FOUND'; LEAVE tx; END IF;
 IF NOT(old_price<=>CAST(p_price AS DECIMAL(19,4))) OR NOT(old_ccy<=>p_ccy) THEN ROLLBACK; SELECT 'CONFLICT'; LEAVE tx; END IF;
 IF p_action='SUBMIT' THEN
   IF dup_key=1 THEN ROLLBACK; SELECT 'REPLAY'; LEAVE tx; END IF;
   SET next_state='PENDING';
 ELSE
   IF p_action='MATCH' THEN
     SELECT id INTO cid FROM gear_calling_dev.skus WHERE code=p_code AND BINARY code=BINARY p_code FOR SHARE;
     IF cid IS NULL THEN ROLLBACK; SELECT 'UNKNOWN_SKU'; LEAVE tx; END IF;
   END IF;
   SET next_state=IF(p_action='MATCH','MATCHED','REJECTED');
   IF prev_state<>'PENDING' THEN
     ROLLBACK;
     SELECT IF(prev_state=next_state AND (old_sku<=>cid),'REPLAY','CLOSED');
     LEAVE tx;
   END IF;
   IF p_action='MATCH' THEN
     SELECT expected_sku,eligible INTO expected_id,permitted FROM gear_service.source_candidates
      WHERE source_name=p_source AND external_id=p_ext FOR SHARE;
     IF expected_id IS NULL OR permitted<>1 THEN ROLLBACK; SELECT 'REVIEW_REQUIRED'; LEAVE tx; END IF;
     IF cid<>expected_id THEN ROLLBACK; SELECT 'SKU_CONFLICT'; LEAVE tx; END IF;
   END IF;
   UPDATE gear_calling_dev.source_map SET state=next_state,sku_id=cid,reviewer_id=a,reviewed_at=UTC_TIMESTAMP(6)
   WHERE source_name=p_source AND external_id=p_ext AND state='PENDING';
   IF ROW_COUNT()<>1 THEN ROLLBACK; SELECT 'CONFLICT'; LEAVE tx; END IF;
 END IF;
 INSERT INTO gear_calling_dev.audit_events(actor_id,action_code,resource_key,before_data,after_data)
 VALUES(a,'SOURCE_REVIEW',CONCAT(p_source,'/',p_ext),IF(p_action='SUBMIT',NULL,JSON_OBJECT('state',prev_state)),
 JSON_OBJECT('state',next_state,'sku',cid,'raw',CAST(old_price AS CHAR),'currency',old_ccy));
 IF expiry<=TIMESTAMPADD(SECOND,TIMESTAMPDIFF(SECOND,NOW(),UTC_TIMESTAMP()),SYSDATE(6)) THEN ROLLBACK; SELECT 'DENIED'; LEAVE tx; END IF;
 COMMIT;
 SELECT next_state;
 END tx;
END$$
DELIMITER ;
GRANT EXECUTE ON PROCEDURE gear_service.source_map_save TO 'e6_owner'@'localhost';
GRANT EXECUTE ON PROCEDURE gear_service.source_map_save TO 'e6_api'@'%';
