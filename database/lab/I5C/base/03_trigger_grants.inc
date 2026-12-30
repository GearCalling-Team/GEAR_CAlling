-- 17.9.4H isolated rehearsal only. Use the packaged launcher.
GRANT SELECT ON gear_calling_dev.order_lines TO 'c_owner'@'localhost';
GRANT SELECT ON gear_calling_dev.combo_parts TO 'c_owner'@'localhost';
GRANT SELECT,INSERT,UPDATE(returned_qty) ON gear_calling_dev.stock_sale_allocations TO 'c_owner'@'localhost';
GRANT SELECT,TRIGGER ON gear_calling_dev.stock_moves TO 'c_owner'@'localhost';
GRANT SELECT,UPDATE (on_hand,version) ON gear_calling_dev.inventory TO 'c_owner'@'localhost';
GRANT INSERT ON gear_calling_dev.audit_events TO 'c_owner'@'localhost';
GRANT TRIGGER ON gear_calling_dev.audit_events TO 'guard_owner'@'localhost';
GRANT SELECT,UPDATE(code,version,code_locked),TRIGGER ON gear_calling_dev.skus TO 'sku_owner'@'localhost';
GRANT SELECT ON ops005_lab.rename_permit TO 'sku_owner'@'localhost';
