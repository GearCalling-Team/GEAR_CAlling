CREATE DATABASE gear_game_lab CHARACTER SET utf8mb4 COLLATE utf8mb4_0900_ai_ci;
USE gear_game_lab;
CREATE TABLE rounds (
 game_id CHAR(32) CHARACTER SET ascii COLLATE ascii_bin PRIMARY KEY,
 room_id BIGINT UNSIGNED NOT NULL,player_id BIGINT UNSIGNED NOT NULL,
 expires_at DATETIME(6) NOT NULL,result_id BIGINT UNSIGNED NULL,
 active_slot TINYINT NULL, UNIQUE KEY active_game(room_id,player_id,active_slot),
 UNIQUE KEY linked_result(result_id)
) ENGINE=InnoDB;
CREATE USER 'i4i_owner'@'localhost' ACCOUNT LOCK;
GRANT EXECUTE ON PROCEDURE gear_service.party_actor TO 'i4i_owner'@'localhost';
GRANT EXECUTE ON PROCEDURE gear_service.party_right TO 'i4i_owner'@'localhost';
GRANT SELECT,INSERT,UPDATE(result_id,active_slot) ON gear_game_lab.rounds TO 'i4i_owner'@'localhost';
GRANT SELECT(id,state) ON gear_calling_dev.rooms TO 'i4i_owner'@'localhost';
GRANT SELECT(room_id,account_id) ON gear_calling_dev.room_members TO 'i4i_owner'@'localhost';
GRANT SELECT,INSERT ON gear_calling_dev.game_results TO 'i4i_owner'@'localhost';
GRANT SELECT,INSERT ON gear_calling_dev.game_attempts TO 'i4i_owner'@'localhost';
GRANT INSERT(actor_id,action_code,resource_key,after_data) ON gear_calling_dev.audit_events TO 'i4i_owner'@'localhost';
DELIMITER $$
CREATE DEFINER='i4i_owner'@'localhost' PROCEDURE play(
 p_session VARBINARY(128),p_room BIGINT UNSIGNED,p_op VARCHAR(16),p_game VARCHAR(64),p_ms JSON,p_page INT,p_size INT)
MODIFIES SQL DATA SQL SECURITY DEFINER
BEGIN
 IF @@session.autocommit<>1 THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='AUTOCOMMIT_REQUIRED'; END IF;
 SET TRANSACTION ISOLATION LEVEL REPEATABLE READ;
 tx: BEGIN
 DECLARE who_i,ref_i,elapsed_i,ms_i,skip_i,total_i BIGINT UNSIGNED DEFAULT 0;
 DECLARE expiry_i,deadline_i,now_i DATETIME(6);
 DECLARE ok_i,slot_i,idx_i INT DEFAULT 0;
 DECLARE state_i VARCHAR(24);
 DECLARE key_i CHAR(32);
 DECLARE digit_i JSON;
 DECLARE EXIT HANDLER FOR SQLEXCEPTION BEGIN ROLLBACK; RESIGNAL; END;
 START TRANSACTION;
 CALL gear_service.party_actor(p_session,who_i,expiry_i);
 IF who_i IS NULL THEN ROLLBACK; SELECT 'DENIED'; LEAVE tx; END IF;
 CALL gear_service.party_right(who_i,'room.play',ok_i);
 IF COALESCE(ok_i,0)<>1 THEN ROLLBACK; SELECT 'DENIED'; LEAVE tx; END IF;
 SELECT state INTO state_i FROM gear_calling_dev.rooms WHERE id=p_room FOR SHARE;
 IF state_i IS NULL OR NOT EXISTS(SELECT 1 FROM gear_calling_dev.room_members WHERE room_id=p_room AND account_id=who_i FOR SHARE)
 THEN ROLLBACK; SELECT 'DENIED'; LEAVE tx; END IF;
 SET now_i=TIMESTAMPADD(SECOND,TIMESTAMPDIFF(SECOND,NOW(),UTC_TIMESTAMP()),SYSDATE(6));
 IF expiry_i IS NULL OR expiry_i<=now_i THEN ROLLBACK; SELECT 'DENIED'; LEAVE tx; END IF;
 IF BINARY p_op='BOARD' THEN
  IF COALESCE(p_page,0)<1 OR COALESCE(p_size,0) NOT IN (9,12) THEN ROLLBACK; SELECT 'INVALID_PAGE'; LEAVE tx; END IF;
  SET skip_i=(p_page-1)*p_size;
  WITH valid_i AS (
   SELECT g.id,g.player_id,g.total_reaction_ms,g.finished_at
   FROM gear_calling_dev.game_results g JOIN gear_calling_dev.game_attempts a ON a.result_id=g.id
   WHERE g.room_id=p_room GROUP BY g.id,g.player_id,g.total_reaction_ms,g.finished_at
   HAVING COUNT(*)=5 AND COUNT(DISTINCT a.attempt_no)=5 AND MIN(a.attempt_no)=1 AND MAX(a.attempt_no)=5
   AND MIN(a.reaction_ms)>0 AND SUM(a.reaction_ms)=g.total_reaction_ms
  ) SELECT COUNT(DISTINCT player_id) INTO total_i FROM valid_i;
  SELECT 'BOARD',total_i;
  WITH valid_i AS (
   SELECT g.id,g.player_id,g.total_reaction_ms,g.finished_at
   FROM gear_calling_dev.game_results g JOIN gear_calling_dev.game_attempts a ON a.result_id=g.id
   WHERE g.room_id=p_room GROUP BY g.id,g.player_id,g.total_reaction_ms,g.finished_at
   HAVING COUNT(*)=5 AND COUNT(DISTINCT a.attempt_no)=5 AND MIN(a.attempt_no)=1 AND MAX(a.attempt_no)=5
   AND MIN(a.reaction_ms)>0 AND SUM(a.reaction_ms)=g.total_reaction_ms
  ), picks AS (
   SELECT v.*,ROW_NUMBER() OVER(PARTITION BY player_id ORDER BY total_reaction_ms,finished_at,id) AS rn_i FROM valid_i v
  ), places AS (
   SELECT RANK() OVER(ORDER BY total_reaction_ms) AS place_no,player_id,
    CAST(total_reaction_ms/5.0 AS DECIMAL(12,1)) AS average_ms,id,finished_at FROM picks WHERE rn_i=1
  ) SELECT place_no,player_id,average_ms,id,finished_at FROM places ORDER BY place_no,player_id LIMIT skip_i,p_size;
  COMMIT; LEAVE tx;
 END IF;
 IF state_i NOT IN ('OPEN','LOCKED') THEN ROLLBACK; SELECT 'ROOM_CLOSED'; LEAVE tx; END IF;
 IF BINARY p_op='START' THEN
  IF p_game IS NOT NULL OR p_ms IS NOT NULL THEN ROLLBACK; SELECT 'INVALID'; LEAVE tx; END IF;
  UPDATE rounds SET active_slot=NULL WHERE room_id=p_room AND player_id=who_i AND active_slot=1 AND expires_at<=now_i;
  SET key_i=HEX(RANDOM_BYTES(16));
  BEGIN
   DECLARE EXIT HANDLER FOR 1062 BEGIN ROLLBACK; SELECT 'ACTIVE'; END;
   INSERT INTO rounds(game_id,room_id,player_id,expires_at,active_slot) VALUES(key_i,p_room,who_i,now_i+INTERVAL 5 MINUTE,1);
   COMMIT; SELECT CONCAT('STARTED/',key_i,'/5');
  END;
  LEAVE tx;
 END IF;
 IF p_op IS NULL OR BINARY p_op<>'FINISH' OR COALESCE(OCTET_LENGTH(p_game),0)<>32 OR REGEXP_LIKE(p_game,'[^A-F0-9]','c')
 THEN ROLLBACK; SELECT 'INVALID'; LEAVE tx; END IF;
 SELECT expires_at,result_id,active_slot INTO deadline_i,ref_i,slot_i FROM rounds
 WHERE game_id=CONVERT(p_game USING ascii) COLLATE ascii_bin AND room_id=p_room AND player_id=who_i FOR UPDATE;
 IF deadline_i IS NULL THEN ROLLBACK; SELECT 'DENIED'; LEAVE tx; END IF;
 SET now_i=TIMESTAMPADD(SECOND,TIMESTAMPDIFF(SECOND,NOW(),UTC_TIMESTAMP()),SYSDATE(6));
 IF expiry_i<=now_i THEN ROLLBACK; SELECT 'DENIED'; LEAVE tx; END IF;
 IF ref_i IS NULL AND (slot_i IS NULL OR deadline_i<=now_i) THEN ROLLBACK; SELECT 'EXPIRED'; LEAVE tx; END IF;
 IF p_ms IS NULL OR JSON_TYPE(p_ms)<>'ARRAY' OR JSON_LENGTH(p_ms)<>5 THEN ROLLBACK; SELECT 'INVALID'; LEAVE tx; END IF;
 WHILE idx_i<5 DO
  SET digit_i=JSON_EXTRACT(p_ms,CONCAT('$[',idx_i,']'));
  IF JSON_TYPE(digit_i)<>'INTEGER' OR JSON_UNQUOTE(digit_i) NOT REGEXP '^[1-9][0-9]{0,9}$' THEN ROLLBACK; SELECT 'INVALID'; LEAVE tx; END IF;
  SET ms_i=CAST(JSON_UNQUOTE(digit_i) AS UNSIGNED);
  IF ms_i>2147483647 THEN ROLLBACK; SELECT 'INVALID'; LEAVE tx; END IF;
  IF ref_i IS NOT NULL AND NOT EXISTS(SELECT 1 FROM gear_calling_dev.game_attempts WHERE result_id=ref_i AND attempt_no=idx_i+1 AND reaction_ms=ms_i FOR SHARE)
  THEN ROLLBACK; SELECT 'REQUEST_CONFLICT'; LEAVE tx; END IF;
  SET idx_i=idx_i+1,elapsed_i=elapsed_i+ms_i;
 END WHILE;
 IF ref_i IS NOT NULL THEN ROLLBACK; SELECT CONCAT('REPLAY/',ref_i); LEAVE tx; END IF;
 INSERT INTO gear_calling_dev.game_results(round_key,room_id,player_id,total_reaction_ms,finished_at)
 VALUES(p_game,p_room,who_i,elapsed_i,now_i);
 SET ref_i=LAST_INSERT_ID(),idx_i=0;
 WHILE idx_i<5 DO
  INSERT INTO gear_calling_dev.game_attempts(result_id,attempt_no,reaction_ms)
  VALUES(ref_i,idx_i+1,CAST(JSON_UNQUOTE(JSON_EXTRACT(p_ms,CONCAT('$[',idx_i,']'))) AS UNSIGNED));
  SET idx_i=idx_i+1;
 END WHILE;
 UPDATE rounds SET active_slot=NULL,result_id=ref_i WHERE game_id=CONVERT(p_game USING ascii) COLLATE ascii_bin;
 INSERT INTO gear_calling_dev.audit_events(actor_id,action_code,resource_key,after_data)
 VALUES(who_i,'FINISH_ROUND',CONCAT('results/',ref_i),JSON_OBJECT('result',CONCAT('SAVED/',ref_i)));
 SET now_i=TIMESTAMPADD(SECOND,TIMESTAMPDIFF(SECOND,NOW(),UTC_TIMESTAMP()),SYSDATE(6));
 IF expiry_i<=now_i THEN ROLLBACK; SELECT 'DENIED'; LEAVE tx; END IF;
 IF deadline_i<=now_i THEN ROLLBACK; SELECT 'EXPIRED'; LEAVE tx; END IF;
 COMMIT; SELECT CONCAT('SAVED/',ref_i);
 END tx;
END$$
DELIMITER ;
GRANT EXECUTE ON PROCEDURE gear_game_lab.play TO 'i4i_owner'@'localhost','i4i_api'@'%';
