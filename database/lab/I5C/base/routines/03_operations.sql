USE gear_frame;
DELIMITER $$
CREATE PROCEDURE sp_check_room_integrity(IN p_room BIGINT UNSIGNED)
READS SQL DATA SQL SECURITY INVOKER
BEGIN
 WITH roster AS (
 SELECT r.id,(SELECT COUNT(*) FROM gear_calling_dev.room_members m WHERE m.room_id=r.id AND m.account_id=r.host_id) hosts,
  COUNT(c.account_id) cohosts,COUNT(IF(c.account_id=r.host_id OR (c.account_id IS NOT NULL AND t.account_id IS NULL),1,NULL)) invalid_cohosts
 FROM gear_calling_dev.rooms r LEFT JOIN gear_calling_dev.room_cohosts c ON r.id=c.room_id
 LEFT JOIN gear_calling_dev.room_members t ON t.room_id=c.room_id AND t.account_id=c.account_id WHERE r.id=p_room GROUP BY r.id
 )
 SELECT CASE WHEN id IS NULL THEN 'NO_DATA' WHEN hosts=1 AND cohosts<=1 AND invalid_cohosts=0 THEN 'OK' ELSE 'MISMATCH' END verdict,
 hosts,cohosts,invalid_cohosts FROM (SELECT 1 AS n) anchor_row LEFT JOIN roster ON TRUE;
END$$

-- Inherits the caller transaction. Never commits. Only the LAB operator can invoke it.
CREATE PROCEDURE sp_expire_room_invites(IN p_at DATETIME(6),IN p_preview INT)
MODIFIES SQL DATA SQL SECURITY INVOKER
BEGIN
 IF p_at IS NULL OR p_at>UTC_TIMESTAMP(6) OR p_preview IS NULL OR p_preview NOT IN (0,1) THEN
   SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='INVALID_EXPIRY_SCOPE';
 END IF;
 IF p_preview=1 THEN
   SELECT 'PREVIEW' AS action_taken,COUNT(*) affected FROM gear_calling_dev.room_invites
    WHERE invite_type='DIRECT' AND status='PENDING' AND revoked_at IS NULL AND expires_at<=p_at;
 ELSE
   UPDATE gear_calling_dev.room_invites SET status='EXPIRED'
    WHERE invite_type='DIRECT' AND status='PENDING' AND revoked_at IS NULL AND expires_at<=p_at;
   SELECT 'APPLIED' AS action_taken,ROW_COUNT() affected;
 END IF;
END$$

CREATE PROCEDURE sp_check_order_integrity(IN p_order BIGINT UNSIGNED)
READS SQL DATA SQL SECURITY INVOKER
BEGIN
 WITH x AS (SELECT COUNT(*) n,SUM(gear_frame.fn_line_total(unit_price,quantity)) amount
  FROM gear_calling_dev.order_lines WHERE order_id=p_order)
 SELECT CASE WHEN o.id IS NULL THEN 'NO_DATA' WHEN x.n=0 THEN 'EMPTY'
  WHEN x.amount=o.subtotal AND gear_frame.fn_order_total_delta(x.amount,o.delivery_fee,o.discount,o.total)=0 THEN 'OK'
  ELSE 'MISMATCH' END verdict,x.n,x.amount,o.subtotal,o.delivery_fee,o.discount,o.total,
  gear_frame.fn_order_total_delta(x.amount,o.delivery_fee,o.discount,o.total) diff_vnd
 FROM x LEFT JOIN gear_calling_dev.orders o ON o.id=p_order;
END$$

CREATE PROCEDURE sp_reconcile_inventory(IN p_sku BIGINT UNSIGNED)
READS SQL DATA SQL SECURITY INVOKER
BEGIN
 WITH history_rows AS (
  SELECT id,before_qty,delta,after_qty,LAG(after_qty) OVER(ORDER BY id) prev_qty,
  ROW_NUMBER() OVER(ORDER BY id DESC) revpos FROM gear_calling_dev.stock_moves WHERE sku_id=p_sku
 ), checks AS (
  SELECT id,after_qty,prev_qty,before_qty,revpos,
    (CAST(before_qty AS DECIMAL(30,0))+delta<>after_qty OR (prev_qty IS NOT NULL AND prev_qty<>before_qty)) bad
  FROM history_rows
 ), stats AS (
  SELECT COUNT(*) n,MAX(IF(prev_qty IS NULL,before_qty,NULL)) opening_qty,MAX(IF(revpos=1,after_qty,NULL)) closing_qty,
   COALESCE(SUM(bad),0) errors_n,GROUP_CONCAT(IF(bad,id,NULL) ORDER BY id) bad_ids FROM checks
 )
 SELECT CASE WHEN i.sku_id IS NULL THEN 'NO_INVENTORY' WHEN s.errors_n<>0 OR s.closing_qty<>i.on_hand THEN 'MISMATCH'
   WHEN s.n=0 OR s.opening_qty<>0 THEN 'UNKNOWN_OPENING' ELSE 'OK' END verdict,
 s.n,s.opening_qty,s.closing_qty,i.on_hand,s.errors_n,COALESCE(s.bad_ids,'-') bad_ids
 FROM stats s LEFT JOIN gear_calling_dev.inventory i ON i.sku_id=p_sku;
END$$

CREATE PROCEDURE sp_get_room_leaderboard(IN p_room BIGINT UNSIGNED,IN p_rank INT)
READS SQL DATA SQL SECURITY INVOKER
BEGIN
 IF p_rank IS NULL OR p_rank<1 THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='INVALID_RANK'; END IF;
 WITH valid_rounds AS (
  SELECT g.id,g.player_id,g.total_reaction_ms score_ms FROM gear_calling_dev.game_results g
  JOIN gear_calling_dev.game_attempts a ON a.result_id=g.id WHERE g.room_id=p_room
  GROUP BY g.id,g.player_id,g.total_reaction_ms
  HAVING COUNT(*)=5 AND COUNT(DISTINCT a.attempt_no)=5 AND MIN(a.attempt_no)=1 AND MAX(a.attempt_no)=5
     AND MIN(a.reaction_ms)>0 AND SUM(a.reaction_ms)=g.total_reaction_ms
 ), best AS (SELECT player_id,MIN(score_ms) best_ms FROM valid_rounds GROUP BY player_id),
 ranked AS (SELECT RANK() OVER(ORDER BY best_ms) place_no,player_id,CAST(best_ms/5.0 AS DECIMAL(12,1)) mean_ms FROM best)
 SELECT place_no,player_id,mean_ms FROM ranked WHERE place_no<=p_rank ORDER BY place_no,player_id;
END$$

CREATE PROCEDURE sp_get_sales_report(IN p_start DATETIME(6),IN p_end DATETIME(6))
READS SQL DATA SQL SECURITY INVOKER
BEGIN
 IF p_start IS NULL OR p_end IS NULL OR p_start>=p_end THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='INVALID_DATE_RANGE'; END IF;
 SELECT COUNT(*) orders_n,COALESCE(SUM(subtotal),0) goods_vnd,COALESCE(SUM(delivery_fee),0) fee_vnd,
  COALESCE(SUM(discount),0) discount_vnd,COALESCE(SUM(total),0) completed_vnd
 FROM gear_calling_dev.orders WHERE state='COMPLETED' AND completed_at>=p_start AND completed_at<p_end;
END$$

CREATE PROCEDURE sp_get_product_statistics(IN p_product BIGINT UNSIGNED,IN p_start DATETIME(6),IN p_end DATETIME(6))
READS SQL DATA SQL SECURITY INVOKER
BEGIN
 IF p_start IS NULL OR p_end IS NULL OR p_start>=p_end THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='INVALID_DATE_RANGE'; END IF;
 SELECT l.sku_id,SUM(l.quantity) units,SUM(gear_frame.fn_line_total(l.unit_price,l.quantity)) gross_vnd
 FROM gear_calling_dev.orders o JOIN gear_calling_dev.order_lines l ON l.order_id=o.id
 JOIN gear_calling_dev.skus s ON s.id=l.sku_id WHERE s.product_id=p_product AND o.state='COMPLETED'
 AND o.completed_at>=p_start AND o.completed_at<p_end GROUP BY l.sku_id ORDER BY l.sku_id;
END$$

CREATE PROCEDURE sp_preview_sku_purchase(IN p_sku BIGINT UNSIGNED,IN p_qty BIGINT)
READS SQL DATA SQL SECURITY INVOKER
BEGIN
 IF p_qty IS NULL OR p_qty NOT BETWEEN 1 AND 4294967295 THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='INVALID_QUANTITY'; END IF;
 SELECT CASE WHEN s.id IS NULL THEN 'NO_DATA' WHEN s.status<>'LIVE' OR s.unit_price IS NULL THEN 'UNAVAILABLE'
   WHEN p.kind='RENTAL' THEN 'RENTAL_TIME_REQUIRED' WHEN p.kind='COMBO' THEN 'CHECK_PARTS'
   WHEN i.on_hand IS NULL THEN 'NO_INVENTORY' WHEN i.on_hand<p_qty THEN 'SHORT' ELSE 'AVAILABLE' END verdict,
   IF(s.status='LIVE',s.unit_price,NULL) price_vnd,IF(s.status='LIVE',gear_frame.fn_line_total(s.unit_price,p_qty),NULL) amount_vnd,
   IF(s.status='LIVE' AND p.kind IN ('GEAR','FOOD'),GREATEST(p_qty-CAST(i.on_hand AS SIGNED),0),NULL) missing_qty
 FROM (SELECT 1 AS n) anchor_row LEFT JOIN gear_calling_dev.skus s ON s.id=p_sku
 LEFT JOIN gear_calling_dev.products p ON p.id=s.product_id LEFT JOIN gear_calling_dev.inventory i ON i.sku_id=s.id;
END$$

CREATE PROCEDURE sp_check_order_line_integrity(IN p_order BIGINT UNSIGNED,IN p_line BIGINT UNSIGNED)
READS SQL DATA SQL SECURITY INVOKER
BEGIN
 SELECT CASE WHEN l.id IS NULL THEN 'NO_DATA' WHEN o.id IS NULL OR l.quantity<1 OR l.unit_price<0 THEN 'MISMATCH' ELSE 'OK' END line_check,
  gear_frame.fn_line_total(l.unit_price,l.quantity) line_vnd,
  CASE WHEN l.id IS NULL THEN 'NO_DATA' WHEN l.kind='RENTAL' THEN 'N/A'
   WHEN l.kind='COMBO' THEN 'CHECK_ALLOCATIONS' WHEN i.sku_id IS NULL THEN 'NO_INVENTORY' ELSE 'PRESENT' END inventory_check,
  CASE WHEN o.id IS NULL THEN 'NO_DATA' WHEN o.subtotal=(SELECT SUM(gear_frame.fn_line_total(unit_price,quantity))
    FROM gear_calling_dev.order_lines WHERE order_id=p_order) AND gear_frame.fn_order_total_delta(o.subtotal,o.delivery_fee,o.discount,o.total)=0
    THEN 'OK' ELSE 'MISMATCH' END order_check
 FROM (SELECT 1 AS n) anchor_row LEFT JOIN gear_calling_dev.order_lines l ON l.id=p_line AND l.order_id=p_order
 LEFT JOIN gear_calling_dev.orders o ON o.id=l.order_id LEFT JOIN gear_calling_dev.inventory i ON i.sku_id=l.sku_id;
END$$
DELIMITER ;
