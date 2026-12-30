GRANT SELECT(id,status,email_verified_at) ON gear_calling_dev.accounts TO 'session_owner'@'localhost';
GRANT SELECT(id,account_id,token_hash,created_at,expires_at,revoked_at),UPDATE(revoked_at) ON gear_calling_dev.sessions TO 'session_owner'@'localhost';
GRANT INSERT(actor_id,action_code,resource_key,after_data) ON gear_calling_dev.audit_events TO 'session_owner'@'localhost';
GRANT EXECUTE ON PROCEDURE gear_service.party_actor TO 'session_owner'@'localhost';
GRANT EXECUTE ON PROCEDURE gear_service.session_list TO 'session_owner'@'localhost';
GRANT EXECUTE ON PROCEDURE gear_service.session_logout TO 'session_owner'@'localhost';
GRANT EXECUTE ON PROCEDURE gear_service.session_list TO 'session_api'@'%';
GRANT EXECUTE ON PROCEDURE gear_service.session_logout TO 'session_api'@'%';
