# Called only by reset-local.mjs. No published ports, no disabled authentication.
set -eu
umask 077
cd /recovery
mkdir private
cd private
test -s /var/lib/mysql/mysql.ibd
IFS= read -r mode
IFS= read -r change
IFS= read -r secret
printf '%s\n%s\n' "$mode" "$change" > init.sql
unset mode change
mysqld --datadir=/var/lib/mysql --socket=/recovery/private/db.sock --pid-file=/recovery/private/db.pid \
  --log-error=/recovery/private/error.log --general-log=OFF --slow-query-log=OFF \
  --skip-networking --mysqlx=OFF --skip-log-bin --skip-replica-start --event-scheduler=OFF \
  --upgrade=NONE --init-file=/recovery/private/init.sql >/dev/null 2>&1 &
pid=$!
trap 'kill -TERM "$pid" 2>/dev/null || true; wait "$pid" || true' EXIT
n=0
until grep -q "ready for connections" /recovery/private/error.log 2>/dev/null; do
  kill -0 "$pid"
  n=$((n+1))
  test "$n" -lt 90
  sleep 1
done
rm -f init.sql
result=$(MYSQL_PWD="$secret" mysql --no-defaults --protocol=socket --socket=/recovery/private/db.sock -uroot -NBe \
  "SELECT COUNT(*) FROM information_schema.tables WHERE table_schema='gear_calling_dev' AND table_type='BASE TABLE' AND CURRENT_USER()='root@localhost'")
unset secret
test "$result" = 43
kill -TERM "$pid"
wait "$pid"
trap - EXIT
echo VERIFIED
