stage=I4H_access
[[ $(stat -f -c %T /var/lib/mysql) == tmpfs ]] || die 'Expected tmpfs'
look_h='CALL gear_pc_lab.inspect_build'
copy_h='CALL gear_pc_lab.clone_draft'
save_h='CALL gear_write.build_save'
share_h='CALL gear_write.build_share'
expect OwnersH "SELECT COUNT(*) FROM mysql.user WHERE User IN ('i4h_read','i4h_clone') AND account_locked='Y'" 2
expect NoTablesH "SELECT COUNT(*) FROM mysql.tables_priv WHERE User IN ('i4h_read_api','i4h_clone_api')" 0
block4 readCloneH i4hr "$copy_h(NULL,NULL,NULL)" 1370
block4 readH i4hw "$look_h(NULL,NULL,NULL,NULL)" 1370
block4 readerH gear-reader "$look_h(NULL,NULL,NULL,NULL)" 1370
block4 directH i4hr 'SELECT token_hash FROM gear_calling_dev.build_shares LIMIT 0' '1142|1143'
assert4 guestH i4hr "$look_h(NULL,NULL,NULL,NULL)" DENIED
assert4 revokedH i4hr "$look_h(${token[left8]},NULL,NULL,NULL)" DENIED
echo 'I4H access PASS'
stage=I4H_check
declare -A part_h
for kind_h in CPU MOTHERBOARD RAM SSD CASE PSU; do
 id_h=$(sql -e "SELECT id FROM skus WHERE code='LAB11-$kind_h' AND status='LIVE'")
 [[ $id_h =~ ^[1-9][0-9]*$ ]] || die 'Component'
 part_h[$kind_h]=$id_h
done
lines_h(){
 local piece_h q_h data_h=''
 for piece_h in CPU MOTHERBOARD RAM SSD CASE PSU; do
  q_h=1
  if [[ $piece_h == RAM ]]; then q_h=$1; fi
  data_h+="${data_h:+,}JSON_OBJECT('sku',${part_h[$piece_h]},'qty',$q_h)"
 done
 echo "JSON_ARRAY($data_h)"
}
a_h=$(lines_h 1)
b_h=$(lines_h 2)
bad_h=$(lines_h 3)
one_h="JSON_OBJECT('sku',$cpu,'qty',1)"
snap_h(){
 sql -e 'SELECT * FROM pc_builds ORDER BY id; SELECT * FROM build_versions ORDER BY id; SELECT * FROM build_items ORDER BY version_id,sku_id; SELECT * FROM build_shares ORDER BY id' | sha256sum
}
before_h=$(snap_h)
ledger_before_h=$(ledger_g)
assert4 emptyH i4hr "$look_h($hostc,NULL,NULL,JSON_ARRAY())" INVALID
assert4 qtyH i4hr "$look_h($hostc,NULL,NULL,JSON_ARRAY(JSON_OBJECT('sku',$cpu,'qty',0)))" INVALID_ITEM
assert4 repeatH i4hr "$look_h($hostc,NULL,NULL,JSON_ARRAY($one_h,$one_h))" UNAVAILABLE
assert4 foodH i4hr "$look_h($hostc,NULL,NULL,JSON_ARRAY(JSON_OBJECT('sku',$foodc,'qty',1)))" UNAVAILABLE
inspect_h(){
 client4 i4hr "$look_h($1,NULL,NULL,$2)"
}
[[ $(inspect_h "$hostc" "JSON_ARRAY($one_h)") == UNKNOWN$'\t'* ]] || die 'Missing parts'
out_h=$(inspect_h "$hostc" "$a_h")
[[ $out_h == $'CORE_OK\t2\t2\t32\t-\t-\tSYSTEM_OK\t'* ]] || die 'Basic build'
full_h=$(inspect_h "$hostc" "$b_h")
[[ $full_h == $'CORE_OK\t4\t0\t64\t-\t-\tSYSTEM_OK\t'* ]] || die 'Full RAM'
[[ $(inspect_h "$hostc" "$bad_h") == $'INCOMPATIBLE\t6\t-2\t96\tRAM_SLOTS\t'* ]] || die 'RAM overflow'
[[ $(snap_h) == "$before_h" ]] || die 'Preview persisted data'
echo 'I4H preview PASS'
stage=I4H_versions
created_h(){
 local res_h
 res_h=$(client4 "$1" "$2") || return 1
 [[ $res_h =~ ^CREATED/([1-9][0-9]*)$ ]] || return 1
 echo "${BASH_REMATCH[1]}"
}
v1_h=$(created_h s-builder "$save_h($hostc,NULL,0,'Lab A',$a_h,'h-a')")
bid_h=$(sql -e "SELECT build_id FROM build_versions WHERE id=$v1_h")
vother_h=$(created_h s-builder "$save_h($hostc,NULL,0,'Lab other',$a_h,'h-other')")
v2_h=$(created_h s-builder "$save_h($hostc,$bid_h,1,'Lab A',$b_h,'h-b')")
[[ $v2_h != 2 ]] || die 'Version fixture'
expect SameAsSavedH "CALL gear_frame.sp_validate_build_data($v2_h)" "$full_h"
assert4 staleH s-builder "$save_h($hostc,$bid_h,1,'Lab A',$a_h,'h-stale')" STALE_BUILD
assert4 mixedH i4hr "$look_h($hostc,$bid_h,$vother_h,NULL)" DENIED
assert4 otherH i4hr "$look_h($coc,$bid_h,NULL,NULL)" DENIED
assert4 otherSaveH s-builder "$save_h($coc,$bid_h,2,'Lab A',$a_h,'h-x')" DENIED
check_h(){
 local ref_h
 ref_h=$(sql -e "SELECT b.id,b.title,v.id,v.version_no,v.saved_at FROM pc_builds b JOIN build_versions v ON v.build_id=b.id WHERE v.id=$4 AND b.id=$2; SELECT sku_id,quantity,ref_price FROM build_items WHERE version_id=$4 ORDER BY sku_id")
 assert4 readVersionH i4hr "$look_h($1,$2,$3,NULL)" "$ref_h"
}
check_h "$hostc" "$bid_h" NULL "$v2_h"
check_h "$hostc" "$bid_h" "$v1_h" "$v1_h"
echo 'I4H versions PASS'
stage=I4H_shares
raw_h=$(db -e 'SELECT HEX(RANDOM_BYTES(32))')
[[ $raw_h =~ ^[A-F0-9]{64}$ ]] || die 'Token fixture'
link_h="UNHEX('$raw_h')"
unset raw_h
assert4 shareDeniedH s-builder "$share_h($coc,$v2_h,$link_h,1)" DENIED
assert4 shareH s-builder "$share_h($hostc,$v2_h,$link_h,1)" SHARED
assert4 noSessionH i4hw "$copy_h(NULL,$link_h,'h-copy')" DENIED
assert4 fakeH i4hw "$copy_h($coc,RANDOM_BYTES(32),'h-copy')" DENIED
do_h="$copy_h($coc,$link_h,'h-copy')"
sql -e "CREATE TRIGGER i4h_abort BEFORE INSERT ON audit_events FOR EACH ROW SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='I4H_ABORT'"
saved_h=$(snap_h)
if client4 i4hw "$do_h" >/tmp/hout 2>/tmp/herr; then die 'No rollback'; fi
grep -q '^ERROR 1644 .*I4H_ABORT' /tmp/herr || die 'Unexpected clone failure'
sql -e 'DROP TRIGGER i4h_abort'
[[ $(snap_h) == "$saved_h" ]] || die 'Partial clone'
expect UndoH "SELECT COUNT(*) FROM gear_write.create_requests WHERE op='clone_draft'" 0
clone_v=$(created_h i4hw "$do_h")
assert4 replayH i4hw "$do_h" "REPLAY/$clone_v"
clone_b=$(sql -e "SELECT b.id FROM pc_builds b JOIN build_versions v ON v.build_id=b.id WHERE b.owner_id=${aidc[co]} AND v.id=$clone_v AND v.version_no=1")
[[ $clone_b =~ ^[1-9][0-9]*$ && $clone_b != "$bid_h" ]] || die 'Clone owner'
check_h "$coc" "$clone_b" NULL "$clone_v"
assert4 originalOwnerH i4hr "$look_h($hostc,$clone_b,NULL,NULL)" DENIED
expect CloneItemsH "SELECT COUNT(*) FROM build_items x JOIN build_items y ON y.sku_id=x.sku_id AND x.quantity=y.quantity WHERE x.version_id=$clone_v AND y.version_id=$v2_h" 6
expect CloneReportH "CALL gear_frame.sp_validate_build_data($clone_v)" "$full_h"
assert4 revokeH s-builder "$share_h($hostc,$v2_h,$link_h,0)" REVOKED
assert4 revokedCloneH i4hw "$copy_h($coc,$link_h,'h-after')" DENIED
assert4 privateH s-builder "CALL gear_write.shared_build($link_h)" ''
updated_h=$(created_h s-builder "$save_h($coc,$clone_b,1,'My copy',$a_h,'h-update')")
check_h "$coc" "$clone_b" NULL "$updated_h"
check_h "$hostc" "$bid_h" NULL "$v2_h"
expect SourceH "CALL gear_frame.sp_validate_build_data($v2_h)" "$full_h"
expect EditedH "CALL gear_frame.sp_validate_build_data($updated_h)" "$out_h"
expect OnceH "SELECT COUNT(*) FROM audit_events WHERE action_code='BUILD_CLONE'" 1
echo 'I4H clone PASS'
stage=I4H_final
[[ $(ledger_g) == "$ledger_before_h" ]] || die 'Ledger changed'
expect MovesH 'SELECT COUNT(*) FROM stock_moves' 49
expect StockH 'SELECT SUM(on_hand) FROM inventory' 420
expect TriggersH 'SELECT COUNT(*) FROM information_schema.triggers WHERE trigger_schema=DATABASE()' 7
sql </kit/verify/32_Orphans.sql >/tmp/hfk
check_rows /tmp/hfk 73
sql -e "CALL sp_check_database_integrity_43('GEAR_43V18_T7_R55_E7')" >/tmp/hsp
check_rows /tmp/hsp 41
proof
echo 'I4H final PASS'
