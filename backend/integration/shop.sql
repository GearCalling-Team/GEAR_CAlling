INSERT INTO categories(id, slug, name) VALUES (1,'gear','Thiết bị');
INSERT INTO brands(id,name) VALUES (1,'Gear Test');
INSERT INTO accounts(id,email,display_name) VALUES (1,'review@example.invalid','Reviewer');
INSERT INTO products(id,category_id,brand_id,name,slug,kind)
 SELECT n,1,1,CONCAT('Shop SQL ',n),CONCAT('sql-',n),IF(n=11,'FOOD','GEAR')
 FROM (SELECT 1 n UNION ALL SELECT 2 UNION ALL SELECT 3 UNION ALL SELECT 4 UNION ALL SELECT 5
 UNION ALL SELECT 6 UNION ALL SELECT 7 UNION ALL SELECT 8 UNION ALL SELECT 9 UNION ALL SELECT 10
 UNION ALL SELECT 11 UNION ALL SELECT 12) x;
INSERT INTO skus(id,product_id,code,variant,specs,unit_price,status,approved_by,approved_at)
 SELECT id+100,id,CONCAT('DB-',id),'Standard',JSON_OBJECT('color','blue','private','never-return'),
 IF(id=10,9007199254740993,id*10000),IF(id=12,'HIDDEN','LIVE'),1,UTC_TIMESTAMP() FROM products;
INSERT INTO skus(id,product_id,code,variant,specs,unit_price,status,approved_by,approved_at) VALUES
 (201,1,'DB-201','Plus','{}',0,'LIVE',1,UTC_TIMESTAMP()),
 (202,1,'DB-202','Draft','{}',NULL,'DRAFT',NULL,NULL);
INSERT INTO inventory(sku_id,on_hand) SELECT id,IF(id=102,0,4) FROM skus;
