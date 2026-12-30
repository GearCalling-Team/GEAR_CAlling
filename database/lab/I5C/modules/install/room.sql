-- I.4C, only for isolated validation after I.4B
CREATE DATABASE gear_room_lab CHARACTER SET utf8mb4 COLLATE utf8mb4_0900_ai_ci;
USE gear_room_lab;
CREATE USER 'i4c_read_owner'@'localhost' ACCOUNT LOCK;
CREATE USER 'i4c_edit_owner'@'localhost' ACCOUNT LOCK;
GRANT EXECUTE ON PROCEDURE gear_service.party_actor TO 'i4c_read_owner'@'localhost','i4c_edit_owner'@'localhost';
GRANT EXECUTE ON PROCEDURE gear_service.party_right TO 'i4c_read_owner'@'localhost','i4c_edit_owner'@'localhost';
GRANT SELECT(id,host_id,version,state) ON gear_calling_dev.rooms TO 'i4c_read_owner'@'localhost','i4c_edit_owner'@'localhost';
GRANT SELECT(room_id,account_id) ON gear_calling_dev.room_members TO 'i4c_read_owner'@'localhost','i4c_edit_owner'@'localhost';
GRANT SELECT(id,room_id,account_id,version) ON gear_calling_dev.carts TO 'i4c_read_owner'@'localhost','i4c_edit_owner'@'localhost';
GRANT SELECT(id,cart_id,sku_id,added_by,quantity,seen_price) ON gear_calling_dev.cart_lines TO 'i4c_read_owner'@'localhost','i4c_edit_owner'@'localhost';
GRANT SELECT(id,room_id,approved_sku,closed_at) ON gear_calling_dev.food_polls TO 'i4c_read_owner'@'localhost','i4c_edit_owner'@'localhost';
GRANT SELECT(poll_id,sku_id,account_id) ON gear_calling_dev.food_votes TO 'i4c_read_owner'@'localhost','i4c_edit_owner'@'localhost';
GRANT UPDATE(version) ON gear_calling_dev.rooms TO 'i4c_edit_owner'@'localhost';
GRANT UPDATE(version) ON gear_calling_dev.carts TO 'i4c_edit_owner'@'localhost';
GRANT UPDATE(approved_sku) ON gear_calling_dev.food_polls TO 'i4c_edit_owner'@'localhost';
GRANT INSERT(cart_id,sku_id,added_by,quantity,seen_price),UPDATE(quantity,seen_price),DELETE ON gear_calling_dev.cart_lines TO 'i4c_edit_owner'@'localhost';
GRANT SELECT(id,product_id,status,unit_price) ON gear_calling_dev.skus TO 'i4c_edit_owner'@'localhost';
GRANT SELECT(id,kind) ON gear_calling_dev.products TO 'i4c_edit_owner'@'localhost';
GRANT SELECT(sku_id,on_hand) ON gear_calling_dev.inventory TO 'i4c_edit_owner'@'localhost';
GRANT INSERT(actor_id,action_code,resource_key,after_data) ON gear_calling_dev.audit_events TO 'i4c_edit_owner'@'localhost';

DELIMITER $$
CREATE DEFINER='i4c_read_owner'@'localhost' PROCEDURE room_read(
 p_session VARBINARY(128),p_room BIGINT UNSIGNED,p_mode VARCHAR(16),p_page INT,p_size INT)
READS SQL DATA SQL SECURITY DEFINER
BEGIN
 IF @@session.autocommit<>1 THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='AUTOCOMMIT_REQUIRED'; END IF;
 SET TRANSACTION ISOLATION LEVEL READ COMMITTED;
 tx: BEGIN
 DECLARE a,rv,cid,cv,total_n,skip_n BIGINT UNSIGNED;
 DECLARE expiry DATETIME(6);
 DECLARE ok INT;
 DECLARE EXIT HANDLER FOR SQLEXCEPTION BEGIN ROLLBACK; RESIGNAL; END;
 START TRANSACTION;
 CALL gear_service.party_actor(p_session,a,expiry);
 IF a IS NULL THEN ROLLBACK; SELECT 'DENIED'; LEAVE tx; END IF;
 CALL gear_service.party_right(a,'room.join',ok);
 IF COALESCE(ok,0)<>1 THEN ROLLBACK; SELECT 'DENIED'; LEAVE tx; END IF;
 SELECT version INTO rv FROM gear_calling_dev.rooms WHERE id=p_room FOR SHARE;
 IF rv IS NULL OR NOT EXISTS(SELECT 1 FROM gear_calling_dev.room_members WHERE room_id=p_room AND account_id=a FOR SHARE)
 THEN ROLLBACK; SELECT 'DENIED'; LEAVE tx; END IF;
 IF expiry IS NULL OR expiry<=TIMESTAMPADD(SECOND,TIMESTAMPDIFF(SECOND,NOW(),UTC_TIMESTAMP()),SYSDATE(6))
 THEN ROLLBACK; SELECT 'DENIED'; LEAVE tx; END IF;
 IF BINARY p_mode='POLLS' THEN
  IF COALESCE(p_page,0)<1 OR COALESCE(p_size,0) NOT IN (9,12) THEN ROLLBACK; SELECT 'INVALID_PAGE'; LEAVE tx; END IF;
  SET skip_n=(p_page-1)*p_size;
  SELECT COUNT(id) INTO total_n FROM gear_calling_dev.food_polls WHERE room_id=p_room;
  SELECT 'POLLS' AS result,rv AS room_version,total_n AS total_count;
  SELECT f.id,f.closed_at,f.approved_sku,v.sku_id AS my_vote
  FROM gear_calling_dev.food_polls f
  LEFT JOIN gear_calling_dev.food_votes v ON v.poll_id=f.id AND v.account_id=a
  WHERE f.room_id=p_room ORDER BY f.id DESC LIMIT skip_n,p_size;
 ELSEIF BINARY p_mode='CART' THEN
  CALL gear_service.party_right(a,'cart.own',ok);
  IF COALESCE(ok,0)<>1 THEN ROLLBACK; SELECT 'DENIED'; LEAVE tx; END IF;
  SELECT id,version INTO cid,cv FROM gear_calling_dev.carts WHERE room_id=p_room AND account_id IS NULL FOR SHARE;
  IF cid IS NULL THEN ROLLBACK; SELECT 'NO_CART'; LEAVE tx; END IF;
  SELECT 'CART' AS result,rv AS room_version,cid AS cart_id,cv AS cart_version,
    COALESCE(SUM(quantity*seen_price),0) AS subtotal FROM gear_calling_dev.cart_lines WHERE cart_id=cid;
  SELECT id,sku_id,added_by,quantity,seen_price FROM gear_calling_dev.cart_lines WHERE cart_id=cid ORDER BY id;
 ELSE ROLLBACK; SELECT 'INVALID'; LEAVE tx;
 END IF;
 COMMIT;
 END tx;
END$$
CREATE DEFINER='i4c_edit_owner'@'localhost' PROCEDURE room_change(
 p_session VARBINARY(128),p_action VARCHAR(20),p_room BIGINT UNSIGNED,p_cart BIGINT UNSIGNED,
 p_rv BIGINT UNSIGNED,p_cv BIGINT UNSIGNED,p_line BIGINT UNSIGNED,p_poll BIGINT UNSIGNED,
 p_sku BIGINT UNSIGNED,p_qty VARCHAR(32),p_price VARCHAR(64))
MODIFIES SQL DATA SQL SECURITY DEFINER
BEGIN
 IF @@session.autocommit<>1 THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='AUTOCOMMIT_REQUIRED'; END IF;
 SET TRANSACTION ISOLATION LEVEL READ COMMITTED;
 tx: BEGIN
 DECLARE a,rid,h,rv,cid,cv,old_q,q,used_n,target_line,chosen,poll_key BIGINT UNSIGNED;
 DECLARE price_v,old_price DECIMAL(18,0);
 DECLARE expiry,closed_time DATETIME(6);
 DECLARE st,item_kind VARCHAR(32);
 DECLARE ok INT;
 DECLARE EXIT HANDLER FOR SQLEXCEPTION BEGIN ROLLBACK; RESIGNAL; END;
 START TRANSACTION;
 CALL gear_service.party_actor(p_session,a,expiry);
 IF a IS NULL THEN ROLLBACK; SELECT 'DENIED'; LEAVE tx; END IF;
 CALL gear_service.party_right(a,'room.join',ok);
 IF COALESCE(ok,0)<>1 THEN ROLLBACK; SELECT 'DENIED'; LEAVE tx; END IF;
 CALL gear_service.party_right(a,'cart.own',ok);
 IF COALESCE(ok,0)<>1 THEN ROLLBACK; SELECT 'DENIED'; LEAVE tx; END IF;
 IF p_action IS NULL OR BINARY p_action NOT IN ('SET','REMOVE_OWN','REMOVE_HOST','APPROVE') THEN ROLLBACK; SELECT 'INVALID'; LEAVE tx; END IF;
 SET rid=p_room;
 IF rid IS NULL AND p_action<>'APPROVE' THEN
  SELECT room_id INTO rid FROM gear_calling_dev.carts WHERE id=p_cart AND account_id IS NULL;
 END IF;
 SELECT host_id,version,state INTO h,rv,st FROM gear_calling_dev.rooms WHERE id=rid FOR UPDATE;
 IF h IS NULL OR NOT EXISTS(SELECT 1 FROM gear_calling_dev.room_members WHERE room_id=rid AND account_id=a FOR SHARE)
 OR (p_action IN ('REMOVE_HOST','APPROVE') AND a<>h)
 THEN ROLLBACK; SELECT 'DENIED'; LEAVE tx; END IF;
 IF st<>'OPEN' THEN ROLLBACK; SELECT 'ROOM_CLOSED'; LEAVE tx; END IF;
 SELECT id,version INTO cid,cv FROM gear_calling_dev.carts WHERE room_id=rid AND account_id IS NULL FOR UPDATE;
 IF cid IS NULL OR (p_cart IS NULL AND p_action<>'APPROVE') OR (p_cart IS NOT NULL AND p_cart<>cid)
 THEN ROLLBACK; SELECT 'DENIED'; LEAVE tx; END IF;
 IF NOT (rv<=>p_rv) THEN ROLLBACK; SELECT 'STALE_ROOM'; LEAVE tx; END IF;
 IF NOT (cv<=>p_cv) THEN ROLLBACK; SELECT 'STALE_CART'; LEAVE tx; END IF;
 IF p_action IN ('REMOVE_OWN','REMOVE_HOST') THEN
  IF p_line IS NULL OR p_poll IS NOT NULL OR p_sku IS NOT NULL OR p_qty IS NOT NULL OR p_price IS NOT NULL
  THEN ROLLBACK; SELECT 'INVALID'; LEAVE tx; END IF;
  DELETE FROM gear_calling_dev.cart_lines WHERE id=p_line AND cart_id=cid AND (p_action='REMOVE_HOST' OR added_by=a);
  IF ROW_COUNT()<>1 THEN ROLLBACK; SELECT 'DENIED'; LEAVE tx; END IF;
  SET target_line=p_line;
 ELSE
  IF p_line IS NOT NULL OR (p_action='SET' AND p_poll IS NOT NULL) OR (p_action='APPROVE' AND p_poll IS NULL)
   OR p_qty IS NULL OR NOT REGEXP_LIKE(p_qty,'^[1-9][0-9]{0,5}$') OR REGEXP_LIKE(p_qty,'[^0-9]')
   THEN ROLLBACK; SELECT 'INVALID'; LEAVE tx; END IF;
  SET q=CAST(p_qty AS UNSIGNED);
  IF p_action='APPROVE' THEN
   SELECT id,closed_at,approved_sku INTO poll_key,closed_time,chosen FROM gear_calling_dev.food_polls
   WHERE id=p_poll AND room_id=rid FOR UPDATE;
   IF poll_key IS NULL THEN ROLLBACK; SELECT 'DENIED'; LEAVE tx; END IF;
   IF chosen IS NOT NULL THEN ROLLBACK; SELECT 'ALREADY_APPROVED'; LEAVE tx; END IF;
   IF closed_time IS NULL THEN ROLLBACK; SELECT 'POLL_OPEN'; LEAVE tx; END IF;
   IF NOT EXISTS(SELECT 1 FROM gear_calling_dev.food_votes v JOIN gear_calling_dev.room_members m
      ON m.room_id=rid AND m.account_id=v.account_id WHERE v.poll_id=p_poll AND v.sku_id=p_sku)
    THEN ROLLBACK; SELECT 'NOT_VOTED'; LEAVE tx; END IF;
  END IF;
  SELECT s.unit_price,p.kind INTO price_v,item_kind FROM gear_calling_dev.skus s
    JOIN gear_calling_dev.products p ON p.id=s.product_id WHERE s.id=p_sku AND s.status='LIVE' FOR SHARE;
  IF price_v IS NULL OR item_kind NOT IN ('GEAR','FOOD','RENTAL') OR (p_action='APPROVE' AND item_kind<>'FOOD')
   THEN ROLLBACK; SELECT 'UNAVAILABLE'; LEAVE tx; END IF;
  IF p_price IS NULL OR BINARY p_price<>BINARY CAST(price_v AS CHAR) THEN ROLLBACK; SELECT 'PRICE_CHANGED'; LEAVE tx; END IF;
  SELECT id,quantity,seen_price INTO target_line,old_q,old_price FROM gear_calling_dev.cart_lines
    WHERE cart_id=cid AND added_by=a AND sku_id=p_sku FOR UPDATE;
  IF p_action='APPROVE' THEN
   IF old_price IS NOT NULL AND old_price<>price_v THEN ROLLBACK; SELECT 'PRICE_CHANGED'; LEAVE tx; END IF;
   SET q=q+COALESCE(old_q,0);
  END IF;
  IF q>999999 OR q*price_v>999999999999999999 THEN ROLLBACK; SELECT 'AMOUNT_RANGE'; LEAVE tx; END IF;
  SELECT COALESCE(SUM(quantity),0) INTO used_n FROM gear_calling_dev.cart_lines WHERE cart_id=cid AND sku_id=p_sku AND added_by<>a;
  IF item_kind<>'RENTAL' AND NOT EXISTS(SELECT 1 FROM gear_calling_dev.inventory WHERE sku_id=p_sku AND on_hand>=q+used_n FOR SHARE)
    THEN ROLLBACK; SELECT 'SHORT'; LEAVE tx; END IF;
  IF p_action='SET' AND old_q=q AND old_price=price_v THEN ROLLBACK; SELECT CONCAT('UNCHANGED/',rv,'/',cv,'/',rid,'/',cid); LEAVE tx; END IF;
  IF target_line IS NULL THEN
   INSERT INTO gear_calling_dev.cart_lines(cart_id,added_by,sku_id,quantity,seen_price) VALUES(cid,a,p_sku,q,price_v);
   SET target_line=LAST_INSERT_ID();
  ELSE
   UPDATE gear_calling_dev.cart_lines SET quantity=q,seen_price=price_v WHERE id=target_line AND cart_id=cid AND added_by=a;
  END IF;
  IF p_action='APPROVE' THEN
   UPDATE gear_calling_dev.food_polls SET approved_sku=p_sku WHERE id=p_poll AND room_id=rid AND approved_sku IS NULL;
   IF ROW_COUNT()<>1 THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='POLL_CHANGED'; END IF;
  END IF;
 END IF;
 UPDATE gear_calling_dev.carts SET version=version+1 WHERE id=cid AND version=cv;
 IF ROW_COUNT()<>1 THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='CART_CHANGED'; END IF;
 UPDATE gear_calling_dev.rooms SET version=version+1 WHERE id=rid AND version=rv;
 IF ROW_COUNT()<>1 THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='ROOM_CHANGED'; END IF;
 INSERT INTO gear_calling_dev.audit_events(actor_id,action_code,resource_key,after_data)
 VALUES(a,CONCAT('ROOM_',p_action),CONCAT('rooms/',rid),JSON_OBJECT('lineId',target_line,'cartId',cid,'pollId',p_poll,'roomVersion',rv+1,'cartVersion',cv+1));
 IF expiry IS NULL OR expiry<=TIMESTAMPADD(SECOND,TIMESTAMPDIFF(SECOND,NOW(),UTC_TIMESTAMP()),SYSDATE(6))
 THEN ROLLBACK; SELECT 'DENIED'; LEAVE tx; END IF;
 COMMIT;
 SELECT CONCAT('CHANGED/',rv+1,'/',cv+1,'/',rid,'/',cid);
 END tx;
END$$
DELIMITER ;
GRANT EXECUTE ON PROCEDURE gear_room_lab.room_read TO 'i4c_read_owner'@'localhost','i4c_read_api'@'%';
GRANT EXECUTE ON PROCEDURE gear_room_lab.room_change TO 'i4c_edit_owner'@'localhost','i4c_edit_api'@'%';
