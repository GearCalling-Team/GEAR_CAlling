-- LAB only. No direct privileges for the service login.
USE gear_room_lab;
CREATE USER 'i6f_owner'@'localhost' ACCOUNT LOCK;
GRANT EXECUTE ON PROCEDURE gear_service.party_actor TO 'i6f_owner'@'localhost';
GRANT EXECUTE ON PROCEDURE gear_service.party_right TO 'i6f_owner'@'localhost';
GRANT SELECT(id,name,host_id,state,version,budget) ON gear_calling_dev.rooms TO 'i6f_owner'@'localhost';
GRANT SELECT(room_id,account_id,join_seq) ON gear_calling_dev.room_members TO 'i6f_owner'@'localhost';
GRANT SELECT(room_id,account_id) ON gear_calling_dev.room_cohosts TO 'i6f_owner'@'localhost';
GRANT SELECT(id,room_id) ON gear_calling_dev.carts TO 'i6f_owner'@'localhost';
GRANT SELECT(cart_id,quantity,seen_price) ON gear_calling_dev.cart_lines TO 'i6f_owner'@'localhost';
DELIMITER $$
CREATE DEFINER='i6f_owner'@'localhost' PROCEDURE party_read(
 p_session VARBINARY(128),p_mode VARCHAR(12),p_room BIGINT UNSIGNED,p_page INT,p_size INT)
READS SQL DATA SQL SECURITY DEFINER
BEGIN
 IF @@session.autocommit<>1 THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='AUTOCOMMIT_REQUIRED'; END IF;
 SET TRANSACTION ISOLATION LEVEL REPEATABLE READ;
 tx: BEGIN
 DECLARE actor_f,rv_f,offset_f,host_f BIGINT UNSIGNED;
 DECLARE expiry_f DATETIME(6);
 DECLARE ok_f INT;
 DECLARE state_f VARCHAR(24);
 DECLARE EXIT HANDLER FOR SQLEXCEPTION BEGIN ROLLBACK; RESIGNAL; END;
 START TRANSACTION;
 CALL gear_service.party_actor(p_session,actor_f,expiry_f);
 IF actor_f IS NULL THEN ROLLBACK; SELECT 'DENIED'; LEAVE tx; END IF;
 CALL gear_service.party_right(actor_f,'room.join',ok_f);
 IF COALESCE(ok_f,0)<>1 THEN ROLLBACK; SELECT 'DENIED'; LEAVE tx; END IF;
 IF BINARY p_mode='MINE' THEN
  IF COALESCE(p_page,0)<1 OR COALESCE(p_size,0) NOT IN (9,12) THEN ROLLBACK; SELECT 'INVALID_PAGE'; LEAVE tx; END IF;
  SET offset_f=(p_page-1)*p_size;
 ELSEIF BINARY p_mode IN ('ROOM','BUDGET') THEN
  SELECT version,host_id,state INTO rv_f,host_f,state_f FROM gear_calling_dev.rooms WHERE id=p_room FOR SHARE;
  IF rv_f IS NULL OR NOT EXISTS(SELECT 1 FROM gear_calling_dev.room_members WHERE room_id=p_room AND account_id=actor_f FOR SHARE)
  THEN ROLLBACK; SELECT 'DENIED'; LEAVE tx; END IF;
 ELSE ROLLBACK; SELECT 'INVALID'; LEAVE tx;
 END IF;
 IF expiry_f IS NULL OR expiry_f<=TIMESTAMPADD(SECOND,TIMESTAMPDIFF(SECOND,NOW(),UTC_TIMESTAMP()),SYSDATE(6))
 THEN ROLLBACK; SELECT 'DENIED'; LEAVE tx; END IF;
 IF BINARY p_mode='MINE' THEN
  SELECT r.id,r.name,r.state,r.version FROM gear_calling_dev.room_members m JOIN gear_calling_dev.rooms r ON r.id=m.room_id
  WHERE m.account_id=actor_f ORDER BY r.id DESC LIMIT offset_f,p_size;
 ELSEIF BINARY p_mode='ROOM' THEN
  SELECT r.id,r.name,r.state,r.version,m.account_id,m.join_seq,
    CASE WHEN m.account_id=host_f THEN 'HOST' WHEN h.account_id IS NOT NULL THEN 'CO_HOST' ELSE 'MEMBER' END
  FROM gear_calling_dev.rooms r JOIN gear_calling_dev.room_members m ON m.room_id=r.id
  LEFT JOIN gear_calling_dev.room_cohosts h ON h.room_id=r.id AND h.account_id=m.account_id
  WHERE r.id=p_room ORDER BY m.join_seq,m.account_id;
 ELSE
  CALL gear_service.party_right(actor_f,'cart.own',ok_f);
  IF COALESCE(ok_f,0)<>1 THEN ROLLBACK; SELECT 'DENIED'; LEAVE tx; END IF;
  IF state_f NOT IN ('OPEN','LOCKED') THEN ROLLBACK; SELECT 'ROOM_CLOSED'; LEAVE tx; END IF;
  SELECT r.budget,COALESCE(SUM(l.quantity*l.seen_price),0),COALESCE(SUM(l.quantity*l.seen_price),0)>r.budget
  FROM gear_calling_dev.rooms r JOIN gear_calling_dev.carts c ON c.room_id=r.id
  LEFT JOIN gear_calling_dev.cart_lines l ON l.cart_id=c.id WHERE r.id=p_room GROUP BY r.id,r.budget;
 END IF;
 COMMIT;
 END tx;
END$$
DELIMITER ;
GRANT EXECUTE ON PROCEDURE gear_room_lab.party_read TO 'i6f_owner'@'localhost','i6f_api'@'%';
