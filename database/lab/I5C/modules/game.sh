stage=I4I_access
[[ $(stat -f -c %T /var/lib/mysql) == tmpfs ]] || die 'Expected tmpfs'
play_i='CALL gear_game_lab.play'
expect OwnerI "SELECT COUNT(*) FROM mysql.user WHERE User='i4i_owner' AND account_locked='Y'" 1
expect GrantsI "SELECT COUNT(*) FROM mysql.tables_priv WHERE User='i4i_api'" 0
block4 readerI gear-reader "$play_i(NULL,NULL,NULL,NULL,NULL,NULL,NULL)" 1370
block4 oldI i4i 'CALL gear_write.finish_round(NULL,NULL,NULL,NULL)' 1370
block4 directI i4i 'SELECT id FROM gear_calling_dev.game_results LIMIT 0' '1142|1143'
main_i=$(create_room_c "$hostc" game)
side_i=$(create_room_c "$hostc" second)
sql -e "INSERT INTO room_members(room_id,account_id,join_seq) VALUES($main_i,${aidc[co]},2),($main_i,${aidc[guest]},3)"
for tok_i in NULL "$outc" "${token[left8]}"; do
 assert4 deniedI i4i "$play_i($tok_i,$main_i,'START',NULL,NULL,NULL,NULL)" DENIED
 assert4 boardDeniedI i4i "$play_i($tok_i,$main_i,'BOARD',NULL,NULL,1,9)" DENIED
done
assert4 closedI i4i "$play_i($hostc,$roomc,'START',NULL,NULL,NULL,NULL)" ROOM_CLOSED
assert4 emptyI i4i "$play_i($hostc,$main_i,'BOARD',NULL,NULL,1,9)" $'BOARD\t0'
assert4 pageI i4i "$play_i($hostc,$main_i,'BOARD',NULL,NULL,0,9)" INVALID_PAGE
start_i(){
 local ans
 ans=$(client4 i4i "$play_i($1,$2,'START',NULL,NULL,NULL,NULL)") || return 1
 [[ $ans =~ ^STARTED/([A-F0-9]{32})/5$ ]] || return 1
 echo "${BASH_REMATCH[1]}"
}
echo 'I4I access PASS'
stage=I4I_validation
seq_i='JSON_ARRAY(180,190,200,210,220)'
expired_i=$(start_i "$hostc" "$main_i")
sql -e "UPDATE gear_game_lab.rounds SET expires_at=UTC_TIMESTAMP(6)-INTERVAL 1 SECOND WHERE game_id='$expired_i'"
assert4 expireI i4i "$play_i($hostc,$main_i,'FINISH','$expired_i',$seq_i,NULL,NULL)" EXPIRED
id_i=$(start_i "$hostc" "$main_i")
assert4 duplicateI i4i "$play_i($hostc,$main_i,'START',NULL,NULL,NULL,NULL)" ACTIVE
assert4 crossI i4i "$play_i($coc,$main_i,'FINISH','$id_i',$seq_i,NULL,NULL)" DENIED
assert4 roomI i4i "$play_i($hostc,$side_i,'FINISH','$id_i',$seq_i,NULL,NULL)" DENIED
assert4 fakeI i4i "$play_i($hostc,$main_i,'FINISH',HEX(RANDOM_BYTES(16)),$seq_i,NULL,NULL)" DENIED
for bad_i in '1,2,3,4' '1,2,3,4,5,6' '0,2,3,4,5' '-1,2,3,4,5' '1.5,2,3,4,5' "'100',2,3,4,5" '2147483648,2,3,4,5'; do
 assert4 invalidI i4i "$play_i($hostc,$main_i,'FINISH','$id_i',JSON_ARRAY($bad_i),NULL,NULL)" INVALID
done
submit_i="$play_i($hostc,$main_i,'FINISH','$id_i',$seq_i,NULL,NULL)"
sql -e "CREATE TRIGGER i4i_abort BEFORE INSERT ON audit_events FOR EACH ROW SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='I4I_ABORT'"
if client4 i4i "$submit_i" >/tmp/io_i 2>/tmp/err_i; then die 'Expected rollback'; fi
grep -q '^ERROR 1644 .*I4I_ABORT' /tmp/err_i || die 'Unexpected game failure'
sql -e 'DROP TRIGGER i4i_abort'
expect NoResultI "SELECT COUNT(*) FROM game_results WHERE room_id=$main_i" 0
expect NoAttemptsI 'SELECT COUNT(*) FROM game_attempts' 0
expect ActiveI "SELECT COUNT(*) FROM gear_game_lab.rounds WHERE game_id='$id_i' AND active_slot=1 AND result_id IS NULL" 1
echo 'I4I validation PASS'
stage=I4I_race
client4 i4i "$submit_i" >/tmp/ia_i & pid_ia=$!
client4 i4i "$submit_i" >/tmp/ib_i & pid_ib=$!
wait "$pid_ia"
wait "$pid_ib"
result_i=$(sql -e "SELECT id FROM game_results WHERE round_key='$id_i' AND total_reaction_ms=1000")
[[ $result_i =~ ^[1-9][0-9]*$ && $(sort /tmp/ia_i /tmp/ib_i) == "REPLAY/$result_i"$'\n'"SAVED/$result_i" ]] || die 'Duplicate finish'
assert4 changedI i4i "$play_i($hostc,$main_i,'FINISH','$id_i',JSON_ARRAY(190,180,200,210,220),NULL,NULL)" REQUEST_CONFLICT
expect SequenceI "SELECT GROUP_CONCAT(reaction_ms ORDER BY attempt_no) FROM game_attempts WHERE result_id=$result_i" 180,190,200,210,220
echo 'I4I finish PASS'
stage=I4I_board
score_i(){
 local key_i answer_i
 key_i=$(start_i "$1" "$2")
 answer_i=$(client4 i4i "$play_i($1,$2,'FINISH','$key_i',JSON_ARRAY($3,$3,$3,$3,$3),NULL,NULL)")
 [[ $answer_i =~ ^SAVED/[1-9][0-9]*$ ]] || die 'Score'
}
score_i "$hostc" "$main_i" 280
score_i "$hostc" "$side_i" 150
score_i "$coc" "$main_i" 200
score_i "$memberc" "$main_i" 220
for ((k_i=4;k_i<=10;k_i++)); do
 raw_i=$(db -e 'SELECT HEX(RANDOM_BYTES(32))')
 [[ $raw_i =~ ^[A-F0-9]{64}$ ]] || die 'Fixture'
 sql -e "START TRANSACTION;
 INSERT INTO accounts(email,display_name,status,email_verified_at) VALUES('lab-i-$k_i@example.invalid','Player $k_i','ACTIVE',UTC_TIMESTAMP(6));
 SET @pi=LAST_INSERT_ID();
 INSERT INTO account_roles(account_id,role_id) SELECT @pi,id FROM roles WHERE code='MEMBER';
 INSERT INTO sessions(account_id,token_hash,created_at,expires_at) VALUES(@pi,UNHEX(SHA2(UNHEX('$raw_i'),256)),UTC_TIMESTAMP(6),UTC_TIMESTAMP(6)+INTERVAL 1 HOUR);
 INSERT INTO room_members(room_id,account_id,join_seq) VALUES($main_i,@pi,$k_i);
 COMMIT;"
 score_i "UNHEX('$raw_i')" "$main_i" "$((200+10*k_i))"
done
unset raw_i
sql -e "CALL gear_frame.sp_get_room_leaderboard($main_i,100)" >/tmp/ref_i
[[ $(cut -f1 /tmp/ref_i) == $'1\n1\n3\n4\n5\n6\n7\n8\n9\n10' ]] || die 'Ranks'
for size_i in 9 12; do
 : >/tmp/all_i
 for pg_i in 1 2; do
  client4 i4i "$play_i($coc,$main_i,'BOARD',NULL,NULL,$pg_i,$size_i)" >/tmp/pg_i
  rows_i=0
  if ((pg_i==1)); then rows_i=10; if ((size_i==9));then rows_i=9;fi
  elif ((size_i==9));then rows_i=1;fi
  [[ $(head -1 /tmp/pg_i) == $'BOARD\t10' && $(wc -l </tmp/pg_i) == $((rows_i+1)) ]] || die 'Page count'
  tail -n +2 /tmp/pg_i >>/tmp/all_i
 done
 [[ $(cut -f1-3 /tmp/all_i | sha256sum) == "$(sha256sum </tmp/ref_i)" ]] || die 'Leaderboard mismatch'
done
[[ $(cut -f4 /tmp/all_i | head -1) == "$result_i" ]] || die 'Best result'
expect ResultsI 'SELECT COUNT(*) FROM game_results' 12
expect AttemptsI 'SELECT COUNT(*) FROM game_attempts' 60
expect AuditI "SELECT COUNT(*) FROM audit_events WHERE action_code='FINISH_ROUND'" 12
expect LinksI 'SELECT COUNT(*) FROM gear_game_lab.rounds r JOIN game_results g ON g.id=r.result_id AND g.player_id=r.player_id AND g.room_id=r.room_id WHERE r.active_slot IS NULL' 12
echo 'I4I board PASS'
stage=I4I_final
expect StockI 'SELECT SUM(on_hand) FROM inventory' 420
expect MovesI 'SELECT COUNT(*) FROM stock_moves' 49
expect TriggersI 'SELECT COUNT(*) FROM information_schema.triggers WHERE trigger_schema=DATABASE()' 7
sql </kit/verify/32_Orphans.sql >/tmp/ifk
check_rows /tmp/ifk 73
sql -e "CALL sp_check_database_integrity_43('GEAR_43V18_T7_R55_E7')" >/tmp/isp
check_rows /tmp/isp 41
proof
echo 'I4I final PASS'
