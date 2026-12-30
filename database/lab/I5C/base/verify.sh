stage=I2E_profile
expect Profile9 "SELECT COUNT(*) FROM information_schema.routines WHERE routine_schema='gear_frame' AND routine_type='FUNCTION' AND is_deterministic='YES' AND security_type='INVOKER' AND sql_data_access='NO SQL' AND routine_definition IS NOT NULL" 9
expect OwnerLock "SELECT COUNT(*) FROM mysql.user WHERE User='s_builder_owner' AND Host='localhost' AND account_locked='Y'" 1
expect Builder3 "SELECT COUNT(*) FROM mysql.procs_priv WHERE Db='gear_frame' AND Routine_type='FUNCTION' AND User='s_builder_owner' AND Host='localhost' AND Routine_name IN ('fn_line_total','fn_ram_slot_remaining','fn_ram_module_count') AND Proc_priv='Execute'" 3
expect NoOther "SELECT COUNT(*) FROM mysql.procs_priv WHERE Db='gear_frame' AND Routine_type='FUNCTION' AND User NOT IN ('root','s_builder_owner')" 0
db </i2/fingerprint.sql >/tmp/i2e_meta
stage=I2E_cases
db </i2/cases.sql >/tmp/i2e_results
check_rows /tmp/i2e_results 54
stage=I2E_denials
n=0
while IFS= read -r stmt; do
 if app -e "$stmt" >/tmp/deny_out 2>/tmp/deny_err; then die 'Unexpected reader execution'; fi
 grep -q '^ERROR 1370 ' /tmp/deny_err || { head -1 /tmp/deny_err; die 'Unexpected reader error'; }
 n=$((n+1))
done </i2/denials.sql
[[ $n == 9 ]] || die 'Reader checks incomplete'
db </i2/fingerprint.sql >/tmp/i2e_after
[[ $(sha256sum </tmp/i2e_meta) == "$(sha256sum </tmp/i2e_after)" ]] || die 'Function metadata changed'
digest=$(sha256sum </tmp/i2e_meta)
echo "FUNCTION_SHA ${digest%% *}"
echo 'I2E 54/54 and reader denials 9/9 PASS'
