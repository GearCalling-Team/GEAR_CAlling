stage=I2F_metadata
expect Procedures "SELECT COUNT(*) FROM information_schema.routines WHERE routine_type='PROCEDURE' AND routine_schema IN ('gear_calling_dev','gear_service','gear_frame','gear_write','gear_identity','ops005_lab') AND routine_definition IS NOT NULL" 64
expect ServiceCount "SELECT COUNT(DISTINCT User) FROM mysql.procs_priv WHERE Routine_type='PROCEDURE' AND Host='%' AND RIGHT(User,4)='_api' AND FIND_IN_SET('Execute',Proc_priv)" 21
expect DirectCalls "SELECT COUNT(DISTINCT Db,Routine_name) FROM mysql.procs_priv WHERE Routine_type='PROCEDURE' AND Host='%' AND RIGHT(User,4)='_api' AND FIND_IN_SET('Execute',Proc_priv)" 44
db </i2/profile.sql >/tmp/proc_profile
while read -r name; do
 [[ $name =~ ^[a-z0-9_]+[.][a-z0-9_]+$ ]] || die 'Object name'
 code=$(grep -F "$name"$'\t' /tmp/proc_profile | sha256sum)
 echo "PROC $name ${code%% *}"
done </i2/names.txt
hash=$(sha256sum </tmp/proc_profile)
echo "PROCEDURE_SHA ${hash%% *}"
stage=I2F_integrity
sql -e "CALL sp_check_database_integrity_43('GEAR_43V18_T7_R55_E7')" >/tmp/sp43
check_rows /tmp/sp43 41
stage=I2F_reader
db -e "SELECT CONCAT('CALL ',r.ROUTINE_SCHEMA,'.',r.ROUTINE_NAME,'(',COALESCE(GROUP_CONCAT(IF(p.PARAMETER_MODE='IN','NULL',CONCAT('@p',p.ORDINAL_POSITION)) ORDER BY p.ORDINAL_POSITION SEPARATOR ','),''),')')
 FROM information_schema.routines r LEFT JOIN information_schema.parameters p ON p.SPECIFIC_SCHEMA=r.ROUTINE_SCHEMA AND p.SPECIFIC_NAME=r.ROUTINE_NAME AND p.ROUTINE_TYPE='PROCEDURE'
 WHERE r.ROUTINE_TYPE='PROCEDURE' AND r.ROUTINE_SCHEMA IN ('gear_calling_dev','gear_service','gear_frame','gear_write','gear_identity','ops005_lab')
 GROUP BY r.ROUTINE_SCHEMA,r.ROUTINE_NAME ORDER BY r.ROUTINE_SCHEMA,r.ROUTINE_NAME" >/tmp/i2f_calls
count=0
while IFS= read -r stmt; do
 if app -e "$stmt" >/tmp/out 2>/tmp/err; then die "Reader allowed $stmt"; fi
 grep -q '^ERROR 1370 ' /tmp/err || { head -1 /tmp/err; die "Reader code $stmt"; }
 count=$((count+1))
done </tmp/i2f_calls
[[ $count == 64 ]] || die 'Reader denial count'
stage=I2F_service_denial
n=0
while IFS='|' read -r login stmt; do
 [[ $(mysql --defaults-file="/tmp/$login" -BNr -e "$stmt") == DENIED ]] || die "Expected DENIED $login"
 n=$((n+1))
done </i2/probes.txt
[[ $n == 4 ]] || die 'Missing probes'
db </i2/profile.sql >/tmp/proc_after
[[ $(sha256sum </tmp/proc_after) == "$(sha256sum </tmp/proc_profile)" ]] || die 'Procedure drift'
echo 'I2F procedures PASS'
