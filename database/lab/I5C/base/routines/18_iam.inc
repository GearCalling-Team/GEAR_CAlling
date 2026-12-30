-- FR-IAM-005 and Shop review 031-034/036. Disposable lab only.
USE gear_service;
CREATE TABLE inventory_grant_requests (
 actor_id BIGINT UNSIGNED NOT NULL,
 request_digest BINARY(32) NOT NULL,
 payload_digest BINARY(32) NOT NULL,
 target_id BIGINT UNSIGNED NOT NULL,
 revision BIGINT UNSIGNED NOT NULL,
 PRIMARY KEY(actor_id,request_digest),
 UNIQUE KEY uq_grant_revision(target_id,revision)
) ENGINE=InnoDB;
DELIMITER $$
CREATE DEFINER='iam_owner'@'localhost' PROCEDURE inventory_access(IN p_session VARBINARY(128))
READS SQL DATA SQL SECURITY DEFINER
BEGIN
 IF @@session.autocommit<>1 THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='AUTOCOMMIT_REQUIRED'; END IF;
 SET TRANSACTION ISOLATION LEVEL READ COMMITTED;
 op: BEGIN
 DECLARE v_actor,v_target,v_staff,v_other_admin BIGINT UNSIGNED;
 DECLARE v_until DATETIME(6);
 DECLARE v_iam,v_admin INT DEFAULT 0;
 DECLARE EXIT HANDLER FOR SQLEXCEPTION BEGIN ROLLBACK; RESIGNAL; END;
 START TRANSACTION;
 CALL gear_service.party_actor(p_session,v_actor,v_until);
 IF v_actor IS NULL OR v_until IS NULL OR v_until<=TIMESTAMPADD(SECOND,TIMESTAMPDIFF(SECOND,NOW(),UTC_TIMESTAMP()),SYSDATE(6)) THEN ROLLBACK; SELECT 'DENIED'; LEAVE op; END IF;
 SET v_target=v_actor;
 -- Read revision and effective grants together in one statement.
 SELECT CONCAT('ACCESS/',COALESCE((SELECT MAX(g.revision) FROM gear_service.inventory_grant_requests g WHERE g.target_id=v_target),0),
   '/',COALESCE(MAX(IF(p.code='inventory.receive',COALESCE(ap.effect,IF(r.code='ADMIN' AND rp.permission_id IS NOT NULL,'ALLOW','DENY'))='ALLOW',0)),0),
   '/',COALESCE(MAX(IF(p.code='inventory.adjust',COALESCE(ap.effect,IF(r.code='ADMIN' AND rp.permission_id IS NOT NULL,'ALLOW','DENY'))='ALLOW',0)),0),
   '/',COALESCE(MAX(IF(p.code='inventory.return',COALESCE(ap.effect,IF(r.code='ADMIN' AND rp.permission_id IS NOT NULL,'ALLOW','DENY'))='ALLOW',0)),0))
 FROM gear_calling_dev.account_roles ar JOIN gear_calling_dev.roles r ON r.id=ar.role_id
 JOIN gear_calling_dev.permissions p ON p.code IN ('inventory.receive','inventory.adjust','inventory.return')
 LEFT JOIN gear_calling_dev.role_permissions rp ON rp.role_id=ar.role_id AND rp.permission_id=p.id
 LEFT JOIN gear_calling_dev.account_permissions ap ON ap.account_id=ar.account_id AND ap.permission_id=p.id
 WHERE ar.account_id=v_target AND r.code IN ('ADMIN','STAFF');
 COMMIT;
 END op;
END$$

CREATE DEFINER='iam_owner'@'localhost' PROCEDURE inventory_grant_state(IN p_session VARBINARY(128), IN p_target BIGINT UNSIGNED)
READS SQL DATA SQL SECURITY DEFINER
BEGIN
 IF @@session.autocommit<>1 THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='AUTOCOMMIT_REQUIRED'; END IF;
 SET TRANSACTION ISOLATION LEVEL READ COMMITTED;
 op: BEGIN
 DECLARE v_actor,v_target,v_staff,v_other_admin BIGINT UNSIGNED;
 DECLARE v_until DATETIME(6);
 DECLARE v_iam,v_admin INT DEFAULT 0;
 DECLARE EXIT HANDLER FOR SQLEXCEPTION BEGIN ROLLBACK; RESIGNAL; END;
 START TRANSACTION;
 CALL gear_service.party_actor(p_session,v_actor,v_until);
 IF v_actor IS NULL OR v_until IS NULL OR v_until<=TIMESTAMPADD(SECOND,TIMESTAMPDIFF(SECOND,NOW(),UTC_TIMESTAMP()),SYSDATE(6)) THEN ROLLBACK; SELECT 'DENIED'; LEAVE op; END IF;
 CALL gear_service.party_right(v_actor,'iam.manage',v_iam);
 SELECT 1 INTO v_admin FROM gear_calling_dev.account_roles ar JOIN gear_calling_dev.roles r ON r.id=ar.role_id
 WHERE ar.account_id=v_actor AND r.code='ADMIN' LIMIT 1 FOR SHARE;
 IF v_admin=1 AND v_iam=1 AND p_target IS NOT NULL AND v_actor<>p_target THEN
   SELECT a.id INTO v_staff FROM gear_calling_dev.accounts a
    JOIN gear_calling_dev.account_roles ar ON ar.account_id=a.id
    JOIN gear_calling_dev.roles r ON r.id=ar.role_id
    WHERE a.id=p_target AND r.code='STAFF' LIMIT 1 FOR SHARE;
   SELECT ar.account_id INTO v_other_admin FROM gear_calling_dev.account_roles ar
    JOIN gear_calling_dev.roles r ON r.id=ar.role_id
    WHERE ar.account_id=p_target AND r.code='ADMIN' LIMIT 1 FOR SHARE;
 END IF;
 IF v_until IS NULL OR v_until<=TIMESTAMPADD(SECOND,TIMESTAMPDIFF(SECOND,NOW(),UTC_TIMESTAMP()),SYSDATE(6)) THEN ROLLBACK; SELECT 'DENIED'; LEAVE op; END IF;
 IF v_staff IS NULL OR v_other_admin IS NOT NULL THEN
   ROLLBACK; SELECT 'DENIED'; LEAVE op;
 END IF;
 SET v_target=v_staff;
 -- Read revision and effective grants together in one statement.
 SELECT CONCAT('ACCESS/',COALESCE((SELECT MAX(g.revision) FROM gear_service.inventory_grant_requests g WHERE g.target_id=v_target),0),
   '/',COALESCE(MAX(IF(p.code='inventory.receive',COALESCE(ap.effect,IF(r.code='ADMIN' AND rp.permission_id IS NOT NULL,'ALLOW','DENY'))='ALLOW',0)),0),
   '/',COALESCE(MAX(IF(p.code='inventory.adjust',COALESCE(ap.effect,IF(r.code='ADMIN' AND rp.permission_id IS NOT NULL,'ALLOW','DENY'))='ALLOW',0)),0),
   '/',COALESCE(MAX(IF(p.code='inventory.return',COALESCE(ap.effect,IF(r.code='ADMIN' AND rp.permission_id IS NOT NULL,'ALLOW','DENY'))='ALLOW',0)),0))
 FROM gear_calling_dev.account_roles ar JOIN gear_calling_dev.roles r ON r.id=ar.role_id
 JOIN gear_calling_dev.permissions p ON p.code IN ('inventory.receive','inventory.adjust','inventory.return')
 LEFT JOIN gear_calling_dev.role_permissions rp ON rp.role_id=ar.role_id AND rp.permission_id=p.id
 LEFT JOIN gear_calling_dev.account_permissions ap ON ap.account_id=ar.account_id AND ap.permission_id=p.id
 WHERE ar.account_id=v_target AND r.code IN ('ADMIN','STAFF');
 COMMIT;
 END op;
END$$

CREATE DEFINER='iam_owner'@'localhost' PROCEDURE set_inventory_grant(
 IN p_session VARBINARY(128), IN p_target BIGINT UNSIGNED, IN p_code VARCHAR(96),
 IN p_effect VARCHAR(16), IN p_reason TEXT, IN p_version BIGINT UNSIGNED, IN p_key VARBINARY(256))
MODIFIES SQL DATA SQL SECURITY DEFINER
BEGIN
 DECLARE v_key,v_payload,v_original BINARY(32);
 DECLARE v_pid,v_ver,v_seen BIGINT UNSIGNED;
 DECLARE v_before VARCHAR(16) DEFAULT 'DEFAULT';
 DECLARE v_dup INT DEFAULT 0;
 IF @@session.autocommit<>1 THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='AUTOCOMMIT_REQUIRED'; END IF;
 SET TRANSACTION ISOLATION LEVEL READ COMMITTED;
 op: BEGIN
 DECLARE v_actor,v_target,v_staff,v_other_admin BIGINT UNSIGNED;
 DECLARE v_until DATETIME(6);
 DECLARE v_iam,v_admin INT DEFAULT 0;
 DECLARE EXIT HANDLER FOR SQLEXCEPTION BEGIN ROLLBACK; RESIGNAL; END;
 START TRANSACTION;
 CALL gear_service.party_actor(p_session,v_actor,v_until);
 IF v_actor IS NULL OR v_until IS NULL OR v_until<=TIMESTAMPADD(SECOND,TIMESTAMPDIFF(SECOND,NOW(),UTC_TIMESTAMP()),SYSDATE(6)) THEN ROLLBACK; SELECT 'DENIED'; LEAVE op; END IF;
 CALL gear_service.party_right(v_actor,'iam.manage',v_iam);
 SELECT 1 INTO v_admin FROM gear_calling_dev.account_roles ar JOIN gear_calling_dev.roles r ON r.id=ar.role_id
 WHERE ar.account_id=v_actor AND r.code='ADMIN' LIMIT 1 FOR SHARE;
 IF v_admin=1 AND v_iam=1 AND p_target IS NOT NULL AND v_actor<>p_target THEN
   SELECT a.id INTO v_staff FROM gear_calling_dev.accounts a
    JOIN gear_calling_dev.account_roles ar ON ar.account_id=a.id
    JOIN gear_calling_dev.roles r ON r.id=ar.role_id
    WHERE a.id=p_target AND r.code='STAFF' LIMIT 1 FOR SHARE;
   SELECT ar.account_id INTO v_other_admin FROM gear_calling_dev.account_roles ar
    JOIN gear_calling_dev.roles r ON r.id=ar.role_id
    WHERE ar.account_id=p_target AND r.code='ADMIN' LIMIT 1 FOR SHARE;
 END IF;
 IF v_until IS NULL OR v_until<=TIMESTAMPADD(SECOND,TIMESTAMPDIFF(SECOND,NOW(),UTC_TIMESTAMP()),SYSDATE(6)) THEN ROLLBACK; SELECT 'DENIED'; LEAVE op; END IF;
 IF v_staff IS NULL OR v_other_admin IS NOT NULL THEN
   -- Only authenticated attempts. Never record token, key or arbitrary input.
   INSERT INTO gear_calling_dev.audit_events(actor_id,action_code,resource_key,after_data)
   VALUES(v_actor,'IAM_GRANT_DENIED',CONCAT('accounts/',COALESCE(p_target,0)),
     JSON_OBJECT('outcome','DENIED','self',IF(p_target=v_actor,1,0),
      'permission',IF(BINARY p_code IN ('inventory.receive','inventory.adjust','inventory.return'),p_code,'OTHER')));
   COMMIT; SELECT 'DENIED'; LEAVE op;
 END IF;
 SET v_target=v_staff;

 SET p_reason=TRIM(p_reason);
 IF p_code IS NULL OR BINARY p_code NOT IN ('inventory.receive','inventory.adjust','inventory.return')
    OR p_effect IS NULL OR BINARY p_effect NOT IN ('ALLOW','DENY')
    OR COALESCE(CHAR_LENGTH(p_reason),0) NOT BETWEEN 1 AND 255
    OR NOT REGEXP_LIKE(p_reason,'[^[:space:]]') OR REGEXP_LIKE(p_reason,'[[:cntrl:]]')
    OR p_version IS NULL OR p_version=18446744073709551615
    OR COALESCE(OCTET_LENGTH(p_key),0) NOT BETWEEN 1 AND 128
    OR p_key<>TRIM(p_key) THEN ROLLBACK; SELECT 'INVALID'; LEAVE op; END IF;
 SELECT id INTO v_pid FROM gear_calling_dev.permissions WHERE code=p_code FOR SHARE;
 IF v_pid IS NULL THEN ROLLBACK; SELECT 'INVALID'; LEAVE op; END IF;
 SET v_key=UNHEX(SHA2(p_key,256)),
     v_payload=UNHEX(SHA2(JSON_ARRAY('Q1',v_target,p_code,p_effect,p_reason,p_version),256));
 SELECT COALESCE(MAX(revision),0) INTO v_ver FROM gear_service.inventory_grant_requests WHERE target_id=v_target;
 -- Only one request can claim the next revision. A duplicate waits for commit
 -- or rollback, then the next READ COMMITTED statement can see the winner.
 IF v_ver=p_version THEN
   BEGIN
     DECLARE EXIT HANDLER FOR 1062 SET v_dup=1;
     INSERT INTO gear_service.inventory_grant_requests(actor_id,request_digest,payload_digest,target_id,revision)
     VALUES(v_actor,v_key,v_payload,v_target,v_ver+1);
   END;
 END IF;
 IF v_ver<>p_version OR v_dup=1 THEN
   SELECT payload_digest,revision INTO v_original,v_seen FROM gear_service.inventory_grant_requests
    WHERE actor_id=v_actor AND request_digest=v_key;
   ROLLBACK;
   IF v_until IS NULL OR v_until<=TIMESTAMPADD(SECOND,TIMESTAMPDIFF(SECOND,NOW(),UTC_TIMESTAMP()),SYSDATE(6)) THEN SELECT 'DENIED';
   ELSEIF v_seen IS NULL THEN SELECT 'STALE_GRANT';
   ELSEIF v_original<>v_payload THEN SELECT 'REQUEST_CONFLICT';
   ELSE SELECT CONCAT('REPLAY/',v_seen); END IF;
   LEAVE op;
 END IF;
 SELECT effect INTO v_before FROM gear_calling_dev.account_permissions
  WHERE account_id=v_target AND permission_id=v_pid FOR UPDATE;
 IF v_before='DEFAULT' THEN
   INSERT INTO gear_calling_dev.account_permissions(account_id,permission_id,effect,actor_id,reason)
    VALUES(v_target,v_pid,p_effect,v_actor,p_reason);
 ELSE
   UPDATE gear_calling_dev.account_permissions SET effect=p_effect,actor_id=v_actor,reason=p_reason,changed_at=UTC_TIMESTAMP(6)
    WHERE account_id=v_target AND permission_id=v_pid;
 END IF;
 INSERT INTO gear_calling_dev.audit_events(actor_id,action_code,resource_key,before_data,after_data)
 VALUES(v_actor,'IAM_INVENTORY_GRANT',CONCAT('accounts/',v_target),
   JSON_OBJECT('effect',v_before,'revision',v_ver),
   JSON_OBJECT('permission',p_code,'effect',p_effect,'revision',v_ver+1,'reason',p_reason));
 IF v_until IS NULL OR v_until<=TIMESTAMPADD(SECOND,TIMESTAMPDIFF(SECOND,NOW(),UTC_TIMESTAMP()),SYSDATE(6)) THEN ROLLBACK; SELECT 'DENIED'; LEAVE op; END IF;
 COMMIT; SELECT CONCAT('CHANGED/',v_ver+1);
 END op;
END$$
DELIMITER ;
