-- W LAB. Both callers are trusted adapters. Inputs are NOT browser assertions.
USE gear_identity;
CREATE TABLE social_callbacks (
 callback_hash BINARY(32) NOT NULL PRIMARY KEY,
 operation ENUM('LOGIN','LINK','UNLINK') NOT NULL,
 accepted_at DATETIME(6) NOT NULL
) ENGINE=InnoDB;
DELIMITER $$
CREATE DEFINER='w_login_owner'@'localhost' PROCEDURE social_login(
 IN p_provider TEXT, IN p_subject TEXT, IN p_gmail TEXT, IN p_verified INT,
 IN p_checked DATETIME(6), IN p_callback VARBINARY(128), IN p_new VARBINARY(128))
MODIFIES SQL DATA SQL SECURITY DEFINER
BEGIN
 IF @@session.autocommit<>1 THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='AUTOCOMMIT_REQUIRED'; END IF;
 SET TRANSACTION ISOLATION LEVEL READ COMMITTED;
 tx: BEGIN
 DECLARE v_id,v_owner,v_role BIGINT UNSIGNED;
 DECLARE v_now DATETIME(6);
 DECLARE v_status VARCHAR(20);
 DECLARE v_email VARCHAR(254);
 DECLARE v_verified DATETIME(6);
 DECLARE v_created,v_ok INT DEFAULT 0;
 DECLARE EXIT HANDLER FOR 1062 BEGIN ROLLBACK; SELECT 'CONFLICT'; END;
 DECLARE EXIT HANDLER FOR SQLEXCEPTION BEGIN ROLLBACK; RESIGNAL; END;
 SET p_gmail=LOWER(TRIM(p_gmail));
 IF p_provider IS NULL OR BINARY p_provider NOT IN ('GOOGLE','FACEBOOK') OR p_subject IS NULL
  OR NOT REGEXP_LIKE(p_subject,'^[A-Za-z0-9._:-]{1,255}$','c') OR REGEXP_LIKE(p_subject,'[[:cntrl:]]')
  OR COALESCE(OCTET_LENGTH(p_callback),0)<>32 OR COALESCE(OCTET_LENGTH(p_new),0)<>32 OR p_new=p_callback
 THEN SELECT 'INVALID'; LEAVE tx; END IF;
 IF COALESCE(p_verified,0)<>1 OR p_gmail IS NULL OR NOT REGEXP_LIKE(p_gmail,'^[a-z0-9]+([.][a-z0-9]+)*([+][a-z0-9._-]+)?@gmail[.]com$','c')
  OR CHAR_LENGTH(SUBSTRING_INDEX(p_gmail,'@',1))>64 OR REGEXP_LIKE(p_gmail,'[[:cntrl:]]')
 THEN SELECT 'VERIFY_GMAIL'; LEAVE tx; END IF;
 IF p_checked IS NULL OR p_checked>UTC_TIMESTAMP(6) OR p_checked<=UTC_TIMESTAMP(6)-INTERVAL 5 MINUTE
 THEN SELECT 'EXPIRED'; LEAVE tx; END IF;
 START TRANSACTION;
 BEGIN
  DECLARE EXIT HANDLER FOR 1062 BEGIN ROLLBACK; SELECT 'REPLAY_DENIED'; END;
  INSERT INTO social_callbacks(callback_hash,operation,accepted_at) VALUES(UNHEX(SHA2(p_callback,256)),'LOGIN',UTC_TIMESTAMP(6));
  SET v_ok=1;
 END;
 IF v_ok=0 THEN LEAVE tx; END IF;
 SELECT account_id INTO v_id FROM gear_calling_dev.account_identities
 WHERE provider=p_provider AND provider_subject=p_subject AND BINARY provider_subject=BINARY p_subject;
 IF v_id IS NULL THEN
  IF EXISTS(SELECT 1 FROM gear_calling_dev.accounts WHERE email=p_gmail)
  THEN COMMIT; SELECT 'LINK_REQUIRED'; LEAVE tx; END IF;
  SELECT id INTO v_role FROM gear_calling_dev.roles WHERE code='MEMBER' FOR SHARE;
  IF v_role IS NULL THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='MISSING_MEMBER_ROLE'; END IF;
  INSERT INTO gear_calling_dev.accounts(email,display_name,password_hash,email_verified_at)
   VALUES(p_gmail,'Member',NULL,UTC_TIMESTAMP(6));
  SET v_id=LAST_INSERT_ID(),v_created=1;
  INSERT INTO gear_calling_dev.account_roles(account_id,role_id) VALUES(v_id,v_role);
  INSERT INTO gear_calling_dev.account_identities(account_id,provider,provider_subject,linked_at) VALUES(v_id,p_provider,p_subject,UTC_TIMESTAMP(6));
 ELSE
  SELECT status,email,email_verified_at INTO v_status,v_email,v_verified FROM gear_calling_dev.accounts WHERE id=v_id FOR SHARE;
  SELECT account_id INTO v_owner FROM gear_calling_dev.account_identities
   WHERE provider=p_provider AND provider_subject=p_subject AND BINARY provider_subject=BINARY p_subject FOR SHARE;
  IF v_owner IS NULL OR v_owner<>v_id OR v_verified IS NULL OR v_status<>'ACTIVE' OR BINARY v_email<>BINARY p_gmail
  THEN COMMIT; SELECT 'DENIED'; LEAVE tx; END IF;
 END IF;
 SET v_now=TIMESTAMPADD(SECOND,TIMESTAMPDIFF(SECOND,NOW(),UTC_TIMESTAMP()),SYSDATE(6));
 IF p_checked IS NULL OR p_checked>v_now OR p_checked<=v_now-INTERVAL 5 MINUTE
 THEN ROLLBACK; SELECT 'EXPIRED'; LEAVE tx; END IF;
 INSERT INTO gear_calling_dev.sessions(account_id,token_hash,created_at,expires_at)
 VALUES(v_id,UNHEX(SHA2(p_new,256)),v_now,v_now+INTERVAL 1 DAY);
 INSERT INTO gear_calling_dev.audit_events(actor_id,action_code,resource_key,after_data)
 VALUES(v_id,IF(v_created=1,'W_REGISTER','W_LOGIN'),CONCAT('accounts/',v_id),JSON_OBJECT('provider',p_provider));
 COMMIT;
 SELECT IF(v_created=1,'REGISTERED','ISSUED');
 END tx;
END$$

CREATE DEFINER='w_link_owner'@'localhost' PROCEDURE social_methods(IN p_session VARBINARY(128))
READS SQL DATA SQL SECURITY DEFINER
BEGIN
 DECLARE v_id BIGINT UNSIGNED;
 DECLARE v_exp DATETIME(6);
 DECLARE EXIT HANDLER FOR SQLEXCEPTION BEGIN ROLLBACK; RESIGNAL; END;
 IF @@session.autocommit<>1 THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='AUTOCOMMIT_REQUIRED'; END IF;
 SET TRANSACTION ISOLATION LEVEL READ COMMITTED;
 START TRANSACTION;
 CALL gear_service.party_actor(p_session,v_id,v_exp);
 IF v_id IS NULL OR v_exp<=UTC_TIMESTAMP(6) THEN SELECT 'DENIED';
 ELSE
  SELECT CONCAT_WS('/',a.status_version,a.password_hash IS NOT NULL,
   EXISTS(SELECT 1 FROM gear_calling_dev.account_identities i WHERE i.account_id=a.id AND i.provider='GOOGLE'),
   EXISTS(SELECT 1 FROM gear_calling_dev.account_identities i WHERE i.account_id=a.id AND i.provider='FACEBOOK')) AS version_password_google_facebook
   FROM gear_calling_dev.accounts a WHERE a.id=v_id;
 END IF;
 COMMIT;
END$$

CREATE DEFINER='w_link_owner'@'localhost' PROCEDURE social_change(
 IN p_session VARBINARY(128), IN p_action TEXT, IN p_provider TEXT, IN p_subject TEXT,
 IN p_verified_gmail TEXT, IN p_callback VARBINARY(128), IN p_reauth DATETIME(6),
 IN p_actor BIGINT UNSIGNED, IN p_version BIGINT UNSIGNED)
MODIFIES SQL DATA SQL SECURITY DEFINER
BEGIN
 IF @@session.autocommit<>1 THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='AUTOCOMMIT_REQUIRED'; END IF;
 SET TRANSACTION ISOLATION LEVEL READ COMMITTED;
 tx: BEGIN
 DECLARE v_id,v_version,v_owner BIGINT UNSIGNED;
 DECLARE v_exp,v_now DATETIME(6);
 DECLARE v_email VARCHAR(254);
 DECLARE v_local,v_ok INT DEFAULT 0;
 DECLARE EXIT HANDLER FOR 1062 BEGIN ROLLBACK; SELECT 'CONFLICT'; END;
 DECLARE EXIT HANDLER FOR SQLEXCEPTION BEGIN ROLLBACK; RESIGNAL; END;
 IF p_action IS NULL OR BINARY p_action NOT IN ('LINK','UNLINK') OR p_provider IS NULL OR BINARY p_provider NOT IN ('GOOGLE','FACEBOOK')
  OR p_subject IS NULL OR NOT REGEXP_LIKE(p_subject,'^[A-Za-z0-9._:-]{1,255}$','c') OR REGEXP_LIKE(p_subject,'[[:cntrl:]]')
  OR COALESCE(OCTET_LENGTH(p_session),0)<>32 OR COALESCE(OCTET_LENGTH(p_callback),0)<>32 OR p_session=p_callback
 THEN SELECT 'INVALID'; LEAVE tx; END IF;
 START TRANSACTION;
 BEGIN
  DECLARE EXIT HANDLER FOR 1062 BEGIN ROLLBACK; SELECT 'REPLAY_DENIED'; END;
  INSERT INTO social_callbacks(callback_hash,operation,accepted_at) VALUES(UNHEX(SHA2(p_callback,256)),p_action,UTC_TIMESTAMP(6));
  SET v_ok=1;
 END;
 IF v_ok=0 THEN LEAVE tx; END IF;
 SELECT email,status_version,password_hash IS NOT NULL INTO v_email,v_version,v_local FROM gear_calling_dev.accounts WHERE id=p_actor FOR UPDATE;
 CALL gear_service.party_actor(p_session,v_id,v_exp);
 SET v_now=TIMESTAMPADD(SECOND,TIMESTAMPDIFF(SECOND,NOW(),UTC_TIMESTAMP()),SYSDATE(6));
 IF v_id IS NULL OR v_exp<=v_now OR v_version IS NULL OR v_id<>p_actor
 THEN ROLLBACK; SELECT 'DENIED'; LEAVE tx; END IF;
 IF p_reauth IS NULL OR p_reauth>v_now OR p_reauth<=v_now-INTERVAL 5 MINUTE OR p_version IS NULL OR p_version<>v_version
 THEN ROLLBACK; SELECT 'REAUTH_REQUIRED'; LEAVE tx; END IF;
 IF p_verified_gmail IS NULL OR BINARY LOWER(TRIM(p_verified_gmail))<>BINARY v_email
  OR NOT REGEXP_LIKE(v_email,'^[a-z0-9]+([.][a-z0-9]+)*([+][a-z0-9._-]+)?@gmail[.]com$','c')
 THEN ROLLBACK; SELECT 'VERIFY_GMAIL'; LEAVE tx; END IF;
 SELECT account_id INTO v_owner FROM gear_calling_dev.account_identities
  WHERE provider=p_provider AND provider_subject=p_subject AND BINARY provider_subject=BINARY p_subject;
 IF p_action='LINK' THEN
  IF v_owner IS NOT NULL OR EXISTS(SELECT 1 FROM gear_calling_dev.account_identities WHERE account_id=v_id AND provider=p_provider)
  THEN ROLLBACK; SELECT 'CONFLICT'; LEAVE tx; END IF;
  INSERT INTO gear_calling_dev.account_identities(account_id,provider,provider_subject,linked_at) VALUES(v_id,p_provider,p_subject,v_now);
 ELSE
  IF v_owner IS NULL OR v_owner<>v_id THEN ROLLBACK; SELECT 'DENIED'; LEAVE tx; END IF;
  IF v_local=0 AND NOT EXISTS(SELECT 1 FROM gear_calling_dev.account_identities WHERE account_id=v_id AND provider<>p_provider)
  THEN ROLLBACK; SELECT 'LAST_METHOD'; LEAVE tx; END IF;
  DELETE FROM gear_calling_dev.account_identities WHERE account_id=v_id AND provider=p_provider AND provider_subject=p_subject AND BINARY provider_subject=BINARY p_subject;
  IF ROW_COUNT()<>1 THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='IDENTITY_CHANGED'; END IF;
 END IF;
 UPDATE gear_calling_dev.accounts SET status_version=status_version+1 WHERE id=v_id;
 INSERT INTO gear_calling_dev.audit_events(actor_id,action_code,resource_key,after_data)
 VALUES(v_id,CONCAT('W_',p_action),CONCAT('accounts/',v_id),JSON_OBJECT('provider',p_provider));
 COMMIT;
 SELECT IF(p_action='LINK','LINKED','UNLINKED');
 END tx;
END$$
DELIMITER ;
