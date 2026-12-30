START TRANSACTION;
INSERT INTO categories(slug,name) VALUES
 ('i4k-a','Same'),('i4k-b','Same'),('i4k-combo','Combo'),('i4k-mix','Mix'),
 ('i4k-empty','Empty'),('i4k-draft','Draft'),('i4k-hidden','Hidden'),('i4k-rental','Rental');
INSERT INTO products(category_id,name,slug,kind)
 SELECT id,name,slug,CASE slug WHEN 'i4k-b' THEN 'FOOD' WHEN 'i4k-combo' THEN 'COMBO'
 WHEN 'i4k-rental' THEN 'RENTAL' ELSE 'GEAR' END
 FROM categories WHERE slug LIKE 'i4k-%' AND slug<>'i4k-empty';
INSERT INTO products(category_id,name,slug,kind)
 SELECT id,'Mix food','i4k-food','FOOD' FROM categories WHERE slug='i4k-mix';
INSERT INTO skus(product_id,code,variant,specs,unit_price,status,approved_by,approved_at,code_locked)
 SELECT id,UPPER(slug),'LAB',JSON_OBJECT(),10000,
 IF(slug='i4k-hidden','HIDDEN','LIVE'),@approver,UTC_TIMESTAMP(6),1
 FROM products WHERE slug LIKE 'i4k-%' AND slug<>'i4k-draft';
INSERT INTO skus(product_id,code,variant,specs) SELECT id,'I4K-DRAFT','LAB',JSON_OBJECT() FROM products WHERE slug='i4k-draft';
INSERT INTO skus(product_id,code,variant,specs,unit_price,status,approved_by,approved_at,code_locked)
 SELECT id,'I4K-SECOND','Second',JSON_OBJECT(),12000,'LIVE',@approver,UTC_TIMESTAMP(6),1 FROM products WHERE slug='i4k-a';
SELECT COUNT(*) FROM categories WHERE slug LIKE 'i4k-%';
SELECT COUNT(*) FROM skus WHERE code LIKE 'I4K-%';
SELECT slug,in_shop,in_food FROM gear_read_lab.public_categories WHERE slug LIKE 'i4k-%' ORDER BY slug;
SELECT COUNT(*) FROM gear_read_lab.public_categories WHERE name='Same' AND slug LIKE 'i4k-%';
UPDATE skus SET status='HIDDEN' WHERE code='I4K-A';
SELECT COUNT(*) FROM gear_read_lab.public_categories WHERE slug='i4k-a';
UPDATE skus SET status='HIDDEN' WHERE code='I4K-SECOND';
SELECT COUNT(*) FROM gear_read_lab.public_categories WHERE slug='i4k-a';
ROLLBACK;
