-- Prepared statements. Each block is a separate query on the i4_shop_api connection.
-- Shop categories only.
SELECT DISTINCT category_id, category_slug, category_name
FROM gear_read_lab.shop_live ORDER BY category_name, category_id;

-- Bind search, categoryId, brandId, minPrice, maxPrice, inStock and sort.
-- Bind LIMIT and OFFSET as integers after validation. Empty pages keep the total.
WITH args AS (
 SELECT CAST(? AS CHAR CHARACTER SET utf8mb4) COLLATE utf8mb4_0900_ai_ci AS term,
 CAST(? AS UNSIGNED) cat, CAST(? AS UNSIGNED) brand,
 CAST(? AS DECIMAL(18,0)) lo, CAST(? AS DECIMAL(18,0)) hi,
 CAST(? AS UNSIGNED) stock_filter, CAST(? AS CHAR) ordering
), filtered AS (
 SELECT v.* FROM gear_read_lab.shop_live v CROSS JOIN args a
 WHERE (a.term IS NULL OR LOCATE(a.term,v.product_name)>0)
 AND (a.cat IS NULL OR v.category_id=a.cat) AND (a.brand IS NULL OR v.brand_id=a.brand)
 AND (a.lo IS NULL OR v.unit_price>=a.lo) AND (a.hi IS NULL OR v.unit_price<=a.hi)
 AND (a.stock_filter IS NULL OR v.available=a.stock_filter)
), grouped AS (
 SELECT product_id,MIN(product_name) product_name,MIN(unit_price) lowest FROM filtered GROUP BY product_id
), ranked AS (
 SELECT g.product_id,ROW_NUMBER() OVER (ORDER BY
 CASE WHEN a.ordering='PRICE_ASC' THEN g.lowest END ASC,
 CASE WHEN a.ordering='PRICE_DESC' THEN g.lowest END DESC,
 CASE WHEN a.ordering='NAME_ASC' THEN g.product_name END ASC,g.product_id DESC) AS pos
 FROM grouped g CROSS JOIN args a
), paged AS (SELECT * FROM ranked ORDER BY pos LIMIT ? OFFSET ?)
SELECT totals.total_count,p.pos,f.* FROM (SELECT COUNT(*) AS total_count FROM grouped) totals
LEFT JOIN paged p ON TRUE LEFT JOIN filtered f ON f.product_id=p.product_id ORDER BY p.pos,f.sku_id;

-- Product detail by ID. Product fields repeat. Use a separate count for out-of-range nested pages.
SELECT * FROM gear_read_lab.shop_live WHERE product_id=? ORDER BY sku_id LIMIT ? OFFSET ?;
SELECT COUNT(*) AS sku_count FROM gear_read_lab.shop_live WHERE product_id=?;
