CREATE DATABASE gear_reports_lab CHARACTER SET utf8mb4 COLLATE utf8mb4_0900_ai_ci;
USE gear_reports_lab;
CREATE USER 'i4f_owner'@'localhost' ACCOUNT LOCK;
GRANT EXECUTE ON PROCEDURE gear_service.party_actor TO 'i4f_owner'@'localhost';
GRANT EXECUTE ON PROCEDURE gear_service.party_right TO 'i4f_owner'@'localhost';
GRANT SELECT(account_id,role_id) ON gear_calling_dev.account_roles TO 'i4f_owner'@'localhost';
GRANT SELECT(id,code) ON gear_calling_dev.roles TO 'i4f_owner'@'localhost';
GRANT SELECT(id,sku_id,order_id,before_qty,after_qty,kind,created_at) ON gear_calling_dev.stock_moves TO 'i4f_owner'@'localhost';
GRANT SELECT(id,action_code,occurred_at) ON gear_calling_dev.audit_events TO 'i4f_owner'@'localhost';
DELIMITER $$
CREATE DEFINER='i4f_owner'@'localhost' PROCEDURE admin_page(
 p_session VARBINARY(128),p_mode VARCHAR(12),p_sku BIGINT UNSIGNED,p_page INT,p_size INT)
READS SQL DATA SQL SECURITY DEFINER
BEGIN
 IF @@session.autocommit<>1 THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='AUTOCOMMIT_REQUIRED'; END IF;
 SET TRANSACTION ISOLATION LEVEL REPEATABLE READ;
 tx: BEGIN
 DECLARE actor_f,total_f,offset_f BIGINT UNSIGNED;
 DECLARE expiry_f DATETIME(6);
 DECLARE allowed_f INT;
 DECLARE EXIT HANDLER FOR SQLEXCEPTION BEGIN ROLLBACK; RESIGNAL; END;
 START TRANSACTION;
 CALL gear_service.party_actor(p_session,actor_f,expiry_f);
 IF actor_f IS NULL THEN ROLLBACK; SELECT 'DENIED'; LEAVE tx; END IF;
 CALL gear_service.party_right(actor_f,'reports.read',allowed_f);
 IF COALESCE(allowed_f,0)<>1 OR NOT EXISTS(
 SELECT 1 FROM gear_calling_dev.account_roles ar JOIN gear_calling_dev.roles r ON r.id=ar.role_id
 WHERE ar.account_id=actor_f AND r.code='ADMIN' FOR SHARE)
 THEN ROLLBACK; SELECT 'DENIED'; LEAVE tx; END IF;
 IF COALESCE(p_page,0)<1 OR COALESCE(p_size,0) NOT IN (9,12) THEN ROLLBACK; SELECT 'INVALID_PAGE'; LEAVE tx; END IF;
 SET offset_f=(p_page-1)*p_size;
 IF BINARY p_mode='STOCK' AND p_sku>0 THEN
  SELECT COUNT(id) INTO total_f FROM gear_calling_dev.stock_moves WHERE sku_id=p_sku;
 ELSEIF BINARY p_mode='AUDIT' AND p_sku IS NULL THEN
  SELECT COUNT(id) INTO total_f FROM gear_calling_dev.audit_events;
 ELSE ROLLBACK; SELECT 'INVALID'; LEAVE tx;
 END IF;
 IF expiry_f IS NULL OR expiry_f<=TIMESTAMPADD(SECOND,TIMESTAMPDIFF(SECOND,NOW(),UTC_TIMESTAMP()),SYSDATE(6))
 THEN ROLLBACK; SELECT 'DENIED'; LEAVE tx; END IF;
 SELECT p_mode AS result,p_page AS page,p_size AS pageSize,total_f AS totalCount,
 (total_f+p_size-1) DIV p_size AS totalPages,offset_f+p_size<total_f AS hasNextPage,p_page>1 AS hasPreviousPage;
 IF BINARY p_mode='STOCK' THEN
 SELECT id,sku_id AS skuId,order_id AS orderId,before_qty AS `before`,after_qty AS `after`,kind AS reason,created_at AS `at`
 FROM gear_calling_dev.stock_moves WHERE sku_id=p_sku ORDER BY created_at DESC,id DESC LIMIT offset_f,p_size;
 ELSE
 SELECT id,action_code AS `action`,occurred_at AS `at`,NULL AS correlationId
 FROM gear_calling_dev.audit_events ORDER BY occurred_at DESC,id DESC LIMIT offset_f,p_size;
 END IF;
 COMMIT;
 END tx;
END$$
DELIMITER ;
GRANT EXECUTE ON PROCEDURE gear_reports_lab.admin_page TO 'i4f_owner'@'localhost','i4f_api'@'%';
