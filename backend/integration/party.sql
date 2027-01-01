-- Disposable I6F read model. Count and page use one snapshot, scoped by current membership.
USE gear_room_lab;
GRANT SELECT(name,starts_at,budget) ON gear_calling_dev.rooms TO 'i4c_read_owner'@'localhost';
GRANT SELECT(join_seq) ON gear_calling_dev.room_members TO 'i4c_read_owner'@'localhost';
GRANT SELECT(room_id,account_id) ON gear_calling_dev.room_cohosts TO 'i4c_read_owner'@'localhost';
GRANT SELECT(id,display_name) ON gear_calling_dev.accounts TO 'i4c_read_owner'@'localhost';
DELIMITER $$
CREATE DEFINER='i4c_read_owner'@'localhost' PROCEDURE party_read(
 p_session VARBINARY(128), p_id BIGINT UNSIGNED, p_page INT, p_size INT)
READS SQL DATA SQL SECURITY DEFINER
BEGIN
 SET TRANSACTION ISOLATION LEVEL REPEATABLE READ;
 tx: BEGIN
 DECLARE actor,skip_n BIGINT UNSIGNED;
 DECLARE expiry DATETIME(6);
 DECLARE allowed INT;
 DECLARE EXIT HANDLER FOR SQLEXCEPTION BEGIN ROLLBACK; RESIGNAL; END;
 START TRANSACTION;
 CALL gear_service.party_actor(p_session,actor,expiry);
 CALL gear_service.party_right(actor,'room.join',allowed);
 IF actor IS NULL OR COALESCE(allowed,0)<>1 OR expiry IS NULL OR expiry<=UTC_TIMESTAMP(6)
 THEN ROLLBACK; SELECT 'DENIED' problem; LEAVE tx; END IF;
 IF COALESCE(p_page,0)<1 OR COALESCE(p_size,0) NOT IN (9,12)
 THEN ROLLBACK; SELECT 'INVALID' problem; LEAVE tx; END IF;
 SET skip_n=(p_page-1)*p_size;
 SELECT COUNT(*) total FROM gear_calling_dev.room_members
 WHERE account_id=actor AND (p_id IS NULL OR room_id=p_id);
 SELECT r.id,r.name,r.version,r.state,r.host_id,r.budget,
   DATE_FORMAT(r.starts_at,'%Y-%m-%dT%H:%i:%sZ') scheduled_at,
   m.account_id,m.join_seq,a.display_name,(h.account_id IS NOT NULL) cohost
 FROM (
   SELECT room_id FROM gear_calling_dev.room_members
   WHERE account_id=actor AND (p_id IS NULL OR room_id=p_id)
   ORDER BY room_id DESC LIMIT skip_n,p_size
 ) mine
 JOIN gear_calling_dev.rooms r ON r.id=mine.room_id
 JOIN gear_calling_dev.room_members m ON m.room_id=r.id
 JOIN gear_calling_dev.accounts a ON a.id=m.account_id
 LEFT JOIN gear_calling_dev.room_cohosts h ON h.room_id=r.id AND h.account_id=m.account_id
 ORDER BY r.id DESC,m.join_seq;
 COMMIT;
 END tx;
END$$
DELIMITER ;
GRANT EXECUTE ON PROCEDURE gear_room_lab.party_read TO 'i4c_read_owner'@'localhost';
