UPDATE gear_calling_dev.skus SET unit_price=75000 WHERE id=107;
UPDATE gear_calling_dev.inventory SET on_hand=1 WHERE sku_id=103;
INSERT INTO gear_calling_dev.coupons(code,amount,valid_from,valid_until) VALUES ('LAB',10000,UTC_TIMESTAMP()-INTERVAL 1 DAY,UTC_TIMESTAMP()+INTERVAL 1 DAY);
-- Disposable integration schema only. Restrict result sets to the authenticated buyer.
INSERT INTO gear_delivery_lab.demo_policy VALUES ('LAB-ZONE-A',UTC_TIMESTAMP()-INTERVAL 1 DAY,UTC_TIMESTAMP()+INTERVAL 2 DAY);
INSERT INTO gear_delivery_lab.demo_policy VALUES ('LAB-OLD',UTC_TIMESTAMP()-INTERVAL 2 DAY,UTC_TIMESTAMP()-INTERVAL 1 DAY);
USE gear_status_lab;
GRANT SELECT ON gear_calling_dev.orders TO 'i4d_owner'@'localhost';
GRANT SELECT ON gear_calling_dev.order_lines TO 'i4d_owner'@'localhost';
GRANT SELECT ON gear_calling_dev.order_history TO 'i4d_owner'@'localhost';
GRANT SELECT ON gear_calling_dev.delivery_snapshots TO 'i4d_owner'@'localhost';
GRANT SELECT ON gear_calling_dev.order_shares TO 'i4d_owner'@'localhost';
DELIMITER $$
CREATE DEFINER='i4d_owner'@'localhost' PROCEDURE receipt(p_sid VARBINARY(128),p_id BIGINT UNSIGNED)
READS SQL DATA SQL SECURITY DEFINER
BEGIN
 DECLARE actor BIGINT UNSIGNED;
 DECLARE expiry DATETIME(6);
 DECLARE allowed INT;
 CALL gear_service.party_actor(p_sid,actor,expiry);
 CALL gear_service.party_right(actor,'order.own',allowed);
 IF allowed=1 AND expiry>UTC_TIMESTAMP(6) AND EXISTS(
   SELECT 1 FROM gear_calling_dev.orders WHERE id=p_id AND buyer_id=actor) THEN
  SELECT o.id,o.version,o.state,o.subtotal,o.delivery_fee AS deliveryFee,o.discount,o.total,
   DATE_FORMAT(o.placed_at,'%Y-%m-%dT%H:%i:%s.%fZ') AS placedAt,
   DATE_FORMAT(o.completed_at,'%Y-%m-%dT%H:%i:%s.%fZ') AS completedAt,
   d.recipient,d.phone,d.address_text AS address
   FROM gear_calling_dev.orders o JOIN gear_calling_dev.delivery_snapshots d ON d.order_id=o.id
   WHERE o.id=p_id AND o.buyer_id=actor;
  SELECT sku_id AS skuId,line_name AS label,quantity,unit_price AS unitPrice
   FROM gear_calling_dev.order_lines WHERE order_id=p_id ORDER BY id;
  SELECT account_id,amount FROM gear_calling_dev.order_shares WHERE order_id=p_id ORDER BY join_seq;
  SELECT version,to_state AS state,DATE_FORMAT(changed_at,'%Y-%m-%dT%H:%i:%s.%fZ') AS `at`
   FROM gear_calling_dev.order_history WHERE order_id=p_id ORDER BY version DESC;
 END IF;
END$$
CREATE DEFINER='party_owner'@'localhost' PROCEDURE host_room(p_sid VARBINARY(128),p_cart BIGINT UNSIGNED)
READS SQL DATA SQL SECURITY DEFINER
BEGIN
 DECLARE actor BIGINT UNSIGNED;
 DECLARE expiry DATETIME(6);
 CALL gear_service.party_actor(p_sid,actor,expiry);
 SELECT c.room_id FROM gear_calling_dev.carts c JOIN gear_calling_dev.rooms r ON c.room_id=r.id
 WHERE c.id=p_cart AND r.host_id=actor AND expiry>UTC_TIMESTAMP(6);
END$$
DELIMITER ;
GRANT EXECUTE ON PROCEDURE gear_status_lab.receipt TO 'i4d_owner'@'localhost';
GRANT EXECUTE ON PROCEDURE gear_status_lab.host_room TO 'party_owner'@'localhost';

-- Test-only fault injection. The API cannot read or change this flag.
CREATE TABLE fault (active BOOLEAN NOT NULL);
INSERT INTO fault VALUES (FALSE);
USE gear_calling_dev;
DELIMITER $$
GRANT TRIGGER ON gear_calling_dev.order_history TO 'guard_owner'@'localhost'$$
GRANT SELECT ON gear_status_lab.fault TO 'guard_owner'@'localhost'$$
CREATE DEFINER='guard_owner'@'localhost' TRIGGER be07_history BEFORE INSERT ON order_history FOR EACH ROW
BEGIN
 IF (SELECT active FROM gear_status_lab.fault) THEN
  SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='TEST_HISTORY_FAILURE';
 END IF;
END$$
DELIMITER ;
