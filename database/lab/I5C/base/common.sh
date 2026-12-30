# Executed as root only in disposable mysql:8.0.46 containers, never on Dev.
make_login() {
  local pw
  pw="$(cat /proc/sys/kernel/random/uuid)Az8"
  umask 077
  printf '[client]\nuser=%s\npassword=%s\nprotocol=TCP\nhost=127.0.0.1\nport=3306\n' "$1" "$pw" >"$2"
  printf "CREATE USER '%s'@'%%' IDENTIFIED BY '%s';\n" "$1" "$pw" | db
}
