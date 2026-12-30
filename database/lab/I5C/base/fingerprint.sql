SELECT routine_schema,routine_name,routine_type,definer,security_type,sql_data_access,is_deterministic,HEX(routine_definition),sql_mode,character_set_client,collation_connection,database_collation,dtd_identifier
FROM information_schema.routines WHERE routine_schema='gear_frame' AND routine_type='FUNCTION' ORDER BY routine_name;
SELECT specific_schema,specific_name,ordinal_position,parameter_mode,parameter_name,dtd_identifier,character_set_name,collation_name
FROM information_schema.parameters WHERE specific_schema='gear_frame' AND routine_type='FUNCTION' ORDER BY specific_name,ordinal_position;
SELECT User,Host,Db,Routine_name,Proc_priv FROM mysql.procs_priv WHERE Db='gear_frame' AND Routine_type='FUNCTION' AND User<>'root' ORDER BY User,Host,Routine_name;
