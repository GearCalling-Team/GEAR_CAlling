SET NAMES utf8mb4;
USE gear_calling_dev;
START TRANSACTION;
INSERT INTO roles (code,label) VALUES ('ADMIN','Quản trị viên'),('STAFF','Nhân viên'),('MEMBER','Thành viên');
INSERT INTO permissions (code,label) VALUES
('shop.read', 'Xem hàng'),
('build.own', 'Quản lý cấu hình của mình'),
('cart.own', 'Quản lý giỏ cá nhân'),
('order.own', 'Mua và xem đơn cá nhân'),
('room.join', 'Vào phòng hợp lệ'),
('room.create', 'Tạo phòng'),
('room.play', 'Chơi trong phòng đã tham gia'),
('order.process', 'Xử lý đơn cửa hàng'),
('catalog.manage', 'Quản lý mặt hàng và giá'),
('inventory.receive', 'Nhập bổ sung kho'),
('iam.manage', 'Phân quyền'),
('reports.read', 'Xem báo cáo');
INSERT INTO role_permissions (role_id,permission_id)
SELECT r.id,p.id FROM roles r CROSS JOIN permissions p
WHERE r.code='ADMIN'
   OR (r.code='STAFF' AND p.code IN ('shop.read','order.process'))
   OR (r.code='MEMBER' AND p.code IN ('shop.read','build.own','cart.own','order.own','room.join','room.create','room.play'));
COMMIT;
INSERT INTO permissions(code,label) VALUES('inventory.adjust','Adjust stock'),('inventory.return','Return stock');
INSERT INTO role_permissions(role_id,permission_id)
 SELECT r.id,p.id FROM roles r JOIN permissions p ON p.code IN ('inventory.adjust','inventory.return') WHERE r.code='ADMIN';
