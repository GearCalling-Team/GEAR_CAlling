-- 17.9.4P. Self-service only. No account ID or arbitrary session ID from the caller.
USE gear_service;
DELIMITER $$
CREATE DEFINER='session_owner'@'localhost' PROCEDURE session_list(IN p_session VARBINARY(128))
READS SQL DATA SQL SECURITY DEFINER
BEGIN
 IF @@session.autocommit<>1 THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='AUTOCOMMIT_REQUIRED'; END IF;
 SET TRANSACTION ISOLATION LEVEL READ COMMITTED;
 list_tx: BEGIN
 DECLARE v_actor BIGINT UNSIGNED;
 DECLARE v_expiry,v_now DATETIME(6);
 DECLARE v_hash BINARY(32);
 DECLARE EXIT HANDLER FOR SQLEXCEPTION BEGIN ROLLBACK; RESIGNAL; END;
 START TRANSACTION;
 CALL gear_service.party_actor(p_session,v_actor,v_expiry);
 SET v_now=TIMESTAMPADD(SECOND,TIMESTAMPDIFF(SECOND,NOW(),UTC_TIMESTAMP()),SYSDATE(6));
 IF v_actor IS NULL OR v_expiry IS NULL OR v_expiry<=v_now THEN
   ROLLBACK; SELECT 'DENIED'; LEAVE list_tx;
 END IF;
 SET v_hash=UNHEX(SHA2(p_session,256));
 SELECT (token_hash=v_hash) AS is_current,created_at AS created_utc,expires_at AS expires_utc
 FROM gear_calling_dev.sessions
 WHERE account_id=v_actor AND revoked_at IS NULL AND created_at<=v_now AND expires_at>v_now
 ORDER BY is_current DESC,created_at DESC,id DESC;
 COMMIT;
 END list_tx;
END$$

CREATE DEFINER='session_owner'@'localhost' PROCEDURE session_logout(
 IN p_session VARBINARY(128), IN p_scope VARCHAR(32))
MODIFIES SQL DATA SQL SECURITY DEFINER
BEGIN
 IF @@session.autocommit<>1 THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='AUTOCOMMIT_REQUIRED'; END IF;
 SET TRANSACTION ISOLATION LEVEL READ COMMITTED;
 logout_tx: BEGIN
 DECLARE v_actor,v_id,v_account,v_anchor,v_guard,v_current BIGINT UNSIGNED;
 DECLARE v_start,v_end,v_now DATETIME(6);
 DECLARE v_hash BINARY(32);
 DECLARE v_n BIGINT UNSIGNED DEFAULT 0;
 DECLARE EXIT HANDLER FOR NOT FOUND BEGIN ROLLBACK; SELECT 'DENIED'; END;
 DECLARE EXIT HANDLER FOR SQLEXCEPTION BEGIN ROLLBACK; RESIGNAL; END;
 IF COALESCE(OCTET_LENGTH(p_session),0)<>32 THEN SELECT 'DENIED'; LEAVE logout_tx; END IF;
 SET v_hash=UNHEX(SHA2(p_session,256));
 START TRANSACTION;
 -- Find the actor first, then lock account before session as in the cart services.
 SELECT id,account_id INTO v_id,v_actor FROM gear_calling_dev.sessions WHERE token_hash=v_hash;
 SELECT id INTO v_account FROM gear_calling_dev.accounts WHERE id=v_actor
   AND status='ACTIVE' AND email_verified_at IS NOT NULL FOR SHARE;
 -- Session rows are retained in this lab. Lock the same oldest ID for all sign-outs
 -- on this account before locking either caller. No write grant on accounts is needed.
 SELECT MIN(id) INTO v_anchor FROM gear_calling_dev.sessions WHERE account_id=v_actor;
 SELECT id INTO v_guard FROM gear_calling_dev.sessions
  WHERE id=v_anchor AND account_id=v_actor FOR UPDATE;
 SELECT id,created_at,expires_at INTO v_current,v_start,v_end FROM gear_calling_dev.sessions
  WHERE id=v_id AND account_id=v_actor AND token_hash=v_hash AND revoked_at IS NULL FOR UPDATE;
 SET v_now=TIMESTAMPADD(SECOND,TIMESTAMPDIFF(SECOND,NOW(),UTC_TIMESTAMP()),SYSDATE(6));
 IF v_start>v_now OR v_end<=v_now THEN ROLLBACK; SELECT 'DENIED'; LEAVE logout_tx; END IF;
 IF p_scope IS NULL OR BINARY p_scope NOT IN ('CURRENT','ALL') THEN
   ROLLBACK; SELECT 'INVALID'; LEAVE logout_tx;
 END IF;
 IF p_scope='CURRENT' THEN
   UPDATE gear_calling_dev.sessions SET revoked_at=v_now
   WHERE id=v_current AND account_id=v_actor AND revoked_at IS NULL;
   SET v_n=ROW_COUNT();
 ELSE
   UPDATE gear_calling_dev.sessions SET revoked_at=v_now
   WHERE account_id=v_actor AND revoked_at IS NULL AND expires_at>v_now;
   SET v_n=ROW_COUNT();
 END IF;
 IF v_n<1 THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='SESSION_CONFLICT'; END IF;
 INSERT INTO gear_calling_dev.audit_events(actor_id,action_code,resource_key,after_data)
 VALUES(v_actor,'SESSION_LOGOUT',CONCAT('accounts/',v_actor),JSON_OBJECT('scope',p_scope,'affected',v_n));
 IF v_end<=TIMESTAMPADD(SECOND,TIMESTAMPDIFF(SECOND,NOW(),UTC_TIMESTAMP()),SYSDATE(6)) THEN
   ROLLBACK; SELECT 'DENIED'; LEAVE logout_tx;
 END IF;
 COMMIT;
 SELECT CONCAT('LOGGED_OUT/',v_n);
 END logout_tx;
END$$
DELIMITER ;
