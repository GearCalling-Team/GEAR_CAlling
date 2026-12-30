-- LAB 17.9.4Y. Synthetic callers only. No DDL changes to business tables.
USE gear_service;
DELIMITER $$

CREATE DEFINER='y_catalog_owner'@'localhost' PROCEDURE category_save(
 IN p_session VARBINARY(128), IN p_slug TEXT, IN p_expected TEXT, IN p_name TEXT)
MODIFIES SQL DATA SQL SECURITY DEFINER
BEGIN
 IF @@session.autocommit<>1 THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='AUTOCOMMIT_REQUIRED'; END IF;
 SET TRANSACTION ISOLATION LEVEL READ COMMITTED;
 tx: BEGIN
 DECLARE v_actor,v_admin,v_id BIGINT UNSIGNED;
 DECLARE v_until DATETIME(6);
 DECLARE v_ok INT DEFAULT 0;
 DECLARE v_old VARCHAR(150);
 DECLARE EXIT HANDLER FOR 1062 BEGIN ROLLBACK; SELECT 'CONFLICT'; END;
 DECLARE EXIT HANDLER FOR SQLEXCEPTION BEGIN ROLLBACK; RESIGNAL; END;
 START TRANSACTION;
 CALL gear_service.party_actor(p_session,v_actor,v_until);
 IF v_actor IS NULL THEN ROLLBACK; SELECT 'DENIED'; LEAVE tx; END IF;
 CALL gear_service.party_right(v_actor,'catalog.manage',v_ok);
 SELECT ar.account_id INTO v_admin FROM gear_calling_dev.account_roles ar
 JOIN gear_calling_dev.roles r ON r.id=ar.role_id
 WHERE ar.account_id=v_actor AND r.code='ADMIN' LIMIT 1 FOR SHARE;
 IF v_admin IS NULL OR COALESCE(v_ok,0)<>1 THEN ROLLBACK; SELECT 'DENIED'; LEAVE tx; END IF;
 SET p_name=TRIM(p_name),p_slug=LOWER(TRIM(p_slug));
 IF p_slug IS NULL OR CHAR_LENGTH(p_slug)>100 OR REGEXP_LIKE(p_slug,'[^a-z0-9-]','c') OR NOT REGEXP_LIKE(p_slug,'^[a-z0-9]+(-[a-z0-9]+)*$','c') OR COALESCE(CHAR_LENGTH(p_name),0) NOT BETWEEN 1 AND 120 OR REGEXP_LIKE(p_name,'[[:cntrl:]]') OR NOT REGEXP_LIKE(p_name,'[^[:space:]]') THEN ROLLBACK; SELECT 'INVALID'; LEAVE tx; END IF;
 IF p_expected IS NULL THEN
  INSERT INTO gear_calling_dev.categories(slug,name) VALUES(p_slug,p_name);
  SET v_id=LAST_INSERT_ID();
 ELSE
  SELECT id,name INTO v_id,v_old FROM gear_calling_dev.categories WHERE slug=p_slug AND BINARY slug=BINARY p_slug FOR UPDATE;
  IF v_id IS NULL THEN ROLLBACK; SELECT 'NO_DATA'; LEAVE tx; END IF;
  IF BINARY v_old<>BINARY p_expected THEN ROLLBACK; SELECT 'STALE_NAME'; LEAVE tx; END IF;
  IF BINARY v_old=BINARY p_name THEN ROLLBACK; SELECT 'UNCHANGED'; LEAVE tx; END IF;
  UPDATE gear_calling_dev.categories SET name=p_name WHERE id=v_id;
 END IF;
 INSERT INTO gear_calling_dev.audit_events(actor_id,action_code,resource_key,before_data,after_data)
 VALUES(v_actor,'Y_CATEGORY',CONCAT('categories/',v_id),IF(v_old IS NULL,NULL,JSON_OBJECT('name',v_old)),JSON_OBJECT('name',p_name,'slug',p_slug));
 IF v_until IS NULL OR v_until<=TIMESTAMPADD(SECOND,TIMESTAMPDIFF(SECOND,NOW(),UTC_TIMESTAMP()),SYSDATE(6)) THEN ROLLBACK; SELECT 'DENIED'; LEAVE tx; END IF;
 COMMIT;
 SELECT CONCAT(IF(p_expected IS NULL,'CREATED/','CHANGED/'),v_id);
 END tx;
END$$

CREATE DEFINER='y_catalog_owner'@'localhost' PROCEDURE brand_save(
 IN p_session VARBINARY(128), IN p_id BIGINT UNSIGNED, IN p_expected TEXT, IN p_name TEXT)
MODIFIES SQL DATA SQL SECURITY DEFINER
BEGIN
 IF @@session.autocommit<>1 THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='AUTOCOMMIT_REQUIRED'; END IF;
 SET TRANSACTION ISOLATION LEVEL READ COMMITTED;
 tx: BEGIN
 DECLARE v_actor,v_admin,v_id BIGINT UNSIGNED;
 DECLARE v_until DATETIME(6);
 DECLARE v_ok INT DEFAULT 0;
 DECLARE v_old VARCHAR(150);
 DECLARE EXIT HANDLER FOR 1062 BEGIN ROLLBACK; SELECT 'CONFLICT'; END;
 DECLARE EXIT HANDLER FOR SQLEXCEPTION BEGIN ROLLBACK; RESIGNAL; END;
 START TRANSACTION;
 CALL gear_service.party_actor(p_session,v_actor,v_until);
 IF v_actor IS NULL THEN ROLLBACK; SELECT 'DENIED'; LEAVE tx; END IF;
 CALL gear_service.party_right(v_actor,'catalog.manage',v_ok);
 SELECT ar.account_id INTO v_admin FROM gear_calling_dev.account_roles ar
 JOIN gear_calling_dev.roles r ON r.id=ar.role_id
 WHERE ar.account_id=v_actor AND r.code='ADMIN' LIMIT 1 FOR SHARE;
 IF v_admin IS NULL OR COALESCE(v_ok,0)<>1 THEN ROLLBACK; SELECT 'DENIED'; LEAVE tx; END IF;
 SET p_name=TRIM(p_name);
 IF (p_id IS NULL)<>(p_expected IS NULL) OR COALESCE(p_id,1)=0 OR COALESCE(CHAR_LENGTH(p_name),0) NOT BETWEEN 1 AND 150 OR REGEXP_LIKE(p_name,'[[:cntrl:]]') OR NOT REGEXP_LIKE(p_name,'[^[:space:]]') THEN ROLLBACK; SELECT 'INVALID'; LEAVE tx; END IF;
 IF p_expected IS NULL THEN
  INSERT INTO gear_calling_dev.brands(name) VALUES(p_name);
  SET v_id=LAST_INSERT_ID();
 ELSE
  SELECT id,name INTO v_id,v_old FROM gear_calling_dev.brands WHERE id=p_id FOR UPDATE;
  IF v_id IS NULL THEN ROLLBACK; SELECT 'NO_DATA'; LEAVE tx; END IF;
  IF BINARY v_old<>BINARY p_expected THEN ROLLBACK; SELECT 'STALE_NAME'; LEAVE tx; END IF;
  IF BINARY v_old=BINARY p_name THEN ROLLBACK; SELECT 'UNCHANGED'; LEAVE tx; END IF;
  UPDATE gear_calling_dev.brands SET name=p_name WHERE id=v_id;
 END IF;
 INSERT INTO gear_calling_dev.audit_events(actor_id,action_code,resource_key,before_data,after_data)
 VALUES(v_actor,'Y_BRAND',CONCAT('brands/',v_id),IF(v_old IS NULL,NULL,JSON_OBJECT('name',v_old)),JSON_OBJECT('name',p_name));
 IF v_until IS NULL OR v_until<=TIMESTAMPADD(SECOND,TIMESTAMPDIFF(SECOND,NOW(),UTC_TIMESTAMP()),SYSDATE(6)) THEN ROLLBACK; SELECT 'DENIED'; LEAVE tx; END IF;
 COMMIT;
 SELECT CONCAT(IF(p_expected IS NULL,'CREATED/','CHANGED/'),v_id);
 END tx;
END$$

CREATE DEFINER='y_catalog_owner'@'localhost' PROCEDURE combo_draft(
 IN p_session VARBINARY(128), IN p_category BIGINT UNSIGNED, IN p_slug TEXT, IN p_name TEXT, IN p_code TEXT, IN p_version BIGINT UNSIGNED, IN p_parts LONGTEXT)
MODIFIES SQL DATA SQL SECURITY DEFINER
BEGIN
 IF @@session.autocommit<>1 THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='AUTOCOMMIT_REQUIRED'; END IF;
 SET TRANSACTION ISOLATION LEVEL READ COMMITTED;
 tx: BEGIN
 DECLARE v_actor,v_admin,v_id BIGINT UNSIGNED;
 DECLARE v_until DATETIME(6);
 DECLARE v_ok INT DEFAULT 0;
 DECLARE v_parts,v_entry,v_before JSON;
 DECLARE v_category,v_product,v_version,v_part,v_match BIGINT UNSIGNED;
 DECLARE v_key,v_count VARCHAR(64);
 DECLARE v_pos INT DEFAULT 0;
 DECLARE v_state VARCHAR(16);
 DECLARE EXIT HANDLER FOR 1062 BEGIN ROLLBACK; SELECT 'CONFLICT'; END;
 DECLARE EXIT HANDLER FOR SQLEXCEPTION BEGIN ROLLBACK; RESIGNAL; END;
 START TRANSACTION;
 CALL gear_service.party_actor(p_session,v_actor,v_until);
 IF v_actor IS NULL THEN ROLLBACK; SELECT 'DENIED'; LEAVE tx; END IF;
 CALL gear_service.party_right(v_actor,'catalog.manage',v_ok);
 SELECT ar.account_id INTO v_admin FROM gear_calling_dev.account_roles ar
 JOIN gear_calling_dev.roles r ON r.id=ar.role_id
 WHERE ar.account_id=v_actor AND r.code='ADMIN' LIMIT 1 FOR SHARE;
 IF v_admin IS NULL OR COALESCE(v_ok,0)<>1 THEN ROLLBACK; SELECT 'DENIED'; LEAVE tx; END IF;
 SET p_name=TRIM(p_name),p_slug=LOWER(TRIM(p_slug)),p_code=UPPER(TRIM(p_code));
 IF p_slug IS NULL OR CHAR_LENGTH(p_slug)>255 OR REGEXP_LIKE(p_slug,'[^a-z0-9-]','c') OR NOT REGEXP_LIKE(p_slug,'^[a-z0-9]+(-[a-z0-9]+)*$','c') OR COALESCE(CHAR_LENGTH(p_name),0) NOT BETWEEN 1 AND 255 OR REGEXP_LIKE(p_name,'[[:cntrl:]]') OR NOT REGEXP_LIKE(p_name,'[^[:space:]]') OR p_version IS NULL
 OR COALESCE(CHAR_LENGTH(p_code),0) NOT BETWEEN 1 AND 96 OR REGEXP_LIKE(p_code,'[^A-Z0-9._-]','c')
 OR NOT REGEXP_LIKE(p_code,'^[A-Z0-9]','c') OR COALESCE(OCTET_LENGTH(p_parts),0) NOT BETWEEN 2 AND 65535
 OR JSON_VALID(p_parts)<>1 THEN ROLLBACK; SELECT 'INVALID'; LEAVE tx; END IF;
 SET v_parts=CAST(p_parts AS JSON);
 IF JSON_TYPE(v_parts)<>'ARRAY' OR JSON_LENGTH(v_parts) NOT BETWEEN 1 AND 64 THEN ROLLBACK; SELECT 'INVALID'; LEAVE tx; END IF;
 SELECT id INTO v_category FROM gear_calling_dev.categories WHERE id=p_category FOR SHARE;
 IF v_category IS NULL THEN ROLLBACK; SELECT 'INVALID'; LEAVE tx; END IF;
 IF p_version=0 THEN
  INSERT INTO gear_calling_dev.products(category_id,name,slug,kind) VALUES(p_category,p_name,p_slug,'COMBO');
  SET v_product=LAST_INSERT_ID();
  INSERT INTO gear_calling_dev.skus(product_id,code,variant,specs) VALUES(v_product,p_code,'Combo',JSON_OBJECT());
  SET v_id=LAST_INSERT_ID();
 ELSE
  SELECT id,product_id,status,version INTO v_id,v_product,v_state,v_version
   FROM gear_calling_dev.skus WHERE code=p_code AND BINARY code=BINARY p_code FOR UPDATE;
  IF v_id IS NULL THEN ROLLBACK; SELECT 'NO_DATA'; LEAVE tx; END IF;
  IF v_version<>p_version THEN ROLLBACK; SELECT 'STALE_SKU'; LEAVE tx; END IF;
  IF v_state<>'DRAFT' THEN ROLLBACK; SELECT 'RECIPE_LOCKED'; LEAVE tx; END IF;
  SELECT id INTO v_match FROM gear_calling_dev.products WHERE id=v_product AND category_id=p_category AND kind='COMBO'
    AND BINARY slug=BINARY p_slug AND BINARY name=BINARY p_name FOR SHARE;
  IF v_match IS NULL THEN ROLLBACK; SELECT 'CONFLICT'; LEAVE tx; END IF;
  SELECT JSON_ARRAYAGG(JSON_OBJECT('sku_id',part_id,'quantity',quantity)) INTO v_before
    FROM gear_calling_dev.combo_parts WHERE combo_id=v_id;
  DELETE FROM gear_calling_dev.combo_parts WHERE combo_id=v_id;
  UPDATE gear_calling_dev.skus SET specs=specs WHERE id=v_id;
 END IF;
 WHILE v_pos<JSON_LENGTH(v_parts) DO
  SET v_entry=JSON_EXTRACT(v_parts,CONCAT('$[',v_pos,']'));
  IF JSON_TYPE(v_entry)<>'OBJECT' OR JSON_LENGTH(v_entry)<>2 OR
     COALESCE(JSON_TYPE(JSON_EXTRACT(v_entry,'$.sku_id')),'')<>'INTEGER' OR
     COALESCE(JSON_TYPE(JSON_EXTRACT(v_entry,'$.quantity')),'')<>'INTEGER'
  THEN ROLLBACK; SELECT 'INVALID'; LEAVE tx; END IF;
  SET v_key=JSON_UNQUOTE(JSON_EXTRACT(v_entry,'$.sku_id')),v_count=JSON_UNQUOTE(JSON_EXTRACT(v_entry,'$.quantity'));
  IF NOT REGEXP_LIKE(v_key,'^[1-9][0-9]{0,19}$','c') OR NOT REGEXP_LIKE(v_count,'^[1-9][0-9]{0,9}$','c')
  THEN ROLLBACK; SELECT 'INVALID'; LEAVE tx; END IF;
  IF CAST(v_key AS DECIMAL(20,0))>18446744073709551615 OR CAST(v_count AS DECIMAL(10,0))>4294967295
  THEN ROLLBACK; SELECT 'INVALID'; LEAVE tx; END IF;
  SET v_part=CAST(v_key AS UNSIGNED),v_match=NULL;
  IF v_id=v_part THEN ROLLBACK; SELECT 'INVALID_PART'; LEAVE tx; END IF;
  SELECT s.id INTO v_match FROM gear_calling_dev.skus s JOIN gear_calling_dev.products p ON p.id=s.product_id
    WHERE s.id=v_part AND s.status='LIVE' AND p.kind='FOOD' FOR SHARE;
  IF v_match IS NULL THEN ROLLBACK; SELECT 'INVALID_PART'; LEAVE tx; END IF;
  IF EXISTS(SELECT 1 FROM gear_calling_dev.combo_parts WHERE combo_id=v_id AND part_id=v_part)
   THEN ROLLBACK; SELECT 'DUPLICATE_PART'; LEAVE tx; END IF;
  INSERT INTO gear_calling_dev.combo_parts(combo_id,part_id,quantity) VALUES(v_id,v_part,CAST(v_count AS UNSIGNED));
  SET v_pos=v_pos+1;
 END WHILE;
 INSERT INTO gear_calling_dev.audit_events(actor_id,action_code,resource_key,before_data,after_data)
 VALUES(v_actor,'Y_RECIPE',CONCAT('skus/',v_id),v_before,JSON_OBJECT('version',p_version+1,'parts',v_parts));
 IF v_until IS NULL OR v_until<=TIMESTAMPADD(SECOND,TIMESTAMPDIFF(SECOND,NOW(),UTC_TIMESTAMP()),SYSDATE(6)) THEN ROLLBACK; SELECT 'DENIED'; LEAVE tx; END IF;
 COMMIT;
 SELECT CONCAT(IF(p_version=0,'CREATED/','CHANGED/'),v_id);
 END tx;
END$$

CREATE DEFINER='y_catalog_owner'@'localhost' PROCEDURE combo_status(
 IN p_session VARBINARY(128), IN p_sku BIGINT UNSIGNED, IN p_version BIGINT UNSIGNED, IN p_target TEXT, IN p_vnd TEXT)
MODIFIES SQL DATA SQL SECURITY DEFINER
BEGIN
 IF @@session.autocommit<>1 THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='AUTOCOMMIT_REQUIRED'; END IF;
 SET TRANSACTION ISOLATION LEVEL READ COMMITTED;
 tx: BEGIN
 DECLARE v_actor,v_admin,v_id BIGINT UNSIGNED;
 DECLARE v_until DATETIME(6);
 DECLARE v_ok INT DEFAULT 0;
 DECLARE v_version,v_part,v_qty,v_balance BIGINT UNSIGNED;
 DECLARE v_old,v_price DECIMAL(18,0);
 DECLARE v_state VARCHAR(16);
 DECLARE v_num INT DEFAULT 0;
 DECLARE EXIT HANDLER FOR 1062 BEGIN ROLLBACK; SELECT 'CONFLICT'; END;
 DECLARE EXIT HANDLER FOR SQLEXCEPTION BEGIN ROLLBACK; RESIGNAL; END;
 START TRANSACTION;
 CALL gear_service.party_actor(p_session,v_actor,v_until);
 IF v_actor IS NULL THEN ROLLBACK; SELECT 'DENIED'; LEAVE tx; END IF;
 CALL gear_service.party_right(v_actor,'catalog.manage',v_ok);
 SELECT ar.account_id INTO v_admin FROM gear_calling_dev.account_roles ar
 JOIN gear_calling_dev.roles r ON r.id=ar.role_id
 WHERE ar.account_id=v_actor AND r.code='ADMIN' LIMIT 1 FOR SHARE;
 IF v_admin IS NULL OR COALESCE(v_ok,0)<>1 THEN ROLLBACK; SELECT 'DENIED'; LEAVE tx; END IF;
 IF COALESCE(p_version,0)=0 OR p_target IS NULL OR BINARY p_target NOT IN ('LIVE','HIDDEN')
  OR (p_target='HIDDEN' AND p_vnd IS NOT NULL)
  OR (p_target='LIVE' AND (COALESCE(CHAR_LENGTH(p_vnd),0) NOT BETWEEN 1 AND 18 OR REGEXP_LIKE(p_vnd,'[^0-9]','c') OR LEFT(p_vnd,1)='0'))
 THEN ROLLBACK; SELECT 'INVALID'; LEAVE tx; END IF;
 SELECT s.id,s.status,s.unit_price,s.version INTO v_id,v_state,v_old,v_version
 FROM gear_calling_dev.skus s WHERE s.id=p_sku FOR UPDATE;
 IF v_id IS NULL OR NOT EXISTS(SELECT 1 FROM gear_calling_dev.skus s JOIN gear_calling_dev.products p ON p.id=s.product_id
    WHERE s.id=v_id AND p.kind='COMBO') THEN ROLLBACK; SELECT 'INVALID'; LEAVE tx; END IF;
 IF v_version<>p_version THEN ROLLBACK; SELECT 'STALE_SKU'; LEAVE tx; END IF;
 IF p_target='HIDDEN' THEN
  IF v_state<>'LIVE' THEN ROLLBACK; SELECT 'STATE_DENIED'; LEAVE tx; END IF;
  SET v_price=v_old;
  UPDATE gear_calling_dev.skus SET status='HIDDEN' WHERE id=v_id;
 ELSE
  SET v_price=CAST(p_vnd AS DECIMAL(18,0));
  IF v_state='LIVE' AND v_price=v_old THEN ROLLBACK; SELECT 'UNCHANGED'; LEAVE tx; END IF;
  BEGIN
   DECLARE done INT DEFAULT 0;
   DECLARE parts CURSOR FOR SELECT part_id,quantity FROM gear_calling_dev.combo_parts WHERE combo_id=v_id ORDER BY part_id FOR SHARE;
   DECLARE CONTINUE HANDLER FOR NOT FOUND SET done=1;
   OPEN parts;
   inspect_parts: LOOP
    FETCH parts INTO v_part,v_qty;
    IF done=1 THEN LEAVE inspect_parts; END IF;
    SET v_balance=NULL;
    SELECT i.on_hand INTO v_balance FROM gear_calling_dev.skus s JOIN gear_calling_dev.products p ON s.product_id=p.id
     JOIN gear_calling_dev.inventory i ON i.sku_id=s.id WHERE s.id=v_part AND s.status='LIVE' AND p.kind='FOOD' FOR SHARE;
    IF v_balance IS NULL OR v_balance<v_qty THEN CLOSE parts; ROLLBACK; SELECT 'UNAVAILABLE'; LEAVE tx; END IF;
    SET v_num=v_num+1;
   END LOOP;
   CLOSE parts;
  END;
  IF v_num=0 THEN ROLLBACK; SELECT 'EMPTY_RECIPE'; LEAVE tx; END IF;
  UPDATE gear_calling_dev.skus SET status='LIVE',unit_price=v_price,approved_at=UTC_TIMESTAMP(6),approved_by=v_actor WHERE id=v_id;
 END IF;
 INSERT INTO gear_calling_dev.audit_events(actor_id,action_code,resource_key,before_data,after_data)
 VALUES(v_actor,'Y_COMBO_STATE',CONCAT('skus/',v_id),JSON_OBJECT('version',v_version,'status',v_state,'price',v_old),
 JSON_OBJECT('version',v_version+1,'status',p_target,'price',v_price));
 IF v_until IS NULL OR v_until<=TIMESTAMPADD(SECOND,TIMESTAMPDIFF(SECOND,NOW(),UTC_TIMESTAMP()),SYSDATE(6)) THEN ROLLBACK; SELECT 'DENIED'; LEAVE tx; END IF;
 COMMIT;
 SELECT CONCAT('CHANGED/',v_version+1);
 END tx;
END$$
DELIMITER ;
