CREATE DATABASE gear_delivery_lab CHARACTER SET utf8mb4 COLLATE utf8mb4_0900_ai_ci;
USE gear_delivery_lab;
-- Synthetic, exact LAB route. Never store real customer addresses here.
CREATE TABLE demo_policy (
 route_key VARBINARY(64) PRIMARY KEY,
 starts_at DATETIME(6) NOT NULL,
 ends_at DATETIME(6) NOT NULL,
 CHECK(ends_at>starts_at)
) ENGINE=InnoDB;

CREATE USER 'i4m_owner'@'localhost' ACCOUNT LOCK;
GRANT EXECUTE ON PROCEDURE gear_service.party_actor TO 'i4m_owner'@'localhost';
GRANT EXECUTE ON PROCEDURE gear_service.party_right TO 'i4m_owner'@'localhost';
GRANT SELECT ON gear_delivery_lab.demo_policy TO 'i4m_owner'@'localhost';
GRANT SELECT(id,account_id,room_id,version) ON gear_calling_dev.carts TO 'i4m_owner'@'localhost';
GRANT SELECT(cart_id,added_by) ON gear_calling_dev.cart_lines TO 'i4m_owner'@'localhost';
GRANT SELECT(id,host_id,state,version) ON gear_calling_dev.rooms TO 'i4m_owner'@'localhost';
GRANT SELECT(room_id,account_id) ON gear_calling_dev.room_members TO 'i4m_owner'@'localhost';
DELIMITER $$
CREATE DEFINER='i4m_owner'@'localhost' PROCEDURE delivery_quote(
 p_session VARBINARY(128),p_cart BIGINT UNSIGNED,p_recipient TEXT,p_phone TEXT,p_address TEXT)
READS SQL DATA SQL SECURITY DEFINER
BEGIN
 IF @@session.autocommit<>1 THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='AUTOCOMMIT_REQUIRED'; END IF;
 SET TRANSACTION ISOLATION LEVEL READ COMMITTED;
 tx: BEGIN
 DECLARE actor_m,room_m,host_m,cv_m,rv_m BIGINT UNSIGNED;
 DECLARE expiry_m,start_m,end_m,now_m DATETIME(6);
 DECLARE ok_m INT;
 DECLARE state_m VARCHAR(24);
 DECLARE EXIT HANDLER FOR SQLEXCEPTION BEGIN ROLLBACK; RESIGNAL; END;
 START TRANSACTION;
 CALL gear_service.party_actor(p_session,actor_m,expiry_m);
 IF actor_m IS NULL THEN ROLLBACK; SELECT 'DENIED'; LEAVE tx; END IF;
 CALL gear_service.party_right(actor_m,'order.own',ok_m);
 IF COALESCE(ok_m,0)<>1 THEN ROLLBACK; SELECT 'DENIED'; LEAVE tx; END IF;
 CALL gear_service.party_right(actor_m,'cart.own',ok_m);
 IF COALESCE(ok_m,0)<>1 THEN ROLLBACK; SELECT 'DENIED'; LEAVE tx; END IF;
 SELECT room_id INTO room_m FROM gear_calling_dev.carts WHERE id=p_cart;
 IF room_m IS NULL THEN
  SELECT version INTO cv_m FROM gear_calling_dev.carts WHERE id=p_cart AND account_id=actor_m AND room_id IS NULL FOR SHARE;
 ELSE
  CALL gear_service.party_right(actor_m,'room.create',ok_m);
  IF COALESCE(ok_m,0)<>1 THEN ROLLBACK; SELECT 'DENIED'; LEAVE tx; END IF;
  SELECT host_id,state,version INTO host_m,state_m,rv_m FROM gear_calling_dev.rooms WHERE id=room_m FOR SHARE;
  IF host_m IS NULL OR actor_m<>host_m OR NOT EXISTS(
    SELECT 1 FROM gear_calling_dev.room_members WHERE room_id=room_m AND account_id=actor_m FOR SHARE)
  THEN ROLLBACK; SELECT 'DENIED'; LEAVE tx; END IF;
  IF state_m NOT IN ('OPEN','LOCKED') THEN ROLLBACK; SELECT 'ROOM_CLOSED'; LEAVE tx; END IF;
  SELECT version INTO cv_m FROM gear_calling_dev.carts WHERE id=p_cart AND account_id IS NULL AND room_id=room_m FOR SHARE;
 END IF;
 IF cv_m IS NULL THEN ROLLBACK; SELECT 'DENIED'; LEAVE tx; END IF;
 IF NOT EXISTS(SELECT 1 FROM gear_calling_dev.cart_lines WHERE cart_id=p_cart AND (room_m IS NOT NULL OR added_by=actor_m))
 THEN ROLLBACK; SELECT 'EMPTY_CART'; LEAVE tx; END IF;
 SET p_recipient=TRIM(p_recipient),p_phone=TRIM(p_phone),p_address=TRIM(p_address);
 IF COALESCE(CHAR_LENGTH(p_recipient),0) NOT BETWEEN 1 AND 120 OR COALESCE(CHAR_LENGTH(p_address),0) NOT BETWEEN 1 AND 500
 OR p_phone IS NULL OR NOT REGEXP_LIKE(p_phone,'^[+]?[0-9]{9,15}$')
 OR REGEXP_LIKE(CONCAT(p_recipient,p_phone,p_address),'[[:cntrl:]]')
 OR NOT REGEXP_LIKE(p_recipient,'[^[:space:]]') OR NOT REGEXP_LIKE(p_address,'[^[:space:]]')
 THEN ROLLBACK; SELECT 'INVALID_ADDRESS'; LEAVE tx; END IF;
 SELECT starts_at,ends_at INTO start_m,end_m FROM demo_policy WHERE route_key=BINARY p_address FOR SHARE;
 SET now_m=TIMESTAMPADD(SECOND,TIMESTAMPDIFF(SECOND,NOW(),UTC_TIMESTAMP()),SYSDATE(6));
 IF expiry_m IS NULL OR expiry_m<=now_m THEN ROLLBACK; SELECT 'DENIED'; LEAVE tx; END IF;
 IF start_m IS NULL THEN ROLLBACK; SELECT 'OUT_OF_ZONE'; LEAVE tx; END IF;
 IF now_m<start_m OR now_m>=end_m THEN ROLLBACK; SELECT 'POLICY_INACTIVE'; LEAVE tx; END IF;
 COMMIT;
 SELECT IF(room_m IS NULL,0,30000) AS fee,'FIXED' AS fee_mode,0 AS requiresApproval,
 cv_m AS cartVersion,rv_m AS roomVersion;
 END tx;
END$$
DELIMITER ;
GRANT EXECUTE ON PROCEDURE gear_delivery_lab.delivery_quote TO 'i4m_owner'@'localhost','i4m_api'@'%';
