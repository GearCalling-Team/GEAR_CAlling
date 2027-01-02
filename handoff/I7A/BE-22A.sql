-- BE-22A, FR-IAM-005. Only procedure metadata. No CALL or grant changes.
WITH expected AS (
 SELECT 'gear_identity' AS db_name, 'credential_snapshot' AS proc_name, 'IN text' AS signature
 UNION ALL
 SELECT 'gear_identity' AS db_name, 'enroll_member' AS proc_name, 'IN text,IN text,IN text,IN varbinary(128)' AS signature
 UNION ALL
 SELECT 'gear_identity' AS db_name, 'open_session' AS proc_name, 'IN bigint unsigned,IN bigint unsigned,IN varbinary(128)' AS signature
 UNION ALL
 SELECT 'gear_service' AS db_name, 'cart_open' AS proc_name, 'IN varbinary(128)' AS signature
 UNION ALL
 SELECT 'gear_service' AS db_name, 'cart_set_line' AS proc_name, 'IN varbinary(128),IN bigint unsigned,IN bigint unsigned,IN bigint unsigned,IN varchar(64),IN varchar(64)' AS signature
 UNION ALL
 SELECT 'gear_service' AS db_name, 'catalog_edit' AS proc_name, 'IN varbinary(128),IN varchar(12),IN bigint unsigned,IN bigint unsigned,IN bigint unsigned,IN text,IN text,IN text,IN bigint unsigned,IN bigint unsigned,IN text,IN text,IN longtext' AS signature
 UNION ALL
 SELECT 'gear_service' AS db_name, 'catalog_status' AS proc_name, 'IN varbinary(128),IN bigint unsigned,IN bigint unsigned,IN varchar(32),IN varchar(128)' AS signature
 UNION ALL
 SELECT 'gear_service' AS db_name, 'check_quantity' AS proc_name, 'IN bigint unsigned,IN int' AS signature
 UNION ALL
 SELECT 'gear_service' AS db_name, 'combo_draft' AS proc_name, 'IN varbinary(128),IN bigint unsigned,IN bigint unsigned,IN longtext' AS signature
 UNION ALL
 SELECT 'gear_service' AS db_name, 'food_set_line' AS proc_name, 'IN varbinary(128),IN bigint unsigned,IN bigint unsigned,IN bigint unsigned,IN varchar(64),IN varchar(64)' AS signature
 UNION ALL
 SELECT 'gear_service' AS db_name, 'quoted_order' AS proc_name, 'IN varbinary(128),IN bigint unsigned,IN bigint unsigned,IN varbinary(128),IN varchar(80),IN decimal(22,2),IN varchar(16),IN varchar(180),IN varchar(48),IN varchar(600),IN decimal(22,2),IN varbinary(128)' AS signature
 UNION ALL
 SELECT 'gear_service' AS db_name, 'quoted_room' AS proc_name, 'IN varbinary(128),IN bigint unsigned,IN bigint unsigned,IN bigint unsigned,IN bigint unsigned,IN varbinary(128),IN varchar(80),IN decimal(22,2),IN varchar(16),IN varchar(180),IN varchar(48),IN varchar(600),IN decimal(22,2),IN varbinary(128)' AS signature
 UNION ALL
 SELECT 'gear_service' AS db_name, 'receive_stock' AS proc_name, 'IN varbinary(128),IN bigint unsigned,IN varchar(128),IN varchar(100),IN varchar(150),IN varchar(80),IN varchar(64),IN varchar(300)' AS signature
 UNION ALL
 SELECT 'gear_service' AS db_name, 'room_lock' AS proc_name, 'IN varbinary(128),IN bigint unsigned,IN bigint unsigned,IN varchar(20)' AS signature
 UNION ALL
 SELECT 'gear_service' AS db_name, 'session_logout' AS proc_name, 'IN varbinary(128),IN varchar(32)' AS signature
 UNION ALL
 SELECT 'gear_write' AS db_name, 'build_save' AS proc_name, 'IN varbinary(128),IN bigint unsigned,IN bigint unsigned,IN text,IN json,IN varbinary(128)' AS signature
 UNION ALL
 SELECT 'gear_write' AS db_name, 'build_to_cart' AS proc_name, 'IN varbinary(128),IN bigint unsigned,IN bigint unsigned,IN bigint unsigned' AS signature
 UNION ALL
 SELECT 'gear_write' AS db_name, 'food_poll' AS proc_name, 'IN varbinary(128),IN bigint unsigned,IN bigint unsigned,IN varchar(24),IN bigint unsigned,IN bigint unsigned,IN varchar(64)' AS signature
 UNION ALL
 SELECT 'gear_write' AS db_name, 'invite_reply' AS proc_name, 'IN varbinary(128),IN bigint unsigned,IN bigint unsigned,IN bigint unsigned,IN varbinary(128),IN varchar(24)' AS signature
 UNION ALL
 SELECT 'gear_write' AS db_name, 'room_control' AS proc_name, 'IN varbinary(128),IN bigint unsigned,IN bigint unsigned,IN varchar(24),IN varchar(64)' AS signature
 UNION ALL
 SELECT 'gear_write' AS db_name, 'room_create' AS proc_name, 'IN varbinary(128),IN text,IN datetime,IN varchar(64),IN varbinary(128)' AS signature
 UNION ALL
 SELECT 'gear_write' AS db_name, 'room_invite' AS proc_name, 'IN varbinary(128),IN bigint unsigned,IN bigint unsigned,IN bigint unsigned,IN varbinary(128)' AS signature
 UNION ALL
 SELECT 'gear_write' AS db_name, 'room_manage' AS proc_name, 'IN varbinary(128),IN bigint unsigned,IN bigint unsigned,IN varchar(24),IN varchar(64)' AS signature
), actual AS (
 SELECT r.routine_schema AS db_name, r.routine_name AS proc_name,
 GROUP_CONCAT(CONCAT(p.parameter_mode,' ',p.dtd_identifier) ORDER BY p.ordinal_position SEPARATOR ',') AS signature
 FROM information_schema.routines r
 LEFT JOIN information_schema.parameters p ON r.routine_schema=p.specific_schema
 AND r.routine_name=p.specific_name AND p.routine_type='PROCEDURE'
 WHERE r.routine_type='PROCEDURE' AND r.routine_schema IN ('gear_identity','gear_service','gear_write')
 GROUP BY r.routine_schema,r.routine_name
)
SELECT CONCAT(e.db_name,'.',e.proc_name) AS routine_id,
 CASE WHEN @@global.read_only<>1 OR @@global.super_read_only<>1 OR @@global.event_scheduler<>'OFF'
   OR VERSION()<>'8.0.46' OR @@port<>3306 OR CURRENT_USER()<>'root@localhost' THEN 'TARGET_MISMATCH'
 WHEN a.proc_name IS NULL THEN 'MISSING_OR_NOT_VISIBLE'
 WHEN BINARY a.signature=BINARY e.signature THEN 'SIGNATURE_MATCH'
 ELSE 'REVIEW_PARAMETERS' END AS result
FROM expected e LEFT JOIN actual a USING(db_name,proc_name)
ORDER BY e.db_name,e.proc_name;
