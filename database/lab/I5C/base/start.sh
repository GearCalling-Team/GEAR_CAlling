#!/bin/bash
# Fresh MySQL only. Reuse the verified startup profile from A.
test "$(stat -f -c %T /var/lib/mysql)" = tmpfs || { echo "FAIL: lab requires tmpfs"; exit 1; }
test ! -e /var/lib/mysql/mysql || { echo "FAIL: datadir must be empty"; exit 1; }
export MYSQL_ROOT_PASSWORD="$(cat /proc/sys/kernel/random/uuid)Az8"
export MYSQL_ROOT_HOST=localhost
umask 077
printf '[client]\nuser=root\npassword=%s\nprotocol=socket\nsocket=/var/run/mysqld/mysqld.sock\n' "$MYSQL_ROOT_PASSWORD" >/tmp/lab.cnf
umask 022
case "$GEAR_LOG" in
  0) logopt=--skip-log-bin ;;
  1) logopt=--log-bin=mysql-bin ;;
  *) echo 'STOP bad binlog mode'; exit 42 ;;
esac
[[ "$GEAR_TRUST" =~ ^[01]$ ]] || exit 42
/usr/local/bin/docker-entrypoint.sh mysqld --bind-address=127.0.0.1 --mysqlx=OFF --event-scheduler=OFF "$logopt" --log-bin-trust-function-creators="$GEAR_TRUST" --socket=/var/run/mysqld/mysqld.sock >/tmp/lab-mysql.log 2>&1 &
pid=$!
unset MYSQL_ROOT_PASSWORD
cleanup() {
  kill -TERM "$pid" 2>/dev/null || true
  wait "$pid" || true
  rm -f /tmp/lab.cnf /tmp/gear-reader.cnf
}
trap cleanup EXIT
client=(mysql --defaults-file=/tmp/lab.cnf --default-character-set=utf8mb4 --batch --skip-column-names --raw --connect-timeout=3)
echo 'Starting isolated server ...'
ready=0
for ((s=0;s<180;s++)); do
  kill -0 "$pid" 2>/dev/null || { echo 'FAIL: MySQL exited during initialization'; exit 1; }
  if [[ $(cat "/proc/$pid/comm") == mysqld ]] && "${client[@]}" -e 'SELECT 1' >/dev/null 2>&1; then
    ready=1
    break
  fi
  sleep 1
done
[[ $ready == 1 ]] || { echo 'FAIL: MySQL not ready within 180s'; exit 1; }
version=$("${client[@]}" -e "SELECT SUBSTRING_INDEX(VERSION(),'-',1)")
echo "Server version $version"
[[ $version == 8.0.46 ]] || { echo 'FAIL: unexpected version'; exit 1; }
db() { "${client[@]}" "$@"; }
sql() { db gear_calling_dev "$@"; }
app() { mysql --defaults-file=/tmp/gear-reader.cnf --default-character-set=utf8mb4 --batch --skip-column-names --raw gear_calling_dev "$@"; }
die() { echo "FAIL [$stage] $*" >&2; exit 42; }
check_rows() {
  local number=0 test_id got want
  while read -r test_id got want; do
    [[ "$got" =~ ^[0-9]+$ && "$got" == "$want" ]] || die "$test_id actual=$got expected=$want"
    number=$((number+1))
  done < "$1"
  [[ "$number" == "$2" ]] || die "expected $2 checks, got $number"
  echo "$stage $number/$number PASS"
}
expect() {
  local result
  result=$(sql -e "$2")
  [[ "$result" == "$3" ]] || die "$1 expected=$3 actual=$result"
  echo "$1 $result PASS"
}
deny_app() {
  if app -e "$2" > /tmp/app.out 2>/tmp/app.err; then die "$1 unexpectedly allowed"; fi
  grep -Fq 'ERROR 1142 ' /tmp/app.err || { cat /tmp/app.err; die "$1 unexpected error"; }
  echo "$1 blocked by MySQL 1142 PASS"
}
