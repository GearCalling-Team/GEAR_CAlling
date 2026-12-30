USE gear_pc_lab;
CREATE USER 'i6h_owner'@'localhost' ACCOUNT LOCK;
GRANT EXECUTE ON PROCEDURE gear_service.party_actor TO 'i6h_owner'@'localhost';
GRANT EXECUTE ON PROCEDURE gear_service.party_right TO 'i6h_owner'@'localhost';
GRANT SELECT(id,owner_id,title) ON gear_calling_dev.pc_builds TO 'i6h_owner'@'localhost';
GRANT SELECT(build_id,version_no) ON gear_calling_dev.build_versions TO 'i6h_owner'@'localhost';
DELIMITER $$
CREATE DEFINER='i6h_owner'@'localhost' PROCEDURE my_builds(
 p_token VARBINARY(128),p_page INT,p_size INT)
READS SQL DATA SQL SECURITY DEFINER
BEGIN
 DECLARE actor_h,skip_h BIGINT UNSIGNED;
 DECLARE exp_h DATETIME(6);
 DECLARE ok_h INT DEFAULT 0;
 IF @@session.autocommit<>1 THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='AUTOCOMMIT_REQUIRED'; END IF;
 SET TRANSACTION ISOLATION LEVEL REPEATABLE READ;
 tx: BEGIN
 DECLARE EXIT HANDLER FOR SQLEXCEPTION BEGIN ROLLBACK; RESIGNAL; END;
 START TRANSACTION;
 CALL gear_service.party_actor(p_token,actor_h,exp_h);
 IF actor_h IS NULL THEN ROLLBACK; SELECT 'DENIED'; LEAVE tx; END IF;
 CALL gear_service.party_right(actor_h,'build.own',ok_h);
 IF COALESCE(ok_h,0)<>1 OR exp_h IS NULL OR exp_h<=TIMESTAMPADD(SECOND,TIMESTAMPDIFF(SECOND,NOW(),UTC_TIMESTAMP()),SYSDATE(6))
 THEN ROLLBACK; SELECT 'DENIED'; LEAVE tx; END IF;
 IF COALESCE(p_page,0)<1 OR COALESCE(p_size,0) NOT IN (9,12)
 THEN ROLLBACK; SELECT 'INVALID_PAGE'; LEAVE tx; END IF;
 SET skip_h=(p_page-1)*p_size;
 SELECT b.id,b.title,MAX(v.version_no) AS newest,COUNT(*) OVER() AS total_builds
 FROM gear_calling_dev.pc_builds b JOIN gear_calling_dev.build_versions v ON v.build_id=b.id
 WHERE b.owner_id=actor_h GROUP BY b.id,b.title
 ORDER BY b.id DESC LIMIT skip_h,p_size;
 COMMIT;
 END tx;
END$$
DELIMITER ;
GRANT EXECUTE ON PROCEDURE gear_pc_lab.my_builds TO 'i6h_owner'@'localhost','i6h_api'@'%';
