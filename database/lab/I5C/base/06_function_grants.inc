CREATE USER 's_builder_owner'@'localhost' ACCOUNT LOCK;
GRANT EXECUTE ON FUNCTION gear_frame.fn_line_total TO 's_builder_owner'@'localhost';
GRANT EXECUTE ON FUNCTION gear_frame.fn_ram_slot_remaining TO 's_builder_owner'@'localhost';
GRANT EXECUTE ON FUNCTION gear_frame.fn_ram_module_count TO 's_builder_owner'@'localhost';
