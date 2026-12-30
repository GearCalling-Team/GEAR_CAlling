-- 17.9.4H isolated rehearsal only. Use the packaged launcher.
-- Changes to allocations and balances are transactional, including failed unique inserts.
DELIMITER $$
CREATE DEFINER='c_owner'@'localhost' TRIGGER trg_c_limit BEFORE INSERT ON stock_moves FOR EACH ROW
BEGIN
 IF NEW.kind='SALE' THEN
   IF NOT EXISTS (
     SELECT 1 FROM order_lines l
     LEFT JOIN combo_parts cp ON l.kind='COMBO' AND cp.combo_id=l.sku_id AND cp.part_id=NEW.sku_id
     WHERE l.id=NEW.order_line_id AND l.order_id=NEW.order_id AND
       ((l.kind IN ('GEAR','FOOD') AND l.sku_id=NEW.sku_id AND l.quantity=-NEW.delta)
       OR (l.kind='COMBO' AND cp.part_id IS NOT NULL AND l.quantity*cp.quantity=-NEW.delta))
   ) THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='SALE_LINE_MISMATCH'; END IF;
   INSERT INTO stock_sale_allocations(order_line_id,sku_id,order_id,sold_qty)
     VALUES(NEW.order_line_id,NEW.sku_id,NEW.order_id,-NEW.delta);
 ELSEIF NEW.kind='RETURN' THEN
   IF NEW.delta<=0 THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='BAD_RETURN'; END IF;
   UPDATE stock_sale_allocations SET returned_qty=returned_qty+NEW.delta
     WHERE order_line_id=NEW.order_line_id AND sku_id=NEW.sku_id AND order_id=NEW.order_id
       AND NEW.delta<=sold_qty-returned_qty;
   IF ROW_COUNT()<>1 THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='RETURN_LIMIT_OR_SOURCE'; END IF;
 END IF;
END$$
CREATE DEFINER='c_owner'@'localhost' TRIGGER trg_c_post AFTER INSERT ON stock_moves FOR EACH ROW
BEGIN
 -- B's receipt routine already owns both the increment and its audit row.
 IF NEW.kind<>'RECEIPT' THEN
   UPDATE inventory SET on_hand=NEW.after_qty, version=version+1
    WHERE sku_id=NEW.sku_id AND on_hand=NEW.before_qty AND version=NEW.expected_version;
   IF ROW_COUNT()<>1 THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='STOCK_CONFLICT'; END IF;
   INSERT INTO audit_events(actor_id,action_code,resource_key,before_data,after_data)
    VALUES(NEW.actor_id,CONCAT('LAB_',NEW.kind),CONCAT('stock_moves/',NEW.id),
     JSON_OBJECT('onHand',NEW.before_qty,'version',NEW.expected_version),
     JSON_OBJECT('onHand',NEW.after_qty,'version',NEW.expected_version+1,
       'reasonCode',CONVERT(NEW.reason_code USING utf8mb4),'delta',NEW.delta));
 END IF;
END$$
CREATE DEFINER='c_owner'@'localhost' TRIGGER trg_c_no_edit BEFORE UPDATE ON stock_moves FOR EACH ROW
BEGIN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='LEDGER_IMMUTABLE'; END$$
CREATE DEFINER='c_owner'@'localhost' TRIGGER trg_c_no_delete BEFORE DELETE ON stock_moves FOR EACH ROW
BEGIN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='LEDGER_IMMUTABLE'; END$$
DELIMITER ;

DELIMITER $$
CREATE DEFINER='guard_owner'@'localhost' TRIGGER trg_07_audit_update BEFORE UPDATE ON audit_events FOR EACH ROW
BEGIN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='AUDIT_IMMUTABLE'; END$$
CREATE DEFINER='guard_owner'@'localhost' TRIGGER trg_08_audit_delete BEFORE DELETE ON audit_events FOR EACH ROW
BEGIN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='AUDIT_IMMUTABLE'; END$$
DELIMITER ;
DELIMITER $$
CREATE DEFINER='sku_owner'@'localhost' TRIGGER trg_04_sku_identity BEFORE UPDATE ON skus FOR EACH ROW
BEGIN
 IF OLD.id<>NEW.id OR NEW.code_locked IS NULL OR NEW.code_locked NOT IN (0,1) OR (OLD.code_locked<>0 AND NEW.code_locked=0)
 THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='SKU_IDENTITY_LOCKED'; END IF;
 IF OLD.status<>'DRAFT' OR NEW.status<>'DRAFT' OR OLD.approved_at IS NOT NULL OR NEW.approved_at IS NOT NULL
    OR OLD.approved_by IS NOT NULL OR NEW.approved_by IS NOT NULL THEN SET NEW.code_locked=1; END IF;
 IF NOT (CAST(NEW.code AS BINARY) <=> CAST(OLD.code AS BINARY)) THEN
   IF OLD.code_locked<>0 OR NEW.code_locked<>0 OR NOT EXISTS(
      SELECT 1 FROM ops005_lab.rename_permit rp WHERE rp.sku_id=OLD.id
       AND rp.conn_id=CONNECTION_ID() AND rp.from_version=OLD.version AND rp.next_code=CAST(NEW.code AS BINARY)
   ) THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='SKU_IDENTITY_LOCKED'; END IF;
 END IF;
 SET NEW.version=OLD.version+1;
END$$
DELIMITER ;
