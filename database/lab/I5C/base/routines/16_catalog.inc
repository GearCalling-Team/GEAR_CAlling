-- Disposable MySQL 8.0.46 clones only. FR-CAT-001/005/006, physical items.
USE gear_service;
DELIMITER $$
CREATE DEFINER='catalog_owner'@'localhost' PROCEDURE catalog_draft(
 IN p_session VARBINARY(128), IN p_category BIGINT UNSIGNED, IN p_brand BIGINT UNSIGNED,
 IN p_kind VARCHAR(32), IN p_slug TEXT, IN p_name TEXT,
 IN p_code TEXT, IN p_variant TEXT, IN p_specs LONGTEXT)
MODIFIES SQL DATA SQL SECURITY DEFINER
BEGIN
 DECLARE v_product,v_sku,v_parent BIGINT UNSIGNED;
 DECLARE v_match,v_new,v_duplicate INT DEFAULT 0;
 IF @@session.autocommit<>1 THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='AUTOCOMMIT_REQUIRED'; END IF;
 SET TRANSACTION ISOLATION LEVEL READ COMMITTED;
 tx: BEGIN
 DECLARE v_actor,v_admin BIGINT UNSIGNED;
 DECLARE v_until DATETIME(6);
 DECLARE v_ok INT DEFAULT 0;
 DECLARE EXIT HANDLER FOR SQLEXCEPTION BEGIN ROLLBACK; RESIGNAL; END;
 START TRANSACTION;
 CALL gear_service.party_actor(p_session,v_actor,v_until);
 IF v_actor IS NULL THEN ROLLBACK; SELECT 'DENIED'; LEAVE tx; END IF;
 CALL gear_service.party_right(v_actor,'catalog.manage',v_ok);
 SELECT ar.account_id INTO v_admin FROM gear_calling_dev.account_roles ar
 JOIN gear_calling_dev.roles r ON r.id=ar.role_id
 WHERE ar.account_id=v_actor AND r.code='ADMIN' LIMIT 1 FOR SHARE;
 IF v_admin IS NULL OR COALESCE(v_ok,0)<>1 OR v_until IS NULL OR v_until<=TIMESTAMPADD(SECOND,TIMESTAMPDIFF(SECOND,NOW(),UTC_TIMESTAMP()),SYSDATE(6)) THEN
   ROLLBACK; SELECT 'DENIED'; LEAVE tx;
 END IF;
 SET p_kind=UPPER(TRIM(p_kind)), p_slug=LOWER(TRIM(p_slug)), p_code=UPPER(TRIM(p_code)),
     p_name=TRIM(p_name), p_variant=TRIM(p_variant);
 IF p_kind IS NULL OR BINARY p_kind NOT IN ('GEAR','FOOD')
    OR COALESCE(CHAR_LENGTH(p_slug),0) NOT BETWEEN 1 AND 255
    OR REGEXP_LIKE(p_slug,'[^a-z0-9-]','c') OR NOT REGEXP_LIKE(p_slug,'^[a-z0-9]+(-[a-z0-9]+)*$','c')
    OR COALESCE(CHAR_LENGTH(p_code),0) NOT BETWEEN 1 AND 96
    OR REGEXP_LIKE(p_code,'[^A-Z0-9._-]','c') OR NOT REGEXP_LIKE(p_code,'^[A-Z0-9]','c')
    OR COALESCE(CHAR_LENGTH(p_name),0) NOT BETWEEN 1 AND 255 OR NOT REGEXP_LIKE(p_name,'[^[:space:]]')
    OR COALESCE(CHAR_LENGTH(p_variant),0) NOT BETWEEN 1 AND 180 OR NOT REGEXP_LIKE(p_variant,'[^[:space:]]')
    OR COALESCE(OCTET_LENGTH(p_specs),0) NOT BETWEEN 2 AND 65535 OR JSON_VALID(p_specs)<>1 THEN
   ROLLBACK; SELECT 'INVALID'; LEAVE tx;
 END IF;
 IF JSON_TYPE(CAST(p_specs AS JSON))<>'OBJECT' THEN ROLLBACK; SELECT 'INVALID'; LEAVE tx; END IF;
 SELECT id INTO v_parent FROM gear_calling_dev.categories WHERE id=p_category FOR SHARE;
 IF v_parent IS NULL THEN ROLLBACK; SELECT 'INVALID'; LEAVE tx; END IF;
 IF p_brand IS NOT NULL THEN
   SET v_parent=NULL;
   SELECT id INTO v_parent FROM gear_calling_dev.brands WHERE id=p_brand FOR SHARE;
   IF v_parent IS NULL THEN ROLLBACK; SELECT 'INVALID'; LEAVE tx; END IF;
 END IF;
 SELECT id,(category_id=p_category AND (brand_id <=> p_brand) AND kind=p_kind
           AND BINARY name=BINARY p_name AND BINARY slug=BINARY p_slug)
 INTO v_product,v_match FROM gear_calling_dev.products WHERE slug=p_slug FOR SHARE;
 IF v_product IS NULL THEN
   BEGIN
     DECLARE EXIT HANDLER FOR 1062 SET v_duplicate=1;
     INSERT INTO gear_calling_dev.products(category_id,brand_id,name,slug,kind)
       VALUES(p_category,p_brand,p_name,p_slug,p_kind);
     SET v_product=LAST_INSERT_ID(),v_new=1;
   END;
   IF v_duplicate=1 THEN ROLLBACK; SELECT 'SLUG_CONFLICT'; LEAVE tx; END IF;
 ELSEIF v_match<>1 THEN
   ROLLBACK; SELECT 'SLUG_CONFLICT'; LEAVE tx;
 END IF;
 BEGIN
   DECLARE EXIT HANDLER FOR 1062 SET v_duplicate=1;
   INSERT INTO gear_calling_dev.skus(product_id,code,variant,specs)
     VALUES(v_product,p_code,p_variant,CAST(p_specs AS JSON));
   SET v_sku=LAST_INSERT_ID();
 END;
 IF v_duplicate=1 THEN ROLLBACK; SELECT 'DUPLICATE_SKU'; LEAVE tx; END IF;
 INSERT INTO gear_calling_dev.audit_events(actor_id,action_code,resource_key,before_data,after_data)
 VALUES(v_actor,'CAT_DRAFT',CONCAT('skus/',v_sku),NULL,
  JSON_OBJECT('product',v_product,'newProduct',v_new,'code',p_code,'status','DRAFT','version',1));
 IF v_until IS NULL OR v_until<=TIMESTAMPADD(SECOND,TIMESTAMPDIFF(SECOND,NOW(),UTC_TIMESTAMP()),SYSDATE(6)) THEN ROLLBACK; SELECT 'DENIED'; LEAVE tx; END IF;
 COMMIT;
 SELECT CONCAT('CREATED/',v_sku);
 END tx;
END$$

CREATE DEFINER='catalog_owner'@'localhost' PROCEDURE catalog_status(
 IN p_session VARBINARY(128), IN p_sku BIGINT UNSIGNED, IN p_version BIGINT UNSIGNED,
 IN p_target VARCHAR(32), IN p_vnd VARCHAR(128))
MODIFIES SQL DATA SQL SECURITY DEFINER
BEGIN
 DECLARE v_ver,v_product BIGINT UNSIGNED;
 DECLARE v_status,v_kind VARCHAR(16);
 DECLARE v_old,v_price DECIMAL(18,0);
 IF @@session.autocommit<>1 THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='AUTOCOMMIT_REQUIRED'; END IF;
 SET TRANSACTION ISOLATION LEVEL READ COMMITTED;
 tx: BEGIN
 DECLARE v_actor,v_admin BIGINT UNSIGNED;
 DECLARE v_until DATETIME(6);
 DECLARE v_ok INT DEFAULT 0;
 DECLARE EXIT HANDLER FOR SQLEXCEPTION BEGIN ROLLBACK; RESIGNAL; END;
 START TRANSACTION;
 CALL gear_service.party_actor(p_session,v_actor,v_until);
 IF v_actor IS NULL THEN ROLLBACK; SELECT 'DENIED'; LEAVE tx; END IF;
 CALL gear_service.party_right(v_actor,'catalog.manage',v_ok);
 SELECT ar.account_id INTO v_admin FROM gear_calling_dev.account_roles ar
 JOIN gear_calling_dev.roles r ON r.id=ar.role_id
 WHERE ar.account_id=v_actor AND r.code='ADMIN' LIMIT 1 FOR SHARE;
 IF v_admin IS NULL OR COALESCE(v_ok,0)<>1 OR v_until IS NULL OR v_until<=TIMESTAMPADD(SECOND,TIMESTAMPDIFF(SECOND,NOW(),UTC_TIMESTAMP()),SYSDATE(6)) THEN
   ROLLBACK; SELECT 'DENIED'; LEAVE tx;
 END IF;
 SET p_target=UPPER(TRIM(p_target));
 IF p_sku IS NULL OR p_sku=0 OR COALESCE(p_version,0)=0 OR p_target IS NULL
    OR BINARY p_target NOT IN ('LIVE','HIDDEN')
    OR (p_target='HIDDEN' AND p_vnd IS NOT NULL)
    OR (p_target='LIVE' AND (COALESCE(CHAR_LENGTH(p_vnd),0) NOT BETWEEN 1 AND 18
        OR REGEXP_LIKE(p_vnd,'[^0-9]','c') OR LEFT(p_vnd,1)='0')) THEN
   ROLLBACK; SELECT 'INVALID'; LEAVE tx;
 END IF;
 SELECT version,status,unit_price,product_id INTO v_ver,v_status,v_old,v_product
 FROM gear_calling_dev.skus WHERE id=p_sku FOR UPDATE;
 IF v_ver IS NULL THEN ROLLBACK; SELECT 'INVALID'; LEAVE tx; END IF;
 SELECT kind INTO v_kind FROM gear_calling_dev.products WHERE id=v_product FOR SHARE;
 IF v_kind IS NULL OR v_kind NOT IN ('GEAR','FOOD') THEN ROLLBACK; SELECT 'INVALID'; LEAVE tx; END IF;
 IF v_ver<>p_version THEN ROLLBACK; SELECT 'STALE_SKU'; LEAVE tx; END IF;
 IF p_target='LIVE' THEN
   SET v_price=CAST(p_vnd AS DECIMAL(18,0));
   IF v_status='LIVE' AND v_old=v_price THEN ROLLBACK; SELECT 'UNCHANGED'; LEAVE tx; END IF;
   UPDATE gear_calling_dev.skus SET unit_price=v_price,status='LIVE',approved_by=v_actor,approved_at=UTC_TIMESTAMP(6)
     WHERE id=p_sku;
 ELSE
   IF v_status<>'LIVE' THEN ROLLBACK; SELECT 'STATE_DENIED'; LEAVE tx; END IF;
   SET v_price=v_old;
   UPDATE gear_calling_dev.skus SET status='HIDDEN' WHERE id=p_sku;
 END IF;
 -- trg_04_sku_identity performs the only version increment.
 INSERT INTO gear_calling_dev.audit_events(actor_id,action_code,resource_key,before_data,after_data)
 VALUES(v_actor,IF(p_target='HIDDEN','CAT_HIDE','CAT_APPROVE'),CONCAT('skus/',p_sku),
  JSON_OBJECT('status',v_status,'priceVnd',v_old,'version',v_ver),
  JSON_OBJECT('status',p_target,'priceVnd',v_price,'version',v_ver+1));
 IF v_until IS NULL OR v_until<=TIMESTAMPADD(SECOND,TIMESTAMPDIFF(SECOND,NOW(),UTC_TIMESTAMP()),SYSDATE(6)) THEN ROLLBACK; SELECT 'DENIED'; LEAVE tx; END IF;
 COMMIT;
 SELECT CONCAT('CHANGED/',v_ver+1);
 END tx;
END$$
DELIMITER ;
