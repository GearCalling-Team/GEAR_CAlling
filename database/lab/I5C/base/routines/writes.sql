-- Disposable MySQL 8.0.46 lab only. Sessions are checked at execution.
CREATE DATABASE gear_write CHARACTER SET utf8mb4 COLLATE utf8mb4_0900_ai_ci;
USE gear_write;
CREATE TABLE create_requests (
 actor_id BIGINT UNSIGNED NOT NULL,
 op VARCHAR(32) NOT NULL,
 key_hash BINARY(32) NOT NULL,
 payload_hash BINARY(32) NOT NULL,
 result_id BIGINT UNSIGNED NULL,
 PRIMARY KEY(actor_id,op,key_hash)
) ENGINE=InnoDB;
DELIMITER $$
CREATE DEFINER='s_builder_owner'@'localhost' PROCEDURE build_save(p_session VARBINARY(128), p_build BIGINT UNSIGNED, p_prev BIGINT UNSIGNED, p_title TEXT, p_items JSON, p_key VARBINARY(128))
MODIFIES SQL DATA SQL SECURITY DEFINER
BEGIN
 IF @@session.autocommit<>1 THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='AUTOCOMMIT_REQUIRED'; END IF;
 SET TRANSACTION ISOLATION LEVEL READ COMMITTED;
 tx: BEGIN
 DECLARE who,ref_id,prior_id BIGINT UNSIGNED;
 DECLARE until_at DATETIME(6);
 DECLARE ok INT DEFAULT 0;
 DECLARE response_code VARCHAR(100);
 DECLARE payload_d,prior_d BINARY(32);
 
 DECLARE bid,rev,sku,qty BIGINT UNSIGNED;
 DECLARE idx INT DEFAULT 0;
 DECLARE one_item JSON;
 DECLARE price DECIMAL(18,0);
 DECLARE found_sku BIGINT UNSIGNED;
 DECLARE EXIT HANDLER FOR SQLEXCEPTION BEGIN ROLLBACK; RESIGNAL; END;
 START TRANSACTION;
 CALL gear_service.party_actor(p_session,who,until_at);
 IF who IS NULL THEN ROLLBACK; SELECT 'DENIED'; LEAVE tx; END IF;
 CALL gear_service.party_right(who,'build.own',ok);
 IF COALESCE(ok,0)<>1 THEN ROLLBACK; SELECT 'DENIED'; LEAVE tx; END IF;
 IF COALESCE(OCTET_LENGTH(p_key),0)=0 THEN ROLLBACK; SELECT 'INVALID'; LEAVE tx; END IF;
 SET payload_d=UNHEX(SHA2(CAST(JSON_ARRAY(p_build,p_prev,p_title,p_items) AS CHAR CHARACTER SET utf8mb4),256));
 INSERT INTO gear_write.create_requests(actor_id,op,key_hash,payload_hash) VALUES(who,'build_save',UNHEX(SHA2(p_key,256)),payload_d)
 ON DUPLICATE KEY UPDATE result_id=result_id;
 SELECT payload_hash,result_id INTO prior_d,prior_id FROM gear_write.create_requests
 WHERE actor_id=who AND op='build_save' AND key_hash=UNHEX(SHA2(p_key,256)) FOR UPDATE;
 IF NOT (prior_d<=>payload_d) THEN ROLLBACK; SELECT 'REQUEST_CONFLICT'; LEAVE tx; END IF;
 IF prior_id IS NOT NULL THEN
   IF until_at<=TIMESTAMPADD(SECOND,TIMESTAMPDIFF(SECOND,NOW(),UTC_TIMESTAMP()),SYSDATE(6)) THEN ROLLBACK; SELECT 'DENIED'; LEAVE tx; END IF;
   ROLLBACK; SELECT CONCAT('REPLAY/',prior_id); LEAVE tx;
 END IF;

 IF COALESCE(CHAR_LENGTH(TRIM(p_title)),0) NOT BETWEEN 1 AND 180 OR REGEXP_LIKE(p_title,'[[:cntrl:]]')
 OR p_prev IS NULL OR p_items IS NULL OR JSON_TYPE(p_items)<>'ARRAY' OR JSON_LENGTH(p_items) NOT BETWEEN 1 AND 64 THEN ROLLBACK; SELECT 'INVALID'; LEAVE tx; END IF;
 IF p_build IS NULL THEN
  IF p_prev<>0 THEN ROLLBACK; SELECT 'STALE_BUILD'; LEAVE tx; END IF;
  INSERT INTO gear_calling_dev.pc_builds(owner_id,title) VALUES(who,TRIM(p_title));
  SET bid=LAST_INSERT_ID(),rev=0;
 ELSE
  SELECT id INTO bid FROM gear_calling_dev.pc_builds WHERE owner_id=who AND id=p_build FOR UPDATE;
  IF bid IS NULL THEN ROLLBACK; SELECT 'DENIED'; LEAVE tx; END IF;
  SELECT COALESCE(MAX(version_no),0) INTO rev FROM gear_calling_dev.build_versions WHERE build_id=bid;
  IF rev<>p_prev THEN ROLLBACK; SELECT 'STALE_BUILD'; LEAVE tx; END IF;
  UPDATE gear_calling_dev.pc_builds SET title=TRIM(p_title) WHERE id=bid;
 END IF;
 INSERT INTO gear_calling_dev.build_versions(build_id,version_no) VALUES(bid,rev+1);
 SET ref_id=LAST_INSERT_ID();
 WHILE idx<JSON_LENGTH(p_items) DO
  SET one_item=JSON_EXTRACT(p_items,CONCAT('$[',idx,']'));
  IF JSON_TYPE(one_item)<>'OBJECT' OR NOT JSON_CONTAINS_PATH(one_item,'all','$.sku','$.qty')
   OR JSON_TYPE(JSON_EXTRACT(one_item,'$.sku'))<>'INTEGER' OR JSON_TYPE(JSON_EXTRACT(one_item,'$.qty'))<>'INTEGER'
   OR JSON_UNQUOTE(JSON_EXTRACT(one_item,'$.sku')) NOT REGEXP '^[1-9][0-9]{0,17}$'
   OR JSON_UNQUOTE(JSON_EXTRACT(one_item,'$.qty')) NOT REGEXP '^[1-9][0-9]{0,5}$' THEN ROLLBACK; SELECT 'INVALID_ITEM'; LEAVE tx; END IF;
  SET sku=CAST(JSON_UNQUOTE(JSON_EXTRACT(one_item,'$.sku')) AS UNSIGNED),
      qty=CAST(JSON_UNQUOTE(JSON_EXTRACT(one_item,'$.qty')) AS UNSIGNED),found_sku=NULL;
  SELECT s.id,s.unit_price INTO found_sku,price FROM gear_calling_dev.skus s JOIN gear_calling_dev.products p ON p.id=s.product_id
   WHERE s.id=sku AND s.status='LIVE' AND p.kind='GEAR' FOR SHARE;
  IF found_sku IS NULL THEN ROLLBACK; SELECT 'UNAVAILABLE'; LEAVE tx; END IF;
  IF EXISTS(SELECT 1 FROM gear_calling_dev.build_items WHERE version_id=ref_id AND sku_id=sku) THEN ROLLBACK; SELECT 'DUPLICATE_SKU'; LEAVE tx; END IF;
  INSERT INTO gear_calling_dev.build_items(version_id,sku_id,quantity,ref_price) VALUES(ref_id,sku,qty,price);
  SET idx=idx+1;
 END WHILE;
 IF ref_id IS NULL THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='EMPTY_RESULT'; END IF;
 UPDATE gear_write.create_requests SET result_id=ref_id WHERE actor_id=who AND op='build_save' AND key_hash=UNHEX(SHA2(p_key,256));
 SET response_code=CONCAT('CREATED/',ref_id);
 INSERT INTO gear_calling_dev.audit_events(actor_id,action_code,resource_key,after_data) VALUES(who,'BUILD_SAVE',CONCAT('versions/',ref_id),JSON_OBJECT('result',response_code));
 IF until_at IS NULL OR until_at<=TIMESTAMPADD(SECOND,TIMESTAMPDIFF(SECOND,NOW(),UTC_TIMESTAMP()),SYSDATE(6)) THEN ROLLBACK; SELECT 'DENIED'; LEAVE tx; END IF;
 IF response_code IS NULL THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='NO_RESPONSE'; END IF;
 COMMIT;
 SELECT response_code;
 END tx;
END$$
CREATE DEFINER='s_builder_owner'@'localhost' PROCEDURE build_share(p_session VARBINARY(128), p_ver BIGINT UNSIGNED, p_token VARBINARY(128), p_enable INT)
MODIFIES SQL DATA SQL SECURITY DEFINER
BEGIN
 IF @@session.autocommit<>1 THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='AUTOCOMMIT_REQUIRED'; END IF;
 SET TRANSACTION ISOLATION LEVEL READ COMMITTED;
 tx: BEGIN
 DECLARE who,ref_id,prior_id BIGINT UNSIGNED;
 DECLARE until_at DATETIME(6);
 DECLARE ok INT DEFAULT 0;
 DECLARE response_code VARCHAR(100);
 DECLARE payload_d,prior_d BINARY(32);
 
 DECLARE vid,sid BIGINT UNSIGNED;
 DECLARE revoked DATETIME(6);
 DECLARE token_d BINARY(32);
 DECLARE EXIT HANDLER FOR SQLEXCEPTION BEGIN ROLLBACK; RESIGNAL; END;
 START TRANSACTION;
 CALL gear_service.party_actor(p_session,who,until_at);
 IF who IS NULL THEN ROLLBACK; SELECT 'DENIED'; LEAVE tx; END IF;
 CALL gear_service.party_right(who,'build.own',ok);
 IF COALESCE(ok,0)<>1 THEN ROLLBACK; SELECT 'DENIED'; LEAVE tx; END IF;

 IF COALESCE(OCTET_LENGTH(p_token),0)<>32 OR p_enable IS NULL OR p_enable NOT IN (0,1) THEN ROLLBACK; SELECT 'INVALID'; LEAVE tx; END IF;
 SELECT b.id INTO vid FROM gear_calling_dev.pc_builds b JOIN gear_calling_dev.build_versions v ON b.id=v.build_id
 WHERE v.id=p_ver AND b.owner_id=who FOR SHARE;
 IF vid IS NULL THEN ROLLBACK; SELECT 'DENIED'; LEAVE tx; END IF;
 SET token_d=UNHEX(SHA2(p_token,256));
 SELECT id,revoked_at INTO sid,revoked FROM gear_calling_dev.build_shares WHERE version_id=p_ver AND token_hash=token_d FOR UPDATE;
 IF p_enable=1 THEN
  IF sid IS NOT NULL AND revoked IS NULL THEN ROLLBACK; SELECT 'UNCHANGED'; LEAVE tx; END IF;
  IF EXISTS(SELECT 1 FROM gear_calling_dev.build_shares WHERE token_hash=token_d) THEN ROLLBACK; SELECT 'TOKEN_CONFLICT'; LEAVE tx; END IF;
  INSERT INTO gear_calling_dev.build_shares(version_id,token_hash,listed) VALUES(p_ver,token_d,0);
  SET ref_id=LAST_INSERT_ID(),response_code='SHARED';
 ELSE
  IF sid IS NULL OR revoked IS NOT NULL THEN ROLLBACK; SELECT 'UNCHANGED'; LEAVE tx; END IF;
  UPDATE gear_calling_dev.build_shares SET revoked_at=UTC_TIMESTAMP(6),listed=0 WHERE id=sid;
  SET ref_id=sid,response_code='REVOKED';
 END IF;
 INSERT INTO gear_calling_dev.audit_events(actor_id,action_code,resource_key,after_data) VALUES(who,'BUILD_SHARE',CONCAT('shares/',ref_id),JSON_OBJECT('result',response_code));
 IF until_at IS NULL OR until_at<=TIMESTAMPADD(SECOND,TIMESTAMPDIFF(SECOND,NOW(),UTC_TIMESTAMP()),SYSDATE(6)) THEN ROLLBACK; SELECT 'DENIED'; LEAVE tx; END IF;
 IF response_code IS NULL THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='NO_RESPONSE'; END IF;
 COMMIT;
 SELECT response_code;
 END tx;
END$$
CREATE DEFINER='s_builder_owner'@'localhost' PROCEDURE shared_build(p_token VARBINARY(128))
READS SQL DATA SQL SECURITY DEFINER
BEGIN
 SELECT i.sku_id,s.code,i.quantity,s.unit_price FROM gear_calling_dev.build_shares h
 JOIN gear_calling_dev.build_items i ON i.version_id=h.version_id
 JOIN gear_calling_dev.skus s ON s.id=i.sku_id AND s.status='LIVE'
 WHERE OCTET_LENGTH(p_token)=32 AND h.token_hash=UNHEX(SHA2(p_token,256)) AND h.revoked_at IS NULL ORDER BY i.sku_id;
END$$
CREATE DEFINER='s_builder_owner'@'localhost' PROCEDURE build_to_cart(p_session VARBINARY(128), p_ver BIGINT UNSIGNED, p_cart BIGINT UNSIGNED, p_cv BIGINT UNSIGNED)
MODIFIES SQL DATA SQL SECURITY DEFINER
BEGIN
 IF @@session.autocommit<>1 THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='AUTOCOMMIT_REQUIRED'; END IF;
 SET TRANSACTION ISOLATION LEVEL READ COMMITTED;
 tx: BEGIN
 DECLARE who,ref_id,prior_id BIGINT UNSIGNED;
 DECLARE until_at DATETIME(6);
 DECLARE ok INT DEFAULT 0;
 DECLARE response_code VARCHAR(100);
 DECLARE payload_d,prior_d BINARY(32);
 
 DECLARE bid,cv,sku BIGINT UNSIGNED;
 DECLARE done_r INT DEFAULT 0;
 DECLARE core_state,system_state VARCHAR(32);
 DECLARE unavailable_ids TEXT;
 DECLARE cur CURSOR FOR SELECT i.sku_id FROM gear_calling_dev.build_items i JOIN gear_calling_dev.skus k ON k.id=i.sku_id
  JOIN gear_calling_dev.products p ON p.id=k.product_id JOIN gear_calling_dev.categories c ON c.id=p.category_id
  JOIN gear_calling_dev.inventory t ON t.sku_id=k.id WHERE i.version_id=p_ver ORDER BY i.sku_id FOR SHARE;
 DECLARE CONTINUE HANDLER FOR NOT FOUND SET done_r=1;
 DECLARE EXIT HANDLER FOR SQLEXCEPTION BEGIN ROLLBACK; RESIGNAL; END;
 START TRANSACTION;
 CALL gear_service.party_actor(p_session,who,until_at);
 IF who IS NULL THEN ROLLBACK; SELECT 'DENIED'; LEAVE tx; END IF;
 CALL gear_service.party_right(who,'build.own',ok);
 IF COALESCE(ok,0)<>1 THEN ROLLBACK; SELECT 'DENIED'; LEAVE tx; END IF;
 CALL gear_service.party_right(who,'cart.own',ok);
 IF COALESCE(ok,0)<>1 THEN ROLLBACK; SELECT 'DENIED'; LEAVE tx; END IF;

 SELECT b.id INTO bid FROM gear_calling_dev.pc_builds b JOIN gear_calling_dev.build_versions v ON b.id=v.build_id
 WHERE b.owner_id=who AND v.id=p_ver FOR SHARE;
 SELECT version INTO cv FROM gear_calling_dev.carts WHERE id=p_cart AND account_id=who AND room_id IS NULL FOR UPDATE;
 IF bid IS NULL OR cv IS NULL THEN ROLLBACK; SELECT 'DENIED'; LEAVE tx; END IF;
 IF p_cv IS NULL OR p_cv<>cv THEN ROLLBACK; SELECT 'STALE_CART'; LEAVE tx; END IF;
 SET done_r=0;
 OPEN cur;
 lock_rows: LOOP FETCH cur INTO sku; IF done_r=1 THEN LEAVE lock_rows; END IF; END LOOP;
 CLOSE cur;
 IF EXISTS(SELECT 1 FROM gear_calling_dev.build_items i LEFT JOIN gear_calling_dev.inventory t ON t.sku_id=i.sku_id
  WHERE i.version_id=p_ver AND t.sku_id IS NULL) THEN ROLLBACK; SELECT 'UNAVAILABLE'; LEAVE tx; END IF;
 SELECT verdict,system_check,unavailable_skus INTO core_state,system_state,unavailable_ids FROM (
 WITH items AS (
  SELECT c.slug grp,i.quantity qty,s.specs j,p.kind,i.sku_id,s.status,s.unit_price,inv.on_hand,
    CASE WHEN JSON_TYPE(s.specs->'$.tdp_w')='INTEGER' AND s.specs->>'$.tdp_w' REGEXP '^[1-9][0-9]{0,5}$'
      THEN CAST(s.specs->>'$.tdp_w' AS SIGNED) END tdp,
    CASE WHEN JSON_TYPE(s.specs->'$.wattage_w')='INTEGER' AND s.specs->>'$.wattage_w' REGEXP '^[1-9][0-9]{0,5}$'
      THEN CAST(s.specs->>'$.wattage_w' AS SIGNED) END watts,
    CASE WHEN JSON_TYPE(s.specs->'$.has_igpu')='BOOLEAN' THEN s.specs->>'$.has_igpu' END igpu,
    CASE WHEN JSON_TYPE(s.specs->'$.form_factor')='STRING' THEN NULLIF(TRIM(s.specs->>'$.form_factor'),'') END form_code,
    CASE WHEN JSON_TYPE(s.specs->'$.socket')='STRING' THEN NULLIF(UPPER(TRIM(s.specs->>'$.socket')),'') END socket_code,
    CASE WHEN JSON_TYPE(s.specs->'$.ram_type')='STRING' THEN NULLIF(UPPER(TRIM(s.specs->>'$.ram_type')),'') END ddr,
    CASE WHEN JSON_TYPE(s.specs->'$.ram_slots')='INTEGER' AND s.specs->>'$.ram_slots' REGEXP '^[1-9][0-9]{0,5}$'
      THEN CAST(s.specs->>'$.ram_slots' AS SIGNED) END slots_n,
    CASE WHEN JSON_TYPE(s.specs->'$.sticks_per_kit')='INTEGER' AND s.specs->>'$.sticks_per_kit' REGEXP '^[1-9][0-9]{0,5}$'
      THEN CAST(s.specs->>'$.sticks_per_kit' AS SIGNED) END sticks,
    CASE WHEN JSON_TYPE(s.specs->'$.gb_per_stick')='INTEGER' AND s.specs->>'$.gb_per_stick' REGEXP '^[1-9][0-9]{0,5}$'
      THEN CAST(s.specs->>'$.gb_per_stick' AS SIGNED) END gb,
    CASE WHEN JSON_TYPE(s.specs->'$.max_ram_gb')='INTEGER' AND s.specs->>'$.max_ram_gb' REGEXP '^[1-9][0-9]{0,5}$'
      THEN CAST(s.specs->>'$.max_ram_gb' AS SIGNED) END capacity_gb
  FROM gear_calling_dev.build_items i JOIN gear_calling_dev.skus s ON s.id=i.sku_id
  JOIN gear_calling_dev.products p ON p.id=s.product_id JOIN gear_calling_dev.categories c ON c.id=p.category_id
  LEFT JOIN gear_calling_dev.inventory inv ON inv.sku_id=i.sku_id
  WHERE i.version_id=p_ver
 ), stats AS (
  SELECT COALESCE(SUM(IF(grp='cpu',qty,0)),0) cpus,COALESCE(SUM(IF(grp='motherboard',qty,0)),0) boards,
   COUNT(IF(grp='ram',1,NULL)) kits,COUNT(IF(kind<>'GEAR',1,NULL)) bad_kind,
   MAX(IF(grp='cpu',socket_code,NULL)) cpu_socket,MAX(IF(grp='motherboard',socket_code,NULL)) mb_socket,
   MAX(IF(grp='motherboard',slots_n,NULL)) slots_n,MAX(IF(grp='motherboard',capacity_gb,NULL)) capacity_gb,
   MAX(IF(grp='motherboard',ddr,NULL)) mb_ddr,COUNT(DISTINCT IF(grp IN ('motherboard','ram'),BINARY ddr,NULL)) types_n,
   COUNT(IF(grp='ram' AND ddr IS NULL,1,NULL)) missing_ddr,
   COUNT(IF(grp='ram' AND sticks IS NULL,1,NULL)) missing_sticks,
   COUNT(IF(grp='ram' AND gb IS NULL,1,NULL)) missing_gb,
   SUM(IF(grp='ram',gear_frame.fn_ram_module_count(sticks,qty,0),0)) known_n,
   SUM(IF(grp='ram',gear_frame.fn_ram_module_count(sticks,qty,0)*gb,0)) known_gb
   ,SUM(IF(grp='case',qty,0)) cases_n,SUM(IF(grp='psu',qty,0)) psus,SUM(IF(grp='gpu',qty,0)) gpus,
   SUM(IF(grp IN ('hdd','ssd'),qty,0)) drives,MAX(IF(grp='motherboard',form_code,NULL)) board_form,
   MAX(IF(grp='cpu',igpu,NULL)) graphics,MAX(IF(grp='psu',watts,NULL)) psu_w,
   IF(COUNT(IF(grp IN ('cpu','gpu') AND tdp IS NULL,1,NULL))=0 AND SUM(grp='cpu')=1,
      SUM(IF(grp IN ('cpu','gpu'),tdp*qty,0))+100,NULL) needed_w,
   IF(COUNT(*)=COUNT(unit_price),SUM(gear_frame.fn_line_total(unit_price,qty)),NULL) sum_vnd,
   GROUP_CONCAT(IF(status<>'LIVE' OR unit_price IS NULL OR on_hand IS NULL OR on_hand<qty,sku_id,NULL) ORDER BY sku_id) unavailable
  FROM items
 ), flags AS (
  SELECT *,CONCAT_WS(',',IF(bad_kind>0,'KIND',NULL),IF(cpus>1 OR boards>1,'MULTIPLE_CORE',NULL),
     IF(BINARY cpu_socket<>BINARY mb_socket,'SOCKET',NULL),IF(types_n>1,'DDR',NULL),
     IF(known_n>slots_n,'RAM_SLOTS',NULL),IF(known_gb>capacity_gb,'RAM_CAPACITY',NULL)) faults,
   CONCAT_WS(',',IF(cpus=0,'cpu',NULL),IF(boards=0,'motherboard',NULL),IF(kits=0,'ram',NULL),
     IF(cpu_socket IS NULL,'cpu.socket',NULL),IF(mb_socket IS NULL,'motherboard.socket',NULL),
     IF(mb_ddr IS NULL,'motherboard.ram_type',NULL),IF(missing_ddr>0,'ram.ram_type',NULL),
     IF(missing_sticks>0,'sticks_per_kit',NULL),
     IF(slots_n IS NULL,'ram_slots',NULL)) gaps
  FROM stats
 )
 SELECT CASE WHEN NOT EXISTS(SELECT 1 FROM gear_calling_dev.build_versions WHERE id=p_ver) THEN 'NO_DATA'
   WHEN faults<>'' THEN 'INCOMPATIBLE' WHEN gaps<>'' THEN 'UNKNOWN' ELSE 'CORE_OK' END AS verdict,
   IF(missing_sticks=0,known_n,NULL) modules_used,
   IF(missing_sticks=0,gear_frame.fn_ram_slot_remaining(slots_n,known_n),NULL) free_slots,
   IF(missing_sticks+missing_gb=0,known_gb,NULL) ram_gb,COALESCE(NULLIF(faults,''),'-') issues,
   COALESCE(NULLIF(gaps,''),'-') missing_fields,
   CASE WHEN cases_n<>1 OR psus<>1 OR drives<1 THEN 'INCOMPLETE'
     WHEN graphics='false' AND gpus=0 THEN 'GPU_REQUIRED'
     WHEN board_form IS NULL OR supported IS NULL OR (graphics IS NULL AND gpus=0) THEN 'UNKNOWN'
     WHEN supported=0 THEN 'CASE_MISMATCH'
     WHEN psu_w IS NULL OR needed_w IS NULL THEN 'UNKNOWN'
     WHEN psu_w<needed_w THEN 'LOW_POWER' ELSE 'SYSTEM_OK' END system_check,
   needed_w demo_threshold_w,sum_vnd,COALESCE(unavailable,'-') unavailable_skus,
   IF(missing_gb+missing_sticks=0 AND kits>0 AND known_gb<16,'SUGGEST_16GB','-') ram_hint
 FROM (SELECT f.*,(SELECT MAX(CASE WHEN JSON_TYPE(JSON_EXTRACT(j,'$.supported_form_factors'))='ARRAY'
       AND JSON_LENGTH(j,'$.supported_form_factors')>0 THEN JSON_CONTAINS(j,JSON_QUOTE(f.board_form),'$.supported_form_factors') END)
     FROM items WHERE grp='case') supported FROM flags f) verdicts
 ) checked_build;
 IF NOT (core_state<=>'CORE_OK') OR NOT (system_state<=>'SYSTEM_OK') THEN ROLLBACK; SELECT 'INCOMPATIBLE'; LEAVE tx; END IF;
 IF NOT (unavailable_ids<=>'-') THEN ROLLBACK; SELECT 'UNAVAILABLE'; LEAVE tx; END IF;
 IF EXISTS(SELECT 1 FROM gear_calling_dev.build_items i JOIN gear_calling_dev.skus s ON s.id=i.sku_id
   LEFT JOIN gear_calling_dev.cart_lines l ON l.sku_id=i.sku_id AND l.cart_id=p_cart AND l.added_by=who
   WHERE i.version_id=p_ver AND (NOT(i.ref_price<=>s.unit_price) OR l.seen_price<>s.unit_price)) THEN ROLLBACK; SELECT 'PRICE_CHANGED'; LEAVE tx; END IF;
 IF EXISTS(SELECT 1 FROM gear_calling_dev.build_items i JOIN gear_calling_dev.inventory t ON t.sku_id=i.sku_id
   JOIN gear_calling_dev.cart_lines l ON l.sku_id=i.sku_id AND l.cart_id=p_cart AND l.added_by=who
   WHERE i.version_id=p_ver AND i.quantity+l.quantity>t.on_hand) THEN ROLLBACK; SELECT 'SHORT'; LEAVE tx; END IF;
 UPDATE gear_calling_dev.cart_lines l JOIN gear_calling_dev.build_items i ON i.sku_id=l.sku_id AND i.version_id=p_ver
  SET l.quantity=l.quantity+i.quantity WHERE l.cart_id=p_cart AND l.added_by=who;
 INSERT INTO gear_calling_dev.cart_lines(cart_id,added_by,sku_id,quantity,seen_price)
  SELECT p_cart,who,i.sku_id,i.quantity,i.ref_price FROM gear_calling_dev.build_items i
  LEFT JOIN gear_calling_dev.cart_lines l ON l.sku_id=i.sku_id AND l.cart_id=p_cart AND l.added_by=who
  WHERE i.version_id=p_ver AND l.id IS NULL;
 UPDATE gear_calling_dev.carts SET version=version+1 WHERE id=p_cart;
 SET ref_id=p_cart,response_code=CONCAT('ADDED/',cv+1);
 INSERT INTO gear_calling_dev.audit_events(actor_id,action_code,resource_key,after_data) VALUES(who,'BUILD_TO_CART',CONCAT('carts/',ref_id),JSON_OBJECT('result',response_code));
 IF until_at IS NULL OR until_at<=TIMESTAMPADD(SECOND,TIMESTAMPDIFF(SECOND,NOW(),UTC_TIMESTAMP()),SYSDATE(6)) THEN ROLLBACK; SELECT 'DENIED'; LEAVE tx; END IF;
 IF response_code IS NULL THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='NO_RESPONSE'; END IF;
 COMMIT;
 SELECT response_code;
 END tx;
END$$
CREATE DEFINER='s_social_owner'@'localhost' PROCEDURE room_create(p_session VARBINARY(128), p_title TEXT, p_start DATETIME, p_budget VARCHAR(64), p_key VARBINARY(128))
MODIFIES SQL DATA SQL SECURITY DEFINER
BEGIN
 IF @@session.autocommit<>1 THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='AUTOCOMMIT_REQUIRED'; END IF;
 SET TRANSACTION ISOLATION LEVEL READ COMMITTED;
 tx: BEGIN
 DECLARE who,ref_id,prior_id BIGINT UNSIGNED;
 DECLARE until_at DATETIME(6);
 DECLARE ok INT DEFAULT 0;
 DECLARE response_code VARCHAR(100);
 DECLARE payload_d,prior_d BINARY(32);
 
 DECLARE EXIT HANDLER FOR SQLEXCEPTION BEGIN ROLLBACK; RESIGNAL; END;
 START TRANSACTION;
 CALL gear_service.party_actor(p_session,who,until_at);
 IF who IS NULL THEN ROLLBACK; SELECT 'DENIED'; LEAVE tx; END IF;
 CALL gear_service.party_right(who,'room.create',ok);
 IF COALESCE(ok,0)<>1 THEN ROLLBACK; SELECT 'DENIED'; LEAVE tx; END IF;
 IF COALESCE(OCTET_LENGTH(p_key),0)=0 THEN ROLLBACK; SELECT 'INVALID'; LEAVE tx; END IF;
 SET payload_d=UNHEX(SHA2(CAST(JSON_ARRAY(p_title,p_start,p_budget) AS CHAR CHARACTER SET utf8mb4),256));
 INSERT INTO gear_write.create_requests(actor_id,op,key_hash,payload_hash) VALUES(who,'room_create',UNHEX(SHA2(p_key,256)),payload_d)
 ON DUPLICATE KEY UPDATE result_id=result_id;
 SELECT payload_hash,result_id INTO prior_d,prior_id FROM gear_write.create_requests
 WHERE actor_id=who AND op='room_create' AND key_hash=UNHEX(SHA2(p_key,256)) FOR UPDATE;
 IF NOT (prior_d<=>payload_d) THEN ROLLBACK; SELECT 'REQUEST_CONFLICT'; LEAVE tx; END IF;
 IF prior_id IS NOT NULL THEN
   IF until_at<=TIMESTAMPADD(SECOND,TIMESTAMPDIFF(SECOND,NOW(),UTC_TIMESTAMP()),SYSDATE(6)) THEN ROLLBACK; SELECT 'DENIED'; LEAVE tx; END IF;
   ROLLBACK; SELECT CONCAT('REPLAY/',prior_id); LEAVE tx;
 END IF;

 IF COALESCE(CHAR_LENGTH(TRIM(p_title)),0) NOT BETWEEN 1 AND 140 OR REGEXP_LIKE(p_title,'[[:cntrl:]]')
 OR p_start IS NULL OR p_start<=UTC_TIMESTAMP(6) OR p_budget IS NULL OR NOT REGEXP_LIKE(p_budget,'^[1-9][0-9]{0,17}$')
 OR REGEXP_LIKE(p_budget,'[^0-9]') THEN ROLLBACK; SELECT 'INVALID'; LEAVE tx; END IF;
 INSERT INTO gear_calling_dev.rooms(host_id,name,starts_at,budget) VALUES(who,TRIM(p_title),p_start,CAST(p_budget AS UNSIGNED));
 SET ref_id=LAST_INSERT_ID();
 INSERT INTO gear_calling_dev.room_members(room_id,account_id,join_seq) VALUES(ref_id,who,1);
 INSERT INTO gear_calling_dev.carts(room_id) VALUES(ref_id);
 IF ref_id IS NULL THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='EMPTY_RESULT'; END IF;
 UPDATE gear_write.create_requests SET result_id=ref_id WHERE actor_id=who AND op='room_create' AND key_hash=UNHEX(SHA2(p_key,256));
 SET response_code=CONCAT('CREATED/',ref_id);
 INSERT INTO gear_calling_dev.audit_events(actor_id,action_code,resource_key,after_data) VALUES(who,'ROOM_CREATE',CONCAT('rooms/',ref_id),JSON_OBJECT('result',response_code));
 IF until_at IS NULL OR until_at<=TIMESTAMPADD(SECOND,TIMESTAMPDIFF(SECOND,NOW(),UTC_TIMESTAMP()),SYSDATE(6)) THEN ROLLBACK; SELECT 'DENIED'; LEAVE tx; END IF;
 IF response_code IS NULL THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='NO_RESPONSE'; END IF;
 COMMIT;
 SELECT response_code;
 END tx;
END$$
CREATE DEFINER='s_social_owner'@'localhost' PROCEDURE room_invite(p_session VARBINARY(128), p_room BIGINT UNSIGNED, p_to BIGINT UNSIGNED, p_token VARBINARY(128))
MODIFIES SQL DATA SQL SECURITY DEFINER
BEGIN
 IF @@session.autocommit<>1 THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='AUTOCOMMIT_REQUIRED'; END IF;
 SET TRANSACTION ISOLATION LEVEL READ COMMITTED;
 tx: BEGIN
 DECLARE who,ref_id,prior_id BIGINT UNSIGNED;
 DECLARE until_at DATETIME(6);
 DECLARE ok INT DEFAULT 0;
 DECLARE response_code VARCHAR(100);
 DECLARE payload_d,prior_d BINARY(32);
 
 DECLARE host_uid,rv,cart_uid,member_uid BIGINT UNSIGNED;
 DECLARE room_state VARCHAR(24);

 DECLARE d BINARY(32);
 DECLARE recipient BIGINT UNSIGNED;
 DECLARE issued DATETIME(6);
 DECLARE EXIT HANDLER FOR SQLEXCEPTION BEGIN ROLLBACK; RESIGNAL; END;
 START TRANSACTION;
 CALL gear_service.party_actor(p_session,who,until_at);
 IF who IS NULL THEN ROLLBACK; SELECT 'DENIED'; LEAVE tx; END IF;
 CALL gear_service.party_right(who,'room.create',ok);
 IF COALESCE(ok,0)<>1 THEN ROLLBACK; SELECT 'DENIED'; LEAVE tx; END IF;

 SELECT r.host_id,r.version,r.state INTO host_uid,rv,room_state FROM gear_calling_dev.rooms r WHERE r.id=p_room FOR UPDATE;
 IF host_uid IS NULL THEN ROLLBACK; SELECT 'DENIED'; LEAVE tx; END IF;
 IF who<>host_uid THEN ROLLBACK; SELECT 'DENIED'; LEAVE tx; END IF;

 SELECT account_id INTO member_uid FROM gear_calling_dev.room_members WHERE room_id=p_room AND account_id=who;
 IF member_uid IS NULL THEN ROLLBACK; SELECT 'DENIED'; LEAVE tx; END IF;
 IF room_state<>'OPEN' THEN ROLLBACK; SELECT 'ROOM_CLOSED'; LEAVE tx; END IF;

 IF COALESCE(OCTET_LENGTH(p_token),0)<>32 OR p_to=who THEN ROLLBACK; SELECT 'INVALID'; LEAVE tx; END IF;
 SET d=UNHEX(SHA2(p_token,256)),issued=UTC_TIMESTAMP(6);
 SELECT id INTO ref_id FROM gear_calling_dev.room_invites WHERE room_id=p_room AND sender_id=who AND (recipient_id<=>p_to) AND token_hash=d;
 IF ref_id IS NOT NULL THEN ROLLBACK; SELECT CONCAT('REPLAY/',ref_id); LEAVE tx; END IF;
 IF EXISTS(SELECT 1 FROM gear_calling_dev.room_invites WHERE token_hash=d) THEN ROLLBACK; SELECT 'REQUEST_CONFLICT'; LEAVE tx; END IF;
 IF p_to IS NOT NULL THEN
  SELECT id INTO recipient FROM gear_calling_dev.accounts WHERE id=p_to AND status='ACTIVE' AND email_verified_at IS NOT NULL FOR SHARE;
  IF recipient IS NULL THEN ROLLBACK; SELECT 'UNAVAILABLE'; LEAVE tx; END IF;
  IF EXISTS(SELECT 1 FROM gear_calling_dev.room_members WHERE room_id=p_room AND account_id=p_to) THEN ROLLBACK; SELECT 'ALREADY_MEMBER'; LEAVE tx; END IF;
  IF EXISTS(SELECT 1 FROM gear_calling_dev.room_invites WHERE room_id=p_room AND recipient_id=p_to AND status='PENDING' AND expires_at>issued) THEN ROLLBACK; SELECT 'PENDING'; LEAVE tx; END IF;
 END IF;
 INSERT INTO gear_calling_dev.room_invites(room_id,sender_id,recipient_id,invite_type,token_hash,created_at,expires_at)
 VALUES(p_room,who,p_to,IF(p_to IS NULL,'LINK','DIRECT'),d,issued,IF(p_to IS NULL,issued+INTERVAL 24 HOUR,issued+INTERVAL 5 MINUTE));
 SET ref_id=LAST_INSERT_ID();
 IF p_to IS NOT NULL THEN
  INSERT INTO gear_calling_dev.notifications(recipient_id,invite_id,event_type,payload)
   VALUES(p_to,ref_id,'INVITATION_RECEIVED',JSON_OBJECT('roomId',p_room,'inviteId',ref_id));
 END IF;
 SET response_code=CONCAT('INVITED/',ref_id);
 INSERT INTO gear_calling_dev.audit_events(actor_id,action_code,resource_key,after_data) VALUES(who,'ROOM_INVITE',CONCAT('invites/',ref_id),JSON_OBJECT('result',response_code));
 IF until_at IS NULL OR until_at<=TIMESTAMPADD(SECOND,TIMESTAMPDIFF(SECOND,NOW(),UTC_TIMESTAMP()),SYSDATE(6)) THEN ROLLBACK; SELECT 'DENIED'; LEAVE tx; END IF;
 IF response_code IS NULL THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='NO_RESPONSE'; END IF;
 COMMIT;
 SELECT response_code;
 END tx;
END$$
CREATE DEFINER='s_social_owner'@'localhost' PROCEDURE invite_reply(p_session VARBINARY(128), p_room BIGINT UNSIGNED, p_inv BIGINT UNSIGNED, p_token VARBINARY(128), p_action VARCHAR(24))
MODIFIES SQL DATA SQL SECURITY DEFINER
BEGIN
 IF @@session.autocommit<>1 THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='AUTOCOMMIT_REQUIRED'; END IF;
 SET TRANSACTION ISOLATION LEVEL READ COMMITTED;
 tx: BEGIN
 DECLARE who,ref_id,prior_id BIGINT UNSIGNED;
 DECLARE until_at DATETIME(6);
 DECLARE ok INT DEFAULT 0;
 DECLARE response_code VARCHAR(100);
 DECLARE payload_d,prior_d BINARY(32);
 
 DECLARE host_uid,rv,cart_uid,member_uid BIGINT UNSIGNED;
 DECLARE room_state VARCHAR(24);

 DECLARE dst,seq_n BIGINT UNSIGNED;
 DECLARE invite_kind,decision VARCHAR(16);
 DECLARE digest_d BINARY(32);
 DECLARE end_at,action_at DATETIME(6);
 DECLARE EXIT HANDLER FOR SQLEXCEPTION BEGIN ROLLBACK; RESIGNAL; END;
 START TRANSACTION;
 CALL gear_service.party_actor(p_session,who,until_at);
 IF who IS NULL THEN ROLLBACK; SELECT 'DENIED'; LEAVE tx; END IF;
 CALL gear_service.party_right(who,'room.join',ok);
 IF COALESCE(ok,0)<>1 THEN ROLLBACK; SELECT 'DENIED'; LEAVE tx; END IF;

 SELECT r.host_id,r.version,r.state INTO host_uid,rv,room_state FROM gear_calling_dev.rooms r WHERE r.id=p_room FOR UPDATE;
 IF host_uid IS NULL THEN ROLLBACK; SELECT 'DENIED'; LEAVE tx; END IF;
 IF room_state<>'OPEN' THEN ROLLBACK; SELECT 'ROOM_CLOSED'; LEAVE tx; END IF;

 SELECT id,recipient_id,invite_type,token_hash,status,expires_at INTO ref_id,dst,invite_kind,digest_d,decision,end_at
 FROM gear_calling_dev.room_invites WHERE id=p_inv AND room_id=p_room FOR UPDATE;
 SET action_at=TIMESTAMPADD(SECOND,TIMESTAMPDIFF(SECOND,NOW(),UTC_TIMESTAMP()),SYSDATE(6));
 IF ref_id IS NULL OR p_action IS NULL OR BINARY p_action NOT IN ('JOIN','DECLINE','REVOKE') THEN ROLLBACK; SELECT 'DENIED'; LEAVE tx; END IF;
 IF p_action='REVOKE' THEN
  IF who<>host_uid THEN ROLLBACK; SELECT 'DENIED'; LEAVE tx; END IF;
  IF decision<>'PENDING' THEN ROLLBACK; SELECT 'CLOSED'; LEAVE tx; END IF;
  UPDATE gear_calling_dev.room_invites SET status='REVOKED',revoked_at=action_at WHERE id=ref_id;
  SET response_code='REVOKED';
 ELSE
  IF (invite_kind='DIRECT' AND NOT (dst<=>who)) OR
    (invite_kind='LINK' AND (p_action<>'JOIN' OR COALESCE(OCTET_LENGTH(p_token),0)<>32 OR NOT (digest_d<=>UNHEX(SHA2(p_token,256))))) THEN ROLLBACK; SELECT 'DENIED'; LEAVE tx; END IF;
  IF decision='ACCEPTED' AND p_action='JOIN' AND EXISTS(SELECT 1 FROM gear_calling_dev.room_members WHERE room_id=p_room AND account_id=who) THEN ROLLBACK; SELECT 'ALREADY_MEMBER'; LEAVE tx; END IF;
  IF decision<>'PENDING' THEN ROLLBACK; SELECT 'CLOSED'; LEAVE tx; END IF;
  IF end_at IS NULL OR end_at<=action_at THEN ROLLBACK; SELECT 'EXPIRED'; LEAVE tx; END IF;
  IF p_action='DECLINE' THEN
   UPDATE gear_calling_dev.room_invites SET status='DECLINED',responded_at=action_at WHERE id=ref_id;
   SET response_code='DECLINED';
  ELSE
   IF EXISTS(SELECT 1 FROM gear_calling_dev.room_members WHERE room_id=p_room AND account_id=who) THEN ROLLBACK; SELECT 'ALREADY_MEMBER'; LEAVE tx; END IF;
   SELECT COALESCE(MAX(join_seq),0)+1 INTO seq_n FROM gear_calling_dev.room_members WHERE room_id=p_room;
   INSERT INTO gear_calling_dev.room_members(room_id,account_id,join_seq) VALUES(p_room,who,seq_n);
   IF invite_kind='DIRECT' THEN UPDATE gear_calling_dev.room_invites SET status='ACCEPTED',responded_at=action_at WHERE id=ref_id; END IF;
   UPDATE gear_calling_dev.rooms SET version=version+1 WHERE id=p_room;
   SET response_code='JOINED';
  END IF;
 END IF;
 INSERT INTO gear_calling_dev.audit_events(actor_id,action_code,resource_key,after_data) VALUES(who,'INVITE_REPLY',CONCAT('invites/',ref_id),JSON_OBJECT('result',response_code));
 IF until_at IS NULL OR until_at<=TIMESTAMPADD(SECOND,TIMESTAMPDIFF(SECOND,NOW(),UTC_TIMESTAMP()),SYSDATE(6)) THEN ROLLBACK; SELECT 'DENIED'; LEAVE tx; END IF;
 IF response_code IS NULL THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='NO_RESPONSE'; END IF;
 COMMIT;
 SELECT response_code;
 END tx;
END$$
CREATE DEFINER='s_social_owner'@'localhost' PROCEDURE notification_read(p_session VARBINARY(128), p_id BIGINT UNSIGNED)
MODIFIES SQL DATA SQL SECURITY DEFINER
BEGIN
 IF @@session.autocommit<>1 THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='AUTOCOMMIT_REQUIRED'; END IF;
 SET TRANSACTION ISOLATION LEVEL READ COMMITTED;
 tx: BEGIN
 DECLARE who,ref_id,prior_id BIGINT UNSIGNED;
 DECLARE until_at DATETIME(6);
 DECLARE ok INT DEFAULT 0;
 DECLARE response_code VARCHAR(100);
 DECLARE payload_d,prior_d BINARY(32);
 
 DECLARE EXIT HANDLER FOR SQLEXCEPTION BEGIN ROLLBACK; RESIGNAL; END;
 START TRANSACTION;
 CALL gear_service.party_actor(p_session,who,until_at);
 IF who IS NULL THEN ROLLBACK; SELECT 'DENIED'; LEAVE tx; END IF;
 CALL gear_service.party_right(who,'room.join',ok);
 IF COALESCE(ok,0)<>1 THEN ROLLBACK; SELECT 'DENIED'; LEAVE tx; END IF;

 UPDATE gear_calling_dev.notifications SET read_at=UTC_TIMESTAMP(6) WHERE id=p_id AND recipient_id=who AND read_at IS NULL;
 IF ROW_COUNT()=0 THEN
  IF EXISTS(SELECT 1 FROM gear_calling_dev.notifications WHERE id=p_id AND recipient_id=who) THEN ROLLBACK; SELECT 'UNCHANGED'; LEAVE tx; END IF;
  ROLLBACK; SELECT 'DENIED'; LEAVE tx;
 END IF;
 SET response_code='READ';
 IF until_at IS NULL OR until_at<=TIMESTAMPADD(SECOND,TIMESTAMPDIFF(SECOND,NOW(),UTC_TIMESTAMP()),SYSDATE(6)) THEN ROLLBACK; SELECT 'DENIED'; LEAVE tx; END IF;
 IF response_code IS NULL THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='NO_RESPONSE'; END IF;
 COMMIT;
 SELECT response_code;
 END tx;
END$$
CREATE DEFINER='s_social_owner'@'localhost' PROCEDURE room_manage(p_session VARBINARY(128), p_room BIGINT UNSIGNED, p_rv BIGINT UNSIGNED, p_action VARCHAR(24), p_arg VARCHAR(64))
MODIFIES SQL DATA SQL SECURITY DEFINER
BEGIN
 IF @@session.autocommit<>1 THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='AUTOCOMMIT_REQUIRED'; END IF;
 SET TRANSACTION ISOLATION LEVEL READ COMMITTED;
 tx: BEGIN
 DECLARE who,ref_id,prior_id BIGINT UNSIGNED;
 DECLARE until_at DATETIME(6);
 DECLARE ok INT DEFAULT 0;
 DECLARE response_code VARCHAR(100);
 DECLARE payload_d,prior_d BINARY(32);
 
 DECLARE host_uid,rv,cart_uid,member_uid BIGINT UNSIGNED;
 DECLARE room_state VARCHAR(24);

 DECLARE person BIGINT UNSIGNED;
 DECLARE EXIT HANDLER FOR SQLEXCEPTION BEGIN ROLLBACK; RESIGNAL; END;
 START TRANSACTION;
 CALL gear_service.party_actor(p_session,who,until_at);
 IF who IS NULL THEN ROLLBACK; SELECT 'DENIED'; LEAVE tx; END IF;
 CALL gear_service.party_right(who,'room.create',ok);
 IF COALESCE(ok,0)<>1 THEN ROLLBACK; SELECT 'DENIED'; LEAVE tx; END IF;

 SELECT r.host_id,r.version,r.state INTO host_uid,rv,room_state FROM gear_calling_dev.rooms r WHERE r.id=p_room FOR UPDATE;
 IF host_uid IS NULL THEN ROLLBACK; SELECT 'DENIED'; LEAVE tx; END IF;

 SELECT account_id INTO member_uid FROM gear_calling_dev.room_members WHERE room_id=p_room AND account_id=who;
 IF member_uid IS NULL THEN ROLLBACK; SELECT 'DENIED'; LEAVE tx; END IF;

 IF p_action IS NULL OR BINARY p_action NOT IN ('BUDGET','COHOST','CLEAR','LEAVE','CANCEL') THEN ROLLBACK; SELECT 'INVALID'; LEAVE tx; END IF;
 IF (p_action='LEAVE')=(who=host_uid) THEN ROLLBACK; SELECT 'DENIED'; LEAVE tx; END IF;
 IF room_state<>'OPEN' AND NOT(room_state='LOCKED' AND p_action='CANCEL') THEN ROLLBACK; SELECT 'ROOM_CLOSED'; LEAVE tx; END IF;
 IF p_rv IS NULL OR rv<>p_rv THEN ROLLBACK; SELECT 'STALE_ROOM'; LEAVE tx; END IF;

 IF p_action IN ('COHOST','BUDGET') AND (p_arg IS NULL OR NOT REGEXP_LIKE(p_arg,'^[1-9][0-9]{0,17}$') OR REGEXP_LIKE(p_arg,'[^0-9]')) THEN ROLLBACK; SELECT 'INVALID'; LEAVE tx; END IF;
 IF p_action='COHOST' THEN
  SET person=CAST(p_arg AS UNSIGNED);
  IF person=who OR NOT EXISTS(SELECT 1 FROM gear_calling_dev.room_members WHERE room_id=p_room AND account_id=person) THEN ROLLBACK; SELECT 'INVALID'; LEAVE tx; END IF;
  INSERT INTO gear_calling_dev.room_cohosts(room_id,account_id,assigned_by) VALUES(p_room,person,who)
   ON DUPLICATE KEY UPDATE account_id=person,assigned_by=who,assigned_at=UTC_TIMESTAMP(6);
 ELSEIF p_action='CLEAR' THEN DELETE FROM gear_calling_dev.room_cohosts WHERE room_id=p_room;
 ELSEIF p_action='BUDGET' THEN UPDATE gear_calling_dev.rooms SET budget=CAST(p_arg AS UNSIGNED) WHERE id=p_room;
 ELSEIF p_action='CANCEL' THEN
  UPDATE gear_calling_dev.rooms SET state='CANCELLED' WHERE id=p_room;
  UPDATE gear_calling_dev.room_invites SET status='REVOKED',revoked_at=UTC_TIMESTAMP(6) WHERE room_id=p_room AND status='PENDING';
  UPDATE gear_calling_dev.food_polls SET closed_at=UTC_TIMESTAMP(6) WHERE room_id=p_room AND closed_at IS NULL;
 ELSE
 SELECT id INTO cart_uid FROM gear_calling_dev.carts WHERE room_id=p_room FOR UPDATE;
 IF cart_uid IS NULL THEN ROLLBACK; SELECT 'NO_CART'; LEAVE tx; END IF;

  DELETE FROM gear_calling_dev.cart_lines WHERE cart_id=cart_uid AND added_by=who;
  IF ROW_COUNT()>0 THEN UPDATE gear_calling_dev.carts SET version=version+1 WHERE id=cart_uid; END IF;
  DELETE v FROM gear_calling_dev.food_votes v JOIN gear_calling_dev.food_polls p ON p.id=v.poll_id WHERE p.room_id=p_room AND p.closed_at IS NULL AND v.account_id=who;
  DELETE FROM gear_calling_dev.room_cohosts WHERE room_id=p_room AND account_id=who;
  DELETE FROM gear_calling_dev.room_members WHERE room_id=p_room AND account_id=who;
 END IF;
 SET ref_id=p_room,response_code=CONCAT(p_action,'/',rv+1);
 UPDATE gear_calling_dev.rooms SET version=version+1 WHERE id=p_room;
 INSERT INTO gear_calling_dev.audit_events(actor_id,action_code,resource_key,after_data) VALUES(who,'ROOM_MANAGE',CONCAT('rooms/',ref_id),JSON_OBJECT('result',response_code));
 IF until_at IS NULL OR until_at<=TIMESTAMPADD(SECOND,TIMESTAMPDIFF(SECOND,NOW(),UTC_TIMESTAMP()),SYSDATE(6)) THEN ROLLBACK; SELECT 'DENIED'; LEAVE tx; END IF;
 IF response_code IS NULL THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='NO_RESPONSE'; END IF;
 COMMIT;
 SELECT response_code;
 END tx;
END$$
CREATE DEFINER='s_social_owner'@'localhost' PROCEDURE room_item(p_session VARBINARY(128), p_room BIGINT UNSIGNED, p_rv BIGINT UNSIGNED, p_sku BIGINT UNSIGNED, p_qty VARCHAR(32), p_price VARCHAR(64))
MODIFIES SQL DATA SQL SECURITY DEFINER
BEGIN
 IF @@session.autocommit<>1 THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='AUTOCOMMIT_REQUIRED'; END IF;
 SET TRANSACTION ISOLATION LEVEL READ COMMITTED;
 tx: BEGIN
 DECLARE who,ref_id,prior_id BIGINT UNSIGNED;
 DECLARE until_at DATETIME(6);
 DECLARE ok INT DEFAULT 0;
 DECLARE response_code VARCHAR(100);
 DECLARE payload_d,prior_d BINARY(32);
 
 DECLARE host_uid,rv,cart_uid,member_uid BIGINT UNSIGNED;
 DECLARE room_state VARCHAR(24);

 DECLARE amount_v DECIMAL(18,0);
 DECLARE q BIGINT UNSIGNED;
 DECLARE item_kind VARCHAR(20);
 DECLARE EXIT HANDLER FOR SQLEXCEPTION BEGIN ROLLBACK; RESIGNAL; END;
 START TRANSACTION;
 CALL gear_service.party_actor(p_session,who,until_at);
 IF who IS NULL THEN ROLLBACK; SELECT 'DENIED'; LEAVE tx; END IF;
 CALL gear_service.party_right(who,'room.join',ok);
 IF COALESCE(ok,0)<>1 THEN ROLLBACK; SELECT 'DENIED'; LEAVE tx; END IF;
 CALL gear_service.party_right(who,'cart.own',ok);
 IF COALESCE(ok,0)<>1 THEN ROLLBACK; SELECT 'DENIED'; LEAVE tx; END IF;

 SELECT r.host_id,r.version,r.state INTO host_uid,rv,room_state FROM gear_calling_dev.rooms r WHERE r.id=p_room FOR UPDATE;
 IF host_uid IS NULL THEN ROLLBACK; SELECT 'DENIED'; LEAVE tx; END IF;

 SELECT account_id INTO member_uid FROM gear_calling_dev.room_members WHERE room_id=p_room AND account_id=who;
 IF member_uid IS NULL THEN ROLLBACK; SELECT 'DENIED'; LEAVE tx; END IF;
 IF room_state<>'OPEN' THEN ROLLBACK; SELECT 'ROOM_CLOSED'; LEAVE tx; END IF;
 IF p_rv IS NULL OR rv<>p_rv THEN ROLLBACK; SELECT 'STALE_ROOM'; LEAVE tx; END IF;
 SELECT id INTO cart_uid FROM gear_calling_dev.carts WHERE room_id=p_room FOR UPDATE;
 IF cart_uid IS NULL THEN ROLLBACK; SELECT 'NO_CART'; LEAVE tx; END IF;

 IF p_qty IS NULL OR NOT REGEXP_LIKE(p_qty,'^(0|[1-9][0-9]{0,5})$') OR REGEXP_LIKE(p_qty,'[^0-9]') THEN ROLLBACK; SELECT 'INVALID'; LEAVE tx; END IF;
 SET q=CAST(p_qty AS UNSIGNED);
 IF q=0 THEN
  DELETE FROM gear_calling_dev.cart_lines WHERE cart_id=cart_uid AND added_by=who AND sku_id=p_sku;
  IF ROW_COUNT()=0 THEN ROLLBACK; SELECT 'UNCHANGED'; LEAVE tx; END IF;
 ELSE
  SELECT s.unit_price,p.kind INTO amount_v,item_kind FROM gear_calling_dev.skus s JOIN gear_calling_dev.products p ON p.id=s.product_id
   WHERE s.id=p_sku AND s.status='LIVE' FOR SHARE;
  IF amount_v IS NULL OR item_kind NOT IN ('GEAR','FOOD','RENTAL') THEN ROLLBACK; SELECT 'UNAVAILABLE'; LEAVE tx; END IF;
  IF p_price IS NULL OR BINARY p_price<>BINARY CAST(amount_v AS CHAR) THEN ROLLBACK; SELECT 'PRICE_CHANGED'; LEAVE tx; END IF;
  IF item_kind<>'RENTAL' AND NOT EXISTS(SELECT 1 FROM gear_calling_dev.inventory i WHERE i.sku_id=p_sku AND i.on_hand>=q+
    (SELECT COALESCE(SUM(quantity),0) FROM gear_calling_dev.cart_lines WHERE cart_id=cart_uid AND sku_id=p_sku AND added_by<>who) FOR SHARE)
    THEN ROLLBACK; SELECT 'SHORT'; LEAVE tx; END IF;
  INSERT INTO gear_calling_dev.cart_lines(cart_id,added_by,sku_id,quantity,seen_price) VALUES(cart_uid,who,p_sku,q,amount_v)
    ON DUPLICATE KEY UPDATE quantity=q,seen_price=amount_v;
 END IF;
 UPDATE gear_calling_dev.carts SET version=version+1 WHERE id=cart_uid;
 SET response_code=CONCAT('CHANGED/',rv+1);
 UPDATE gear_calling_dev.rooms SET version=version+1 WHERE id=p_room;
 IF until_at IS NULL OR until_at<=TIMESTAMPADD(SECOND,TIMESTAMPDIFF(SECOND,NOW(),UTC_TIMESTAMP()),SYSDATE(6)) THEN ROLLBACK; SELECT 'DENIED'; LEAVE tx; END IF;
 IF response_code IS NULL THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='NO_RESPONSE'; END IF;
 COMMIT;
 SELECT response_code;
 END tx;
END$$
CREATE DEFINER='s_social_owner'@'localhost' PROCEDURE food_poll(p_session VARBINARY(128), p_room BIGINT UNSIGNED, p_rv BIGINT UNSIGNED, p_action VARCHAR(24), p_poll BIGINT UNSIGNED, p_sku BIGINT UNSIGNED, p_price VARCHAR(64))
MODIFIES SQL DATA SQL SECURITY DEFINER
BEGIN
 IF @@session.autocommit<>1 THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='AUTOCOMMIT_REQUIRED'; END IF;
 SET TRANSACTION ISOLATION LEVEL READ COMMITTED;
 tx: BEGIN
 DECLARE who,ref_id,prior_id BIGINT UNSIGNED;
 DECLARE until_at DATETIME(6);
 DECLARE ok INT DEFAULT 0;
 DECLARE response_code VARCHAR(100);
 DECLARE payload_d,prior_d BINARY(32);
 
 DECLARE host_uid,rv,cart_uid,member_uid BIGINT UNSIGNED;
 DECLARE room_state VARCHAR(24);

 DECLARE poll_key,chosen BIGINT UNSIGNED;
 DECLARE closed DATETIME(6);
 DECLARE price_v DECIMAL(18,0);
 DECLARE EXIT HANDLER FOR SQLEXCEPTION BEGIN ROLLBACK; RESIGNAL; END;
 START TRANSACTION;
 CALL gear_service.party_actor(p_session,who,until_at);
 IF who IS NULL THEN ROLLBACK; SELECT 'DENIED'; LEAVE tx; END IF;
 CALL gear_service.party_right(who,'room.join',ok);
 IF COALESCE(ok,0)<>1 THEN ROLLBACK; SELECT 'DENIED'; LEAVE tx; END IF;

 SELECT r.host_id,r.version,r.state INTO host_uid,rv,room_state FROM gear_calling_dev.rooms r WHERE r.id=p_room FOR UPDATE;
 IF host_uid IS NULL THEN ROLLBACK; SELECT 'DENIED'; LEAVE tx; END IF;

 SELECT account_id INTO member_uid FROM gear_calling_dev.room_members WHERE room_id=p_room AND account_id=who;
 IF member_uid IS NULL THEN ROLLBACK; SELECT 'DENIED'; LEAVE tx; END IF;
 IF room_state<>'OPEN' THEN ROLLBACK; SELECT 'ROOM_CLOSED'; LEAVE tx; END IF;

 IF p_action IS NULL OR BINARY p_action NOT IN ('OPEN','VOTE','UNVOTE','CLOSE','APPROVE') THEN ROLLBACK; SELECT 'INVALID'; LEAVE tx; END IF;
 IF p_action IN ('OPEN','CLOSE','APPROVE') AND who<>host_uid THEN ROLLBACK; SELECT 'DENIED'; LEAVE tx; END IF;
 IF p_rv IS NULL OR rv<>p_rv THEN ROLLBACK; SELECT 'STALE_ROOM'; LEAVE tx; END IF;

 IF p_action='OPEN' THEN
  IF EXISTS(SELECT 1 FROM gear_calling_dev.food_polls WHERE room_id=p_room AND closed_at IS NULL) THEN ROLLBACK; SELECT 'POLL_EXISTS'; LEAVE tx; END IF;
  INSERT INTO gear_calling_dev.food_polls(room_id) VALUES(p_room);
  SET ref_id=LAST_INSERT_ID(),response_code=CONCAT('OPENED/',ref_id);
 ELSE
  SELECT id,closed_at,approved_sku INTO poll_key,closed,chosen FROM gear_calling_dev.food_polls WHERE id=p_poll AND room_id=p_room FOR UPDATE;
  IF poll_key IS NULL THEN ROLLBACK; SELECT 'DENIED'; LEAVE tx; END IF;
  IF chosen IS NOT NULL OR (closed IS NOT NULL AND p_action<>'APPROVE') THEN ROLLBACK; SELECT 'CLOSED'; LEAVE tx; END IF;
  IF p_action IN ('VOTE','APPROVE') THEN
   SELECT s.unit_price INTO price_v FROM gear_calling_dev.skus s JOIN gear_calling_dev.products p ON p.id=s.product_id
    WHERE s.id=p_sku AND p.kind='FOOD' AND s.status='LIVE' FOR SHARE;
   IF price_v IS NULL THEN ROLLBACK; SELECT 'UNAVAILABLE'; LEAVE tx; END IF;
  END IF;
  IF p_action='VOTE' THEN
   INSERT INTO gear_calling_dev.food_votes(poll_id,account_id,sku_id) VALUES(p_poll,who,p_sku) ON DUPLICATE KEY UPDATE sku_id=p_sku;
  ELSEIF p_action='UNVOTE' THEN DELETE FROM gear_calling_dev.food_votes WHERE poll_id=p_poll AND account_id=who;
  ELSEIF p_action='CLOSE' THEN UPDATE gear_calling_dev.food_polls SET closed_at=UTC_TIMESTAMP(6) WHERE id=p_poll;
  ELSE
   IF closed IS NULL OR NOT EXISTS(SELECT 1 FROM gear_calling_dev.food_votes v JOIN gear_calling_dev.room_members m ON m.account_id=v.account_id AND m.room_id=p_room
    WHERE v.poll_id=p_poll AND v.sku_id=p_sku) THEN ROLLBACK; SELECT 'NOT_VOTED'; LEAVE tx; END IF;
   IF p_price IS NULL OR BINARY p_price<>BINARY CAST(price_v AS CHAR) THEN ROLLBACK; SELECT 'PRICE_CHANGED'; LEAVE tx; END IF;
 SELECT id INTO cart_uid FROM gear_calling_dev.carts WHERE room_id=p_room FOR UPDATE;
 IF cart_uid IS NULL THEN ROLLBACK; SELECT 'NO_CART'; LEAVE tx; END IF;

   IF EXISTS(SELECT 1 FROM gear_calling_dev.cart_lines WHERE cart_id=cart_uid AND added_by=who AND sku_id=p_sku AND seen_price<>price_v) THEN ROLLBACK; SELECT 'PRICE_CHANGED'; LEAVE tx; END IF;
   IF NOT EXISTS(SELECT 1 FROM gear_calling_dev.inventory WHERE sku_id=p_sku AND on_hand>
     (SELECT COALESCE(SUM(quantity),0) FROM gear_calling_dev.cart_lines WHERE cart_id=cart_uid AND sku_id=p_sku) FOR SHARE) THEN ROLLBACK; SELECT 'SHORT'; LEAVE tx; END IF;
   INSERT INTO gear_calling_dev.cart_lines(cart_id,added_by,sku_id,quantity,seen_price) VALUES(cart_uid,who,p_sku,1,price_v)
     ON DUPLICATE KEY UPDATE quantity=quantity+1;
   UPDATE gear_calling_dev.food_polls SET approved_sku=p_sku WHERE id=p_poll;
   UPDATE gear_calling_dev.carts SET version=version+1 WHERE id=cart_uid;
  END IF;
  SET response_code=CONCAT(p_action,'/',rv+1);
 END IF;
 UPDATE gear_calling_dev.rooms SET version=version+1 WHERE id=p_room;
 IF until_at IS NULL OR until_at<=TIMESTAMPADD(SECOND,TIMESTAMPDIFF(SECOND,NOW(),UTC_TIMESTAMP()),SYSDATE(6)) THEN ROLLBACK; SELECT 'DENIED'; LEAVE tx; END IF;
 IF response_code IS NULL THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='NO_RESPONSE'; END IF;
 COMMIT;
 SELECT response_code;
 END tx;
END$$
CREATE DEFINER='s_play_owner'@'localhost' PROCEDURE finish_round(p_session VARBINARY(128), p_room BIGINT UNSIGNED, p_round VARCHAR(128), p_ms JSON)
MODIFIES SQL DATA SQL SECURITY DEFINER
BEGIN
 IF @@session.autocommit<>1 THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='AUTOCOMMIT_REQUIRED'; END IF;
 SET TRANSACTION ISOLATION LEVEL READ COMMITTED;
 tx: BEGIN
 DECLARE who,ref_id,prior_id BIGINT UNSIGNED;
 DECLARE until_at DATETIME(6);
 DECLARE ok INT DEFAULT 0;
 DECLARE response_code VARCHAR(100);
 DECLARE payload_d,prior_d BINARY(32);
 
 DECLARE host_uid,rv,cart_uid,member_uid BIGINT UNSIGNED;
 DECLARE room_state VARCHAR(24);

 DECLARE idx INT DEFAULT 0;
 DECLARE ms,elapsed BIGINT UNSIGNED DEFAULT 0;
 DECLARE digit JSON;
 DECLARE prior_player,prior_room BIGINT UNSIGNED;
 DECLARE EXIT HANDLER FOR SQLEXCEPTION BEGIN ROLLBACK; RESIGNAL; END;
 START TRANSACTION;
 CALL gear_service.party_actor(p_session,who,until_at);
 IF who IS NULL THEN ROLLBACK; SELECT 'DENIED'; LEAVE tx; END IF;
 CALL gear_service.party_right(who,'room.play',ok);
 IF COALESCE(ok,0)<>1 THEN ROLLBACK; SELECT 'DENIED'; LEAVE tx; END IF;

 SELECT r.host_id,r.version,r.state INTO host_uid,rv,room_state FROM gear_calling_dev.rooms r WHERE r.id=p_room FOR SHARE;
 IF host_uid IS NULL THEN ROLLBACK; SELECT 'DENIED'; LEAVE tx; END IF;

 SELECT account_id INTO member_uid FROM gear_calling_dev.room_members WHERE room_id=p_room AND account_id=who;
 IF member_uid IS NULL THEN ROLLBACK; SELECT 'DENIED'; LEAVE tx; END IF;

 IF room_state NOT IN ('OPEN','LOCKED') THEN ROLLBACK; SELECT 'ROOM_CLOSED'; LEAVE tx; END IF;
 IF COALESCE(CHAR_LENGTH(p_round),0) NOT BETWEEN 1 AND 64 OR REGEXP_LIKE(p_round,'[^a-zA-Z0-9_-]','c')
 OR p_ms IS NULL OR JSON_TYPE(p_ms)<>'ARRAY' OR JSON_LENGTH(p_ms)<>5 THEN ROLLBACK; SELECT 'INVALID'; LEAVE tx; END IF;
 SELECT id,player_id,room_id INTO ref_id,prior_player,prior_room FROM gear_calling_dev.game_results
  WHERE round_key=p_round;
 IF ref_id IS NOT NULL AND (prior_player<>who OR prior_room<>p_room OR NOT EXISTS(
  SELECT 1 FROM gear_calling_dev.game_results WHERE id=ref_id AND BINARY round_key=BINARY p_round)) THEN ROLLBACK; SELECT 'REQUEST_CONFLICT'; LEAVE tx; END IF;
 WHILE idx<5 DO
  SET digit=JSON_EXTRACT(p_ms,CONCAT('$[',idx,']'));
  IF JSON_TYPE(digit)<>'INTEGER' OR JSON_UNQUOTE(digit) NOT REGEXP '^[1-9][0-9]{0,9}$' THEN ROLLBACK; SELECT 'INVALID'; LEAVE tx; END IF;
  SET ms=CAST(JSON_UNQUOTE(digit) AS UNSIGNED);
  IF ms>4294967295 THEN ROLLBACK; SELECT 'INVALID'; LEAVE tx; END IF;
  IF ref_id IS NOT NULL AND NOT EXISTS(SELECT 1 FROM gear_calling_dev.game_attempts WHERE result_id=ref_id AND attempt_no=idx+1 AND reaction_ms=ms) THEN ROLLBACK; SELECT 'REQUEST_CONFLICT'; LEAVE tx; END IF;
  SET elapsed=elapsed+ms,idx=idx+1;
 END WHILE;
 IF ref_id IS NOT NULL THEN ROLLBACK; SELECT CONCAT('REPLAY/',ref_id); LEAVE tx; END IF;
 BEGIN
  DECLARE EXIT HANDLER FOR 1062 SET ref_id=NULL;
  INSERT INTO gear_calling_dev.game_results(round_key,room_id,player_id,total_reaction_ms,finished_at)
  VALUES(p_round,p_room,who,elapsed,UTC_TIMESTAMP(6));
  SET ref_id=LAST_INSERT_ID();
 END;
 IF ref_id IS NULL THEN ROLLBACK; SELECT 'REQUEST_CONFLICT'; LEAVE tx; END IF;
 SET idx=0;
 WHILE idx<5 DO
  INSERT INTO gear_calling_dev.game_attempts(result_id,attempt_no,reaction_ms)
   VALUES(ref_id,idx+1,CAST(JSON_UNQUOTE(JSON_EXTRACT(p_ms,CONCAT('$[',idx,']'))) AS UNSIGNED));
  SET idx=idx+1;
 END WHILE;
 SET response_code=CONCAT('SAVED/',ref_id);
 INSERT INTO gear_calling_dev.audit_events(actor_id,action_code,resource_key,after_data) VALUES(who,'FINISH_ROUND',CONCAT('results/',ref_id),JSON_OBJECT('result',response_code));
 IF until_at IS NULL OR until_at<=TIMESTAMPADD(SECOND,TIMESTAMPDIFF(SECOND,NOW(),UTC_TIMESTAMP()),SYSDATE(6)) THEN ROLLBACK; SELECT 'DENIED'; LEAVE tx; END IF;
 IF response_code IS NULL THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='NO_RESPONSE'; END IF;
 COMMIT;
 SELECT response_code;
 END tx;
END$$
DELIMITER ;
