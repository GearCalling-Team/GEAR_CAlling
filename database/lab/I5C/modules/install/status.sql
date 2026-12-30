CREATE DATABASE gear_status_lab CHARACTER SET utf8mb4 COLLATE utf8mb4_0900_ai_ci;
USE gear_status_lab;
CREATE USER 'i4d_owner'@'localhost' ACCOUNT LOCK;
GRANT EXECUTE ON PROCEDURE gear_service.party_actor TO 'i4d_owner'@'localhost';
GRANT EXECUTE ON PROCEDURE gear_service.party_right TO 'i4d_owner'@'localhost';
GRANT SELECT(id,buyer_id,request_key,state,failure_code) ON gear_calling_dev.checkout_attempts TO 'i4d_owner'@'localhost';
GRANT SELECT(id,buyer_id,attempt_id) ON gear_calling_dev.orders TO 'i4d_owner'@'localhost';
DELIMITER $$
CREATE DEFINER='i4d_owner'@'localhost' PROCEDURE checkout_status(IN p_session VARBINARY(128),IN p_key BLOB)
READS SQL DATA SQL SECURITY DEFINER
BEGIN
 IF @@session.autocommit<>1 THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='AUTOCOMMIT_REQUIRED'; END IF;
 SET TRANSACTION ISOLATION LEVEL READ COMMITTED;
 tx: BEGIN
 DECLARE uid_d,oid_d BIGINT UNSIGNED;
 DECLARE expiry_d DATETIME(6);
 DECLARE allowed_d INT;
 DECLARE state_d VARCHAR(20);
 DECLARE reason_d VARCHAR(64);
 DECLARE EXIT HANDLER FOR SQLEXCEPTION BEGIN ROLLBACK; RESIGNAL; END;
 START TRANSACTION;
 CALL gear_service.party_actor(p_session,uid_d,expiry_d);
 IF uid_d IS NULL THEN ROLLBACK; SELECT 'DENIED'; LEAVE tx; END IF;
 CALL gear_service.party_right(uid_d,'order.own',allowed_d);
 IF COALESCE(allowed_d,0)<>1 THEN ROLLBACK; SELECT 'DENIED'; LEAVE tx; END IF;
 IF COALESCE(OCTET_LENGTH(p_key),0) NOT BETWEEN 1 AND 96 OR OCTET_LENGTH(TRIM(p_key))=0
 THEN ROLLBACK; SELECT 'INVALID_KEY'; LEAVE tx; END IF;
 SELECT t.state,o.id,t.failure_code INTO state_d,oid_d,reason_d
 FROM gear_calling_dev.checkout_attempts t
 LEFT JOIN gear_calling_dev.orders o ON o.attempt_id=t.id AND o.buyer_id=t.buyer_id
 WHERE t.buyer_id=uid_d AND t.request_key=UNHEX(SHA2(p_key,256)) FOR SHARE;
 IF expiry_d IS NULL OR expiry_d<=TIMESTAMPADD(SECOND,TIMESTAMPDIFF(SECOND,NOW(),UTC_TIMESTAMP()),SYSDATE(6))
 THEN ROLLBACK; SELECT 'DENIED'; LEAVE tx; END IF;
 IF state_d IS NULL THEN ROLLBACK; SELECT 'NOT_FOUND'; LEAVE tx; END IF;
 IF state_d NOT IN ('PENDING','FAILED','COMMITTED') OR (state_d='COMMITTED')<>(oid_d IS NOT NULL)
 THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='ATTEMPT_INCONSISTENT'; END IF;
 COMMIT;
 SELECT state_d AS state,oid_d AS orderId,
 CASE WHEN state_d='FAILED' THEN IF(reason_d='PAYMENT_FAILED','PAYMENT_FAILED','CHECKOUT_FAILED') ELSE NULL END AS failureCode;
 END tx;
END$$
DELIMITER ;
GRANT EXECUTE ON PROCEDURE gear_status_lab.checkout_status TO 'i4d_owner'@'localhost','i4d_api'@'%';
