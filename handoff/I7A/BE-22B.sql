-- FR-IAM-005 / FR-ORD-001. Parameter names, modes and types only.
WITH required AS (
 SELECT 'gear_service' AS db_name,'combo_draft' AS proc_name,'DELTA' AS area
 UNION ALL SELECT 'gear_write','invite_reply','DELTA'
 UNION ALL SELECT 'gear_write','room_invite','DELTA'
 UNION ALL SELECT 'gear_service','catalog_edit','UNRESOLVED'
 UNION ALL SELECT 'gear_service','check_quantity','UNRESOLVED'
 UNION ALL SELECT 'gear_service','food_set_line','UNRESOLVED'
 UNION ALL SELECT 'gear_service','quoted_order','UNRESOLVED'
 UNION ALL SELECT 'gear_service','quoted_room','UNRESOLVED'
 UNION ALL SELECT 'gear_write','room_control','UNRESOLVED'
 UNION ALL SELECT 'gear_identity','request_link','IAM'
 UNION ALL SELECT 'gear_identity','redeem_link','IAM'
 UNION ALL SELECT 'gear_service','party_actor','SESSION'
 UNION ALL SELECT 'gear_service','party_right','SESSION'
 UNION ALL SELECT 'gear_read_lab','me_read','SELF'
 UNION ALL SELECT 'gear_read_lab','my_cart_read','SELF'
 UNION ALL SELECT 'gear_delivery_lab','checkout_preview','CHECKOUT'
 UNION ALL SELECT 'gear_delivery_lab','delivery_quote','CHECKOUT'
 UNION ALL SELECT 'gear_status_lab','checkout_status','CHECKOUT'
 UNION ALL SELECT 'gear_status_lab','host_room','CHECKOUT'
 UNION ALL SELECT 'gear_status_lab','receipt','CHECKOUT'
), routines_visible AS (
 SELECT routine_schema AS db_name,routine_name AS proc_name
 FROM information_schema.routines
 WHERE routine_type='PROCEDURE' AND routine_schema IN
 ('gear_calling_dev','gear_identity','gear_frame','gear_service','gear_write','ops005_lab',
  'gear_read_lab','gear_delivery_lab','gear_status_lab')
), targets AS (
 SELECT r.area,r.db_name,r.proc_name FROM required r
 UNION ALL
 SELECT 'CANDIDATE',v.db_name,v.proc_name FROM routines_visible v
 WHERE NOT EXISTS(SELECT 1 FROM required r WHERE r.db_name=v.db_name AND r.proc_name=v.proc_name)
 AND (v.proc_name IN (SELECT proc_name FROM required)
 OR v.proc_name REGEXP 'cart|catalog|quantity|stock|food|menu|order|checkout|quote|room|receipt|session|profile|account|^me_|delivery')
), params AS (
 SELECT p.specific_schema AS db_name,p.specific_name AS proc_name,
 GROUP_CONCAT(CONCAT(p.ordinal_position,':',p.parameter_mode,' ',p.parameter_name,' ',p.dtd_identifier)
 ORDER BY p.ordinal_position SEPARATOR ', ') AS args
 FROM information_schema.parameters p JOIN targets t ON t.db_name=p.specific_schema AND t.proc_name=p.specific_name
 WHERE p.routine_type='PROCEDURE'
 GROUP BY p.specific_schema,p.specific_name
)
SELECT t.area,CONCAT(t.db_name,'.',t.proc_name) AS routine_id,
 CASE WHEN @@global.read_only<>1 OR @@global.super_read_only<>1 OR @@global.event_scheduler<>'OFF'
 OR VERSION()<>'8.0.46' OR @@port<>3306 OR CURRENT_USER()<>'root@localhost' THEN 'TARGET_MISMATCH'
 WHEN v.proc_name IS NULL THEN 'MISSING_OR_NOT_VISIBLE'
 ELSE COALESCE(p.args,'NO_VISIBLE_PARAMETERS') END AS parameters_seen
FROM targets t LEFT JOIN routines_visible v USING(db_name,proc_name)
LEFT JOIN params p USING(db_name,proc_name)
ORDER BY t.area,t.db_name,t.proc_name;
