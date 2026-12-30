#!/bin/bash
set -euo pipefail
umask 077
export LC_ALL=C
exec 2>&1
stage=I2I_files
trap 'echo "STOP $stage at $LINENO"' ERR
cd /kit
sha256sum --quiet -c manifest.sha256
cd /i2
sha256sum --quiet -c manifest.sha256
[[ $(sha256sum <run.sh) == '7fc6d4481f70820d72ea465d2ccb0988dbe866ec8bb1fd9f0d33f28ffdaeae39  -' ]] || exit 42
# Use the verified I2H installer up to its empty baseline, before its unrelated trigger fixtures.
sed '/^source \/i2\/tests[.]sh$/,$d' run.sh >/tmp/clean.sh
[[ $(tail -1 /tmp/clean.sh) == 'source /i2/baseline.sh' ]] || exit 43
source /tmp/clean.sh
cd /kit
source /kit/install/all.sh
source /kit/inspect.sh
stage=I2I_workflow
source flow/run.sh
stage=I2I_after
proof
app </i2/read.sql >/dev/null
expect FinalTriggers "SELECT COUNT(*) FROM information_schema.triggers WHERE trigger_schema=DATABASE()" 7
expect FinalMap "SELECT COUNT(*) FROM source_map WHERE source_name='PC_PICKER' AND state='MATCHED'" 3
expect FinalCost "SELECT COUNT(*) FROM orders WHERE total=15950000 AND state='CANCELLED'" 1
expect FinalStock "SELECT COUNT(*) FROM inventory i LEFT JOIN (SELECT sku_id,SUM(delta) qty FROM stock_moves GROUP BY sku_id) m ON m.sku_id=i.sku_id WHERE i.on_hand<>COALESCE(m.qty,0)" 0
echo 'I2I workflow PASS'
source /kit/priority.sh
source /kit/room.sh
source /kit/status.sh
source /kit/room_checkout.sh
source /kit/reports.sh
source /kit/orders.sh
source /kit/builder.sh
source /kit/game.sh
source /kit/build_cart.sh
source /kit/categories.sh
source /kit/roles.sh
source /kit/delivery.sh
source /kit/preview.sh
source /kit/consume.sh
stage=I5B_final
review5b after
[[ $(sha256sum </tmp/before5b) == $(sha256sum </tmp/after5b) ]] || die 'Object or grant drift'
echo 'I5B stable PASS'
echo 'I5B final PASS'
