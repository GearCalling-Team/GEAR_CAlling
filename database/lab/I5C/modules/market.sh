stage=I2I_market
sku_e3=$(sql -e "SELECT id FROM skus WHERE code='DEMO-PCP-SSD-032591' AND status='DRAFT'")
[[ $sku_e3 =~ ^[1-9][0-9]*$ ]] || die 'Missing draft'
live5=$(sql -e "SELECT id FROM skus WHERE code='LAB11-CPU' AND status='LIVE'")
[[ $live5 =~ ^[1-9][0-9]*$ ]] || die 'Live SKU'
e5(){ mysql --defaults-file=/tmp/e5.cnf --batch --raw --skip-column-names; }
shop5(){ e5 <<<"CALL gear_service.retailer_save(UNHEX('$1'),$2,$3,'$4','https://store.example.invalid');"; }
offer5(){ e5 <<<"CALL gear_service.offer_save(UNHEX('$1'),$2,$3,$4,'2026-01-0$5 12:00:00','$6','$7','https://store.example.invalid/cpu');"; }
test5(){
 local label=$1 want=$2 got
 shift 2
 got=$("$@") || die "$label SQL"
 [[ $got == "$want" ]] || die "$label got=$got"
 echo "E5 $label PASS"
}
stage=E5_access
for q in "UPDATE gear_calling_dev.retailers SET name='x' WHERE FALSE" "DELETE FROM gear_calling_dev.offers WHERE FALSE"; do
 if e5 <<<"$q;" 2>/tmp/e5err; then die 'Direct write'; fi
 grep -Eq 'ERROR (1142|1143) ' /tmp/e5err || die 'Bad denial'
done
if app -e "CALL gear_service.retailer_save(NULL,NULL,NULL,NULL,NULL)" 2>/tmp/e5err; then die 'Reader allowed'; fi
grep -q 'ERROR 1370 ' /tmp/e5err || die 'Reader denial'
stage=E5_retail
test5 StaffShop DENIED shop5 "$staff4" 0 0 Store
test5 Blank INVALID shop5 "$a5" 0 0 ' '
test5 Add SAVED/1 shop5 "$a5" 0 0 Store
shop_id=$(sql -e "SELECT id FROM retailers WHERE name='Store'")
[[ $shop_id =~ ^[1-9][0-9]*$ ]] || die 'Store'
test5 Duplicate DUPLICATE shop5 "$a5" 0 0 Store
test5 Edit SAVED/2 shop5 "$a5" 1 "$shop_id" Market
test5 Stale STALE_VERSION shop5 "$a5" 1 "$shop_id" Old
stage=E5_prices
test5 StaffOffer DENIED offer5 "$staff4" 0 "$shop_id" "$live5" 1 USD 23.99
test5 Draft UNAVAILABLE offer5 "$a5" 0 "$shop_id" "$sku_e3" 1 USD 23.99
test5 Missing UNAVAILABLE offer5 "$a5" 0 999999 "$live5" 1 USD 23.99
test5 Currency INVALID offer5 "$a5" 0 "$shop_id" "$live5" 1 EUR 23.99
test5 Precision INVALID offer5 "$a5" 0 "$shop_id" "$live5" 1 USD 23.999
test5 Fraction INVALID offer5 "$a5" 0 "$shop_id" "$live5" 1 VND 23.99
test5 USD SAVED/1 offer5 "$a5" 0 "$shop_id" "$live5" 1 USD 23.99
test5 DupOffer DUPLICATE offer5 "$a5" 0 "$shop_id" "$live5" 1 USD 23.99
test5 NoConversion CURRENCY_CONFLICT offer5 "$a5" 1 "$shop_id" "$live5" 1 VND 600000
test5 VND SAVED/1 offer5 "$a5" 0 "$shop_id" "$live5" 2 VND 600000
stage=E5_failure
sql -e "CREATE TRIGGER e5_abort BEFORE INSERT ON audit_events FOR EACH ROW SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='E5_ABORT'"
if offer5 "$a5" 1 "$shop_id" "$live5" 2 VND 610000 2>/tmp/e5err; then die 'Audit bypassed'; fi
grep -q E5_ABORT /tmp/e5err || die 'Wrong audit failure'
sql -e 'DROP TRIGGER e5_abort'
expect E5Rollback "SELECT COUNT(*) FROM offers WHERE currency='VND' AND amount=600000 AND revision=1" 1
test5 Retry SAVED/2 offer5 "$a5" 1 "$shop_id" "$live5" 2 VND 610000
stage=E5_race
offer5 "$a5" 2 "$shop_id" "$live5" 2 VND 620000 >/tmp/e5a & pid5a=$!
offer5 "$a5" 2 "$shop_id" "$live5" 2 VND 630000 >/tmp/e5b & pid5b=$!
wait "$pid5a"
wait "$pid5b"
[[ $(sort /tmp/e5a /tmp/e5b) == $'SAVED/3\nSTALE_VERSION' ]] || die 'Expected one winner'
expect E5USD "SELECT COUNT(*) FROM offers WHERE currency='USD' AND amount=23.99 AND revision=1" 1
expect E5VND "SELECT COUNT(*) FROM offers WHERE currency='VND' AND amount IN (620000,630000) AND revision=3" 1
expect E5Price "SELECT unit_price FROM skus WHERE id=$live5" 3200000
expect E5Audit "SELECT COUNT(*) FROM audit_events WHERE action_code IN ('RETAILER_SAVE','OFFER_SAVE')" 6
echo 'I2I market PASS'
