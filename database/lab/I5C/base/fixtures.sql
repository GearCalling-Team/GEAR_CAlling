INSERT INTO accounts(id,email,display_name,status,email_verified_at)
 VALUES(1,'i2d@example.invalid','I2D','ACTIVE',UTC_TIMESTAMP(6));
INSERT INTO categories(id,slug,name) VALUES(1,'i2d','I2D');
INSERT INTO products(id,category_id,name,slug,kind) VALUES(1,1,'I2D','i2d-product','GEAR');
INSERT INTO skus(id,product_id,code,variant,specs,code_locked)
 VALUES(1,1,'I2D-A','Fixture',JSON_OBJECT(),0);
INSERT INTO inventory(sku_id,on_hand,version) VALUES(1,5,1);
