-- BE-13. Isolated server only. The public account sees neither raw specs nor stock counts.
USE gear_read_lab;
GRANT SELECT ON gear_calling_dev.combo_parts TO 'gear_view_owner'@'localhost';
CREATE DEFINER='gear_view_owner'@'localhost' SQL SECURITY DEFINER VIEW food_live AS
SELECT p.id product_id,p.name product_name,p.image_url,c.id category_id,c.slug category_slug,c.name category_name,
 b.id brand_id,b.name brand_name,s.id sku_id,s.code,s.variant,JSON_OBJECT() specs,s.unit_price,s.status,s.version sku_version,
 IF(p.kind='FOOD',COALESCE(i.on_hand,0)>0,COALESCE(r.available,0)) available
FROM gear_calling_dev.products p JOIN gear_calling_dev.categories c ON c.id=p.category_id
 JOIN gear_calling_dev.skus s ON s.product_id=p.id
 LEFT JOIN gear_calling_dev.brands b ON b.id=p.brand_id
 LEFT JOIN gear_calling_dev.inventory i ON i.sku_id=s.id
 LEFT JOIN (
   SELECT cp.combo_id, MIN(IF(q.kind='FOOD' AND k.status='LIVE' AND k.unit_price IS NOT NULL
     AND t.on_hand>=cp.quantity,1,0)) available
   FROM gear_calling_dev.combo_parts cp JOIN gear_calling_dev.skus k ON k.id=cp.part_id
   JOIN gear_calling_dev.products q ON q.id=k.product_id
   LEFT JOIN gear_calling_dev.inventory t ON t.sku_id=k.id GROUP BY cp.combo_id
 ) r ON r.combo_id=s.id
WHERE p.kind IN ('FOOD','COMBO') AND s.status='LIVE' AND s.unit_price IS NOT NULL;

GRANT SELECT,INSERT,DELETE ON gear_calling_dev.combo_parts TO 'catalog_owner'@'localhost';
GRANT SELECT ON gear_calling_dev.combo_parts TO 'cart_owner'@'localhost';
GRANT SELECT(sku_id,on_hand) ON gear_calling_dev.inventory TO 'cart_owner'@'localhost';
USE gear_service;
DELIMITER $$
-- Seed after the Shop tests to keep their data independent.
CREATE PROCEDURE seed_menu()
BEGIN
 INSERT INTO gear_calling_dev.categories(id,slug,name) VALUES(50,'food','Food');
 INSERT INTO gear_calling_dev.products(id,category_id,name,slug,kind)
 SELECT 500+n,50,CONCAT('Menu ',n),CONCAT('menu-',n),IF(n>=10,'COMBO','FOOD')
 FROM (SELECT 1 n UNION ALL SELECT 2 UNION ALL SELECT 3 UNION ALL SELECT 4 UNION ALL SELECT 5
 UNION ALL SELECT 6 UNION ALL SELECT 7 UNION ALL SELECT 8 UNION ALL SELECT 9 UNION ALL SELECT 10
 UNION ALL SELECT 11 UNION ALL SELECT 12) f;
 INSERT INTO gear_calling_dev.skus(id,product_id,code,variant,specs,unit_price,status,approved_by,approved_at)
 SELECT id+100,id,CONCAT('MEAL-',id),'Serving','{}',IF(id=511,NULL,IF(id>=510,75000,35000)),
 IF(id=511,'DRAFT',IF(id=509,'HIDDEN','LIVE')),IF(id=511,NULL,1),IF(id=511,NULL,UTC_TIMESTAMP())
 FROM gear_calling_dev.products WHERE id BETWEEN 501 AND 512;
 INSERT INTO gear_calling_dev.inventory(sku_id,on_hand) SELECT id,IF(id=603,0,3)
 FROM gear_calling_dev.skus WHERE id BETWEEN 601 AND 609;
 INSERT INTO gear_calling_dev.combo_parts(combo_id,part_id,quantity) VALUES(610,601,2),(610,602,1),(612,603,1);
END$$
DELIMITER ;
