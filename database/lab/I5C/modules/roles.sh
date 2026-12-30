stage=I4L_access
[[ $(stat -f -c %T /var/lib/mysql) == tmpfs ]] || die 'Expected tmpfs'
rl='CALL gear_iam_lab.role_action'
expect OwnerL "SELECT COUNT(*) FROM mysql.user WHERE User='i4l_owner' AND account_locked='Y'" 1
expect NoTablesL "SELECT COUNT(*) FROM mysql.tables_priv WHERE User='i4l_api'" 0
block4 readerL gear-reader "$rl(NULL,NULL,NULL,NULL,NULL)" 1370
block4 invL iam-api "$rl(NULL,NULL,NULL,NULL,NULL)" 1370
block4 directL i4l 'DELETE FROM gear_calling_dev.account_roles WHERE FALSE' '1142|1143'
block4 deniedL i4l 'CALL gear_service.inventory_access(NULL)' 1370
new_l(){
 local val_l
 val_l=$(db -e 'SELECT HEX(RANDOM_BYTES(32))')
 [[ $val_l =~ ^[A-F0-9]{64}$ ]] || return 1
 sql -e "INSERT INTO sessions(account_id,token_hash,created_at,expires_at) VALUES($1,UNHEX(SHA2(UNHEX('$val_l'),256)),UTC_TIMESTAMP(6),UTC_TIMESTAMP(6)+INTERVAL 1 HOUR)" || return 1
 echo "UNHEX('$val_l')"
}
member_l(){
 sql -e "START TRANSACTION;
 INSERT INTO accounts(email,display_name,status,email_verified_at) VALUES('i4l-$1@example.invalid','Role fixture','ACTIVE',UTC_TIMESTAMP(6));
 SET @t=LAST_INSERT_ID();
 INSERT INTO account_roles(account_id,role_id) SELECT @t,id FROM roles WHERE code='MEMBER';
 COMMIT; SELECT @t"
}
aid_l=${actor[admin]}
bid_l=$(member_l b)
cid_l=$(member_l c)
bv_l=$(sql -e "SELECT status_version FROM accounts WHERE id=$bid_l")
cv_l=$(sql -e "SELECT status_version FROM accounts WHERE id=$cid_l")
a_l=$(new_l "$aid_l")
staff_l=$(new_l "${actor[staff]}")
oldb_l=$(new_l "$bid_l")
oldc_l=$(new_l "$cid_l")
extra_l=$(new_l "$cid_l")
perms_l(){
 sql -e 'SELECT * FROM permissions ORDER BY id; SELECT * FROM role_permissions ORDER BY role_id,permission_id; SELECT * FROM account_permissions ORDER BY account_id,permission_id; SELECT * FROM gear_service.inventory_grant_requests ORDER BY actor_id,request_digest' | sha256sum
}
original_l=$(perms_l)
for who_l in NULL "${token[admin]}" "$staff_l" "$oldc_l"; do
 assert4 rejectL i4l "$rl($who_l,$bid_l,'GRANT','ADMIN',$bv_l)" DENIED
done
assert4 selfL i4l "$rl($a_l,$aid_l,'REVOKE','ADMIN',1)" DENIED
assert4 selfPromoteL i4l "$rl($oldb_l,$bid_l,'GRANT','ADMIN',$bv_l)" DENIED
assert4 missingL i4l "$rl($a_l,0,'READ',NULL,NULL)" DENIED
assert4 readL i4l "$rl($a_l,$bid_l,'READ',NULL,NULL)" "ROLES/$bv_l/MEMBER"
assert4 lastL i4l "$rl($a_l,$bid_l,'REVOKE','MEMBER',$bv_l)" LAST_ROLE
assert4 badRoleL i4l "$rl($a_l,$bid_l,'GRANT','UNKNOWN',$bv_l)" INVALID
assert4 badVersionL i4l "$rl($a_l,$bid_l,'GRANT','ADMIN',NULL)" INVALID
assert4 noChangeL i4l "$rl($a_l,$bid_l,'GRANT','MEMBER',$bv_l)" "UNCHANGED/$bv_l"
echo 'I4L access PASS'
stage=I4L_rollback
snap_l(){
 sql -e 'SELECT id,status_version FROM accounts ORDER BY id; SELECT * FROM account_roles ORDER BY account_id,role_id; SELECT id,revoked_at FROM sessions ORDER BY id; SELECT * FROM audit_events ORDER BY id' | sha256sum
}
grant_l="$rl($a_l,$bid_l,'GRANT','ADMIN',$bv_l)"
pre_l=$(snap_l)
sql -e "CREATE TRIGGER i4l_abort BEFORE INSERT ON audit_events FOR EACH ROW SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='I4L_ABORT'"
if client4 i4l "$grant_l" >/tmp/outl 2>/tmp/errl; then die 'Expected rollback'; fi
grep -q '^ERROR 1644 .*I4L_ABORT' /tmp/errl || die 'Unexpected role error'
sql -e 'DROP TRIGGER i4l_abort'
[[ $(snap_l) == "$pre_l" ]] || die 'Rollback changed state'
assert4 grantL i4l "$grant_l" "CHANGED/$((bv_l+1))"
assert4 staleL i4l "$grant_l" STALE_ACCOUNT
assert4 revokedL i4l "$rl($oldb_l,$cid_l,'READ',NULL,NULL)" DENIED
expect RevokedL "SELECT COUNT(*) FROM sessions WHERE account_id=$bid_l AND revoked_at IS NULL" 0
b_l=$(new_l "$bid_l")
assert4 otherAdminL i4l "$rl($b_l,$cid_l,'READ',NULL,NULL)" "ROLES/$cv_l/MEMBER"
sql -e "INSERT INTO account_permissions(account_id,permission_id,effect,actor_id,reason) SELECT $bid_l,id,'DENY',$aid_l,'I4L deny fixture' FROM permissions WHERE code='iam.manage'"
assert4 deniedAdminL i4l "$rl($b_l,$cid_l,'GRANT','STAFF',$cv_l)" DENIED
sql -e "DELETE FROM account_permissions WHERE account_id=$bid_l AND actor_id=$aid_l AND reason='I4L deny fixture'"
sql -e "INSERT INTO account_permissions(account_id,permission_id,effect,actor_id,reason) SELECT $cid_l,id,'ALLOW',$aid_l,'I4L allow fixture' FROM permissions WHERE code='inventory.receive'"
assert4 overrideL i4l "$rl($a_l,$cid_l,'GRANT','STAFF',$cv_l)" REVIEW_OVERRIDES
sql -e "DELETE FROM account_permissions WHERE account_id=$cid_l AND actor_id=$aid_l AND reason='I4L allow fixture'"
echo 'I4L rollback PASS' 
stage=I4L_race
client4 i4l "$rl($a_l,$cid_l,'GRANT','STAFF',$cv_l)" >/tmp/la & pid_la=$!
client4 i4l "$rl($b_l,$cid_l,'GRANT','STAFF',$cv_l)" >/tmp/lb & pid_lb=$!
wait "$pid_la"
wait "$pid_lb"
[[ $(sort /tmp/la /tmp/lb) == "CHANGED/$((cv_l+1))"$'\nSTALE_ACCOUNT' ]] || die 'Role race'
winner_l=$aid_l
if [[ $(cat /tmp/lb) == CHANGED/* ]]; then winner_l=$bid_l; fi
expect GrantedL "SELECT COUNT(*) FROM account_roles ar JOIN roles r ON r.id=ar.role_id WHERE ar.account_id=$cid_l AND r.code='STAFF' AND ar.granted_by=$winner_l" 1
expect AuditWinnerL "SELECT COUNT(*) FROM audit_events WHERE action_code='ACCOUNT_ROLE_CHANGE' AND resource_key='accounts/$cid_l' AND actor_id=$winner_l AND JSON_UNQUOTE(JSON_EXTRACT(after_data,'$.revokedSessions'))='2'" 1
expect AllSessionsL "SELECT COUNT(*) FROM sessions WHERE account_id=$cid_l AND revoked_at IS NULL" 0
assert4 stateL i4l "$rl($a_l,$cid_l,'READ',NULL,NULL)" "ROLES/$((cv_l+1))/MEMBER,STAFF"
assert4 noOpL i4l "$rl($a_l,$cid_l,'GRANT','STAFF',$((cv_l+1)))" "UNCHANGED/$((cv_l+1))"
c_l=$(new_l "$cid_l")
assert4 staffDeniedL i4l "$rl($c_l,$bid_l,'READ',NULL,NULL)" DENIED
assert4 staffInventoryL iam-api "CALL gear_service.inventory_access($c_l)" ACCESS/0/0/0/0
echo 'I4L race PASS'
stage=I4L_revoke
assert4 undoStaffL i4l "$rl($a_l,$cid_l,'REVOKE','STAFF',$((cv_l+1)))" "CHANGED/$((cv_l+2))"
assert4 undoAdminL i4l "$rl($a_l,$bid_l,'REVOKE','ADMIN',$((bv_l+1)))" "CHANGED/$((bv_l+2))"
assert4 oldAdminL i4l "$rl($b_l,$cid_l,'READ',NULL,NULL)" DENIED
newb_l=$(new_l "$bid_l")
assert4 removedAdminL i4l "$rl($newb_l,$cid_l,'READ',NULL,NULL)" DENIED
assert4 rolesBL i4l "$rl($a_l,$bid_l,'READ',NULL,NULL)" "ROLES/$((bv_l+2))/MEMBER"
assert4 rolesCL i4l "$rl($a_l,$cid_l,'READ',NULL,NULL)" "ROLES/$((cv_l+2))/MEMBER"
expect ActiveC "SELECT COUNT(*) FROM sessions WHERE account_id=$cid_l AND revoked_at IS NULL" 0
expect AuditL "SELECT COUNT(*) FROM audit_events WHERE action_code='ACCOUNT_ROLE_CHANGE'" 4
[[ $(perms_l) == "$original_l" ]] || die 'Inventory or permission drift'
echo 'I4L revoke PASS'
stage=I4L_final
expect StockL 'SELECT SUM(on_hand) FROM inventory' 420
expect MovesL 'SELECT COUNT(*) FROM stock_moves' 49
expect OrdersL 'SELECT COUNT(*) FROM orders' 2
expect TriggersL 'SELECT COUNT(*) FROM information_schema.triggers WHERE trigger_schema=DATABASE()' 7
sql </kit/verify/32_Orphans.sql >/tmp/lfk
check_rows /tmp/lfk 73
sql -e "CALL sp_check_database_integrity_43('GEAR_43V18_T7_R55_E7')" >/tmp/lsp
check_rows /tmp/lsp 41
proof
echo 'I4L final PASS'
