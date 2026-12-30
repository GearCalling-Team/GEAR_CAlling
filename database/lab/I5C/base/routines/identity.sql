-- 17.9.4U. Disposable lab only. Trusted backend calls with bound values.
-- All markers and outbound delivery decisions are INTERNAL. Public API returns a generic acknowledgement.
CREATE DATABASE gear_identity CHARACTER SET utf8mb4 COLLATE utf8mb4_0900_ai_ci;
USE gear_identity;
DELIMITER $$
CREATE DEFINER='u_member_owner'@'localhost' PROCEDURE enroll_member(
 IN p_email TEXT, IN p_name TEXT, IN p_phc TEXT, IN p_token VARBINARY(128))
MODIFIES SQL DATA SQL SECURITY DEFINER
BEGIN
 IF @@session.autocommit<>1 THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='AUTOCOMMIT_REQUIRED'; END IF;
 SET TRANSACTION ISOLATION LEVEL READ COMMITTED;
 tx: BEGIN
 DECLARE v_id,v_role BIGINT UNSIGNED;
 DECLARE v_now DATETIME(6);
 DECLARE EXIT HANDLER FOR SQLEXCEPTION BEGIN ROLLBACK; RESIGNAL; END;
 SET p_email=LOWER(TRIM(p_email)),p_name=TRIM(p_name);
 IF p_email IS NULL OR NOT REGEXP_LIKE(p_email,'^[a-z0-9]+([.][a-z0-9]+)*([+][a-z0-9._-]+)?@gmail[.]com$','c')
    OR CHAR_LENGTH(SUBSTRING_INDEX(p_email,'@',1))>64 OR REGEXP_LIKE(p_email,'[[:cntrl:]]')
    OR COALESCE(CHAR_LENGTH(p_name),0) NOT BETWEEN 1 AND 100 OR REGEXP_LIKE(p_name,'[[:cntrl:]]')
    OR COALESCE(OCTET_LENGTH(p_token),0)<>32
    OR p_phc IS NULL OR CHAR_LENGTH(p_phc)>255 OR REGEXP_LIKE(p_phc,'[[:cntrl:]]')
    OR NOT REGEXP_LIKE(p_phc,'^[$]argon2id[$]v=19[$]m=[1-9][0-9]*,t=[1-9][0-9]*,p=[1-9][0-9]*[$][A-Za-z0-9+/]{22,}[$][A-Za-z0-9+/]{43,}$','c')
 THEN SELECT 'INVALID'; LEAVE tx; END IF;
 START TRANSACTION;
 SELECT id INTO v_role FROM gear_calling_dev.roles WHERE code='MEMBER' FOR SHARE;
 IF v_role IS NULL THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='MISSING_MEMBER_ROLE'; END IF;
 BEGIN
   DECLARE EXIT HANDLER FOR 1062 SET v_id=NULL;
   INSERT INTO gear_calling_dev.accounts(email,display_name,password_hash)
    VALUES(p_email,p_name,p_phc);
   SET v_id=LAST_INSERT_ID();
 END;
 IF v_id IS NULL THEN ROLLBACK; SELECT 'ACCEPTED'; LEAVE tx; END IF;
 INSERT INTO gear_calling_dev.account_roles(account_id,role_id) VALUES(v_id,v_role);
 SET v_now=UTC_TIMESTAMP(6);
 INSERT INTO gear_calling_dev.account_tokens(account_id,purpose,token_hash,created_at,expires_at)
 VALUES(v_id,'VERIFY_EMAIL',UNHEX(SHA2(p_token,256)),v_now,v_now+INTERVAL 30 MINUTE);
 INSERT INTO gear_calling_dev.audit_events(actor_id,action_code,resource_key,after_data)
 VALUES(v_id,'U_ENROLL',CONCAT('accounts/',v_id),JSON_OBJECT('role','MEMBER'));
 COMMIT;
 SELECT 'DISPATCH_VERIFY';
 END tx;
END$$

CREATE DEFINER='u_member_owner'@'localhost' PROCEDURE request_link(
 IN p_email TEXT, IN p_purpose VARCHAR(32), IN p_token VARBINARY(128))
MODIFIES SQL DATA SQL SECURITY DEFINER
BEGIN
 IF @@session.autocommit<>1 THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='AUTOCOMMIT_REQUIRED'; END IF;
 SET TRANSACTION ISOLATION LEVEL READ COMMITTED;
 tx: BEGIN
 DECLARE v_id BIGINT UNSIGNED;
 DECLARE v_now,v_previous,v_verified DATETIME(6);
 DECLARE v_local TINYINT;
 DECLARE EXIT HANDLER FOR SQLEXCEPTION BEGIN ROLLBACK; RESIGNAL; END;
 SET p_email=LOWER(TRIM(p_email));
 IF p_purpose IS NULL OR BINARY p_purpose NOT IN ('VERIFY_EMAIL','RESET_PASSWORD')
   OR COALESCE(OCTET_LENGTH(p_token),0)<>32 THEN SELECT 'INVALID'; LEAVE tx; END IF;
 START TRANSACTION;
 SELECT id,email_verified_at,password_hash IS NOT NULL INTO v_id,v_verified,v_local FROM gear_calling_dev.accounts
 WHERE email=p_email AND BINARY email=BINARY p_email AND status='ACTIVE' FOR UPDATE;
 IF v_id IS NULL OR v_local<>1 OR (p_purpose='VERIFY_EMAIL' AND v_verified IS NOT NULL)
   OR (p_purpose='RESET_PASSWORD' AND v_verified IS NULL)
 THEN ROLLBACK; SELECT 'ACCEPTED'; LEAVE tx; END IF;
 SELECT MAX(created_at) INTO v_previous FROM gear_calling_dev.account_tokens WHERE account_id=v_id AND purpose=p_purpose;
 SET v_now=TIMESTAMPADD(SECOND,TIMESTAMPDIFF(SECOND,NOW(),UTC_TIMESTAMP()),SYSDATE(6));
 IF v_previous>v_now-INTERVAL 60 SECOND THEN ROLLBACK; SELECT 'ACCEPTED'; LEAVE tx; END IF;
 UPDATE gear_calling_dev.account_tokens SET revoked_at=v_now
  WHERE account_id=v_id AND purpose=p_purpose AND used_at IS NULL AND revoked_at IS NULL AND expires_at>v_now;
 INSERT INTO gear_calling_dev.account_tokens(account_id,purpose,token_hash,created_at,expires_at)
 VALUES(v_id,p_purpose,UNHEX(SHA2(p_token,256)),v_now,IF(p_purpose='VERIFY_EMAIL',v_now+INTERVAL 30 MINUTE,v_now+INTERVAL 15 MINUTE));
 INSERT INTO gear_calling_dev.audit_events(actor_id,action_code,resource_key,after_data)
 VALUES(v_id,'U_LINK',CONCAT('accounts/',v_id),JSON_OBJECT('purpose',p_purpose,'authenticated',0));
 COMMIT;
 SELECT IF(p_purpose='VERIFY_EMAIL','DISPATCH_VERIFY','DISPATCH_RESET');
 END tx;
END$$

CREATE DEFINER='u_member_owner'@'localhost' PROCEDURE redeem_link(
 IN p_email TEXT, IN p_purpose VARCHAR(32), IN p_token VARBINARY(128), IN p_phc TEXT)
MODIFIES SQL DATA SQL SECURITY DEFINER
BEGIN
 IF @@session.autocommit<>1 THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='AUTOCOMMIT_REQUIRED'; END IF;
 SET TRANSACTION ISOLATION LEVEL READ COMMITTED;
 tx: BEGIN
 DECLARE v_id,v_ticket BIGINT UNSIGNED;
 DECLARE v_now,v_verified,v_exp DATETIME(6);
 DECLARE v_count INT DEFAULT 0;
 DECLARE EXIT HANDLER FOR SQLEXCEPTION BEGIN ROLLBACK; RESIGNAL; END;
 SET p_email=LOWER(TRIM(p_email));
 IF p_purpose IS NULL OR BINARY p_purpose NOT IN ('VERIFY_EMAIL','RESET_PASSWORD')
   OR COALESCE(OCTET_LENGTH(p_token),0)<>32 THEN SELECT 'DENIED'; LEAVE tx; END IF;
 IF (p_purpose='VERIFY_EMAIL' AND p_phc IS NOT NULL) OR
    (p_purpose='RESET_PASSWORD' AND (p_phc IS NULL OR CHAR_LENGTH(p_phc)>255 OR REGEXP_LIKE(p_phc,'[[:cntrl:]]')
     OR NOT REGEXP_LIKE(p_phc,'^[$]argon2id[$]v=19[$]m=[1-9][0-9]*,t=[1-9][0-9]*,p=[1-9][0-9]*[$][A-Za-z0-9+/]{22,}[$][A-Za-z0-9+/]{43,}$','c')))
 THEN SELECT 'INVALID'; LEAVE tx; END IF;
 START TRANSACTION;
 SELECT id,email_verified_at INTO v_id,v_verified FROM gear_calling_dev.accounts
 WHERE email=p_email AND BINARY email=BINARY p_email AND status='ACTIVE' AND password_hash IS NOT NULL FOR UPDATE;
 IF v_id IS NULL OR (p_purpose='VERIFY_EMAIL' AND v_verified IS NOT NULL) OR (p_purpose='RESET_PASSWORD' AND v_verified IS NULL)
 THEN ROLLBACK; SELECT 'DENIED'; LEAVE tx; END IF;
 SELECT id,expires_at INTO v_ticket,v_exp FROM gear_calling_dev.account_tokens
 WHERE account_id=v_id AND purpose=p_purpose AND token_hash=UNHEX(SHA2(p_token,256))
   AND revoked_at IS NULL AND used_at IS NULL FOR UPDATE;
 SET v_now=TIMESTAMPADD(SECOND,TIMESTAMPDIFF(SECOND,NOW(),UTC_TIMESTAMP()),SYSDATE(6));
 IF v_ticket IS NULL OR v_exp<=v_now THEN ROLLBACK; SELECT 'DENIED'; LEAVE tx; END IF;
 UPDATE gear_calling_dev.account_tokens SET used_at=v_now WHERE id=v_ticket AND created_at<=v_now AND used_at IS NULL AND revoked_at IS NULL;
 IF ROW_COUNT()<>1 THEN ROLLBACK; SELECT 'DENIED'; LEAVE tx; END IF;
 UPDATE gear_calling_dev.account_tokens SET revoked_at=v_now
 WHERE account_id=v_id AND used_at IS NULL AND revoked_at IS NULL AND expires_at>v_now;
 IF p_purpose='VERIFY_EMAIL' THEN
   UPDATE gear_calling_dev.accounts SET email_verified_at=v_now WHERE id=v_id;
 ELSE
   UPDATE gear_calling_dev.accounts SET password_hash=p_phc,status_version=status_version+1 WHERE id=v_id;
   UPDATE gear_calling_dev.sessions SET revoked_at=v_now
     WHERE account_id=v_id AND revoked_at IS NULL AND expires_at>v_now;
   SET v_count=ROW_COUNT();
 END IF;
 INSERT INTO gear_calling_dev.audit_events(actor_id,action_code,resource_key,after_data)
 VALUES(v_id,IF(p_purpose='VERIFY_EMAIL','U_VERIFY','U_RESET'),CONCAT('accounts/',v_id),JSON_OBJECT('revoked',v_count));
 COMMIT;
 SELECT IF(p_purpose='VERIFY_EMAIL','VERIFIED','RESET');
 END tx;
END$$

-- Private verifier only. The PHC is never returned to the browser.
CREATE DEFINER='u_auth_owner'@'localhost' PROCEDURE credential_snapshot(IN p_email TEXT)
READS SQL DATA SQL SECURITY DEFINER
BEGIN
 SELECT id,status_version,password_hash FROM gear_calling_dev.accounts
 WHERE email=LOWER(TRIM(p_email)) AND BINARY email=BINARY LOWER(TRIM(p_email))
 AND status='ACTIVE' AND email_verified_at IS NOT NULL AND password_hash IS NOT NULL;
END$$

-- The trusted authentication service invokes this only after password verification.
CREATE DEFINER='u_auth_owner'@'localhost' PROCEDURE open_session(
 IN p_id BIGINT UNSIGNED, IN p_version BIGINT UNSIGNED, IN p_session VARBINARY(128))
MODIFIES SQL DATA SQL SECURITY DEFINER
BEGIN
 IF @@session.autocommit<>1 THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='AUTOCOMMIT_REQUIRED'; END IF;
 SET TRANSACTION ISOLATION LEVEL READ COMMITTED;
 tx: BEGIN
 DECLARE v_id,v_anchor BIGINT UNSIGNED;
 DECLARE v_now DATETIME(6);
 DECLARE EXIT HANDLER FOR 1062 BEGIN ROLLBACK; SELECT 'DENIED'; END;
 DECLARE EXIT HANDLER FOR SQLEXCEPTION BEGIN ROLLBACK; RESIGNAL; END;
 IF COALESCE(OCTET_LENGTH(p_session),0)<>32 THEN SELECT 'DENIED'; LEAVE tx; END IF;
 START TRANSACTION;
 SELECT id INTO v_id FROM gear_calling_dev.accounts
 WHERE id=p_id AND status_version=p_version AND status='ACTIVE' AND email_verified_at IS NOT NULL AND password_hash IS NOT NULL FOR SHARE;
 IF v_id IS NULL THEN ROLLBACK; SELECT 'DENIED'; LEAVE tx; END IF;
 SELECT id INTO v_anchor FROM gear_calling_dev.sessions WHERE account_id=v_id ORDER BY id LIMIT 1 FOR SHARE;
 SET v_now=TIMESTAMPADD(SECOND,TIMESTAMPDIFF(SECOND,NOW(),UTC_TIMESTAMP()),SYSDATE(6));
 INSERT INTO gear_calling_dev.sessions(account_id,token_hash,created_at,expires_at)
 VALUES(v_id,UNHEX(SHA2(p_session,256)),v_now,v_now+INTERVAL 1 DAY);
 INSERT INTO gear_calling_dev.audit_events(actor_id,action_code,resource_key,after_data)
 VALUES(v_id,'U_SESSION',CONCAT('accounts/',v_id),JSON_OBJECT('version',p_version));
 COMMIT;
 SELECT 'ISSUED';
 END tx;
END$$
DELIMITER ;
