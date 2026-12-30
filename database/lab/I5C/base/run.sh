#!/bin/bash
set -euo pipefail
export LC_ALL=C
exec 2>&1
stage=I2D_files
trap 'echo "STOP $stage line $LINENO"' ERR
cd /i2
sha256sum --quiet -c manifest.sha256
[[ $(sha256sum </i2/core.sql) == 'f53b931f39e6676cc5dbc760d1b987f573bbfd6c61fa20626390262ae0fbccd5  -' ]] || exit 42
[[ $(sha256sum </i2/views.sql) == 'e9ee5b89ba3dec0ca0ad3ae639060df5867996f5b7b9ea5af76997f8b7bcd41c  -' ]] || exit 43
target=756bf60c3e21918d00b0f8374c984a307506c4e91d28d96b111b8af3a104889d
GEAR_TRUST=0
GEAR_LOG=1
stage=I2D_boot
source /i2/start.sh
[[ $version == 8.0.46 ]] || die Version
source /i2/common.sh
stage=I2D_core
db -e 'CREATE DATABASE gear_calling_dev CHARACTER SET utf8mb4 COLLATE utf8mb4_0900_ai_ci'
sql </i2/core.sql
sql </i2/views.sql
expect Core43 "SELECT COUNT(*) FROM information_schema.tables WHERE table_schema=DATABASE() AND table_type='BASE TABLE'" 43
expect Views18 "SELECT COUNT(*) FROM information_schema.views WHERE table_schema=DATABASE() AND SECURITY_TYPE='INVOKER'" 18
expect EmptyTriggers 'SELECT COUNT(*) FROM information_schema.triggers WHERE trigger_schema=DATABASE()' 0
stage=I2D_owners
db </i2/01_owners.inc
db </i2/02_permit.inc
sql </i2/03_trigger_grants.inc
expect LockedOwners "SELECT COUNT(*) FROM mysql.user WHERE Host='localhost' AND User IN ('sku_owner','guard_owner','c_owner') AND account_locked='Y'" 3
stage=I2D_triggers
sql </i2/04_triggers.inc
expect Triggers7 'SELECT COUNT(*) FROM information_schema.triggers WHERE trigger_schema=DATABASE()' 7
proof(){
 sql -e "SELECT trigger_name,definer,action_timing,event_manipulation,event_object_table,action_order,HEX(action_statement),sql_mode,character_set_client,collation_connection,database_collation
    FROM information_schema.triggers WHERE trigger_schema=DATABASE() ORDER BY trigger_name" >/tmp/i2d_proof
 local hash
 hash=$(sha256sum </tmp/i2d_proof)
 echo "TRIGGER_SHA ${hash%% *}"
 [[ ${hash%% *} == "$target" ]] || die 'H6 trigger fingerprint mismatch'
}
proof
stage=I2D_reader
make_login gear_dev /tmp/gear-reader.cnf
db </i2/reader.inc
app </i2/read.sql >/dev/null
stage=I2E_install
db </i2/05_functions.sql
db </i2/06_function_grants.inc
source /i2/verify.sh
echo 'I2E clean PASS'
source /i2/install.sh
source /i2/proc_checks.sh
source /i2/iam_checks.sh
source /i2/baseline.sh
source /i2/tests.sh
stage=I2D_final
proof
app </i2/read.sql >/dev/null
echo 'I2D clean trigger PASS'
