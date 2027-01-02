-- After reverting the test login to v1. No DROP on the original routine.
USE gear_service;
CREATE TEMPORARY TABLE be22i_guard(ok INT NOT NULL CHECK(ok=1));
INSERT INTO be22i_guard SELECT COUNT(*)=1 FROM information_schema.routines
 WHERE routine_schema='gear_service' AND routine_name='cart_set_line_v2'
 AND routine_type='PROCEDURE' AND definer='gc_cart_v2_owner@localhost';
INSERT INTO be22i_guard SELECT COUNT(*)=0 FROM mysql.procs_priv
 WHERE Db='gear_service' AND Routine_name='cart_set_line_v2'
 AND NOT (User='gc_cart_v2_owner' AND Host='localhost') AND CONCAT(User,'@',Host)<>CURRENT_USER();
DROP PROCEDURE gear_service.cart_set_line_v2;
DROP USER 'gc_cart_v2_owner'@'localhost';
DROP TEMPORARY TABLE be22i_guard;
