USE gear_frame;
DELIMITER $$
-- SP02. Core and system checks. This result must not authorize a sale.
CREATE PROCEDURE sp_validate_build_data(IN p_version BIGINT UNSIGNED)
READS SQL DATA SQL SECURITY INVOKER
BEGIN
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
  WHERE i.version_id=p_version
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
 SELECT CASE WHEN NOT EXISTS(SELECT 1 FROM gear_calling_dev.build_versions WHERE id=p_version) THEN 'NO_DATA'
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
END$$

-- SP03. Resolve the owner from a live session within the same statement.
CREATE PROCEDURE sp_get_build_details(IN p_version BIGINT UNSIGNED,IN p_session VARBINARY(128))
READS SQL DATA SQL SECURITY INVOKER
BEGIN
 WITH allowed_version AS (
  SELECT v.id,v.version_no,b.title FROM gear_calling_dev.build_versions v
  JOIN gear_calling_dev.pc_builds b ON b.id=v.build_id
  JOIN gear_calling_dev.accounts a ON a.id=b.owner_id
  JOIN gear_calling_dev.sessions s ON s.account_id=a.id
  WHERE v.id=p_version AND OCTET_LENGTH(p_session)=32 AND s.token_hash=UNHEX(SHA2(p_session,256))
    AND a.status='ACTIVE' AND a.email_verified_at IS NOT NULL AND s.revoked_at IS NULL
    AND s.created_at<=UTC_TIMESTAMP(6) AND s.expires_at>UTC_TIMESTAMP(6)
 )
 SELECT IF(v.id IS NULL,'DENIED','OWN') decision,v.id,v.version_no,v.title,i.sku_id,k.code,i.quantity,i.ref_price,k.unit_price,k.status
 FROM (SELECT 1 AS n) anchor_row LEFT JOIN allowed_version v ON TRUE
 LEFT JOIN gear_calling_dev.build_items i ON i.version_id=v.id
 LEFT JOIN gear_calling_dev.skus k ON k.id=i.sku_id ORDER BY i.sku_id;
END$$
DELIMITER ;
