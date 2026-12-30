stage=I2G_access
i2g_check() (
 set -euo pipefail
 export LC_ALL=C
 digest() { local x; x=$(sha256sum <"$2"); echo "${1}_SHA ${x%% *}"; }
 expect Roles 'SELECT COUNT(*) FROM roles' 3
 expect Permissions 'SELECT COUNT(*) FROM permissions' 14
 expect Links 'SELECT COUNT(*) FROM role_permissions' 23
 expect Distribution "SELECT GROUP_CONCAT(CONCAT(code,'=',n) ORDER BY code) FROM (SELECT r.code,COUNT(*) n FROM roles r JOIN role_permissions l ON l.role_id=r.id GROUP BY r.code) t" 'ADMIN=14,MEMBER=7,STAFF=2'
 sql -e "SELECT 'R',HEX(code) FROM roles ORDER BY code;
 SELECT 'P',HEX(code) FROM permissions ORDER BY code;
 SELECT 'L',HEX(r.code),HEX(p.code) FROM role_permissions l JOIN roles r ON r.id=l.role_id JOIN permissions p ON p.id=l.permission_id ORDER BY r.code,p.code" >/tmp/giam
 digest IAM /tmp/giam
 scope="User NOT IN ('root','mysql.infoschema','mysql.session','mysql.sys')"
 expect Accounts "SELECT COUNT(*) FROM mysql.user WHERE $scope" 45
 expect Locked "SELECT COUNT(*) FROM mysql.user WHERE RIGHT(User,6)='_owner' AND Host='localhost' AND account_locked='Y'" 23
 expect Clients "SELECT COUNT(*) FROM mysql.user WHERE (RIGHT(User,4)='_api' OR User='gear_dev') AND Host='%' AND account_locked='N'" 22
 expect NoRoles 'SELECT COUNT(*) FROM mysql.role_edges' 0
 expect NoDefaults 'SELECT COUNT(*) FROM mysql.default_roles' 0
 expect NoMandatory "SELECT LENGTH(COALESCE(@@global.mandatory_roles,''))" 0
 expect NoSchema "SELECT COUNT(*) FROM mysql.db WHERE $scope" 0
 expect NoDynamic "SELECT COUNT(*) FROM mysql.global_grants WHERE $scope" 0
 expect NoProxy "SELECT COUNT(*) FROM mysql.proxies_priv WHERE $scope" 0
 expect NoServiceTable "SELECT COUNT(*) FROM mysql.tables_priv WHERE RIGHT(User,4)='_api'" 0
 expect NoServiceColumn "SELECT COUNT(*) FROM mysql.columns_priv WHERE RIGHT(User,4)='_api'" 0
 db -e "SELECT User,Host,plugin,account_locked,password_expired,ssl_type,max_questions,max_updates,max_connections,max_user_connections FROM mysql.user WHERE $scope ORDER BY User,Host" >/tmp/gaccounts
 digest ACCOUNTS /tmp/gaccounts
 : >/tmp/ggrants
 while read -r who host rest; do
  [[ $who =~ ^[a-z0-9_]+$ && ( $host == localhost || $host == '%' ) ]] || die 'Unexpected login'
  db -e "SHOW GRANTS FOR '$who'@'$host'" | sort >/tmp/gg
  grep -q '^GRANT USAGE ON [*][.][*] TO ' /tmp/gg || die "Unexpected global rights $who"
  x=$(sha256sum </tmp/gg)
  echo "ACCESS $who ${x%% *}" >>/tmp/ggrants
 done </tmp/gaccounts
 cat /tmp/ggrants
 digest GRANTS /tmp/ggrants
 db -e "SELECT CONCAT(User,' ',Db,'.',Routine_name) FROM mysql.procs_priv WHERE RIGHT(User,4)='_api' AND Routine_type='PROCEDURE' AND Host='%' AND Proc_priv='Execute' ORDER BY BINARY User,BINARY Db,BINARY Routine_name" >/tmp/gallow
 [[ $(sha256sum </tmp/gallow) == "$(sha256sum </i2/allowed.txt)" ]] || die 'Service allowlist drift'
 declare -A allowed=()
 while read -r who obj; do allowed["$who:$obj"]=1; done </i2/allowed.txt
 negative=0
 positive=0
 while read -r who cfg; do
  conn=(mysql --defaults-file="/tmp/$cfg" -BNr)
  [[ $("${conn[@]}" -e 'SELECT CURRENT_USER()') == "$who@%" ]] || die "Login $who"
  while IFS= read -r stmt; do
   obj=${stmt#CALL }
   obj=${obj%%(*}
   if [[ ${allowed["$who:$obj"]:-0} == 1 ]]; then positive=$((positive+1)); continue; fi
   if "${conn[@]}" -e "$stmt" >/tmp/gout 2>/tmp/gerr; then die "Unexpected CALL $who $obj"; fi
   grep -q '^ERROR 1370 ' /tmp/gerr || die "Expected 1370 $who $obj"
   negative=$((negative+1))
  done </tmp/i2f_calls
  echo "I2G checked $who"
 done </i2/services.txt
 [[ $negative == 1300 && $positive == 44 ]] || die 'Matrix size'
 echo 'I2G access PASS'
)
i2g_check
