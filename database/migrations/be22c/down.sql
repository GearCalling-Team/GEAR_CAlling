-- Only for the same isolated rehearsal after a complete up.sql. Stop on error.
USE gear_service;
CREATE TEMPORARY TABLE be22c_guard(ok INT NOT NULL CHECK(ok=1));
INSERT INTO be22c_guard SELECT COUNT(*)=3 FROM information_schema.routines
 WHERE routine_schema='gear_service' AND routine_type='PROCEDURE'
 AND routine_name IN ('be22c_me','be22c_cart','be22c_quantity') AND definer='gc_be22c_owner@localhost';
DROP PROCEDURE gear_service.be22c_quantity;
DROP PROCEDURE gear_service.be22c_cart;
DROP PROCEDURE gear_service.be22c_me;
DROP USER 'gc_be22c_owner'@'localhost';
DROP TEMPORARY TABLE be22c_guard;
