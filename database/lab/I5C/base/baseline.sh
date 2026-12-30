stage=I2H_baseline
expect Schemas "SELECT COUNT(*) FROM information_schema.schemata WHERE schema_name IN ('gear_calling_dev','gear_frame','gear_identity','gear_write','gear_service','ops005_lab')" 6
expect CoreColumns "SELECT COUNT(*) FROM information_schema.columns c JOIN information_schema.tables t USING(table_schema,table_name) WHERE t.table_schema=DATABASE() AND t.table_type='BASE TABLE'" 267
expect ViewColumns "SELECT COUNT(*) FROM information_schema.columns c JOIN information_schema.views v USING(table_schema,table_name) WHERE v.table_schema=DATABASE()" 230
expect Invoker "SELECT COUNT(*) FROM information_schema.views WHERE table_schema=DATABASE() AND security_type='INVOKER'" 18
expect PKParts "SELECT COUNT(*) FROM information_schema.statistics WHERE table_schema=DATABASE() AND index_name='PRIMARY'" 55
expect IndexParts "SELECT COUNT(*) FROM information_schema.statistics WHERE table_schema=DATABASE() AND index_name<>'PRIMARY'" 139
expect FK "SELECT COUNT(*) FROM information_schema.referential_constraints WHERE constraint_schema=DATABASE()" 73
expect FKParts "SELECT COUNT(*) FROM information_schema.key_column_usage WHERE constraint_schema=DATABASE() AND referenced_table_name IS NOT NULL" 77
expect Checks "SELECT COUNT(*) FROM information_schema.table_constraints WHERE constraint_schema=DATABASE() AND constraint_type='CHECK'" 68
expect EventsOff 'SELECT @@global.event_scheduler' OFF
empty_group(){
 local n=0 schema table total
 sql -e "SELECT table_schema,table_name FROM information_schema.tables WHERE table_type='BASE TABLE' AND ($1) ORDER BY table_schema,table_name" >/tmp/i2h_tables
 while read -r schema table; do
  [[ $schema =~ ^[a-z0-9_]+$ && $table =~ ^[a-z0-9_]+$ ]] || die 'Identifier'
  total=$(db -e "SELECT COUNT(*) FROM \`$schema\`.\`$table\`")
  [[ $total == 0 ]] || die "Nonempty $schema.$table"
  n=$((n+1))
 done </tmp/i2h_tables
 [[ $n == "$2" ]] || die "Expected $2 tables found $n"
}
empty_group "table_schema=DATABASE() AND table_name NOT IN ('roles','permissions','role_permissions')" 40
empty_group "table_schema IN ('gear_service','gear_write','gear_identity','ops005_lab','gear_frame')" 5
echo 'I2H baseline PASS'
