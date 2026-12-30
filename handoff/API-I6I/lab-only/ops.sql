CREATE DATABASE gear_i6g_lab;
USE gear_i6g_lab;
CREATE USER 'i6g_owner'@'localhost' ACCOUNT LOCK;
GRANT EXECUTE ON PROCEDURE gear_service.party_actor TO 'i6g_owner'@'localhost';
GRANT EXECUTE ON PROCEDURE gear_service.party_right TO 'i6g_owner'@'localhost';
GRANT SELECT(id,buyer_id,state,total,version) ON gear_calling_dev.orders TO 'i6g_owner'@'localhost';
GRANT SELECT(sku_id,on_hand,version) ON gear_calling_dev.inventory TO 'i6g_owner'@'localhost';
GRANT SELECT(account_id,role_id) ON gear_calling_dev.account_roles TO 'i6g_owner'@'localhost';
GRANT SELECT(id,code) ON gear_calling_dev.roles TO 'i6g_owner'@'localhost';
DELIMITER $$
CREATE DEFINER='i6g_owner'@'localhost' PROCEDURE ops_read(
 p_token VARBINARY(128), p_mode VARBINARY(16), p_id BIGINT UNSIGNED,
 p_state VARBINARY(24), p_page INT,p_size INT)
READS SQL DATA SQL SECURITY DEFINER
BEGIN
 DECLARE a_id,skip_n BIGINT UNSIGNED;
 DECLARE exp_at DATETIME(6);
 DECLARE own_ok,proc_ok,admin_ok INT DEFAULT 0;
 IF @@session.autocommit<>1 THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='AUTOCOMMIT_REQUIRED'; END IF;
 SET TRANSACTION ISOLATION LEVEL REPEATABLE READ;
 tx: BEGIN
 DECLARE EXIT HANDLER FOR SQLEXCEPTION BEGIN ROLLBACK; RESIGNAL; END;
 START TRANSACTION;
 CALL gear_service.party_actor(p_token,a_id,exp_at);
 IF a_id IS NULL THEN ROLLBACK; SELECT 'DENIED'; LEAVE tx; END IF;
 CALL gear_service.party_right(a_id,'order.own',own_ok);
 CALL gear_service.party_right(a_id,'order.process',proc_ok);
 IF p_mode='STOCK' THEN
  SELECT 1 INTO admin_ok FROM gear_calling_dev.account_roles ar
   JOIN gear_calling_dev.roles r ON r.id=ar.role_id
   WHERE ar.account_id=a_id AND r.code='ADMIN' LIMIT 1 FOR SHARE;
 END IF;
 IF exp_at IS NULL OR exp_at<=TIMESTAMPADD(SECOND,TIMESTAMPDIFF(SECOND,NOW(),UTC_TIMESTAMP()),SYSDATE(6))
 THEN ROLLBACK; SELECT 'DENIED'; LEAVE tx; END IF;
 IF p_mode='STOCK' AND admin_ok=1 THEN
  IF COALESCE(p_page,0)<1 OR COALESCE(p_size,0) NOT IN (9,12)
  THEN ROLLBACK; SELECT 'INVALID_PAGE'; LEAVE tx; END IF;
  SET skip_n=(p_page-1)*p_size;
  SELECT CONCAT(sku_id,'/',on_hand,'/',version) FROM gear_calling_dev.inventory
   WHERE p_id IS NULL OR sku_id=p_id ORDER BY sku_id LIMIT skip_n,p_size;
 ELSEIF p_mode='DETAIL' THEN
  SELECT COALESCE(MAX(CONCAT(id,'/',state,'/',total,'/',version)),'DENIED')
  FROM gear_calling_dev.orders WHERE id=p_id AND (proc_ok=1 OR (own_ok=1 AND buyer_id=a_id));
 ELSEIF (p_mode='MINE' AND own_ok=1) OR (p_mode='QUEUE' AND proc_ok=1) THEN
  IF COALESCE(p_page,0)<1 OR COALESCE(p_size,0) NOT IN (9,12)
  THEN ROLLBACK; SELECT 'INVALID_PAGE'; LEAVE tx; END IF;
  SET skip_n=(p_page-1)*p_size;
  SELECT CONCAT(id,'/',state,'/',COUNT(*) OVER()) FROM gear_calling_dev.orders
  WHERE (p_mode='QUEUE' OR buyer_id=a_id) AND (p_state IS NULL OR state=p_state)
  ORDER BY id DESC LIMIT skip_n,p_size;
 ELSE ROLLBACK; SELECT 'DENIED'; LEAVE tx;
 END IF;
 COMMIT;
 END tx;
END$$
DELIMITER ;
GRANT EXECUTE ON PROCEDURE gear_i6g_lab.ops_read TO 'i6g_owner'@'localhost','i6g_api'@'%';
