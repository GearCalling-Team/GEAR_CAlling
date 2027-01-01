-- BE-11. Isolated server only. Products without an approved SKU stay out of shop_live.
USE gear_service;
INSERT INTO gear_calling_dev.categories(slug,name) VALUES ('gear-lab','LAB gear');
GRANT SELECT(slug,name) ON gear_calling_dev.categories TO 'catalog_owner'@'localhost';
GRANT SELECT(name) ON gear_calling_dev.brands TO 'catalog_owner'@'localhost';
GRANT SELECT(image_url),INSERT(image_url),UPDATE(category_id,brand_id,name,image_url)
 ON gear_calling_dev.products TO 'catalog_owner'@'localhost';
GRANT SELECT(code,variant,specs),UPDATE(variant,specs) ON gear_calling_dev.skus TO 'catalog_owner'@'localhost';
GRANT SELECT(sku_id,on_hand) ON gear_calling_dev.inventory TO 'catalog_owner'@'localhost';
DELIMITER $$
CREATE DEFINER='catalog_owner'@'localhost' PROCEDURE catalog_edit(
 p_sid VARBINARY(128),p_mode VARCHAR(12),p_product BIGINT UNSIGNED,p_category BIGINT UNSIGNED,
 p_brand BIGINT UNSIGNED,p_name TEXT,p_image TEXT,p_slug TEXT,p_sku BIGINT UNSIGNED,
 p_version BIGINT UNSIGNED,p_code TEXT,p_variant TEXT,p_specs LONGTEXT)
MODIFIES SQL DATA SQL SECURITY DEFINER
tx: BEGIN
 DECLARE actor,existing,ver BIGINT UNSIGNED;
 DECLARE expiry DATETIME(6);
 DECLARE allowed INT;
 DECLARE old_code VARCHAR(96);
 DECLARE old_status VARCHAR(16);
 DECLARE action_name VARCHAR(32);
 DECLARE EXIT HANDLER FOR 1062 BEGIN
   ROLLBACK; SELECT IF(p_mode='PRODUCT','SLUG_CONFLICT','DUPLICATE_SKU') AS problem;
 END;
 DECLARE EXIT HANDLER FOR SQLEXCEPTION BEGIN ROLLBACK; RESIGNAL; END;
 SET TRANSACTION ISOLATION LEVEL READ COMMITTED;
 START TRANSACTION;
 CALL gear_service.party_actor(p_sid,actor,expiry);
 CALL gear_service.party_right(actor,'catalog.manage',allowed);
 IF actor IS NULL OR COALESCE(allowed,0)<>1 OR NOT EXISTS(
   SELECT 1 FROM gear_calling_dev.account_roles ar JOIN gear_calling_dev.roles r ON r.id=ar.role_id
   WHERE ar.account_id=actor AND r.code='ADMIN' FOR SHARE)
 THEN ROLLBACK; SELECT 'FORBIDDEN' AS problem; LEAVE tx; END IF;

 IF p_mode='READ_SKU' THEN
   SELECT product_id INTO p_product FROM gear_calling_dev.skus WHERE id=p_sku;
 END IF;
 IF p_product IS NOT NULL THEN
   SELECT id INTO existing FROM gear_calling_dev.products WHERE id=p_product AND kind='GEAR' FOR UPDATE;
   IF existing IS NULL THEN ROLLBACK; SELECT 'NOT_FOUND' AS problem; LEAVE tx; END IF;
 END IF;

 IF p_mode='PRODUCT' THEN
   IF COALESCE(CHAR_LENGTH(TRIM(p_name)),0) NOT BETWEEN 1 AND 255 OR CHAR_LENGTH(p_image)>700
     OR NOT EXISTS(SELECT 1 FROM gear_calling_dev.categories WHERE id=p_category FOR SHARE)
     OR (p_brand IS NOT NULL AND NOT EXISTS(SELECT 1 FROM gear_calling_dev.brands WHERE id=p_brand FOR SHARE))
   THEN ROLLBACK; SELECT 'INVALID_INPUT' AS problem; LEAVE tx; END IF;
   IF existing IS NULL THEN
     INSERT INTO gear_calling_dev.products(category_id,brand_id,name,image_url,slug,kind)
       VALUES(p_category,p_brand,p_name,p_image,p_slug,'GEAR');
     SET p_product=LAST_INSERT_ID(),action_name='PRODUCT_CREATE';
   ELSE
     UPDATE gear_calling_dev.products SET category_id=p_category,brand_id=p_brand,
       name=p_name,image_url=p_image WHERE id=p_product;
     IF ROW_COUNT()>0 THEN SET action_name='PRODUCT_EDIT'; END IF;
   END IF;
 ELSEIF p_mode='SKU' THEN
   IF existing IS NULL OR COALESCE(CHAR_LENGTH(TRIM(p_variant)),0) NOT BETWEEN 1 AND 180
      OR COALESCE(CHAR_LENGTH(p_code),0) NOT BETWEEN 1 AND 96
      OR NOT REGEXP_LIKE(p_code,'^[A-Z0-9][A-Z0-9._-]*$','c')
      OR JSON_VALID(p_specs)<>1 OR JSON_TYPE(CAST(p_specs AS JSON))<>'OBJECT'
   THEN ROLLBACK; SELECT 'INVALID_INPUT' AS problem; LEAVE tx; END IF;
   IF p_sku IS NULL THEN
     INSERT INTO gear_calling_dev.skus(product_id,code,variant,specs)
       VALUES(p_product,p_code,p_variant,CAST(p_specs AS JSON));
     SET p_sku=LAST_INSERT_ID(),action_name='CAT_DRAFT';
   ELSE
     SELECT version,code,status INTO ver,old_code,old_status FROM gear_calling_dev.skus
       WHERE id=p_sku AND product_id=p_product FOR UPDATE;
     IF ver IS NULL THEN ROLLBACK; SELECT 'NOT_FOUND' AS problem; LEAVE tx; END IF;
     IF NOT (ver<=>p_version) THEN ROLLBACK; SELECT 'VERSION_CONFLICT' AS problem; LEAVE tx; END IF;
     IF BINARY old_code<>BINARY p_code THEN ROLLBACK; SELECT 'SKU_IDENTITY_LOCKED' AS problem; LEAVE tx; END IF;
     IF old_status='LIVE' THEN ROLLBACK; SELECT 'STATE_DENIED' AS problem; LEAVE tx; END IF;
     UPDATE gear_calling_dev.skus SET variant=p_variant,specs=CAST(p_specs AS JSON) WHERE id=p_sku;
     SET action_name='SKU_EDIT';
   END IF;
 ELSEIF NOT (p_mode<=>'READ_SKU') OR existing IS NULL THEN
   ROLLBACK; SELECT 'NOT_FOUND' AS problem; LEAVE tx;
 END IF;

 IF action_name IS NOT NULL THEN
   INSERT INTO gear_calling_dev.audit_events(actor_id,action_code,resource_key,after_data)
   VALUES(actor,action_name,IF(p_mode='PRODUCT',CONCAT('products/',p_product),CONCAT('skus/',p_sku)),
      JSON_OBJECT('product',p_product,'sku',p_sku,'version',IF(p_mode='SKU',COALESCE(ver,0)+1,NULL)));
 END IF;
 IF expiry IS NULL OR expiry<=TIMESTAMPADD(SECOND,TIMESTAMPDIFF(SECOND,NOW(),UTC_TIMESTAMP()),SYSDATE(6))
 THEN ROLLBACK; SELECT 'FORBIDDEN' AS problem; LEAVE tx; END IF;
 SELECT p.id product_id,p.name product_name,p.image_url,c.id category_id,c.name category_name,c.slug category_slug,
   b.id brand_id,b.name brand_name,s.id sku_id,s.code,s.variant,s.specs,s.version,s.unit_price,s.status,
   (s.status='LIVE' AND COALESCE(i.on_hand,0)>0) AS available
 FROM gear_calling_dev.products p JOIN gear_calling_dev.categories c ON c.id=p.category_id
 LEFT JOIN gear_calling_dev.brands b ON b.id=p.brand_id
 LEFT JOIN gear_calling_dev.skus s ON s.product_id=p.id
 LEFT JOIN gear_calling_dev.inventory i ON i.sku_id=s.id
 WHERE p.id=p_product ORDER BY s.id;
 COMMIT;
END$$
DELIMITER ;
GRANT EXECUTE ON PROCEDURE gear_service.catalog_edit TO 'catalog_owner'@'localhost';
