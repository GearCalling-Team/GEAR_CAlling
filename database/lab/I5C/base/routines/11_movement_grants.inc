-- The new service account has only the public entry point.
GRANT SELECT (account_id,token_hash,created_at,expires_at,revoked_at) ON gear_calling_dev.sessions TO 'movement_owner'@'localhost';
GRANT SELECT (id,status,email_verified_at) ON gear_calling_dev.accounts TO 'movement_owner'@'localhost';
GRANT SELECT (account_id,role_id) ON gear_calling_dev.account_roles TO 'movement_owner'@'localhost';
GRANT SELECT (id,code) ON gear_calling_dev.roles TO 'movement_owner'@'localhost';
GRANT SELECT (id,code) ON gear_calling_dev.permissions TO 'movement_owner'@'localhost';
GRANT SELECT (permission_id,role_id) ON gear_calling_dev.role_permissions TO 'movement_owner'@'localhost';
GRANT SELECT (account_id,permission_id,effect) ON gear_calling_dev.account_permissions TO 'movement_owner'@'localhost';
GRANT SELECT (id,state) ON gear_calling_dev.orders TO 'movement_owner'@'localhost';
GRANT SELECT,UPDATE(version) ON gear_calling_dev.inventory TO 'movement_owner'@'localhost';
GRANT SELECT,INSERT (sku_id,order_id,order_line_id,actor_id,kind,before_qty,delta,after_qty,reason,request_key,source_ref,reason_code,expected_version)
 ON gear_calling_dev.stock_moves TO 'movement_owner'@'localhost';
GRANT EXECUTE ON PROCEDURE gear_service.post_move TO 'movement_owner'@'localhost';
GRANT EXECUTE ON PROCEDURE gear_service.stock_change TO 'movement_owner'@'localhost';
GRANT EXECUTE ON PROCEDURE gear_service.stock_change TO 'stock_api'@'%';
