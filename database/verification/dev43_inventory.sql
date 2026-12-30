-- DB-17 / 17.12I.1. Read-only metadata. Use an authorized session with full visibility.
SELECT VERSION() AS mysql_version, @@global.read_only AS ro,
       @@global.super_read_only AS sro, @@global.event_scheduler AS scheduler;
SELECT SCHEMA_NAME FROM information_schema.SCHEMATA
WHERE SCHEMA_NAME IN ('gear_calling_dev','gear_service','gear_write','gear_frame','gear_identity','ops005_lab')
ORDER BY SCHEMA_NAME;
SELECT t.TABLE_NAME, t.TABLE_TYPE, t.ENGINE, COUNT(c.COLUMN_NAME) AS column_count
FROM information_schema.TABLES t LEFT JOIN information_schema.COLUMNS c
  ON c.TABLE_SCHEMA=t.TABLE_SCHEMA AND c.TABLE_NAME=t.TABLE_NAME
WHERE t.TABLE_SCHEMA='gear_calling_dev'
GROUP BY t.TABLE_NAME,t.TABLE_TYPE,t.ENGINE ORDER BY t.TABLE_NAME;
SELECT CONSTRAINT_TYPE, COUNT(*) AS total FROM information_schema.TABLE_CONSTRAINTS
WHERE TABLE_SCHEMA='gear_calling_dev' GROUP BY CONSTRAINT_TYPE ORDER BY CONSTRAINT_TYPE;
SELECT ROUTINE_SCHEMA, ROUTINE_TYPE, ROUTINE_NAME, SECURITY_TYPE, SQL_DATA_ACCESS
FROM information_schema.ROUTINES
WHERE ROUTINE_SCHEMA IN ('gear_calling_dev','gear_service','gear_write','gear_frame','gear_identity','ops005_lab')
ORDER BY ROUTINE_SCHEMA, ROUTINE_TYPE, ROUTINE_NAME;
SELECT TRIGGER_NAME,EVENT_OBJECT_TABLE,ACTION_TIMING,EVENT_MANIPULATION
FROM information_schema.TRIGGERS WHERE TRIGGER_SCHEMA='gear_calling_dev' ORDER BY TRIGGER_NAME;
