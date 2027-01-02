-- BE-20. Metadata only. Use a read-only connection. Never install LAB objects from this report.
SELECT VERSION() AS mysql_version, @@GLOBAL.read_only AS read_only_flag,
       @@GLOBAL.super_read_only AS super_read_only_flag;
SELECT COUNT(*) AS visible_core_tables
FROM information_schema.tables WHERE table_schema='gear_calling_dev' AND table_type='BASE TABLE';

WITH expected AS (
 SELECT 'PROCEDURE' AS kind, 'gear_delivery_lab' AS db_name, 'checkout_preview' AS object_name
 UNION ALL
 SELECT 'PROCEDURE' AS kind, 'gear_delivery_lab' AS db_name, 'delivery_quote' AS object_name
 UNION ALL
 SELECT 'PROCEDURE' AS kind, 'gear_game_lab' AS db_name, 'play' AS object_name
 UNION ALL
 SELECT 'PROCEDURE' AS kind, 'gear_iam_lab' AS db_name, 'role_action' AS object_name
 UNION ALL
 SELECT 'PROCEDURE' AS kind, 'gear_identity' AS db_name, 'credential_snapshot' AS object_name
 UNION ALL
 SELECT 'PROCEDURE' AS kind, 'gear_identity' AS db_name, 'enroll_member' AS object_name
 UNION ALL
 SELECT 'PROCEDURE' AS kind, 'gear_identity' AS db_name, 'open_session' AS object_name
 UNION ALL
 SELECT 'PROCEDURE' AS kind, 'gear_ops_lab' AS db_name, 'advance_order' AS object_name
 UNION ALL
 SELECT 'PROCEDURE' AS kind, 'gear_ops_lab' AS db_name, 'sales_summary' AS object_name
 UNION ALL
 SELECT 'PROCEDURE' AS kind, 'gear_pc_lab' AS db_name, 'build_page' AS object_name
 UNION ALL
 SELECT 'PROCEDURE' AS kind, 'gear_pc_lab' AS db_name, 'clone_draft' AS object_name
 UNION ALL
 SELECT 'PROCEDURE' AS kind, 'gear_pc_lab' AS db_name, 'inspect_build' AS object_name
 UNION ALL
 SELECT 'PROCEDURE' AS kind, 'gear_pc_lab' AS db_name, 'manage_share' AS object_name
 UNION ALL
 SELECT 'PROCEDURE' AS kind, 'gear_pc_lab' AS db_name, 'public_build' AS object_name
 UNION ALL
 SELECT 'PROCEDURE' AS kind, 'gear_read_lab' AS db_name, 'me_read' AS object_name
 UNION ALL
 SELECT 'PROCEDURE' AS kind, 'gear_read_lab' AS db_name, 'my_cart_read' AS object_name
 UNION ALL
 SELECT 'PROCEDURE' AS kind, 'gear_reports_lab' AS db_name, 'adjust_only' AS object_name
 UNION ALL
 SELECT 'PROCEDURE' AS kind, 'gear_reports_lab' AS db_name, 'admin_page' AS object_name
 UNION ALL
 SELECT 'PROCEDURE' AS kind, 'gear_reports_lab' AS db_name, 'inventory_page' AS object_name
 UNION ALL
 SELECT 'PROCEDURE' AS kind, 'gear_room_lab' AS db_name, 'budget_read' AS object_name
 UNION ALL
 SELECT 'PROCEDURE' AS kind, 'gear_room_lab' AS db_name, 'host_remove' AS object_name
 UNION ALL
 SELECT 'PROCEDURE' AS kind, 'gear_room_lab' AS db_name, 'party_read' AS object_name
 UNION ALL
 SELECT 'PROCEDURE' AS kind, 'gear_room_lab' AS db_name, 'room_change' AS object_name
 UNION ALL
 SELECT 'PROCEDURE' AS kind, 'gear_room_lab' AS db_name, 'room_read' AS object_name
 UNION ALL
 SELECT 'PROCEDURE' AS kind, 'gear_service' AS db_name, 'cart_open' AS object_name
 UNION ALL
 SELECT 'PROCEDURE' AS kind, 'gear_service' AS db_name, 'cart_set_line' AS object_name
 UNION ALL
 SELECT 'PROCEDURE' AS kind, 'gear_service' AS db_name, 'catalog_edit' AS object_name
 UNION ALL
 SELECT 'PROCEDURE' AS kind, 'gear_service' AS db_name, 'catalog_status' AS object_name
 UNION ALL
 SELECT 'PROCEDURE' AS kind, 'gear_service' AS db_name, 'check_quantity' AS object_name
 UNION ALL
 SELECT 'PROCEDURE' AS kind, 'gear_service' AS db_name, 'combo_draft' AS object_name
 UNION ALL
 SELECT 'PROCEDURE' AS kind, 'gear_service' AS db_name, 'food_set_line' AS object_name
 UNION ALL
 SELECT 'PROCEDURE' AS kind, 'gear_service' AS db_name, 'quoted_order' AS object_name
 UNION ALL
 SELECT 'PROCEDURE' AS kind, 'gear_service' AS db_name, 'quoted_room' AS object_name
 UNION ALL
 SELECT 'PROCEDURE' AS kind, 'gear_service' AS db_name, 'receive_stock' AS object_name
 UNION ALL
 SELECT 'PROCEDURE' AS kind, 'gear_service' AS db_name, 'room_lock' AS object_name
 UNION ALL
 SELECT 'PROCEDURE' AS kind, 'gear_service' AS db_name, 'session_logout' AS object_name
 UNION ALL
 SELECT 'PROCEDURE' AS kind, 'gear_status_lab' AS db_name, 'cancel_order' AS object_name
 UNION ALL
 SELECT 'PROCEDURE' AS kind, 'gear_status_lab' AS db_name, 'checkout_status' AS object_name
 UNION ALL
 SELECT 'PROCEDURE' AS kind, 'gear_status_lab' AS db_name, 'host_room' AS object_name
 UNION ALL
 SELECT 'PROCEDURE' AS kind, 'gear_status_lab' AS db_name, 'orders_page' AS object_name
 UNION ALL
 SELECT 'PROCEDURE' AS kind, 'gear_status_lab' AS db_name, 'receipt' AS object_name
 UNION ALL
 SELECT 'PROCEDURE' AS kind, 'gear_write' AS db_name, 'build_save' AS object_name
 UNION ALL
 SELECT 'PROCEDURE' AS kind, 'gear_write' AS db_name, 'build_to_cart' AS object_name
 UNION ALL
 SELECT 'PROCEDURE' AS kind, 'gear_write' AS db_name, 'food_poll' AS object_name
 UNION ALL
 SELECT 'PROCEDURE' AS kind, 'gear_write' AS db_name, 'invite_reply' AS object_name
 UNION ALL
 SELECT 'PROCEDURE' AS kind, 'gear_write' AS db_name, 'room_control' AS object_name
 UNION ALL
 SELECT 'PROCEDURE' AS kind, 'gear_write' AS db_name, 'room_create' AS object_name
 UNION ALL
 SELECT 'PROCEDURE' AS kind, 'gear_write' AS db_name, 'room_invite' AS object_name
 UNION ALL
 SELECT 'PROCEDURE' AS kind, 'gear_write' AS db_name, 'room_manage' AS object_name
 UNION ALL
 SELECT 'VIEW' AS kind, 'gear_read_lab' AS db_name, 'shop_live' AS object_name
 UNION ALL
 SELECT 'VIEW' AS kind, 'gear_read_lab' AS db_name, 'public_categories' AS object_name
 UNION ALL
 SELECT 'VIEW' AS kind, 'gear_read_lab' AS db_name, 'food_live' AS object_name
), visible AS (
 SELECT routine_type AS kind,routine_schema AS db_name,routine_name AS object_name
 FROM information_schema.routines WHERE routine_type='PROCEDURE'
 UNION ALL
 SELECT 'VIEW',table_schema,table_name FROM information_schema.views
)
SELECT e.kind,e.db_name,e.object_name,
       IF(v.object_name IS NULL,'MISSING_OR_NOT_VISIBLE','VISIBLE') AS visibility
FROM expected e LEFT JOIN visible v USING(kind,db_name,object_name)
ORDER BY e.kind,e.db_name,e.object_name;
