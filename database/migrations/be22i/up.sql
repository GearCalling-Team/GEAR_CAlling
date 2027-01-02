-- BE-22I review candidate. Only rehearse on the disposable restore.
-- Does not replace v1 or grant access to any application login.
USE gear_service;
CREATE USER 'gc_cart_v2_owner'@'localhost' ACCOUNT LOCK;
GRANT SELECT(id,account_id,room_id,version),UPDATE(version) ON gear_calling_dev.carts TO 'gc_cart_v2_owner'@'localhost';
GRANT SELECT(cart_id,added_by,sku_id,quantity,seen_price),INSERT(cart_id,added_by,sku_id,quantity,seen_price),UPDATE(quantity,seen_price),DELETE ON gear_calling_dev.cart_lines TO 'gc_cart_v2_owner'@'localhost';
GRANT SELECT(id,product_id,unit_price,status) ON gear_calling_dev.skus TO 'gc_cart_v2_owner'@'localhost';
GRANT SELECT(id,kind) ON gear_calling_dev.products TO 'gc_cart_v2_owner'@'localhost';
GRANT EXECUTE ON PROCEDURE gear_service.party_actor TO 'gc_cart_v2_owner'@'localhost';
GRANT EXECUTE ON PROCEDURE gear_service.party_right TO 'gc_cart_v2_owner'@'localhost';
GRANT SELECT(sku_id,on_hand) ON gear_calling_dev.inventory TO 'gc_cart_v2_owner'@'localhost';
DELIMITER $$
CREATE DEFINER='gc_cart_v2_owner'@'localhost' PROCEDURE cart_set_line_v2(
 IN p_session VARBINARY(128), IN p_cart BIGINT UNSIGNED, IN p_version BIGINT UNSIGNED,
 IN p_sku BIGINT UNSIGNED, IN p_qty VARCHAR(64), IN p_expected_price VARCHAR(64))
MODIFIES SQL DATA SQL SECURITY DEFINER
BEGIN
 IF @@session.autocommit<>1 THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='AUTOCOMMIT_REQUIRED'; END IF;
 SET TRANSACTION ISOLATION LEVEL READ COMMITTED;
 edit_tx: BEGIN
 DECLARE v_actor,v_cart,v_ver,v_qty,v_old_qty BIGINT UNSIGNED;
 DECLARE v_ok INT DEFAULT 0;
 DECLARE v_until DATETIME(6);
 DECLARE v_old_price,v_price DECIMAL(18,0);
 DECLARE v_available BIGINT UNSIGNED DEFAULT NULL;
 DECLARE v_missing BOOLEAN DEFAULT FALSE;
 DECLARE CONTINUE HANDLER FOR NOT FOUND SET v_missing=TRUE;
 DECLARE EXIT HANDLER FOR SQLEXCEPTION BEGIN ROLLBACK; RESIGNAL; END;
 START TRANSACTION;
 CALL gear_service.party_actor(p_session,v_actor,v_until);
 IF v_actor IS NULL THEN ROLLBACK; SELECT 'DENIED'; LEAVE edit_tx; END IF;
 CALL gear_service.party_right(v_actor,'cart.own',v_ok);
 IF COALESCE(v_ok,0)<>1 THEN ROLLBACK; SELECT 'DENIED'; LEAVE edit_tx; END IF;
 IF COALESCE(p_cart,0)=0 OR COALESCE(p_version,0)=0 OR COALESCE(p_sku,0)=0 OR
    COALESCE(CHAR_LENGTH(p_qty),0) NOT BETWEEN 1 AND 10 OR REGEXP_LIKE(p_qty,'[^0-9]','c')
    OR (CHAR_LENGTH(p_qty)>1 AND LEFT(p_qty,1)='0') THEN
   ROLLBACK; SELECT 'INVALID'; LEAVE edit_tx;
 END IF;
 SET v_qty=CAST(p_qty AS UNSIGNED);
 IF v_qty>4294967295 OR (v_qty=0 AND p_expected_price IS NOT NULL) OR
   (v_qty>0 AND (COALESCE(CHAR_LENGTH(p_expected_price),0) NOT BETWEEN 1 AND 18
    OR REGEXP_LIKE(p_expected_price,'[^0-9]','c') OR (CHAR_LENGTH(p_expected_price)>1 AND LEFT(p_expected_price,1)='0'))) THEN
   ROLLBACK; SELECT 'INVALID'; LEAVE edit_tx;
 END IF;
 SELECT id,version INTO v_cart,v_ver FROM gear_calling_dev.carts
  WHERE id=p_cart AND account_id=v_actor AND room_id IS NULL FOR UPDATE;
 IF v_cart IS NULL OR v_until IS NULL OR v_until<=TIMESTAMPADD(SECOND,TIMESTAMPDIFF(SECOND,NOW(),UTC_TIMESTAMP()),SYSDATE(6)) THEN
  ROLLBACK; SELECT 'DENIED'; LEAVE edit_tx;
 END IF;
 IF v_ver<>p_version THEN ROLLBACK; SELECT 'STALE_CART'; LEAVE edit_tx; END IF;
 IF EXISTS(SELECT 1 FROM gear_calling_dev.cart_lines WHERE cart_id=v_cart AND added_by<>v_actor) THEN
   ROLLBACK; SELECT 'INVALID_LINE'; LEAVE edit_tx;
 END IF;
 SELECT quantity,seen_price INTO v_old_qty,v_old_price FROM gear_calling_dev.cart_lines
 WHERE cart_id=v_cart AND added_by=v_actor AND sku_id=p_sku FOR UPDATE;
 IF v_qty=0 THEN
  IF v_old_qty IS NULL THEN ROLLBACK; SELECT CONCAT('UNCHANGED/',v_ver); LEAVE edit_tx; END IF;
  DELETE FROM gear_calling_dev.cart_lines WHERE cart_id=v_cart AND added_by=v_actor AND sku_id=p_sku;
 ELSE
  SELECT s.unit_price INTO v_price FROM gear_calling_dev.skus s
  JOIN gear_calling_dev.products p ON p.id=s.product_id
  WHERE s.id=p_sku AND s.status='LIVE' AND p.kind='GEAR' FOR SHARE;
  IF v_price IS NULL THEN ROLLBACK; SELECT 'UNAVAILABLE'; LEAVE edit_tx; END IF;
  IF v_price<>CAST(p_expected_price AS DECIMAL(18,0)) THEN ROLLBACK; SELECT 'PRICE_CHANGED'; LEAVE edit_tx; END IF;
  IF v_price*v_qty>999999999999999999 THEN ROLLBACK; SELECT 'AMOUNT_RANGE'; LEAVE edit_tx; END IF;
  SELECT on_hand INTO v_available FROM gear_calling_dev.inventory WHERE sku_id=p_sku FOR SHARE;
  IF v_available IS NULL OR v_available<v_qty THEN
    ROLLBACK; SELECT 'SHORT'; LEAVE edit_tx;
  END IF;
  IF v_old_qty IS NULL THEN
   INSERT INTO gear_calling_dev.cart_lines(cart_id,added_by,sku_id,quantity,seen_price)
    VALUES(v_cart,v_actor,p_sku,v_qty,v_price);
  ELSEIF v_old_qty=v_qty AND v_old_price=v_price THEN
   ROLLBACK; SELECT CONCAT('UNCHANGED/',v_ver); LEAVE edit_tx;
  ELSE
   UPDATE gear_calling_dev.cart_lines SET quantity=v_qty,seen_price=v_price
    WHERE cart_id=v_cart AND added_by=v_actor AND sku_id=p_sku;
  END IF;
 END IF;
 IF v_ver=18446744073709551615 THEN ROLLBACK; SELECT 'VERSION_LIMIT'; LEAVE edit_tx; END IF;
 UPDATE gear_calling_dev.carts SET version=version+1 WHERE id=v_cart AND version=v_ver;
 IF ROW_COUNT()<>1 THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='CART_CHANGED'; END IF;
 IF v_until<=TIMESTAMPADD(SECOND,TIMESTAMPDIFF(SECOND,NOW(),UTC_TIMESTAMP()),SYSDATE(6)) THEN
   ROLLBACK; SELECT 'DENIED'; LEAVE edit_tx;
 END IF;
 COMMIT;
 SELECT CONCAT('CHANGED/',v_ver+1);
 END edit_tx;
END$$
DELIMITER ;
GRANT EXECUTE ON PROCEDURE gear_service.cart_set_line_v2 TO 'gc_cart_v2_owner'@'localhost';
