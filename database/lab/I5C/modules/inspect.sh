stage=I5B_baseline
empty_group "table_schema=DATABASE() AND table_name NOT IN ('roles','permissions','role_permissions')" 40
empty_group "table_schema IN ('gear_service','gear_write','gear_identity','ops005_lab','gear_frame')" 5
empty_group "table_schema IN ($extra5b) AND table_name<>'role_guard'" 3
expect Guard5B 'SELECT COUNT(*) FROM gear_iam_lab.role_guard WHERE id=1' 1
echo 'I5B empty PASS'
review5b(){
 local phase5b=$1
 expect Core5B "SELECT COUNT(*) FROM information_schema.tables WHERE table_schema=DATABASE() AND table_type='BASE TABLE'" 43
 expect Procs5B "SELECT COUNT(*) FROM information_schema.routines WHERE routine_schema IN ($schemas5b) AND routine_type='PROCEDURE' AND routine_definition IS NOT NULL" 81
 expect Func5B "SELECT COUNT(*) FROM information_schema.routines WHERE routine_schema IN ($schemas5b) AND routine_type='FUNCTION'" 9
 expect View5B "SELECT COUNT(*) FROM information_schema.views WHERE table_schema IN ($schemas5b)" 20
 expect Trigs5B "SELECT COUNT(*) FROM information_schema.triggers WHERE trigger_schema IN ($schemas5b)" 7
 expect Owners5B "SELECT COUNT(*) FROM mysql.user WHERE User IN ($owners5b) AND Host='localhost' AND account_locked='Y'" 15
 expect Login5B "SELECT COUNT(*) FROM mysql.user WHERE User IN ($new5b) AND Host='%' AND account_locked='N'" 16
 expect DbGrants5B "SELECT COUNT(*) FROM mysql.db WHERE User IN ($new5b)" 0
 expect Columns5B "SELECT COUNT(*) FROM mysql.columns_priv WHERE User IN ($new5b)" 0
 sql -e "SELECT User,CONCAT(Db,'.',Routine_name),UPPER(Proc_priv) FROM mysql.procs_priv WHERE User IN ($new5b)
 UNION ALL SELECT User,CONCAT(Db,'.',Table_name),UPPER(Table_priv) FROM mysql.tables_priv WHERE User IN ($new5b)" | LC_ALL=C sort >/tmp/grants5b
 [[ $(sha256sum </tmp/grants5b) == $(sha256sum </kit/contract/AccessI5B.tsv) ]] || die 'Service grant mismatch'
 sql -e "SELECT r.routine_schema,r.routine_name,COALESCE(p.ordinal_position,0),COALESCE(p.parameter_mode,'-'),COALESCE(p.parameter_name,'-'),COALESCE(p.dtd_identifier,'-')
 FROM information_schema.routines r LEFT JOIN information_schema.parameters p
 ON p.specific_schema=r.routine_schema AND p.specific_name=r.routine_name AND p.routine_type=r.routine_type
 WHERE r.routine_schema IN ($schemas5b) AND r.routine_type='PROCEDURE'
 ORDER BY r.routine_schema,r.routine_name,p.ordinal_position" >/tmp/params5b
 if [[ $phase5b == before ]]; then
  while IFS= read -r row5b; do printf 'I5BSIG\t%s\n' "$row5b"; done </tmp/params5b
 fi
 sql -e "SELECT routine_schema,routine_type,routine_name,definer,security_type,SHA2(routine_definition,256) FROM information_schema.routines WHERE routine_schema IN ($schemas5b) ORDER BY 1,2,3;
 SELECT table_schema,table_name,definer,security_type,SHA2(view_definition,256) FROM information_schema.views WHERE table_schema IN ($schemas5b) ORDER BY 1,2" >"/tmp/${phase5b}5b"
 cat /tmp/params5b /tmp/grants5b >>"/tmp/${phase5b}5b"
 echo "I5B $phase5b PASS"
}
review5b before
