-- BE-20B / FR-IAM-005. One result grid per connection. Metadata only.
-- Confirm the Workbench connection points to 127.0.0.1:3309 before running.
-- Compare the same endpoint with an authorized metadata account. Do not change grants.
WITH scope AS (
 SELECT 'gear_calling_dev' AS db_name UNION ALL SELECT 'gear_service'
 UNION ALL SELECT 'gear_write' UNION ALL SELECT 'gear_frame'
 UNION ALL SELECT 'gear_identity' UNION ALL SELECT 'ops005_lab'
), expected AS (
 SELECT 'PROCEDURE' AS kind, 'gear_identity' AS db_name, 'credential_snapshot' AS object_name
 UNION ALL
 SELECT 'PROCEDURE' AS kind, 'gear_identity' AS db_name, 'enroll_member' AS object_name
 UNION ALL
 SELECT 'PROCEDURE' AS kind, 'gear_identity' AS db_name, 'open_session' AS object_name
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
), objects AS (
 SELECT r.ROUTINE_TYPE AS kind,r.ROUTINE_SCHEMA AS db_name,r.ROUTINE_NAME AS object_name
 FROM information_schema.ROUTINES r JOIN scope s ON r.ROUTINE_SCHEMA=s.db_name
 UNION ALL
 SELECT 'VIEW',t.TABLE_SCHEMA,t.TABLE_NAME
 FROM information_schema.TABLES t JOIN scope s ON t.TABLE_SCHEMA=s.db_name
 WHERE t.TABLE_TYPE='VIEW'
), report AS (
 SELECT '01_SERVER' AS section,'-' AS db_name,'mysql_version' AS item,VERSION() AS observed
 UNION ALL SELECT '01_SERVER','-','read_only',CAST(@@GLOBAL.read_only AS CHAR)
 UNION ALL SELECT '01_SERVER','-','super_read_only',CAST(@@GLOBAL.super_read_only AS CHAR)
 UNION ALL SELECT '01_SERVER','-','event_scheduler',CAST(@@GLOBAL.event_scheduler AS CHAR)
 UNION ALL SELECT '02_SCHEMA',s.db_name,'schema',IF(d.SCHEMA_NAME IS NULL,'NOT_VISIBLE','VISIBLE')
 FROM scope s LEFT JOIN information_schema.SCHEMATA d ON d.SCHEMA_NAME=s.db_name
 UNION ALL SELECT '03_CORE','gear_calling_dev','base_tables',CAST(COUNT(*) AS CHAR)
 FROM information_schema.TABLES WHERE TABLE_SCHEMA='gear_calling_dev' AND TABLE_TYPE='BASE TABLE'
 UNION ALL SELECT '03_CORE','gear_calling_dev','base_columns',CAST(COUNT(*) AS CHAR)
 FROM information_schema.COLUMNS c JOIN information_schema.TABLES t USING(TABLE_SCHEMA,TABLE_NAME)
 WHERE t.TABLE_SCHEMA='gear_calling_dev' AND t.TABLE_TYPE='BASE TABLE'
 UNION ALL SELECT '03_CORE','gear_calling_dev','foreign_keys',CAST(COUNT(*) AS CHAR)
 FROM information_schema.TABLE_CONSTRAINTS WHERE TABLE_SCHEMA='gear_calling_dev' AND CONSTRAINT_TYPE='FOREIGN KEY'
 UNION ALL SELECT '04_COUNTS','-',k.kind,CAST(COUNT(o.object_name) AS CHAR)
 FROM (SELECT 'PROCEDURE' AS kind UNION ALL SELECT 'FUNCTION' UNION ALL SELECT 'VIEW') k
 LEFT JOIN objects o ON o.kind=k.kind GROUP BY k.kind
 UNION ALL SELECT '05_API_PROC',e.db_name,e.object_name,IF(o.object_name IS NULL,'MISSING_OR_NOT_VISIBLE','VISIBLE')
 FROM expected e LEFT JOIN objects o USING(kind,db_name,object_name)
 UNION ALL SELECT '06_INVENTORY',db_name,object_name,kind FROM objects
)
SELECT section,db_name,item,observed FROM report ORDER BY section,db_name,item,observed;
