-- Disposable LAB. Keep the I6G ownership rules and return typed, paged snapshots.
USE gear_status_lab;
DELIMITER $$
CREATE DEFINER='i4d_owner'@'localhost' PROCEDURE orders_page(
 p_session VARBINARY(128), p_mode VARCHAR(10), p_id BIGINT UNSIGNED,
 p_state VARCHAR(24), p_start DATETIME(6), p_end DATETIME(6), p_food BOOLEAN,
 p_offset BIGINT UNSIGNED, p_size INT UNSIGNED)
READS SQL DATA SQL SECURITY DEFINER
tx: BEGIN
 DECLARE actor BIGINT UNSIGNED;
 DECLARE expiry DATETIME(6);
 DECLARE own_ok,process_ok INT DEFAULT 0;
 DECLARE matched BIGINT UNSIGNED;
 DECLARE ids JSON;
 DECLARE EXIT HANDLER FOR SQLEXCEPTION BEGIN ROLLBACK; RESIGNAL; END;
 SET TRANSACTION ISOLATION LEVEL REPEATABLE READ;
 START TRANSACTION;
 CALL gear_service.party_actor(p_session,actor,expiry);
 IF actor IS NULL THEN ROLLBACK; SELECT 'UNAUTHENTICATED' AS problem; LEAVE tx; END IF;
 CALL gear_service.party_right(actor,'order.own',own_ok);
 CALL gear_service.party_right(actor,'order.process',process_ok);
 IF NOT ((p_mode='MINE' AND own_ok=1) OR (p_mode='QUEUE' AND process_ok=1)
    OR (p_mode='DETAIL' AND p_id IS NOT NULL AND (own_ok=1 OR process_ok=1)))
    OR p_mode IS NULL OR p_size IS NULL OR p_size NOT BETWEEN 1 AND 100 THEN
   ROLLBACK; SELECT 'FORBIDDEN' AS problem; LEAVE tx;
 END IF;
 WITH visible AS (
   SELECT o.id FROM gear_calling_dev.orders o
   WHERE ((p_mode='QUEUE' AND process_ok=1)
      OR (p_mode='MINE' AND own_ok=1 AND o.buyer_id=actor)
      OR (p_mode='DETAIL' AND o.id=p_id AND (process_ok=1 OR (own_ok=1 AND o.buyer_id=actor))))
     AND (p_state IS NULL OR o.state=p_state)
     AND (p_start IS NULL OR o.placed_at>=p_start)
     AND (p_end IS NULL OR o.placed_at<p_end)
     AND (p_food=0 OR EXISTS(SELECT 1 FROM gear_calling_dev.order_lines l
       WHERE l.order_id=o.id AND l.kind IN ('FOOD','COMBO')))
 ), picked AS (SELECT id FROM visible ORDER BY id DESC LIMIT p_offset,p_size)
 SELECT (SELECT COUNT(*) FROM visible),COALESCE(JSON_ARRAYAGG(CAST(id AS CHAR)),JSON_ARRAY())
 INTO matched,ids FROM picked;

 IF expiry IS NULL OR expiry<=UTC_TIMESTAMP(6) THEN
   ROLLBACK; SELECT 'UNAUTHENTICATED' AS problem; LEAVE tx;
 END IF;
 SELECT matched AS totalCount;
 SELECT o.id,o.state,o.version,o.subtotal,o.delivery_fee AS deliveryFee,o.discount,o.total,
   DATE_FORMAT(o.placed_at,'%Y-%m-%dT%H:%i:%s.%fZ') AS placedAt,
   DATE_FORMAT(o.completed_at,'%Y-%m-%dT%H:%i:%s.%fZ') AS completedAt,
   d.recipient,d.phone,d.address_text AS address
 FROM JSON_TABLE(ids,'$[*]' COLUMNS(k BIGINT UNSIGNED PATH '$')) j
 JOIN gear_calling_dev.orders o ON o.id=j.k
 LEFT JOIN gear_calling_dev.delivery_snapshots d ON d.order_id=o.id AND p_mode='DETAIL'
 ORDER BY o.id DESC;
 SELECT l.order_id,l.sku_id AS skuId,l.line_name AS label,l.quantity,l.unit_price AS unitPrice
 FROM JSON_TABLE(ids,'$[*]' COLUMNS(k BIGINT UNSIGNED PATH '$')) j
 JOIN gear_calling_dev.order_lines l ON l.order_id=j.k ORDER BY l.id;
 SELECT s.order_id,s.account_id,s.amount
 FROM JSON_TABLE(ids,'$[*]' COLUMNS(k BIGINT UNSIGNED PATH '$')) j
 JOIN gear_calling_dev.order_shares s ON s.order_id=j.k ORDER BY s.join_seq;
 SELECT h.order_id,h.version,h.to_state AS state,DATE_FORMAT(h.changed_at,'%Y-%m-%dT%H:%i:%s.%fZ') AS `at`
 FROM JSON_TABLE(ids,'$[*]' COLUMNS(k BIGINT UNSIGNED PATH '$')) j
 JOIN gear_calling_dev.order_history h ON h.order_id=j.k ORDER BY h.version DESC;
 COMMIT;
END$$
-- The API cannot invoke the generic SALE action.
CREATE DEFINER='order_owner'@'localhost' PROCEDURE cancel_order(
 p_session VARBINARY(128),p_order BIGINT UNSIGNED,p_version BIGINT UNSIGNED,p_reason VARCHAR(255))
MODIFIES SQL DATA SQL SECURITY DEFINER
BEGIN
 CALL gear_service.order_stock(p_session,'CANCEL',p_order,p_version,p_reason);
END$$
DELIMITER ;
GRANT EXECUTE ON PROCEDURE gear_status_lab.cancel_order TO 'order_owner'@'localhost';
GRANT EXECUTE ON PROCEDURE gear_status_lab.orders_page TO 'i4d_owner'@'localhost';
