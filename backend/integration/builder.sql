-- Disposable SQL only. IDs of the saved versions are distinct from their display sequence.
USE gear_pc_lab;
DELIMITER $$
CREATE DEFINER='i4h_read'@'localhost' PROCEDURE build_page(
 p_session VARBINARY(128),p_mode VARCHAR(12),p_id BIGINT UNSIGNED,p_skip BIGINT UNSIGNED,p_size INT)
READS SQL DATA SQL SECURITY DEFINER
tx: BEGIN
 DECLARE actor,bid BIGINT UNSIGNED;
 DECLARE expiry DATETIME(6);
 DECLARE allowed INT;
 DECLARE EXIT HANDLER FOR SQLEXCEPTION BEGIN ROLLBACK; RESIGNAL; END;
 SET TRANSACTION ISOLATION LEVEL REPEATABLE READ;
 START TRANSACTION;
 CALL gear_service.party_actor(p_session,actor,expiry);
 CALL gear_service.party_right(actor,'build.own',allowed);
 IF actor IS NULL OR COALESCE(allowed,0)<>1 OR expiry IS NULL OR expiry<=UTC_TIMESTAMP(6)
 THEN ROLLBACK; SELECT 'DENIED' AS problem; LEAVE tx; END IF;
 IF p_size IS NULL OR p_size NOT BETWEEN 1 AND 100 THEN ROLLBACK; SELECT 'INVALID' AS problem; LEAVE tx; END IF;
 IF p_mode='LIST' THEN
   SELECT COUNT(*) AS total FROM gear_calling_dev.pc_builds WHERE owner_id=actor;
   SELECT id,title,owner_id FROM gear_calling_dev.pc_builds WHERE owner_id=actor ORDER BY id DESC LIMIT p_skip,p_size;
 ELSE
   IF p_mode='SAVED' THEN
     SELECT b.id INTO bid FROM gear_calling_dev.pc_builds b JOIN gear_calling_dev.build_versions v ON v.build_id=b.id
      WHERE v.id=p_id AND b.owner_id=actor;
   ELSE
     SELECT id INTO bid FROM gear_calling_dev.pc_builds WHERE id=p_id AND owner_id=actor;
   END IF;
   IF bid IS NULL THEN ROLLBACK; SELECT 'NOT_FOUND' AS problem; LEAVE tx; END IF;
   IF p_mode='VERSIONS' THEN
     SELECT COUNT(*) AS total FROM gear_calling_dev.build_versions WHERE build_id=bid;
     SELECT v.id,DATE_FORMAT(v.saved_at,'%Y-%m-%dT%H:%i:%s.%fZ') AS createdAt,
       i.sku_id,i.quantity,NOT(i.ref_price<=>s.unit_price) AS changed
     FROM (SELECT id,saved_at,version_no FROM gear_calling_dev.build_versions
       WHERE build_id=bid ORDER BY version_no DESC LIMIT p_skip,p_size) v
     JOIN gear_calling_dev.build_items i ON i.version_id=v.id
     JOIN gear_calling_dev.skus s ON s.id=i.sku_id
     ORDER BY v.version_no DESC,i.sku_id;
   ELSE
     SELECT 1 AS total;
     SELECT id,title,owner_id FROM gear_calling_dev.pc_builds WHERE id=bid;
   END IF;
 END IF;
 COMMIT;
END$$
DELIMITER ;
GRANT EXECUTE ON PROCEDURE gear_pc_lab.build_page TO 'i4h_read'@'localhost';
GRANT EXECUTE ON PROCEDURE gear_pc_lab.inspect_build TO 'i4h_read'@'localhost';
-- Empty fixture categories stay private until their first approved SKU.
INSERT INTO gear_calling_dev.categories(id,slug,name) VALUES
 (31,'cpu','Processor'),(32,'motherboard','Board'),(33,'ram','Memory'),
 (34,'case','Case'),(35,'psu','Power'),(36,'ssd','Drive'),(37,'gpu','Graphics');
