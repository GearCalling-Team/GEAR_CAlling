-- Temporary I.4K read model, no grants on base tables for the service login.
CREATE USER 'i4k_owner'@'localhost' ACCOUNT LOCK;
GRANT SELECT(id,slug,name) ON gear_calling_dev.categories TO 'i4k_owner'@'localhost';
GRANT SELECT(id,category_id,kind) ON gear_calling_dev.products TO 'i4k_owner'@'localhost';
GRANT SELECT(product_id,status,unit_price,approved_at,approved_by) ON gear_calling_dev.skus TO 'i4k_owner'@'localhost';
CREATE ALGORITHM=UNDEFINED DEFINER='i4k_owner'@'localhost' SQL SECURITY DEFINER VIEW gear_read_lab.public_categories AS
SELECT c.id,c.slug,c.name,MAX(p.kind='GEAR') AS in_shop,MAX(p.kind IN ('FOOD','COMBO')) AS in_food
FROM gear_calling_dev.categories c JOIN gear_calling_dev.products p ON p.category_id=c.id
JOIN gear_calling_dev.skus s ON s.product_id=p.id
WHERE p.kind IN ('GEAR','FOOD','COMBO') AND s.status='LIVE' AND s.unit_price IS NOT NULL
 AND s.approved_at IS NOT NULL AND s.approved_by IS NOT NULL
GROUP BY c.id,c.slug,c.name;
GRANT SELECT ON gear_read_lab.public_categories TO 'i4k_api'@'%';
