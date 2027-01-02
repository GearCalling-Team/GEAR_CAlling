-- FR-SOC-001..003. LAB only. Pin the public title so later private edits stay private.
USE gear_pc_lab;
CREATE TABLE share_titles(
 share_id BIGINT UNSIGNED PRIMARY KEY,
 title VARCHAR(180) NOT NULL,
 FOREIGN KEY (share_id) REFERENCES gear_calling_dev.build_shares(id)
);
GRANT SELECT,INSERT ON gear_pc_lab.share_titles TO 's_builder_owner'@'localhost';
GRANT SELECT,INSERT,UPDATE(revoked_at,listed) ON gear_calling_dev.build_shares TO 's_builder_owner'@'localhost';
DELIMITER $$
CREATE DEFINER='s_builder_owner'@'localhost' PROCEDURE manage_share(
 p_session VARBINARY(128),p_id BIGINT UNSIGNED,p_token VARBINARY(128))
MODIFIES SQL DATA SQL SECURITY DEFINER
tx: BEGIN
 DECLARE actor,sid BIGINT UNSIGNED;
 DECLARE expiry,revoked DATETIME(6);
 DECLARE allowed INT;
 DECLARE label_text VARCHAR(180);
 DECLARE EXIT HANDLER FOR SQLEXCEPTION BEGIN ROLLBACK; RESIGNAL; END;
 IF @@session.autocommit<>1 THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='AUTOCOMMIT_REQUIRED'; END IF;
 START TRANSACTION;
 CALL gear_service.party_actor(p_session,actor,expiry);
 CALL gear_service.party_right(actor,'build.own',allowed);
 IF actor IS NULL OR COALESCE(allowed,0)<>1 THEN ROLLBACK; SELECT 'DENIED' AS result; LEAVE tx; END IF;
 IF p_token IS NOT NULL THEN
   SELECT b.title INTO label_text FROM gear_calling_dev.build_versions v
     JOIN gear_calling_dev.pc_builds b ON b.id=v.build_id
     WHERE v.id=p_id AND b.owner_id=actor FOR SHARE;
   IF label_text IS NULL OR OCTET_LENGTH(p_token)<>32 THEN ROLLBACK; SELECT 'DENIED' AS result; LEAVE tx; END IF;
   INSERT INTO gear_calling_dev.build_shares(version_id,token_hash,listed) VALUES(p_id,UNHEX(SHA2(p_token,256)),0);
   SET sid=LAST_INSERT_ID();
   INSERT INTO share_titles VALUES(sid,label_text);
 ELSE
   SELECT h.id,h.revoked_at INTO sid,revoked FROM gear_calling_dev.build_shares h
     JOIN gear_calling_dev.build_versions v ON v.id=h.version_id
     JOIN gear_calling_dev.pc_builds b ON b.id=v.build_id
     WHERE h.id=p_id AND b.owner_id=actor FOR UPDATE OF h;
   IF sid IS NULL THEN ROLLBACK; SELECT 'DENIED' AS result; LEAVE tx; END IF;
   IF revoked IS NULL THEN
     UPDATE gear_calling_dev.build_shares SET revoked_at=UTC_TIMESTAMP(6),listed=0 WHERE id=sid;
   END IF;
 END IF;
 IF revoked IS NULL THEN
   INSERT INTO gear_calling_dev.audit_events(actor_id,action_code,resource_key,after_data)
   VALUES(actor,'BUILD_SHARE',CONCAT('shares/',sid),JSON_OBJECT('result',IF(p_token IS NULL,'REVOKED','SHARED')));
 END IF;
 IF expiry IS NULL OR expiry<=TIMESTAMPADD(SECOND,TIMESTAMPDIFF(SECOND,NOW(),UTC_TIMESTAMP()),SYSDATE(6))
 THEN ROLLBACK; SELECT 'DENIED' AS result; LEAVE tx; END IF;
 COMMIT;
 SELECT 'OK' AS result,sid AS share_id;
END$$

CREATE DEFINER='s_builder_owner'@'localhost' PROCEDURE public_build(p_token VARBINARY(128))
READS SQL DATA SQL SECURITY DEFINER
BEGIN
 SELECT t.title,CONCAT(p.name,' / ',s.code) AS label_text,i.quantity,s.unit_price
 FROM gear_calling_dev.build_shares h JOIN share_titles t ON t.share_id=h.id
 JOIN gear_calling_dev.build_items i ON i.version_id=h.version_id
 JOIN gear_calling_dev.skus s ON s.id=i.sku_id
 JOIN gear_calling_dev.products p ON p.id=s.product_id
 WHERE OCTET_LENGTH(p_token)=32 AND h.token_hash=UNHEX(SHA2(p_token,256)) AND h.revoked_at IS NULL
 AND NOT EXISTS (
   SELECT 1 FROM gear_calling_dev.build_items x JOIN gear_calling_dev.skus k ON k.id=x.sku_id
   JOIN gear_calling_dev.products q ON q.id=k.product_id
   WHERE x.version_id=h.version_id AND (k.status<>'LIVE' OR k.unit_price IS NULL OR q.kind<>'GEAR')
 ) ORDER BY i.sku_id;
END$$
DELIMITER ;
GRANT EXECUTE ON PROCEDURE gear_pc_lab.manage_share TO 's_builder_owner'@'localhost';
GRANT EXECUTE ON PROCEDURE gear_pc_lab.public_build TO 's_builder_owner'@'localhost';
