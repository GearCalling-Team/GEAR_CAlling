-- Only in disposable source after clean export
USE gear_service;
CREATE USER 'e5_owner'@'localhost' ACCOUNT LOCK;
GRANT SELECT,INSERT,UPDATE(name,website_url,revision) ON gear_calling_dev.retailers TO 'e5_owner'@'localhost';
GRANT SELECT,INSERT,UPDATE(amount,product_url,verified_by,revision) ON gear_calling_dev.offers TO 'e5_owner'@'localhost';
GRANT SELECT(id,status) ON gear_calling_dev.skus TO 'e5_owner'@'localhost';
GRANT SELECT(account_id,role_id) ON gear_calling_dev.account_roles TO 'e5_owner'@'localhost';
GRANT SELECT(id,code) ON gear_calling_dev.roles TO 'e5_owner'@'localhost';
GRANT INSERT(actor_id,action_code,resource_key,before_data,after_data) ON gear_calling_dev.audit_events TO 'e5_owner'@'localhost';
GRANT EXECUTE ON PROCEDURE gear_service.party_actor TO 'e5_owner'@'localhost';
DELIMITER $$
CREATE DEFINER='e5_owner'@'localhost' PROCEDURE retailer_save(p_session VARBINARY(128), p_rev BIGINT, p_id BIGINT, p_name TEXT, p_url TEXT)
MODIFIES SQL DATA SQL SECURITY DEFINER
BEGIN
 DECLARE a,admin_id,cid,rev BIGINT UNSIGNED;
 DECLARE parent_id,live_id BIGINT UNSIGNED;
 DECLARE prev_ccy VARCHAR(3);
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
 IF p_rev IS NULL OR p_rev<0 OR p_url IS NULL OR CHAR_LENGTH(p_url)>700 OR NOT REGEXP_LIKE(p_url,'^https://[A-Za-z0-9.-]+[.][A-Za-z]{2,}(/[^[:space:]]*)?$','c') THEN ROLLBACK; SELECT 'INVALID'; LEAVE tx; END IF;
 BEGIN
 DECLARE EXIT HANDLER FOR 1062 BEGIN ROLLBACK; SET cid=NULL; END;

 SET p_name=TRIM(p_name);
 IF p_name IS NULL OR CHAR_LENGTH(p_name) NOT BETWEEN 1 AND 150 OR REGEXP_LIKE(p_name,'[[:cntrl:]]')
 OR p_id IS NULL OR p_id<0 OR (p_id=0)<>(p_rev=0) THEN ROLLBACK; SELECT 'INVALID'; LEAVE tx; END IF;
 IF p_rev=0 THEN
   INSERT INTO gear_calling_dev.retailers(name,website_url) VALUES(p_name,p_url);
   SET cid=LAST_INSERT_ID();
 ELSE
   SELECT id,revision,JSON_OBJECT('name',name,'url',website_url,'revision',revision) INTO cid,rev,old_data
    FROM gear_calling_dev.retailers WHERE id=p_id FOR UPDATE;
   IF cid IS NULL THEN ROLLBACK; SELECT 'NOT_FOUND'; LEAVE tx; END IF;
   IF rev<>p_rev THEN ROLLBACK; SELECT 'STALE_VERSION'; LEAVE tx; END IF;
   UPDATE gear_calling_dev.retailers SET name=p_name,website_url=p_url,revision=revision+1 WHERE id=cid;
 END IF;
 END;
 IF cid IS NULL THEN SELECT 'DUPLICATE'; LEAVE tx; END IF;
 INSERT INTO gear_calling_dev.audit_events(actor_id,action_code,resource_key,before_data,after_data)
 VALUES(a,'RETAILER_SAVE',CONCAT('retailers/',cid),old_data,JSON_OBJECT('name',p_name,'url',p_url,'revision',p_rev+1));
 IF expiry<=TIMESTAMPADD(SECOND,TIMESTAMPDIFF(SECOND,NOW(),UTC_TIMESTAMP()),SYSDATE(6)) THEN ROLLBACK; SELECT 'DENIED'; LEAVE tx; END IF;
 COMMIT;
 SELECT CONCAT('SAVED/',p_rev+1);
 END tx;
END$$
CREATE DEFINER='e5_owner'@'localhost' PROCEDURE offer_save(p_session VARBINARY(128), p_rev BIGINT, p_shop BIGINT, p_sku BIGINT, p_seen DATETIME(6), p_ccy TEXT, p_amount TEXT, p_url TEXT)
MODIFIES SQL DATA SQL SECURITY DEFINER
BEGIN
 DECLARE a,admin_id,cid,rev BIGINT UNSIGNED;
 DECLARE parent_id,live_id BIGINT UNSIGNED;
 DECLARE prev_ccy VARCHAR(3);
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
 IF p_rev IS NULL OR p_rev<0 OR p_url IS NULL OR CHAR_LENGTH(p_url)>700 OR NOT REGEXP_LIKE(p_url,'^https://[A-Za-z0-9.-]+[.][A-Za-z]{2,}(/[^[:space:]]*)?$','c') THEN ROLLBACK; SELECT 'INVALID'; LEAVE tx; END IF;
 BEGIN
 DECLARE EXIT HANDLER FOR 1062 BEGIN ROLLBACK; SET cid=NULL; END;

 SET p_ccy=UPPER(TRIM(p_ccy));
 IF p_shop IS NULL OR p_shop<1 OR p_sku IS NULL OR p_sku<1 OR p_seen IS NULL OR p_seen>UTC_TIMESTAMP(6)
 OR p_ccy IS NULL OR BINARY p_ccy NOT IN ('VND','USD') OR p_amount IS NULL
 OR REGEXP_LIKE(p_amount,'[^0-9.]') OR NOT REGEXP_LIKE(p_amount,'^(0|[1-9][0-9]{0,14})([.][0-9]{1,2})?$')
 OR (p_ccy='VND' AND LOCATE('.',p_amount)>0)
 THEN ROLLBACK; SELECT 'INVALID'; LEAVE tx; END IF;
 IF CAST(p_amount AS DECIMAL(19,4))<=0 THEN ROLLBACK; SELECT 'INVALID'; LEAVE tx; END IF;
 SELECT id INTO parent_id FROM gear_calling_dev.retailers WHERE id=p_shop FOR SHARE;
 SELECT id INTO live_id FROM gear_calling_dev.skus WHERE id=p_sku AND status='LIVE' FOR SHARE;
 IF parent_id IS NULL OR live_id IS NULL THEN ROLLBACK; SELECT 'UNAVAILABLE'; LEAVE tx; END IF;
 IF p_rev=0 THEN
   INSERT INTO gear_calling_dev.offers(sku_id,retailer_id,amount,currency,observed_at,product_url,verified_by)
    VALUES(p_sku,p_shop,p_amount,p_ccy,p_seen,p_url,a);
   SET cid=LAST_INSERT_ID();
 ELSE
   SELECT id,revision,currency,JSON_OBJECT('amount',CAST(CAST(amount AS DECIMAL(19,4)) AS CHAR),'currency',currency,'url',product_url,'revision',revision,'verifiedBy',verified_by)
    INTO cid,rev,prev_ccy,old_data FROM gear_calling_dev.offers
    WHERE retailer_id=p_shop AND sku_id=p_sku AND observed_at=p_seen FOR UPDATE;
   IF cid IS NULL THEN ROLLBACK; SELECT 'NOT_FOUND'; LEAVE tx; END IF;
   IF rev<>p_rev THEN ROLLBACK; SELECT 'STALE_VERSION'; LEAVE tx; END IF;
   IF NOT (prev_ccy<=>p_ccy) THEN ROLLBACK; SELECT 'CURRENCY_CONFLICT'; LEAVE tx; END IF;
   UPDATE gear_calling_dev.offers SET amount=p_amount,product_url=p_url,verified_by=a,revision=revision+1 WHERE id=cid;
 END IF;
 END;
 IF cid IS NULL THEN SELECT 'DUPLICATE'; LEAVE tx; END IF;
 INSERT INTO gear_calling_dev.audit_events(actor_id,action_code,resource_key,before_data,after_data)
 VALUES(a,'OFFER_SAVE',CONCAT('offers/',cid),old_data,JSON_OBJECT('amount',CAST(CAST(p_amount AS DECIMAL(19,4)) AS CHAR),'currency',p_ccy,'sku',p_sku,'retailer',p_shop,'observed',p_seen,'url',p_url,'revision',p_rev+1));
 IF expiry<=TIMESTAMPADD(SECOND,TIMESTAMPDIFF(SECOND,NOW(),UTC_TIMESTAMP()),SYSDATE(6)) THEN ROLLBACK; SELECT 'DENIED'; LEAVE tx; END IF;
 COMMIT;
 SELECT CONCAT('SAVED/',p_rev+1);
 END tx;
END$$
DELIMITER ;
GRANT EXECUTE ON PROCEDURE gear_service.retailer_save TO 'e5_owner'@'localhost';
GRANT EXECUTE ON PROCEDURE gear_service.retailer_save TO 'e5_api'@'%';
GRANT EXECUTE ON PROCEDURE gear_service.offer_save TO 'e5_owner'@'localhost';
GRANT EXECUTE ON PROCEDURE gear_service.offer_save TO 'e5_api'@'%';
