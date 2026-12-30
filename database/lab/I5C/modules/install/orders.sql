CREATE DATABASE gear_ops_lab CHARACTER SET utf8mb4 COLLATE utf8mb4_0900_ai_ci;
USE gear_ops_lab;
CREATE USER 'i4g_flow'@'localhost' ACCOUNT LOCK;
CREATE USER 'i4g_read'@'localhost' ACCOUNT LOCK;
GRANT EXECUTE ON PROCEDURE gear_service.party_actor TO 'i4g_flow'@'localhost','i4g_read'@'localhost';
GRANT EXECUTE ON PROCEDURE gear_service.party_right TO 'i4g_flow'@'localhost','i4g_read'@'localhost';
GRANT SELECT(account_id,role_id) ON gear_calling_dev.account_roles TO 'i4g_read'@'localhost';
GRANT SELECT(id,code) ON gear_calling_dev.roles TO 'i4g_read'@'localhost';
GRANT SELECT(id,state,version,attempt_id,buyer_id),UPDATE(state,version,completed_at) ON gear_calling_dev.orders TO 'i4g_flow'@'localhost';
GRANT SELECT(id,buyer_id,state,sim_result) ON gear_calling_dev.checkout_attempts TO 'i4g_flow'@'localhost';
GRANT INSERT(order_id,version,actor_id,from_state,to_state,reason) ON gear_calling_dev.order_history TO 'i4g_flow'@'localhost';
GRANT INSERT(actor_id,action_code,resource_key,after_data) ON gear_calling_dev.audit_events TO 'i4g_flow'@'localhost';
GRANT SELECT(id,total,state,completed_at) ON gear_calling_dev.orders TO 'i4g_read'@'localhost';
DELIMITER $$
CREATE DEFINER='i4g_flow'@'localhost' PROCEDURE advance_order(
 p_session VARBINARY(128),p_id BIGINT UNSIGNED,p_version BIGINT UNSIGNED,p_target VARCHAR(24))
MODIFIES SQL DATA SQL SECURITY DEFINER
BEGIN
 IF @@session.autocommit<>1 THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='AUTOCOMMIT_REQUIRED'; END IF;
 SET TRANSACTION ISOLATION LEVEL READ COMMITTED;
 tx: BEGIN
 DECLARE who_g,ver_g,attempt_g,buyer_g BIGINT UNSIGNED;
 DECLARE until_g,now_g DATETIME(6);
 DECLARE old_g VARCHAR(24);
 DECLARE ok_g INT;
 DECLARE EXIT HANDLER FOR SQLEXCEPTION BEGIN ROLLBACK; RESIGNAL; END;
 START TRANSACTION;
 CALL gear_service.party_actor(p_session,who_g,until_g);
 IF who_g IS NULL THEN ROLLBACK; SELECT 'DENIED'; LEAVE tx; END IF;
 CALL gear_service.party_right(who_g,'order.process',ok_g);
 IF COALESCE(ok_g,0)<>1 THEN ROLLBACK; SELECT 'DENIED'; LEAVE tx; END IF;
 SELECT state,version,attempt_id,buyer_id INTO old_g,ver_g,attempt_g,buyer_g
 FROM gear_calling_dev.orders WHERE id=p_id FOR UPDATE;
 IF old_g IS NULL THEN ROLLBACK; SELECT 'NOT_FOUND'; LEAVE tx; END IF;
 IF NOT (ver_g<=>p_version) THEN ROLLBACK; SELECT 'STALE_ORDER'; LEAVE tx; END IF;
 IF old_g IN ('CANCELLED','COMPLETED') THEN ROLLBACK; SELECT 'ORDER_CLOSED'; LEAVE tx; END IF;
 IF p_target IS NULL OR NOT ((old_g='PENDING' AND BINARY p_target='PREPARING')
 OR (old_g='PREPARING' AND BINARY p_target='SHIPPING')
 OR (old_g='SHIPPING' AND BINARY p_target='COMPLETED'))
 THEN ROLLBACK; SELECT 'INVALID_TRANSITION'; LEAVE tx; END IF;
 IF NOT EXISTS(SELECT 1 FROM gear_calling_dev.checkout_attempts
 WHERE id=attempt_g AND buyer_id=buyer_g AND state='COMMITTED' AND sim_result='SUCCESS' FOR SHARE)
 THEN ROLLBACK; SELECT 'UNPAID'; LEAVE tx; END IF;
 SET now_g=TIMESTAMPADD(SECOND,TIMESTAMPDIFF(SECOND,NOW(),UTC_TIMESTAMP()),SYSDATE(6));
 UPDATE gear_calling_dev.orders SET state=p_target,version=ver_g+1,completed_at=IF(p_target='COMPLETED',now_g,NULL)
 WHERE id=p_id AND version=ver_g AND state=old_g;
 IF ROW_COUNT()<>1 THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='ORDER_CHANGED'; END IF;
 INSERT INTO gear_calling_dev.order_history(order_id,version,actor_id,from_state,to_state,reason)
 VALUES(p_id,ver_g+1,who_g,old_g,p_target,'Order progress');
 INSERT INTO gear_calling_dev.audit_events(actor_id,action_code,resource_key,after_data)
 VALUES(who_g,'ORDER_ADVANCE',CONCAT('orders/',p_id),JSON_OBJECT('from',old_g,'to',p_target,'version',ver_g+1));
 IF until_g IS NULL OR until_g<=TIMESTAMPADD(SECOND,TIMESTAMPDIFF(SECOND,NOW(),UTC_TIMESTAMP()),SYSDATE(6))
 THEN ROLLBACK; SELECT 'DENIED'; LEAVE tx; END IF;
 COMMIT;
 SELECT CONCAT('CHANGED/',p_id,'/',ver_g+1,'/',p_target);
 END tx;
END$$
CREATE DEFINER='i4g_read'@'localhost' PROCEDURE sales_summary(p_session VARBINARY(128),p_start DATETIME(6),p_end DATETIME(6))
READS SQL DATA SQL SECURITY DEFINER
BEGIN
 IF @@session.autocommit<>1 THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='AUTOCOMMIT_REQUIRED'; END IF;
 SET TRANSACTION ISOLATION LEVEL READ COMMITTED;
 tx: BEGIN
 DECLARE who_g,count_g BIGINT UNSIGNED;
 DECLARE sum_g DECIMAL(40,0);
 DECLARE until_g DATETIME(6);
 DECLARE ok_g INT;
 DECLARE EXIT HANDLER FOR SQLEXCEPTION BEGIN ROLLBACK; RESIGNAL; END;
 START TRANSACTION;
 CALL gear_service.party_actor(p_session,who_g,until_g);
 IF who_g IS NULL THEN ROLLBACK; SELECT 'DENIED'; LEAVE tx; END IF;
 CALL gear_service.party_right(who_g,'reports.read',ok_g);
 IF COALESCE(ok_g,0)<>1 OR NOT EXISTS(SELECT 1 FROM gear_calling_dev.account_roles ar
 JOIN gear_calling_dev.roles r ON r.id=ar.role_id WHERE ar.account_id=who_g AND r.code='ADMIN' FOR SHARE)
 THEN ROLLBACK; SELECT 'DENIED'; LEAVE tx; END IF;
 IF p_start IS NULL OR p_end IS NULL OR p_start>=p_end THEN ROLLBACK; SELECT 'INVALID_DATE_RANGE'; LEAVE tx; END IF;
 SELECT COUNT(id),COALESCE(SUM(total),0) INTO count_g,sum_g
 FROM gear_calling_dev.orders WHERE state='COMPLETED' AND completed_at>=p_start AND completed_at<p_end;
 IF until_g IS NULL OR until_g<=TIMESTAMPADD(SECOND,TIMESTAMPDIFF(SECOND,NOW(),UTC_TIMESTAMP()),SYSDATE(6))
 THEN ROLLBACK; SELECT 'DENIED'; LEAVE tx; END IF;
 COMMIT;
 SELECT count_g AS completedCount,sum_g AS total;
 END tx;
END$$
DELIMITER ;
GRANT EXECUTE ON PROCEDURE gear_ops_lab.advance_order TO 'i4g_flow'@'localhost','i4g_write_api'@'%';
GRANT EXECUTE ON PROCEDURE gear_ops_lab.sales_summary TO 'i4g_read'@'localhost','i4g_read_api'@'%';
