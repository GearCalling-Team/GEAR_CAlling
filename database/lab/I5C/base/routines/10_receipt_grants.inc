-- Only the locked definer can touch base tables through the routine.
GRANT SELECT (id,status,email_verified_at) ON gear_calling_dev.accounts TO 'receipt_owner'@'localhost';
GRANT SELECT (account_id,role_id) ON gear_calling_dev.account_roles TO 'receipt_owner'@'localhost';
GRANT SELECT (id,code) ON gear_calling_dev.roles TO 'receipt_owner'@'localhost';
GRANT SELECT (id,code) ON gear_calling_dev.permissions TO 'receipt_owner'@'localhost';
GRANT SELECT (permission_id,role_id) ON gear_calling_dev.role_permissions TO 'receipt_owner'@'localhost';
GRANT SELECT (account_id,permission_id,effect) ON gear_calling_dev.account_permissions TO 'receipt_owner'@'localhost';
GRANT SELECT, UPDATE (on_hand,version) ON gear_calling_dev.inventory TO 'receipt_owner'@'localhost';
GRANT SELECT, INSERT (sku_id,actor_id,kind,before_qty,delta,after_qty,reason,request_key,source_code,document_ref,document_line,receipt_version_after)
 ON gear_calling_dev.stock_moves TO 'receipt_owner'@'localhost';
GRANT INSERT (actor_id,action_code,resource_key,before_data,after_data)
 ON gear_calling_dev.audit_events TO 'receipt_owner'@'localhost';
GRANT EXECUTE ON PROCEDURE gear_service.receive_stock TO 'receipt_owner'@'localhost';
GRANT SELECT (account_id,token_hash,created_at,expires_at,revoked_at)
 ON gear_calling_dev.sessions TO 'receipt_owner'@'localhost';
GRANT EXECUTE ON PROCEDURE gear_service.receive_stock TO 'receipt_api'@'%';
GRANT SELECT (id,product_id) ON gear_calling_dev.skus TO 'receipt_owner'@'localhost';
GRANT SELECT (id,kind) ON gear_calling_dev.products TO 'receipt_owner'@'localhost';
GRANT INSERT (sku_id) ON gear_calling_dev.inventory TO 'receipt_owner'@'localhost';
