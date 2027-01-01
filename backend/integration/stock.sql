-- Disposable MySQL LAB only. Keep permission checks inside the transaction.
USE gear_reports_lab;
GRANT SELECT(sku_id,on_hand,version) ON gear_calling_dev.inventory TO 'i4f_owner'@'localhost';
DELIMITER $$
CREATE DEFINER='i4f_owner'@'localhost' PROCEDURE inventory_page(
 p_session VARBINARY(128), p_page INT,p_size INT)
READS SQL DATA SQL SECURITY DEFINER
tx: BEGIN
 DECLARE actor,matched,skip_rows BIGINT UNSIGNED;
 DECLARE expiry DATETIME(6);
 DECLARE allowed INT;
 DECLARE EXIT HANDLER FOR SQLEXCEPTION BEGIN ROLLBACK; RESIGNAL; END;
 SET TRANSACTION ISOLATION LEVEL REPEATABLE READ;
 START TRANSACTION;
 CALL gear_service.party_actor(p_session,actor,expiry);
 IF actor IS NULL THEN ROLLBACK; SELECT 'DENIED'; LEAVE tx; END IF;
 CALL gear_service.party_right(actor,'reports.read',allowed);
 IF COALESCE(allowed,0)<>1 OR NOT EXISTS(
   SELECT 1 FROM gear_calling_dev.account_roles ar JOIN gear_calling_dev.roles r ON r.id=ar.role_id
   WHERE ar.account_id=actor AND r.code='ADMIN' FOR SHARE)
 THEN ROLLBACK; SELECT 'DENIED'; LEAVE tx; END IF;
 IF COALESCE(p_page,0)<1 OR COALESCE(p_size,0) NOT IN (9,12)
 THEN ROLLBACK; SELECT 'INVALID_PAGE'; LEAVE tx; END IF;
 SET skip_rows=(p_page-1)*p_size;
 SELECT COUNT(sku_id) INTO matched FROM gear_calling_dev.inventory;
 IF expiry IS NULL OR expiry<=TIMESTAMPADD(SECOND,TIMESTAMPDIFF(SECOND,NOW(),UTC_TIMESTAMP()),SYSDATE(6))
 THEN ROLLBACK; SELECT 'DENIED'; LEAVE tx; END IF;
 SELECT matched AS totalCount;
 SELECT sku_id AS skuId,on_hand AS onHand,version FROM gear_calling_dev.inventory
 ORDER BY sku_id LIMIT skip_rows,p_size;
 COMMIT;
END$$
CREATE DEFINER='movement_owner'@'localhost' PROCEDURE adjust_only(
 p_session VARBINARY(128),p_sku BIGINT UNSIGNED,p_delta INT,p_version BIGINT UNSIGNED,
 p_key VARCHAR(128),p_ref VARCHAR(150),p_code VARCHAR(48),p_note VARCHAR(300))
MODIFIES SQL DATA SQL SECURITY DEFINER
BEGIN
 CALL gear_service.stock_change(p_session,'ADJUST',p_sku,NULL,NULL,
    CAST(p_delta AS CHAR),p_version,p_key,p_ref,p_code,p_note);
END$$
DELIMITER ;
GRANT EXECUTE ON PROCEDURE gear_reports_lab.inventory_page TO 'i4f_owner'@'localhost';
GRANT EXECUTE ON PROCEDURE gear_reports_lab.adjust_only TO 'movement_owner'@'localhost';
-- Prevent a successful adjustment from making the GraphQL Int balance unreadable.
USE gear_calling_dev;
DELIMITER $$
CREATE DEFINER='c_owner'@'localhost' TRIGGER be09_limit BEFORE INSERT ON stock_moves FOR EACH ROW
BEGIN
 IF NEW.kind='ADJUST' AND NEW.after_qty>2147483647 THEN
   SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='STOCK_RANGE';
 END IF;
END$$
DELIMITER ;
