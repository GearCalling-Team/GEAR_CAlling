#!/bin/bash
set -euo pipefail
cd /i2
sha256sum --quiet -c manifest.sha256
if ! bash /i2/run.sh >/tmp/i2h_log 2>&1; then
 grep -E '^(STOP |FAIL|ERROR [0-9]+ |I2G checked )' /tmp/i2h_log | tail -6 || true
 exit 42
fi
while IFS= read -r expected; do
 grep -Fxq "$expected" /tmp/i2h_log || { echo "STOP mismatch ${expected%% *}"; exit 43; }
 echo "$expected"
done < expected.txt
[[ $(grep -Fxc 'TRIGGER_SHA 756bf60c3e21918d00b0f8374c984a307506c4e91d28d96b111b8af3a104889d' /tmp/i2h_log) == 2 ]] || exit 44
echo GEAR_DB_1712I2H_STANDALONE_LAB_PASS
