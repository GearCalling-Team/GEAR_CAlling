-- Match the disposable delivery policy used by checkout_preview. No quote is issued here.
USE gear_room_lab;
GRANT SELECT(code,amount,valid_from,valid_until) ON gear_calling_dev.coupons TO 'i4c_read_owner'@'localhost';
DELIMITER $$
CREATE DEFINER='i4c_read_owner'@'localhost' PROCEDURE budget_read(
 p_session VARBINARY(128),p_room BIGINT UNSIGNED,p_coupon VARCHAR(40))
READS SQL DATA SQL SECURITY DEFINER
BEGIN
 SET TRANSACTION ISOLATION LEVEL REPEATABLE READ;
 tx: BEGIN
 DECLARE actor,rv,cid,cv BIGINT UNSIGNED;
 DECLARE expiry DATETIME(6);
 DECLARE allowed INT;
 DECLARE st VARCHAR(20);
 DECLARE cap,sub,discount_n DECIMAL(40,0);
 DECLARE EXIT HANDLER FOR SQLEXCEPTION BEGIN ROLLBACK; RESIGNAL; END;
 START TRANSACTION;
 CALL gear_service.party_actor(p_session,actor,expiry);
 CALL gear_service.party_right(actor,'room.join',allowed);
 IF actor IS NULL OR COALESCE(allowed,0)<>1 OR expiry IS NULL OR expiry<=UTC_TIMESTAMP(6)
 THEN ROLLBACK; SELECT 'DENIED' problem; LEAVE tx; END IF;
 CALL gear_service.party_right(actor,'cart.own',allowed);
 SELECT r.version,r.state,r.budget,c.id,c.version INTO rv,st,cap,cid,cv
 FROM gear_calling_dev.rooms r JOIN gear_calling_dev.room_members m ON m.room_id=r.id
 JOIN gear_calling_dev.carts c ON c.room_id=r.id AND c.account_id IS NULL
 WHERE r.id=p_room AND m.account_id=actor;
 IF rv IS NULL OR COALESCE(allowed,0)<>1 THEN ROLLBACK; SELECT 'DENIED' problem; LEAVE tx; END IF;
 IF st NOT IN ('OPEN','LOCKED') THEN ROLLBACK; SELECT 'CLOSED' problem; LEAVE tx; END IF;
 SELECT COALESCE(SUM(quantity*seen_price),0) INTO sub FROM gear_calling_dev.cart_lines WHERE cart_id=cid;
 SET discount_n=0;
 SET p_coupon=UPPER(TRIM(COALESCE(p_coupon,'')));
 IF p_coupon IS NOT NULL AND p_coupon<>'' THEN
   SELECT MAX(amount) INTO discount_n FROM gear_calling_dev.coupons
   WHERE code=p_coupon AND valid_from<=UTC_TIMESTAMP(6) AND valid_until>UTC_TIMESTAMP(6);
   IF discount_n IS NULL THEN ROLLBACK; SELECT 'COUPON_INVALID' problem; LEAVE tx; END IF;
 END IF;
 SELECT rv room_version,cv cart_version,cap budget_limit,sub subtotal,
   IF(sub=0 AND NOT EXISTS(SELECT 1 FROM gear_calling_dev.cart_lines WHERE cart_id=cid),0,30000) delivery_fee,
   LEAST(sub,discount_n) discount;
 SELECT account_id FROM gear_calling_dev.room_members WHERE room_id=p_room ORDER BY join_seq;
 COMMIT;
 END tx;
END$$
DELIMITER ;
GRANT EXECUTE ON PROCEDURE gear_room_lab.budget_read TO 'i4c_read_owner'@'localhost';
