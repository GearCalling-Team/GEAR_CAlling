-- Operator-only proposals. No new API credentials or application grants.
USE gear_frame;
DELIMITER $$
CREATE PROCEDURE catalog_name_change(IN p_session VARBINARY(128),IN p_type VARCHAR(24),IN p_slug TEXT,
 IN p_expected TEXT,IN p_new TEXT)
MODIFIES SQL DATA SQL SECURITY INVOKER
BEGIN
 DECLARE v_actor,v_admin,v_id BIGINT UNSIGNED;
 DECLARE v_until DATETIME(6);
 DECLARE v_ok,v_dup INT DEFAULT 0;
 DECLARE v_name VARCHAR(255);
 IF @@session.autocommit<>1 THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='AUTOCOMMIT_REQUIRED'; END IF;
 SET TRANSACTION ISOLATION LEVEL READ COMMITTED;
 tx: BEGIN
 DECLARE EXIT HANDLER FOR SQLEXCEPTION BEGIN ROLLBACK; RESIGNAL; END;
 START TRANSACTION;
 CALL gear_service.party_actor(p_session,v_actor,v_until);
 IF v_actor IS NULL THEN ROLLBACK; SELECT 'DENIED'; LEAVE tx; END IF;
 CALL gear_service.party_right(v_actor,'catalog.manage',v_ok);
 SELECT ar.account_id INTO v_admin FROM gear_calling_dev.account_roles ar JOIN gear_calling_dev.roles r ON r.id=ar.role_id
  WHERE ar.account_id=v_actor AND r.code='ADMIN' LIMIT 1 FOR SHARE;
 IF v_admin IS NULL OR COALESCE(v_ok,0)<>1 THEN ROLLBACK; SELECT 'DENIED'; LEAVE tx; END IF;
 SET p_slug=LOWER(TRIM(p_slug)),p_new=TRIM(p_new);
 IF p_type IS NULL OR BINARY p_type NOT IN ('CATEGORY','PRODUCT') OR COALESCE(CHAR_LENGTH(p_slug),0) NOT BETWEEN 1 AND IF(p_type='PRODUCT',255,100)
  OR NOT REGEXP_LIKE(p_slug,'^[a-z0-9]+(-[a-z0-9]+)*$','c') OR REGEXP_LIKE(p_slug,'[^a-z0-9-]','c')
  OR COALESCE(CHAR_LENGTH(p_new),0) NOT BETWEEN 1 AND IF(p_type='PRODUCT',255,120)
  OR REGEXP_LIKE(p_new,'[[:cntrl:]]') OR NOT REGEXP_LIKE(p_new,'[^[:space:]]') OR (p_type='PRODUCT' AND p_expected IS NULL)
 THEN ROLLBACK; SELECT 'INVALID'; LEAVE tx; END IF;
 IF p_type='CATEGORY' AND p_expected IS NULL THEN
  BEGIN
   DECLARE EXIT HANDLER FOR 1062 SET v_dup=1;
   INSERT INTO gear_calling_dev.categories(slug,name) VALUES(p_slug,p_new);
   SET v_id=LAST_INSERT_ID();
  END;
  IF v_dup=1 THEN ROLLBACK; SELECT 'SLUG_CONFLICT'; LEAVE tx; END IF;
 ELSE
  IF p_type='CATEGORY' THEN
   SELECT id,name INTO v_id,v_name FROM gear_calling_dev.categories WHERE slug=p_slug AND BINARY slug=BINARY p_slug FOR UPDATE;
  ELSE
   SELECT id,name INTO v_id,v_name FROM gear_calling_dev.products WHERE slug=p_slug AND BINARY slug=BINARY p_slug FOR UPDATE;
  END IF;
  IF v_id IS NULL THEN ROLLBACK; SELECT 'NO_DATA'; LEAVE tx; END IF;
  IF BINARY v_name<>BINARY p_expected THEN ROLLBACK; SELECT 'STALE_NAME'; LEAVE tx; END IF;
  IF BINARY v_name=BINARY p_new THEN ROLLBACK; SELECT 'UNCHANGED'; LEAVE tx; END IF;
  IF p_type='CATEGORY' THEN
   UPDATE gear_calling_dev.categories SET name=p_new WHERE id=v_id;
  ELSE
   UPDATE gear_calling_dev.products SET name=p_new WHERE id=v_id;
  END IF;
 END IF;
 INSERT INTO gear_calling_dev.audit_events(actor_id,action_code,resource_key,before_data,after_data)
 VALUES(v_actor,'CAT_NAME_CHANGE',CONCAT(p_type,'/',v_id),JSON_OBJECT('name',v_name),JSON_OBJECT('name',p_new,'slug',p_slug));
 IF v_until IS NULL OR v_until<=TIMESTAMPADD(SECOND,TIMESTAMPDIFF(SECOND,NOW(),UTC_TIMESTAMP()),SYSDATE(6))
 THEN ROLLBACK; SELECT 'DENIED'; LEAVE tx; END IF;
 COMMIT;
 SELECT IF(p_expected IS NULL,'CREATED','CHANGED');
 END tx;
END$$

-- A match is evidence for review, never proof of an idempotent replay.
CREATE PROCEDURE catalog_draft_review(IN p_code VARCHAR(96),IN p_slug VARCHAR(255),IN p_category BIGINT UNSIGNED,
 IN p_brand BIGINT UNSIGNED,IN p_kind VARCHAR(32),IN p_name VARCHAR(255),IN p_variant VARCHAR(180),IN p_specs JSON)
READS SQL DATA SQL SECURITY INVOKER
BEGIN
 SELECT CASE WHEN s.id IS NULL THEN 'NOT_FOUND'
 WHEN BINARY s.code=BINARY UPPER(TRIM(p_code)) AND BINARY p.slug=BINARY LOWER(TRIM(p_slug)) AND p.category_id=p_category
  AND (p.brand_id<=>p_brand) AND p.kind=p_kind AND BINARY p.name=BINARY TRIM(p_name)
  AND BINARY s.variant=BINARY TRIM(p_variant) AND s.specs=p_specs AND s.status='DRAFT' AND s.version=1
  AND EXISTS(SELECT 1 FROM gear_calling_dev.audit_events e WHERE e.action_code='CAT_DRAFT' AND e.resource_key=CONCAT('skus/',s.id))
 THEN 'MATCH_REVIEW' ELSE 'CONFLICT_REVIEW' END verdict
 FROM (SELECT 1 n) anchor_row LEFT JOIN gear_calling_dev.skus s ON s.code=UPPER(TRIM(p_code))
 LEFT JOIN gear_calling_dev.products p ON p.id=s.product_id;
END$$
DELIMITER ;
