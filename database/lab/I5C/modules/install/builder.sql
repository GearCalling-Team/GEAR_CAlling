CREATE DATABASE gear_pc_lab CHARACTER SET utf8mb4 COLLATE utf8mb4_0900_ai_ci;
USE gear_pc_lab;
CREATE USER 'i4h_read'@'localhost' ACCOUNT LOCK;
CREATE USER 'i4h_clone'@'localhost' ACCOUNT LOCK;
GRANT EXECUTE ON PROCEDURE gear_service.party_actor TO 'i4h_read'@'localhost','i4h_clone'@'localhost';
GRANT EXECUTE ON PROCEDURE gear_service.party_right TO 'i4h_read'@'localhost','i4h_clone'@'localhost';
GRANT EXECUTE ON FUNCTION gear_frame.fn_ram_module_count TO 'i4h_read'@'localhost';
GRANT EXECUTE ON FUNCTION gear_frame.fn_ram_slot_remaining TO 'i4h_read'@'localhost';
GRANT EXECUTE ON FUNCTION gear_frame.fn_line_total TO 'i4h_read'@'localhost';
GRANT SELECT ON gear_calling_dev.build_items TO 'i4h_read'@'localhost','i4h_clone'@'localhost';
GRANT SELECT ON gear_calling_dev.build_versions TO 'i4h_read'@'localhost','i4h_clone'@'localhost';
GRANT SELECT ON gear_calling_dev.skus TO 'i4h_read'@'localhost','i4h_clone'@'localhost';
GRANT SELECT ON gear_calling_dev.products TO 'i4h_read'@'localhost','i4h_clone'@'localhost';
GRANT SELECT ON gear_calling_dev.pc_builds TO 'i4h_read'@'localhost';
GRANT SELECT ON gear_calling_dev.categories TO 'i4h_read'@'localhost';
GRANT SELECT ON gear_calling_dev.inventory TO 'i4h_read'@'localhost';

GRANT SELECT(version_id,token_hash,revoked_at) ON gear_calling_dev.build_shares TO 'i4h_clone'@'localhost';
GRANT INSERT(owner_id,title) ON gear_calling_dev.pc_builds TO 'i4h_clone'@'localhost';
GRANT INSERT(build_id,version_no) ON gear_calling_dev.build_versions TO 'i4h_clone'@'localhost';
GRANT INSERT(version_id,sku_id,quantity,ref_price) ON gear_calling_dev.build_items TO 'i4h_clone'@'localhost';
GRANT INSERT(actor_id,action_code,resource_key,after_data) ON gear_calling_dev.audit_events TO 'i4h_clone'@'localhost';
GRANT SELECT,INSERT,UPDATE(result_id) ON gear_write.create_requests TO 'i4h_clone'@'localhost';
DELIMITER $$

CREATE DEFINER='i4h_read'@'localhost' PROCEDURE inspect_build(
 p_session VARBINARY(128),p_bid BIGINT UNSIGNED,p_vid BIGINT UNSIGNED,p_lines JSON)
READS SQL DATA SQL SECURITY DEFINER
BEGIN

 IF @@session.autocommit<>1 THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='AUTOCOMMIT_REQUIRED'; END IF;
 SET TRANSACTION ISOLATION LEVEL REPEATABLE READ;
 tx: BEGIN
 DECLARE user_h,bid_h,vid_h BIGINT UNSIGNED;
 DECLARE expiry_h DATETIME(6);
 DECLARE ok_h,n_h INT;
 DECLARE one_h JSON;
 DECLARE EXIT HANDLER FOR SQLEXCEPTION BEGIN ROLLBACK; RESIGNAL; END;
 START TRANSACTION;
 CALL gear_service.party_actor(p_session,user_h,expiry_h);
 IF user_h IS NULL THEN ROLLBACK; SELECT 'DENIED'; LEAVE tx; END IF;
 CALL gear_service.party_right(user_h,'build.own',ok_h);
 IF COALESCE(ok_h,0)<>1 THEN ROLLBACK; SELECT 'DENIED'; LEAVE tx; END IF;

 IF p_bid IS NOT NULL THEN
  IF p_lines IS NOT NULL THEN ROLLBACK; SELECT 'INVALID'; LEAVE tx; END IF;
  SELECT b.id,v.id INTO bid_h,vid_h FROM gear_calling_dev.pc_builds b
  JOIN gear_calling_dev.build_versions v ON v.build_id=b.id
  WHERE b.id=p_bid AND b.owner_id=user_h AND (p_vid IS NULL OR v.id=p_vid)
  ORDER BY v.version_no DESC LIMIT 1;
  IF vid_h IS NULL THEN ROLLBACK; SELECT 'DENIED'; LEAVE tx; END IF;

 IF expiry_h IS NULL OR expiry_h<=TIMESTAMPADD(SECOND,TIMESTAMPDIFF(SECOND,NOW(),UTC_TIMESTAMP()),SYSDATE(6))
 THEN ROLLBACK; SELECT 'DENIED'; LEAVE tx; END IF;

  SELECT b.id,b.title,v.id,v.version_no,v.saved_at FROM gear_calling_dev.pc_builds b
   JOIN gear_calling_dev.build_versions v ON v.build_id=b.id WHERE b.id=bid_h AND v.id=vid_h;
  SELECT sku_id,quantity,ref_price FROM gear_calling_dev.build_items WHERE version_id=vid_h ORDER BY sku_id;
  COMMIT; LEAVE tx;
 END IF;
 IF p_vid IS NOT NULL OR p_lines IS NULL OR JSON_TYPE(p_lines)<>'ARRAY' OR JSON_LENGTH(p_lines) NOT BETWEEN 1 AND 64
 THEN ROLLBACK; SELECT 'INVALID'; LEAVE tx; END IF;
 SET n_h=0;
 WHILE n_h<JSON_LENGTH(p_lines) DO
  SET one_h=JSON_EXTRACT(p_lines,CONCAT('$[',n_h,']'));
  IF JSON_TYPE(one_h)<>'OBJECT' OR NOT JSON_CONTAINS_PATH(one_h,'all','$.sku','$.qty')
  OR JSON_TYPE(JSON_EXTRACT(one_h,'$.sku'))<>'INTEGER' OR JSON_TYPE(JSON_EXTRACT(one_h,'$.qty'))<>'INTEGER'
  OR JSON_UNQUOTE(JSON_EXTRACT(one_h,'$.sku')) NOT REGEXP '^[1-9][0-9]{0,17}$' OR JSON_UNQUOTE(JSON_EXTRACT(one_h,'$.qty')) NOT REGEXP '^[1-9][0-9]{0,5}$'
  THEN ROLLBACK; SELECT 'INVALID_ITEM'; LEAVE tx; END IF;
  SET n_h=n_h+1;
 END WHILE;
 SELECT COUNT(DISTINCT j.sku_id) INTO n_h FROM JSON_TABLE(p_lines,'$[*]' COLUMNS(sku_id BIGINT UNSIGNED PATH '$.sku')) j
 JOIN gear_calling_dev.skus s ON s.id=j.sku_id JOIN gear_calling_dev.products p ON p.id=s.product_id
 WHERE s.status='LIVE' AND p.kind='GEAR';
 IF n_h<>JSON_LENGTH(p_lines) THEN ROLLBACK; SELECT 'UNAVAILABLE'; LEAVE tx; END IF;

 IF expiry_h IS NULL OR expiry_h<=TIMESTAMPADD(SECOND,TIMESTAMPDIFF(SECOND,NOW(),UTC_TIMESTAMP()),SYSDATE(6))
 THEN ROLLBACK; SELECT 'DENIED'; LEAVE tx; END IF;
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
  FROM JSON_TABLE(p_lines,'$[*]' COLUMNS(sku_id BIGINT UNSIGNED PATH '$.sku',quantity INT PATH '$.qty')) i JOIN gear_calling_dev.skus s ON s.id=i.sku_id
  JOIN gear_calling_dev.products p ON p.id=s.product_id JOIN gear_calling_dev.categories c ON c.id=p.category_id
  LEFT JOIN gear_calling_dev.inventory inv ON inv.sku_id=i.sku_id
  
 ), stats AS (
  SELECT COUNT(*) checks_h,COALESCE(SUM(IF(grp='cpu',qty,0)),0) cpus,COALESCE(SUM(IF(grp='motherboard',qty,0)),0) boards,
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
 SELECT CASE WHEN checks_h<>JSON_LENGTH(p_lines) THEN 'UNAVAILABLE'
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
     FROM items WHERE grp='case') supported FROM flags f) verdicts;

 COMMIT;
 END tx;
END$$

CREATE DEFINER='i4h_clone'@'localhost' PROCEDURE clone_draft(
 p_session VARBINARY(128),p_token VARBINARY(128),p_key VARBINARY(128))
MODIFIES SQL DATA SQL SECURITY DEFINER
BEGIN
 DECLARE source_h,previous_h BIGINT UNSIGNED;
 DECLARE digest_h,prior_h BINARY(32);

 IF @@session.autocommit<>1 THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='AUTOCOMMIT_REQUIRED'; END IF;
 SET TRANSACTION ISOLATION LEVEL REPEATABLE READ;
 tx: BEGIN
 DECLARE user_h,bid_h,vid_h BIGINT UNSIGNED;
 DECLARE expiry_h DATETIME(6);
 DECLARE ok_h,n_h INT;
 DECLARE one_h JSON;
 DECLARE EXIT HANDLER FOR SQLEXCEPTION BEGIN ROLLBACK; RESIGNAL; END;
 START TRANSACTION;
 CALL gear_service.party_actor(p_session,user_h,expiry_h);
 IF user_h IS NULL THEN ROLLBACK; SELECT 'DENIED'; LEAVE tx; END IF;
 CALL gear_service.party_right(user_h,'build.own',ok_h);
 IF COALESCE(ok_h,0)<>1 THEN ROLLBACK; SELECT 'DENIED'; LEAVE tx; END IF;

 IF COALESCE(OCTET_LENGTH(p_token),0)<>32 OR COALESCE(OCTET_LENGTH(p_key),0) NOT BETWEEN 1 AND 96
 THEN ROLLBACK; SELECT 'INVALID'; LEAVE tx; END IF;
 SET digest_h=UNHEX(SHA2(p_token,256));
 SELECT version_id INTO source_h FROM gear_calling_dev.build_shares
 WHERE token_hash=digest_h AND revoked_at IS NULL FOR SHARE;
 IF source_h IS NULL THEN ROLLBACK; SELECT 'DENIED'; LEAVE tx; END IF;
 INSERT INTO gear_write.create_requests(actor_id,op,key_hash,payload_hash)
 VALUES(user_h,'clone_draft',UNHEX(SHA2(p_key,256)),digest_h) ON DUPLICATE KEY UPDATE result_id=result_id;
 SELECT payload_hash,result_id INTO prior_h,previous_h FROM gear_write.create_requests
 WHERE actor_id=user_h AND op='clone_draft' AND key_hash=UNHEX(SHA2(p_key,256)) FOR UPDATE;

 IF expiry_h IS NULL OR expiry_h<=TIMESTAMPADD(SECOND,TIMESTAMPDIFF(SECOND,NOW(),UTC_TIMESTAMP()),SYSDATE(6))
 THEN ROLLBACK; SELECT 'DENIED'; LEAVE tx; END IF;

 IF prior_h<>digest_h THEN ROLLBACK; SELECT 'REQUEST_CONFLICT'; LEAVE tx; END IF;
 IF previous_h IS NOT NULL THEN ROLLBACK; SELECT CONCAT('REPLAY/',previous_h); LEAVE tx; END IF;
 SELECT COUNT(*) INTO n_h FROM gear_calling_dev.build_items WHERE version_id=source_h;
 IF n_h NOT BETWEEN 1 AND 64 THEN ROLLBACK; SELECT 'UNAVAILABLE'; LEAVE tx; END IF;
 INSERT INTO gear_calling_dev.pc_builds(owner_id,title) VALUES(user_h,'Shared build copy');
 SET bid_h=LAST_INSERT_ID();
 INSERT INTO gear_calling_dev.build_versions(build_id,version_no) VALUES(bid_h,1);
 SET vid_h=LAST_INSERT_ID();
 INSERT INTO gear_calling_dev.build_items(version_id,sku_id,quantity,ref_price)
 SELECT vid_h,i.sku_id,i.quantity,s.unit_price FROM gear_calling_dev.build_items i
 JOIN gear_calling_dev.skus s ON s.id=i.sku_id JOIN gear_calling_dev.products p ON p.id=s.product_id
 WHERE i.version_id=source_h AND s.status='LIVE' AND p.kind='GEAR' AND s.unit_price IS NOT NULL;
 IF ROW_COUNT()<>n_h THEN ROLLBACK; SELECT 'UNAVAILABLE'; LEAVE tx; END IF;
 UPDATE gear_write.create_requests SET result_id=vid_h WHERE actor_id=user_h AND op='clone_draft' AND key_hash=UNHEX(SHA2(p_key,256));
 INSERT INTO gear_calling_dev.audit_events(actor_id,action_code,resource_key,after_data)
 VALUES(user_h,'BUILD_CLONE',CONCAT('versions/',vid_h),JSON_OBJECT('buildId',bid_h));

 IF expiry_h IS NULL OR expiry_h<=TIMESTAMPADD(SECOND,TIMESTAMPDIFF(SECOND,NOW(),UTC_TIMESTAMP()),SYSDATE(6))
 THEN ROLLBACK; SELECT 'DENIED'; LEAVE tx; END IF;

 COMMIT; SELECT CONCAT('CREATED/',vid_h);
 END tx;
END$$
DELIMITER ;
GRANT EXECUTE ON PROCEDURE gear_pc_lab.inspect_build TO 'i4h_read'@'localhost','i4h_read_api'@'%';
GRANT EXECUTE ON PROCEDURE gear_pc_lab.clone_draft TO 'i4h_clone'@'localhost','i4h_clone_api'@'%';
