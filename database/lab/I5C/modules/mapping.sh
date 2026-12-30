e6_client(){ mysql --defaults-file=/tmp/e6.cnf --batch --raw --skip-column-names; }
m6(){
 local code6=NULL
 if [[ -n ${6:-} ]]; then code6="'$6'"; fi
 e6_client <<<"CALL gear_service.source_map_save(UNHEX('$1'),'$2','${7:-PC_PICKER}','$3','$4','$5',$code6);"
}
test6(){
 local label=$1 want=$2 got
 shift 2
 got=$(m6 "$@") || die "$label SQL"
 [[ $got == "$want" ]] || die "$label expected=$want got=$got"
 echo "E6 $label PASS"
}
stage=E6_access
if e6_client <<<"UPDATE gear_calling_dev.source_map SET state='REJECTED' WHERE FALSE;" 2>/tmp/e6err; then die 'Direct write'; fi
grep -Eq 'ERROR (1142|1143) ' /tmp/e6err || die 'Wrong denial'
for cli6 in app e5; do
 if "$cli6" <<<"CALL gear_service.source_map_save(NULL,NULL,NULL,NULL,NULL,NULL,NULL);" 2>/tmp/e6err; then die 'Cross service'; fi
 grep -q 'ERROR 1370 ' /tmp/e6err || die 'Wrong cross-service error'
done
test6 Staff DENIED "$staff4" SUBMIT 32591 23.99 USD
test6 WrongCurrency INVALID "$a5" SUBMIT 32591 23.99 VND
test6 BadPrice INVALID "$a5" SUBMIT 32591 -1 USD
test6 Missing NOT_FOUND "$a5" REJECT 32591 23.99 USD
stage=E6_import
: >/tmp/e6check
while IFS='|' read -r external6 sku6 price6 allow6; do
 [[ $external6 =~ ^[0-9]+$ && $sku6 =~ ^DEMO-PCP-[A-Z0-9-]+$ && $price6 =~ ^[0-9]+[.][0-9]{2}$ && $allow6 =~ ^[01]$ ]] || die 'Bad fixture'
 sql -e "INSERT INTO gear_service.source_candidates SELECT 'PC_PICKER','$external6',id,$allow6,$price6 FROM skus WHERE code='$sku6' AND status='DRAFT'"
 test6 "New$external6" PENDING "$a5" SUBMIT "$external6" "$price6" USD
 test6 "Replay$external6" REPLAY "$a5" SUBMIT "$external6" "$price6" USD
 if [[ $allow6 == 0 ]]; then
   test6 "Hold$external6" REVIEW_REQUIRED "$a5" MATCH "$external6" "$price6" USD "$sku6"
 fi
 echo "SELECT 'row$external6',COUNT(*),1 FROM source_map m JOIN gear_service.source_candidates c ON BINARY c.source_name=BINARY m.source_name AND BINARY c.external_id=BINARY m.external_id JOIN skus s ON s.id=c.expected_sku WHERE m.source_name='PC_PICKER' AND m.external_id='$external6' AND m.currency='USD' AND m.raw_price=$price6 AND s.code='$sku6' AND s.status='DRAFT' AND ((c.eligible=1 AND m.state='MATCHED' AND m.sku_id=s.id AND m.reviewer_id IS NOT NULL AND m.reviewed_at IS NOT NULL) OR (c.eligible=0 AND m.state='PENDING' AND m.sku_id IS NULL AND m.reviewer_id IS NULL AND m.reviewed_at IS NULL));" >>/tmp/e6check
done </kit/mapping/legacy.txt
test6 PriceConflict CONFLICT "$a5" SUBMIT 32591 24.99 USD
test6 WrongSKU SKU_CONFLICT "$a5" MATCH 22583 99.99 USD DEMO-PCP-PSU-022584
test6 Unknown UNKNOWN_SKU "$a5" MATCH 22583 99.99 USD NO-SUCH-6
stage=E6_rollback
sql -e "CREATE TRIGGER e6_abort BEFORE INSERT ON audit_events FOR EACH ROW SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='E6_ABORT'"
if m6 "$a5" MATCH 22583 99.99 USD DEMO-PCP-PSU-022583 2>/tmp/e6err; then die 'Audit not enforced'; fi
grep -q E6_ABORT /tmp/e6err || die 'Wrong audit failure'
sql -e 'DROP TRIGGER e6_abort'
expect E6Rollback "SELECT COUNT(*) FROM source_map WHERE state='PENDING' AND sku_id IS NULL" 18
test6 Retry MATCHED "$a5" MATCH 22583 99.99 USD DEMO-PCP-PSU-022583
test6 Closed CLOSED "$a5" REJECT 22583 99.99 USD
test6 MatchSSD MATCHED "$a5" MATCH 32523 54.99 USD DEMO-PCP-SSD-032523
stage=E6_race
m6 "$a5" MATCH 22584 149.99 USD DEMO-PCP-PSU-022584 >/tmp/e6a & pid6a=$!
m6 "$a5" MATCH 22584 149.99 USD DEMO-PCP-PSU-022584 >/tmp/e6b & pid6b=$!
wait "$pid6a"
wait "$pid6b"
[[ $(sort /tmp/e6a /tmp/e6b) == $'MATCHED\nREPLAY' ]] || die 'Race failed'
test6 Demo PENDING "$a5" SUBMIT 32591 600000 VND '' E6_DEMO
test6 Reject REJECTED "$a5" REJECT 32591 600000 VND '' E6_DEMO
test6 RejectAgain REPLAY "$a5" REJECT 32591 600000 VND '' E6_DEMO
stage=E6_rows
sql </tmp/e6check >/tmp/e6rows
check_rows /tmp/e6rows 18
expect E6Audit "SELECT COUNT(*) FROM audit_events WHERE action_code='SOURCE_REVIEW'" 23
expect E6Reject "SELECT COUNT(*) FROM source_map WHERE source_name='E6_DEMO' AND state='REJECTED' AND sku_id IS NULL AND raw_price=600000 AND currency='VND'" 1
expect E6Unchanged "SELECT COUNT(*) FROM skus WHERE status='DRAFT'" 22
expect E6Stock "SELECT SUM(on_hand) FROM inventory" 423
echo 'I2I mapping PASS'
