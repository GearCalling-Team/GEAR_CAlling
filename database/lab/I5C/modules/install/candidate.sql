-- I4B: isolated scratch database only. Login creation is external.
CREATE DATABASE gear_read_lab CHARACTER SET utf8mb4 COLLATE utf8mb4_0900_ai_ci;
USE gear_read_lab;
CREATE USER 'i4_self_owner'@'localhost' ACCOUNT LOCK;
CREATE USER 'i4_shop_owner'@'localhost' ACCOUNT LOCK;
GRANT EXECUTE ON PROCEDURE gear_service.party_actor TO 'i4_self_owner'@'localhost';
GRANT EXECUTE ON PROCEDURE gear_service.party_right TO 'i4_self_owner'@'localhost';
GRANT SELECT(id,email,display_name) ON gear_calling_dev.accounts TO 'i4_self_owner'@'localhost';
GRANT SELECT(account_id,role_id) ON gear_calling_dev.account_roles TO 'i4_self_owner'@'localhost';
GRANT SELECT(id,code) ON gear_calling_dev.roles TO 'i4_self_owner'@'localhost';
GRANT SELECT(id,account_id,room_id,version) ON gear_calling_dev.carts TO 'i4_self_owner'@'localhost';
GRANT SELECT(id,cart_id,added_by,sku_id,quantity,seen_price) ON gear_calling_dev.cart_lines TO 'i4_self_owner'@'localhost';
GRANT SELECT(id,product_id,status,unit_price,variant) ON gear_calling_dev.skus TO 'i4_self_owner'@'localhost';
GRANT SELECT(id,name,image_url,kind) ON gear_calling_dev.products TO 'i4_self_owner'@'localhost';
GRANT SELECT(sku_id,on_hand) ON gear_calling_dev.inventory TO 'i4_self_owner'@'localhost';
GRANT SELECT(id,category_id,brand_id,name,image_url,kind) ON gear_calling_dev.products TO 'i4_shop_owner'@'localhost';
GRANT SELECT(id,product_id,status,unit_price,variant,code,specs,version) ON gear_calling_dev.skus TO 'i4_shop_owner'@'localhost';
GRANT SELECT(id,slug,name) ON gear_calling_dev.categories TO 'i4_shop_owner'@'localhost';
GRANT SELECT(id,name) ON gear_calling_dev.brands TO 'i4_shop_owner'@'localhost';
GRANT SELECT(sku_id,on_hand) ON gear_calling_dev.inventory TO 'i4_shop_owner'@'localhost';
CREATE ALGORITHM=UNDEFINED DEFINER='i4_shop_owner'@'localhost' SQL SECURITY DEFINER VIEW shop_live AS
SELECT p.id product_id,p.name product_name,p.image_url,c.id category_id,c.slug category_slug,c.name category_name,
 b.id brand_id,b.name brand_name,s.id sku_id,s.code,s.variant,s.specs,s.unit_price,s.status,s.version sku_version,
 (COALESCE(i.on_hand,0)>0) available
FROM gear_calling_dev.products p JOIN gear_calling_dev.categories c ON c.id=p.category_id
 JOIN gear_calling_dev.skus s ON s.product_id=p.id
 LEFT JOIN gear_calling_dev.brands b ON b.id=p.brand_id
 LEFT JOIN gear_calling_dev.inventory i ON i.sku_id=s.id
WHERE p.kind='GEAR' AND s.status='LIVE' AND s.unit_price IS NOT NULL;
GRANT SELECT ON gear_read_lab.shop_live TO 'i4_shop_api'@'%';
DELIMITER $$
CREATE DEFINER='i4_self_owner'@'localhost' PROCEDURE me_read(IN p_session VARBINARY(128))
READS SQL DATA SQL SECURITY DEFINER
me_block: BEGIN
 DECLARE a BIGINT UNSIGNED;
 DECLARE expires DATETIME(6);
 IF p_session IS NULL THEN SELECT 'GUEST' AS result; LEAVE me_block; END IF;
 IF @@session.autocommit<>1 THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='AUTOCOMMIT_REQUIRED'; END IF;
 SET TRANSACTION ISOLATION LEVEL READ COMMITTED;
 BEGIN
  DECLARE EXIT HANDLER FOR SQLEXCEPTION BEGIN ROLLBACK; RESIGNAL; END;
  START TRANSACTION;
  CALL gear_service.party_actor(p_session,a,expires);
  IF a IS NULL OR expires IS NULL OR expires<=TIMESTAMPADD(SECOND,TIMESTAMPDIFF(SECOND,NOW(),UTC_TIMESTAMP()),SYSDATE(6)) THEN
   ROLLBACK; SELECT 'UNAUTHENTICATED' AS result; LEAVE me_block;
  END IF;
  SELECT 'ME' AS result,u.id,u.email,u.display_name,r.code AS role_code
  FROM gear_calling_dev.accounts u LEFT JOIN gear_calling_dev.account_roles ar ON ar.account_id=u.id
  LEFT JOIN gear_calling_dev.roles r ON r.id=ar.role_id WHERE u.id=a ORDER BY r.code;
  COMMIT;
 END;
END$$
CREATE DEFINER='i4_self_owner'@'localhost' PROCEDURE my_cart_read(IN p_session VARBINARY(128))
READS SQL DATA SQL SECURITY DEFINER
BEGIN
 IF @@session.autocommit<>1 THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='AUTOCOMMIT_REQUIRED'; END IF;
 SET TRANSACTION ISOLATION LEVEL READ COMMITTED;
 cart_block: BEGIN
  DECLARE a,cid BIGINT UNSIGNED;
  DECLARE expires DATETIME(6);
  DECLARE ok INT DEFAULT 0;
  DECLARE CONTINUE HANDLER FOR NOT FOUND SET cid=NULL;
  DECLARE EXIT HANDLER FOR SQLEXCEPTION BEGIN ROLLBACK; RESIGNAL; END;
  START TRANSACTION;
  CALL gear_service.party_actor(p_session,a,expires);
  IF a IS NULL THEN ROLLBACK; SELECT 'UNAUTHENTICATED' AS result; LEAVE cart_block; END IF;
  CALL gear_service.party_right(a,'cart.own',ok);
  IF COALESCE(ok,0)<>1 THEN ROLLBACK; SELECT 'FORBIDDEN' AS result; LEAVE cart_block; END IF;
  SELECT id INTO cid FROM gear_calling_dev.carts WHERE account_id=a AND room_id IS NULL FOR SHARE;
  IF expires IS NULL OR expires<=TIMESTAMPADD(SECOND,TIMESTAMPDIFF(SECOND,NOW(),UTC_TIMESTAMP()),SYSDATE(6)) THEN
   ROLLBACK; SELECT 'UNAUTHENTICATED' AS result; LEAVE cart_block;
  END IF;
  IF cid IS NULL THEN COMMIT; SELECT 'NO_CART' AS result; LEAVE cart_block; END IF;
  IF EXISTS(SELECT 1 FROM gear_calling_dev.cart_lines WHERE cart_id=cid AND added_by<>a) THEN
   ROLLBACK; SELECT 'INVALID_LINE' AS result; LEAVE cart_block;
  END IF;
  SELECT 'CART' AS result,c.id cart_id,c.version cart_version,
    COALESCE(SUM(l.quantity*l.seen_price) OVER (),0) AS subtotal,
    l.id line_id,l.sku_id,l.quantity,l.seen_price,l.added_by,
    s.variant,s.status,s.unit_price,p.id product_id,p.name product_name,p.image_url,
    CASE WHEN s.id IS NULL OR p.kind='COMBO' THEN NULL ELSE COALESCE(i.on_hand,0)>0 END AS available,
    CASE WHEN l.id IS NULL THEN 'EMPTY' WHEN s.id IS NULL THEN 'UNAVAILABLE'
         WHEN s.unit_price<>l.seen_price THEN 'PRICE_CHANGED' ELSE 'OK' END AS line_status
  FROM gear_calling_dev.carts c LEFT JOIN gear_calling_dev.cart_lines l ON l.cart_id=c.id AND l.added_by=a
  LEFT JOIN gear_calling_dev.skus s ON s.id=l.sku_id AND s.status='LIVE' AND s.unit_price IS NOT NULL
  LEFT JOIN gear_calling_dev.products p ON p.id=s.product_id
  LEFT JOIN gear_calling_dev.inventory i ON i.sku_id=s.id
  WHERE c.id=cid AND c.account_id=a AND c.room_id IS NULL ORDER BY l.id;
  COMMIT;
 END cart_block;
END$$
DELIMITER ;
GRANT EXECUTE ON PROCEDURE gear_read_lab.me_read TO 'i4_self_owner'@'localhost';
GRANT EXECUTE ON PROCEDURE gear_read_lab.my_cart_read TO 'i4_self_owner'@'localhost';
GRANT EXECUTE ON PROCEDURE gear_read_lab.me_read TO 'i4_self_api'@'%';
GRANT EXECUTE ON PROCEDURE gear_read_lab.my_cart_read TO 'i4_self_api'@'%';
