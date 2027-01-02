-- FR-IAM-004/005, FR-ORD-001. Candidate for review. Batch mode, stop on first error.
-- Dedicated locked definer only. No grants to application logins or gear_dev.
USE gear_service;
CREATE USER 'gc_be22c_owner'@'localhost' ACCOUNT LOCK;
GRANT EXECUTE ON PROCEDURE gear_service.party_actor TO 'gc_be22c_owner'@'localhost';
GRANT EXECUTE ON PROCEDURE gear_service.party_right TO 'gc_be22c_owner'@'localhost';
GRANT SELECT(id,email,display_name) ON gear_calling_dev.accounts TO 'gc_be22c_owner'@'localhost';
GRANT SELECT(account_id,role_id) ON gear_calling_dev.account_roles TO 'gc_be22c_owner'@'localhost';
GRANT SELECT(id,code) ON gear_calling_dev.roles TO 'gc_be22c_owner'@'localhost';
GRANT SELECT(id,account_id,room_id,version) ON gear_calling_dev.carts TO 'gc_be22c_owner'@'localhost';
GRANT SELECT(id,cart_id,added_by,sku_id,quantity,seen_price) ON gear_calling_dev.cart_lines TO 'gc_be22c_owner'@'localhost';
GRANT SELECT(id,product_id,status,unit_price) ON gear_calling_dev.skus TO 'gc_be22c_owner'@'localhost';
GRANT SELECT(id,kind) ON gear_calling_dev.products TO 'gc_be22c_owner'@'localhost';
GRANT SELECT(sku_id,on_hand) ON gear_calling_dev.inventory TO 'gc_be22c_owner'@'localhost';
DELIMITER $$
CREATE DEFINER='gc_be22c_owner'@'localhost' PROCEDURE be22c_me(IN p_session VARBINARY(128))
READS SQL DATA SQL SECURITY DEFINER
body: BEGIN
 DECLARE actor BIGINT UNSIGNED;
 DECLARE expiry DATETIME(6);
 IF p_session IS NULL THEN SELECT 'GUEST' AS result; LEAVE body; END IF;
 IF @@session.autocommit<>1 THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='AUTOCOMMIT_REQUIRED'; END IF;
 SET TRANSACTION ISOLATION LEVEL READ COMMITTED;
 BEGIN
  DECLARE EXIT HANDLER FOR SQLEXCEPTION BEGIN ROLLBACK; RESIGNAL; END;
  START TRANSACTION READ ONLY;
  CALL gear_service.party_actor(p_session,actor,expiry);
  IF actor IS NULL OR expiry IS NULL OR expiry<=TIMESTAMPADD(SECOND,TIMESTAMPDIFF(SECOND,NOW(),UTC_TIMESTAMP()),SYSDATE(6)) THEN
    ROLLBACK; SELECT 'UNAUTHENTICATED' AS result; LEAVE body;
  END IF;
  SELECT 'ME' AS result,a.id,a.email,a.display_name,r.code AS role_code
  FROM gear_calling_dev.accounts a LEFT JOIN gear_calling_dev.account_roles ar ON ar.account_id=a.id
  LEFT JOIN gear_calling_dev.roles r ON r.id=ar.role_id WHERE a.id=actor ORDER BY r.code;
  COMMIT;
 END;
END$$
CREATE DEFINER='gc_be22c_owner'@'localhost' PROCEDURE be22c_cart(IN p_session VARBINARY(128))
READS SQL DATA SQL SECURITY DEFINER
BEGIN
 IF @@session.autocommit<>1 THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='AUTOCOMMIT_REQUIRED'; END IF;
 SET TRANSACTION ISOLATION LEVEL READ COMMITTED;
 tx: BEGIN
  DECLARE actor,cid BIGINT UNSIGNED;
  DECLARE expiry DATETIME(6);
  DECLARE allowed INT DEFAULT 0;
  DECLARE CONTINUE HANDLER FOR NOT FOUND SET cid=NULL;
  DECLARE EXIT HANDLER FOR SQLEXCEPTION BEGIN ROLLBACK; RESIGNAL; END;
  START TRANSACTION READ ONLY;
  CALL gear_service.party_actor(p_session,actor,expiry);
  IF actor IS NULL THEN ROLLBACK; SELECT 'UNAUTHENTICATED' AS result; LEAVE tx; END IF;
  CALL gear_service.party_right(actor,'cart.own',allowed);
  IF COALESCE(allowed,0)<>1 THEN ROLLBACK; SELECT 'FORBIDDEN' AS result; LEAVE tx; END IF;
  SELECT id INTO cid FROM gear_calling_dev.carts WHERE account_id=actor AND room_id IS NULL FOR SHARE;
  IF expiry IS NULL OR expiry<=TIMESTAMPADD(SECOND,TIMESTAMPDIFF(SECOND,NOW(),UTC_TIMESTAMP()),SYSDATE(6)) THEN
    ROLLBACK; SELECT 'UNAUTHENTICATED' AS result; LEAVE tx;
  END IF;
  IF cid IS NULL THEN COMMIT; SELECT 'NO_CART' AS result; LEAVE tx; END IF;
  IF EXISTS(SELECT 1 FROM gear_calling_dev.cart_lines WHERE cart_id=cid AND added_by<>actor) THEN
    ROLLBACK; SELECT 'INVALID_LINE' AS result; LEAVE tx;
  END IF;
  SELECT 'CART' AS result,c.id cart_id,c.version cart_version,
    COALESCE(SUM(l.quantity*l.seen_price) OVER (),0) subtotal,
    l.id line_id,l.sku_id,l.quantity,l.seen_price,l.added_by
  FROM gear_calling_dev.carts c LEFT JOIN gear_calling_dev.cart_lines l ON l.cart_id=c.id AND l.added_by=actor
  WHERE c.id=cid AND c.account_id=actor AND c.room_id IS NULL ORDER BY l.id;
  COMMIT;
 END tx;
END$$
CREATE DEFINER='gc_be22c_owner'@'localhost' PROCEDURE be22c_quantity(
 IN p_session VARBINARY(128), IN p_sku BIGINT UNSIGNED, IN p_qty INT)
READS SQL DATA SQL SECURITY DEFINER
BEGIN
 IF @@session.autocommit<>1 THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='AUTOCOMMIT_REQUIRED'; END IF;
 SET TRANSACTION ISOLATION LEVEL READ COMMITTED;
 tx: BEGIN
  DECLARE actor BIGINT UNSIGNED;
  DECLARE expiry DATETIME(6);
  DECLARE allowed INT DEFAULT 0;
  DECLARE EXIT HANDLER FOR SQLEXCEPTION BEGIN ROLLBACK; RESIGNAL; END;
  START TRANSACTION READ ONLY;
  CALL gear_service.party_actor(p_session,actor,expiry);
  IF actor IS NULL THEN ROLLBACK; SELECT 'UNAUTHENTICATED' AS result; LEAVE tx; END IF;
  CALL gear_service.party_right(actor,'cart.own',allowed);
  IF COALESCE(allowed,0)<>1 THEN ROLLBACK; SELECT 'FORBIDDEN' AS result; LEAVE tx; END IF;
  IF expiry IS NULL OR expiry<=TIMESTAMPADD(SECOND,TIMESTAMPDIFF(SECOND,NOW(),UTC_TIMESTAMP()),SYSDATE(6)) THEN
    ROLLBACK; SELECT 'UNAUTHENTICATED' AS result; LEAVE tx;
  END IF;
  SELECT EXISTS(SELECT 1 FROM gear_calling_dev.inventory i
    JOIN gear_calling_dev.skus s ON s.id=i.sku_id JOIN gear_calling_dev.products p ON p.id=s.product_id
    WHERE i.sku_id=p_sku AND p_qty>0 AND i.on_hand>=p_qty AND p.kind='GEAR'
      AND s.status='LIVE' AND s.unit_price IS NOT NULL) AS enough;
  COMMIT;
 END tx;
END$$
DELIMITER ;
GRANT EXECUTE ON PROCEDURE gear_service.be22c_me TO 'gc_be22c_owner'@'localhost';
GRANT EXECUTE ON PROCEDURE gear_service.be22c_cart TO 'gc_be22c_owner'@'localhost';
GRANT EXECUTE ON PROCEDURE gear_service.be22c_quantity TO 'gc_be22c_owner'@'localhost';
