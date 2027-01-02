-- MySQL 8.0.46. Only run through the guarded BE-21B batch launcher.
-- Synthetic catalog. No DELETE, no grants, no permanent DDL.
USE gear_calling_dev;
SET NAMES utf8mb4;
CREATE TEMPORARY TABLE seed_guard (ok INT NOT NULL CHECK(ok=1));
CREATE TEMPORARY TABLE seed_items (
 code VARCHAR(32) PRIMARY KEY, category VARCHAR(100), brand VARCHAR(150), slug VARCHAR(100),
 title VARCHAR(180), variant VARCHAR(180), price DECIMAL(18,0), qty INT, state VARCHAR(12), specs JSON
);
INSERT INTO seed_items VALUES
('GC21-CPU-A','cpu','Aster Lab','aster-a6','Aster A6 6500','6 nhân',3290000,8,'LIVE','{"socket":"AM5","tdp_w":65,"has_igpu":true,"cores":6}'),
('GC21-CPU-B','cpu','Aster Lab','aster-b8','Aster B8 7800','8 nhân',5190000,4,'LIVE','{"socket":"AM5","tdp_w":105,"has_igpu":false,"cores":8}'),
('GC21-MB-A','motherboard','Vector Forge','vector-b650','Vector B650 Air','ATX',3190000,6,'LIVE','{"socket":"AM5","ram_type":"DDR5","ram_slots":4,"max_ram_gb":128,"form_factor":"ATX"}'),
('GC21-MB-B','motherboard','Vector Forge','vector-b550','Vector B550 Core','ATX',2190000,3,'LIVE','{"socket":"AM4","ram_type":"DDR4","ram_slots":4,"max_ram_gb":128,"form_factor":"ATX"}'),
('GC21-RAM-16','ram','Luma Bits','luma-ddr5','Luma Pulse DDR5','2 × 8 GB',1250000,12,'LIVE','{"ram_type":"DDR5","sticks_per_kit":2,"gb_per_stick":8,"speed_mt":5600}'),
('GC21-RAM-32','ram','Luma Bits','luma-ddr5','Luma Pulse DDR5','2 × 16 GB',2290000,7,'LIVE','{"ram_type":"DDR5","sticks_per_kit":2,"gb_per_stick":16,"speed_mt":6000}'),
('GC21-RAM-D4','ram','Luma Bits','luma-ddr4','Luma Flex DDR4','2 × 8 GB',850000,0,'LIVE','{"ram_type":"DDR4","sticks_per_kit":2,"gb_per_stick":8,"speed_mt":3200}'),
('GC21-SSD-1','ssd','Luma Bits','luma-nv4','Luma NV4','1 TB',1590000,10,'LIVE','{"capacity_gb":1000,"interface":"NVMe"}'),
('GC21-SSD-2','ssd','Luma Bits','luma-nv4','Luma NV4','2 TB',2890000,5,'LIVE','{"capacity_gb":2000,"interface":"NVMe"}'),
('GC21-GPU','gpu','Vector Forge','vector-g8','Vector G8','8 GB',7290000,3,'LIVE','{"tdp_w":180,"vram_gb":8,"length_mm":265}'),
('GC21-PSU','psu','Core Harbor','harbor-gold','Harbor Gold 750','750 W',1790000,6,'LIVE','{"wattage_w":750,"rating":"Gold"}'),
('GC21-CASE-B','case','Core Harbor','harbor-air','Harbor Air','Đen',1190000,5,'LIVE','{"color":"Black","supported_form_factors":["ATX","MATX","ITX"]}'),
('GC21-CASE-W','case','Core Harbor','harbor-air','Harbor Air','Trắng',1290000,0,'LIVE','{"color":"White","supported_form_factors":["ATX","MATX","ITX"]}'),
('GC21-KB','gaming-accessories','Orbit Input','orbit-k75','Orbit K75','75%',1290000,9,'LIVE','{"color":"Gray","layout":"75%"}'),
('GC21-MOUSE','gaming-accessories','Orbit Input','orbit-m1','Orbit M1','Không dây',690000,14,'LIVE','{"color":"Black","dpi":16000}'),
('GC21-HUB','technology-accessories','Orbit Input','orbit-hub','Orbit Hub 6','USB-C',590000,11,'LIVE','{"color":"Silver","ports":6}'),
('GC21-HIDDEN','gaming-accessories','Orbit Input','orbit-hidden','Orbit M2 Preview','Ẩn',750000,0,'HIDDEN','{}'),
('GC21-DRAFT','technology-accessories','Orbit Input','orbit-draft','Orbit Dock Preview','Nháp',NULL,0,'DRAFT','{}');

SET TRANSACTION ISOLATION LEVEL SERIALIZABLE;
START TRANSACTION;
INSERT INTO seed_guard SELECT @@global.read_only=1 AND @@global.super_read_only=0 AND
 (SELECT COUNT(*) FROM categories)=0 AND (SELECT COUNT(*) FROM brands)=0 AND
 (SELECT COUNT(*) FROM products)=0 AND (SELECT COUNT(*) FROM skus)=0 AND
 (SELECT COUNT(*) FROM inventory)=0 AND (SELECT COUNT(*) FROM stock_moves)=0 AND
 NOT EXISTS(SELECT 1 FROM accounts WHERE email='be21b@seed.invalid');
INSERT INTO accounts(email,display_name,status) VALUES('be21b@seed.invalid','BE21B synthetic import','LOCKED');
SET @actor=LAST_INSERT_ID();
INSERT INTO categories(slug,name) VALUES ('cpu','Bộ vi xử lý'),('motherboard','Bo mạch chủ'),('ram','Bộ nhớ RAM'),
 ('ssd','Ổ cứng SSD'),('gpu','Card đồ họa'),('psu','Nguồn máy tính'),('case','Vỏ máy tính'),
 ('gaming-accessories','Phụ kiện gaming'),('technology-accessories','Phụ kiện công nghệ');
INSERT INTO brands(name) SELECT DISTINCT brand FROM seed_items ORDER BY brand;
INSERT INTO products(category_id,brand_id,name,slug,kind,description)
 SELECT DISTINCT c.id,b.id,t.title,CONCAT('gc21-',t.slug),'GEAR','Dữ liệu kiểm thử BE-21B. Giá và thông số mô phỏng.'
 FROM seed_items t JOIN categories c ON c.slug=t.category JOIN brands b ON b.name=t.brand ORDER BY t.title;
INSERT INTO skus(product_id,code,variant,specs,unit_price,status,approved_by,approved_at)
 SELECT p.id,t.code,t.variant,t.specs,t.price,t.state,IF(t.state='LIVE',@actor,NULL),IF(t.state='LIVE',UTC_TIMESTAMP(6),NULL)
 FROM seed_items t JOIN products p ON p.slug=CONCAT('gc21-',t.slug) ORDER BY t.code;
INSERT INTO inventory(sku_id) SELECT id FROM skus WHERE status='LIVE';
INSERT INTO stock_moves(sku_id,actor_id,kind,before_qty,delta,after_qty,reason,request_key,source_code,document_ref,document_line,receipt_version_after)
 SELECT s.id,@actor,'RECEIPT',0,t.qty,t.qty,'BE21B opening balance',CONCAT('BE21B-',s.code),'BE21B','GC21-001',s.code,2
 FROM skus s JOIN seed_items t ON t.code=s.code WHERE s.status='LIVE' AND t.qty>0;
UPDATE inventory i JOIN stock_moves m ON m.sku_id=i.sku_id
 SET i.on_hand=m.after_qty,i.version=m.receipt_version_after WHERE m.actor_id=@actor AND i.version=1 AND i.on_hand=0;
INSERT INTO audit_events(actor_id,action_code,resource_key,before_data,after_data)
 SELECT @actor,'STOCK_RECEIVE',CONCAT('stock_moves/',id),JSON_OBJECT('onHand',0,'version',1),
 JSON_OBJECT('onHand',after_qty,'version',2,'sku',sku_id,'quantity',delta) FROM stock_moves WHERE actor_id=@actor;
INSERT INTO audit_events(actor_id,action_code,resource_key,after_data)
 VALUES(@actor,'BE21B_IMPORT','seed/BE21B',JSON_OBJECT('synthetic',TRUE,'products',15,'skus',18));
INSERT INTO seed_guard SELECT (SELECT COUNT(*) FROM categories)=9 AND (SELECT COUNT(*) FROM brands)=5
 AND (SELECT COUNT(*) FROM products)=15 AND (SELECT COUNT(*) FROM skus)=18
 AND (SELECT COUNT(DISTINCT product_id) FROM skus WHERE status='LIVE' AND unit_price IS NOT NULL)=13
 AND (SELECT COUNT(*) FROM inventory)=16 AND (SELECT COUNT(*) FROM stock_moves)=14
 AND (SELECT COUNT(*) FROM audit_events WHERE actor_id=@actor)=15
 AND (SELECT COUNT(*) FROM seed_items t JOIN skus s ON s.code=t.code LEFT JOIN inventory i ON i.sku_id=s.id
 WHERE s.status=t.state AND s.unit_price<=>t.price AND IF(t.state='LIVE',i.on_hand=t.qty,i.sku_id IS NULL))=18;
-- The launcher appends COMMIT only after this guard. Disconnect rolls back on failure.
