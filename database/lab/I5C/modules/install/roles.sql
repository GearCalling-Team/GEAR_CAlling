CREATE DATABASE gear_iam_lab CHARACTER SET utf8mb4 COLLATE utf8mb4_0900_ai_ci;
USE gear_iam_lab;
CREATE TABLE role_guard (id INT PRIMARY KEY) ENGINE=InnoDB;
INSERT INTO role_guard VALUES (1);
CREATE USER 'i4l_owner'@'localhost' ACCOUNT LOCK;
GRANT SELECT,UPDATE ON gear_iam_lab.role_guard TO 'i4l_owner'@'localhost';
GRANT EXECUTE ON PROCEDURE gear_service.party_actor TO 'i4l_owner'@'localhost';
GRANT EXECUTE ON PROCEDURE gear_service.party_right TO 'i4l_owner'@'localhost';
GRANT SELECT(id,status,status_version,email_verified_at),UPDATE(status_version) ON gear_calling_dev.accounts TO 'i4l_owner'@'localhost';
GRANT SELECT(id,code) ON gear_calling_dev.roles TO 'i4l_owner'@'localhost';
GRANT SELECT(account_id,role_id),INSERT(account_id,role_id,granted_by),DELETE ON gear_calling_dev.account_roles TO 'i4l_owner'@'localhost';
GRANT SELECT(account_id,effect) ON gear_calling_dev.account_permissions TO 'i4l_owner'@'localhost';
GRANT SELECT(account_id,revoked_at),UPDATE(revoked_at) ON gear_calling_dev.sessions TO 'i4l_owner'@'localhost';
GRANT INSERT(actor_id,action_code,resource_key,before_data,after_data) ON gear_calling_dev.audit_events TO 'i4l_owner'@'localhost';
DELIMITER $$
CREATE DEFINER='i4l_owner'@'localhost' PROCEDURE role_action(
 p_session VARBINARY(128),p_target BIGINT UNSIGNED,p_action VARCHAR(16),p_code VARCHAR(40),p_expected BIGINT UNSIGNED)
MODIFIES SQL DATA SQL SECURITY DEFINER
BEGIN
 IF @@session.autocommit<>1 THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='AUTOCOMMIT_REQUIRED'; END IF;
 SET TRANSACTION ISOLATION LEVEL READ COMMITTED;
 tx: BEGIN
 DECLARE actor_l,version_l,role_l BIGINT UNSIGNED;
 DECLARE expiry_l DATETIME(6);
 DECLARE ok_l,guard_l,present_l,revoked_l INT DEFAULT 0;
 DECLARE list_l VARCHAR(128);
 DECLARE EXIT HANDLER FOR SQLEXCEPTION BEGIN ROLLBACK; RESIGNAL; END;
 START TRANSACTION;
 -- Serialize the lab role writers before reading actor privileges.
 SELECT id INTO guard_l FROM role_guard WHERE id=1 FOR UPDATE;
 CALL gear_service.party_actor(p_session,actor_l,expiry_l);
 IF guard_l<>1 OR actor_l IS NULL OR actor_l=p_target OR p_target IS NULL THEN ROLLBACK; SELECT 'DENIED'; LEAVE tx; END IF;
 CALL gear_service.party_right(actor_l,'iam.manage',ok_l);
 IF COALESCE(ok_l,0)<>1 OR NOT EXISTS(
  SELECT 1 FROM gear_calling_dev.account_roles ar JOIN gear_calling_dev.roles r ON r.id=ar.role_id
  WHERE ar.account_id=actor_l AND r.code='ADMIN' FOR SHARE)
 THEN ROLLBACK; SELECT 'DENIED'; LEAVE tx; END IF;
 SELECT status_version INTO version_l FROM gear_calling_dev.accounts
 WHERE id=p_target AND status='ACTIVE' AND email_verified_at IS NOT NULL FOR UPDATE;
 IF version_l IS NULL OR expiry_l IS NULL OR expiry_l<=TIMESTAMPADD(SECOND,TIMESTAMPDIFF(SECOND,NOW(),UTC_TIMESTAMP()),SYSDATE(6))
 THEN ROLLBACK; SELECT 'DENIED'; LEAVE tx; END IF;
 IF BINARY p_action='READ' THEN
  SELECT GROUP_CONCAT(r.code ORDER BY r.code) INTO list_l FROM gear_calling_dev.account_roles ar
  JOIN gear_calling_dev.roles r ON r.id=ar.role_id WHERE ar.account_id=p_target;
  COMMIT; SELECT CONCAT('ROLES/',version_l,'/',COALESCE(list_l,'')); LEAVE tx;
 END IF;
 IF p_action IS NULL OR BINARY p_action NOT IN ('GRANT','REVOKE') OR p_code IS NULL
 OR BINARY p_code NOT IN ('MEMBER','STAFF','ADMIN') OR p_expected IS NULL
 THEN ROLLBACK; SELECT 'INVALID'; LEAVE tx; END IF;
 IF p_expected<>version_l THEN ROLLBACK; SELECT 'STALE_ACCOUNT'; LEAVE tx; END IF;
 SELECT id INTO role_l FROM gear_calling_dev.roles WHERE code=p_code FOR SHARE;
 IF role_l IS NULL THEN ROLLBACK; SELECT 'INVALID'; LEAVE tx; END IF;
 SELECT EXISTS(SELECT 1 FROM gear_calling_dev.account_roles WHERE account_id=p_target AND role_id=role_l FOR SHARE) INTO present_l;
 IF (p_action='GRANT')=present_l THEN ROLLBACK; SELECT CONCAT('UNCHANGED/',version_l); LEAVE tx; END IF;
 IF p_action='REVOKE' AND NOT EXISTS(SELECT 1 FROM gear_calling_dev.account_roles WHERE account_id=p_target AND role_id<>role_l FOR SHARE)
 THEN ROLLBACK; SELECT 'LAST_ROLE'; LEAVE tx; END IF;
 -- A different authenticated, active, verified ADMIN with iam.manage must perform every revocation.
 IF p_action='GRANT' AND p_code IN ('STAFF','ADMIN') AND EXISTS(
  SELECT 1 FROM gear_calling_dev.account_permissions WHERE account_id=p_target AND effect='ALLOW' FOR SHARE)
 THEN ROLLBACK; SELECT 'REVIEW_OVERRIDES'; LEAVE tx; END IF;
 IF p_action='GRANT' THEN
  INSERT INTO gear_calling_dev.account_roles(account_id,role_id,granted_by) VALUES(p_target,role_l,actor_l);
 ELSE
  DELETE FROM gear_calling_dev.account_roles WHERE account_id=p_target AND role_id=role_l;
 END IF;
 IF ROW_COUNT()<>1 THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='ROLE_DRIFT'; END IF;
 UPDATE gear_calling_dev.accounts SET status_version=status_version+1 WHERE id=p_target AND status_version=version_l;
 IF ROW_COUNT()<>1 THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='VERSION_DRIFT'; END IF;
 UPDATE gear_calling_dev.sessions SET revoked_at=UTC_TIMESTAMP(6) WHERE account_id=p_target AND revoked_at IS NULL;
 SET revoked_l=ROW_COUNT();
 INSERT INTO gear_calling_dev.audit_events(actor_id,action_code,resource_key,before_data,after_data)
 VALUES(actor_l,'ACCOUNT_ROLE_CHANGE',CONCAT('accounts/',p_target),JSON_OBJECT('role',p_code,'present',present_l,'version',version_l),
 JSON_OBJECT('role',p_code,'operation',p_action,'version',version_l+1,'revokedSessions',revoked_l));
 IF expiry_l<=TIMESTAMPADD(SECOND,TIMESTAMPDIFF(SECOND,NOW(),UTC_TIMESTAMP()),SYSDATE(6))
 THEN ROLLBACK; SELECT 'DENIED'; LEAVE tx; END IF;
 COMMIT; SELECT CONCAT('CHANGED/',version_l+1);
 END tx;
END$$
DELIMITER ;
GRANT EXECUTE ON PROCEDURE gear_iam_lab.role_action TO 'i4l_owner'@'localhost','i4l_api'@'%';
