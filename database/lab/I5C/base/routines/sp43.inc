-- Candidate for the disposable 43-table clone only. Separate from the historical SP01.
DELIMITER $$
CREATE PROCEDURE sp_check_database_integrity_43(IN p_profile VARCHAR(32))
READS SQL DATA
SQL SECURITY INVOKER
BEGIN
 IF NOT (BINARY p_profile <=> BINARY 'GEAR_43V18_T7_R55_E7') THEN
  SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='UNKNOWN_PROFILE_43';
 END IF;
 SELECT 'Tables',(SELECT COUNT(*) FROM information_schema.tables WHERE table_schema=DATABASE() AND table_type='BASE TABLE'),43;
 SELECT 'Columns',(SELECT COUNT(*) FROM information_schema.columns c JOIN information_schema.tables t USING(table_schema,table_name) WHERE c.table_schema=DATABASE() AND t.table_type='BASE TABLE'),267;
 SELECT 'InnoDB',(SELECT COUNT(*) FROM information_schema.tables WHERE table_schema=DATABASE() AND engine='InnoDB'),43;
 SELECT 'FK',(SELECT COUNT(*) FROM information_schema.referential_constraints WHERE constraint_schema=DATABASE()),73;
 SELECT 'Checks',(SELECT COUNT(*) FROM information_schema.table_constraints WHERE constraint_schema=DATABASE() AND constraint_type='CHECK' AND enforced='YES'),68;
 SELECT 'Disabled',(SELECT COUNT(*) FROM information_schema.table_constraints WHERE constraint_schema=DATABASE() AND constraint_type='CHECK' AND enforced='NO'),0;
 SELECT 'Views',(SELECT COUNT(*) FROM information_schema.views WHERE table_schema=DATABASE()),18;
 SELECT 'Invoker',(SELECT COUNT(*) FROM information_schema.views WHERE table_schema=DATABASE() AND security_type='INVOKER'),18;
 SELECT 'ViewColumns',(SELECT COUNT(*) FROM information_schema.columns c JOIN information_schema.views v USING(table_schema,table_name) WHERE c.table_schema=DATABASE()),230;
 SELECT 'Triggers',(SELECT COUNT(*) FROM information_schema.triggers WHERE trigger_schema=DATABASE()),7;
 SELECT 'SP01',(SELECT COUNT(*) FROM information_schema.routines WHERE routine_schema=DATABASE() AND routine_name='sp_check_database_integrity' AND routine_type='PROCEDURE' AND routine_definition IS NOT NULL),1;
 SELECT 'Events',(SELECT COUNT(*) FROM information_schema.events WHERE event_schema=DATABASE()),0;
 SELECT 'Roles',(SELECT COUNT(*) FROM roles),3;
 SELECT 'Permissions',(SELECT COUNT(*) FROM permissions),14;
 SELECT 'Links',(SELECT COUNT(*) FROM role_permissions),23;
 SELECT 'TableGrants',(SELECT COUNT(*) FROM information_schema.table_privileges WHERE grantee=CONCAT(QUOTE('gear_dev'),'@',QUOTE('%')) AND table_schema=DATABASE()),39;
 SELECT 'ColumnGrants',(SELECT COUNT(*) FROM information_schema.column_privileges WHERE grantee=CONCAT(QUOTE('gear_dev'),'@',QUOTE('%')) AND table_schema=DATABASE()),16;
 SELECT 'DevPrincipal',(SELECT COUNT(*) FROM mysql.user WHERE User='gear_dev' AND Host='%' AND account_locked='N'),1;
 SELECT 'OtherHosts',(SELECT COUNT(*) FROM mysql.user WHERE User='gear_dev' AND Host<>'%'),0;
 SELECT 'BroadGlobal',(SELECT COUNT(*) FROM information_schema.user_privileges WHERE grantee=CONCAT(QUOTE('gear_dev'),'@',QUOTE('%')) AND privilege_type<>'USAGE'),0;
 SELECT 'BroadSchema',(SELECT COUNT(*) FROM mysql.db WHERE User='gear_dev'),0;
 SELECT 'Inherited',(SELECT COUNT(*) FROM mysql.role_edges WHERE TO_USER='gear_dev'),0;
 SELECT 'Dynamic',(SELECT COUNT(*) FROM mysql.global_grants WHERE User='gear_dev'),0;
 SELECT 'RoutineAccess',(SELECT COUNT(*) FROM mysql.procs_priv WHERE User='gear_dev'),0;
 SELECT 'Proxy',(SELECT COUNT(*) FROM mysql.proxies_priv WHERE User='gear_dev'),0;
 SELECT 'Mandatory',IF(COALESCE(@@GLOBAL.mandatory_roles,'')='',0,1),0;
 SELECT 'ExtraObjectGrants',(SELECT COUNT(*) FROM mysql.tables_priv WHERE User='gear_dev' AND (Db<>DATABASE() OR FIND_IN_SET('Grant',Table_priv)>0)),0;
 SELECT 'ForeignColumnGrants',(SELECT COUNT(*) FROM mysql.columns_priv WHERE User='gear_dev' AND Db<>DATABASE()),0;
 SELECT 'ExactTables',(SELECT COUNT(*) FROM information_schema.tables WHERE table_schema=DATABASE() AND table_type='BASE TABLE' AND BINARY table_name IN ('account_identities', 'account_permissions', 'account_roles', 'account_tokens', 'accounts', 'audit_events', 'brands', 'build_items', 'build_shares', 'build_versions', 'cart_lines', 'carts', 'categories', 'checkout_attempts', 'combo_parts', 'coupons', 'delivery_snapshots', 'food_polls', 'food_votes', 'game_attempts', 'game_results', 'inventory', 'notifications', 'offers', 'order_history', 'order_lines', 'order_shares', 'orders', 'pc_builds', 'permissions', 'products', 'retailers', 'role_permissions', 'roles', 'room_cohosts', 'room_invites', 'room_members', 'rooms', 'sessions', 'skus', 'source_map', 'stock_moves', 'stock_sale_allocations')),43;
 SELECT 'TriggerMap',(SELECT COUNT(*) FROM information_schema.triggers WHERE trigger_schema=DATABASE() AND BINARY CONCAT_WS('|',trigger_name,action_timing,event_manipulation,event_object_table,definer) IN ('trg_c_limit|BEFORE|INSERT|stock_moves|c_owner@localhost', 'trg_c_post|AFTER|INSERT|stock_moves|c_owner@localhost', 'trg_c_no_edit|BEFORE|UPDATE|stock_moves|c_owner@localhost', 'trg_c_no_delete|BEFORE|DELETE|stock_moves|c_owner@localhost', 'trg_07_audit_update|BEFORE|UPDATE|audit_events|guard_owner@localhost', 'trg_08_audit_delete|BEFORE|DELETE|audit_events|guard_owner@localhost', 'trg_04_sku_identity|BEFORE|UPDATE|skus|sku_owner@localhost')),7;
 SELECT 'ExactObject',(SELECT COUNT(*) FROM information_schema.table_privileges WHERE grantee=CONCAT(QUOTE('gear_dev'),'@',QUOTE('%')) AND table_schema=DATABASE() AND BINARY CONCAT_WS('|',table_name,privilege_type) IN ('brands|SELECT', 'build_items|SELECT', 'build_versions|SELECT', 'cart_lines|SELECT', 'carts|SELECT', 'categories|SELECT', 'combo_parts|SELECT', 'game_attempts|SELECT', 'game_results|SELECT', 'inventory|SELECT', 'offers|SELECT', 'order_history|SELECT', 'order_lines|SELECT', 'orders|SELECT', 'pc_builds|SELECT', 'products|SELECT', 'retailers|SELECT', 'room_cohosts|SELECT', 'room_members|SELECT', 'rooms|SELECT', 'skus|SELECT', 'vw_build_details|SELECT', 'vw_build_summary|SELECT', 'vw_daily_sales_summary|SELECT', 'vw_food_combo_details|SELECT', 'vw_food_menu|SELECT', 'vw_game_history|SELECT', 'vw_game_leaderboard|SELECT', 'vw_notification_inbox|SELECT', 'vw_order_details|SELECT', 'vw_order_history|SELECT', 'vw_order_line_audit|SELECT', 'vw_product_catalog|SELECT', 'vw_product_inventory|SELECT', 'vw_retailer_offers|SELECT', 'vw_room_budget_summary|SELECT', 'vw_room_cart_details|SELECT', 'vw_room_members|SELECT', 'vw_sku_detail|SELECT')),39;
 SELECT 'ExactColumn',(SELECT COUNT(*) FROM information_schema.column_privileges WHERE grantee=CONCAT(QUOTE('gear_dev'),'@',QUOTE('%')) AND table_schema=DATABASE() AND BINARY CONCAT_WS('|',table_name,privilege_type,column_name) IN ('accounts|SELECT|display_name', 'accounts|SELECT|id', 'notifications|SELECT|created_at', 'notifications|SELECT|event_type', 'notifications|SELECT|id', 'notifications|SELECT|invite_id', 'notifications|SELECT|read_at', 'notifications|SELECT|recipient_id', 'room_invites|SELECT|expires_at', 'room_invites|SELECT|id', 'room_invites|SELECT|invite_type', 'room_invites|SELECT|recipient_id', 'room_invites|SELECT|revoked_at', 'room_invites|SELECT|room_id', 'room_invites|SELECT|sender_id', 'room_invites|SELECT|status')),16;
 SELECT 'OwnersLocked',(SELECT COUNT(*) FROM mysql.user WHERE user IN ('guard_owner','sku_owner','c_owner') AND host='localhost' AND account_locked='Y'),3;
 SELECT 'AdminScope',(SELECT COUNT(*) FROM role_permissions rp JOIN roles r ON rp.role_id=r.id JOIN permissions p ON rp.permission_id=p.id WHERE r.code='ADMIN' AND p.code IN ('inventory.adjust','inventory.return')),2;
 SELECT 'StockArithmetic',(SELECT COUNT(*) FROM stock_moves WHERE CAST(before_qty AS SIGNED)+delta<>CAST(after_qty AS SIGNED)),0;
 SELECT 'OverReturn',(SELECT COUNT(*) FROM stock_sale_allocations WHERE returned_qty>sold_qty),0;
 SELECT 'CountsMatch',(SELECT COUNT(*) FROM inventory i LEFT JOIN (SELECT sku_id,SUM(delta) AS qty FROM stock_moves GROUP BY sku_id) m ON i.sku_id=m.sku_id WHERE i.on_hand<>COALESCE(m.qty,0)),0;
 SELECT 'NoPendingPermit',(SELECT COUNT(*) FROM ops005_lab.rename_permit),0;
 SELECT 'RoleADMIN',(SELECT COUNT(*) FROM role_permissions rp JOIN roles r ON rp.role_id=r.id WHERE r.code='ADMIN'),14;
 SELECT 'RoleMEMBER',(SELECT COUNT(*) FROM role_permissions rp JOIN roles r ON rp.role_id=r.id WHERE r.code='MEMBER'),7;
 SELECT 'RoleSTAFF',(SELECT COUNT(*) FROM role_permissions rp JOIN roles r ON rp.role_id=r.id WHERE r.code='STAFF'),2;
END$$
DELIMITER ;
