-- Inside cart_set_line, after locking and updating the personal cart, before commit.
IF v_qty>0 AND EXISTS(
 SELECT 1 FROM (
   SELECT IF(p.kind='COMBO',cp.part_id,l.sku_id) part,
     SUM(CAST(l.quantity AS DECIMAL(30,0))*IF(p.kind='COMBO',cp.quantity,1)) required_qty
   FROM gear_calling_dev.cart_lines l JOIN gear_calling_dev.skus s ON s.id=l.sku_id
   JOIN gear_calling_dev.products p ON p.id=s.product_id
   LEFT JOIN gear_calling_dev.combo_parts cp ON p.kind='COMBO' AND cp.combo_id=l.sku_id
   WHERE l.cart_id=v_cart AND p.kind IN ('FOOD','COMBO')
   GROUP BY part
 ) demand LEFT JOIN gear_calling_dev.skus k ON k.id=demand.part
 LEFT JOIN gear_calling_dev.products q ON q.id=k.product_id
 LEFT JOIN gear_calling_dev.inventory t ON t.sku_id=k.id
 WHERE demand.part IS NULL OR q.kind<>'FOOD' OR k.status<>'LIVE' OR k.unit_price IS NULL
 OR t.on_hand IS NULL OR demand.required_qty>t.on_hand
) THEN ROLLBACK; SELECT 'SHORT'; LEAVE edit_tx; END IF;
