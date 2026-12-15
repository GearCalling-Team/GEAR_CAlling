-- GEAR_CAlling / 05 / 0.1 / 2026-12-15. MySQL 8.0.46. Fresh schema only.
-- Do not run over an existing installation. No PC_PICKER data is included.
SET NAMES utf8mb4;
SET time_zone='+00:00';
CREATE DATABASE IF NOT EXISTS gear_calling_dev CHARACTER SET utf8mb4 COLLATE utf8mb4_0900_ai_ci;
USE gear_calling_dev;

-- accounts / P0 / Tài khoản đã đăng ký. Không tạo dòng cho Guest.
CREATE TABLE `accounts` (
  `id` BIGINT UNSIGNED NOT NULL AUTO_INCREMENT COMMENT 'Khóa nội bộ tự tăng.',
  `email` VARCHAR(254) NOT NULL COMMENT 'Email đăng nhập duy nhất, chuẩn hóa trước khi lưu.',
  `display_name` VARCHAR(100) NOT NULL COMMENT 'Tên hiển thị.',
  `password_hash` VARCHAR(255) NOT NULL COMMENT 'Chuỗi băm do dịch vụ xác thực tạo. Không nhập từ CSV cũ.',
  `avatar_url` VARCHAR(500) NULL COMMENT 'Đường dẫn ảnh đại diện.',
  `status` ENUM('ACTIVE','LOCKED') NOT NULL DEFAULT 'ACTIVE' COMMENT 'Trạng thái truy cập.',
  `created_at` DATETIME(6) NOT NULL DEFAULT CURRENT_TIMESTAMP(6) COMMENT 'Thời điểm đăng ký theo UTC.',
  PRIMARY KEY (`id`),
  UNIQUE KEY `uq_accounts_1` (`email`),
  CONSTRAINT `ck_accounts_1` CHECK (CHAR_LENGTH(TRIM(email)) > 0)
) ENGINE=InnoDB;

-- roles / P0 / Vai trò hệ thống. Không tạo vai trò HOST tại đây.
CREATE TABLE `roles` (
  `id` BIGINT UNSIGNED NOT NULL AUTO_INCREMENT COMMENT 'Khóa nội bộ tự tăng.',
  `code` VARCHAR(32) NOT NULL COMMENT 'Mã MEMBER, STAFF hoặc ADMIN.',
  `label` VARCHAR(100) NOT NULL COMMENT 'Nhãn hiển thị.',
  PRIMARY KEY (`id`),
  UNIQUE KEY `uq_roles_1` (`code`)
) ENGINE=InnoDB;

-- permissions / P0 / Quyền thao tác theo chức năng.
CREATE TABLE `permissions` (
  `id` BIGINT UNSIGNED NOT NULL AUTO_INCREMENT COMMENT 'Khóa nội bộ tự tăng.',
  `code` VARCHAR(64) NOT NULL COMMENT 'Mã quyền dùng chung cho API và giao diện.',
  `label` VARCHAR(150) NOT NULL COMMENT 'Ý nghĩa quyền.',
  PRIMARY KEY (`id`),
  UNIQUE KEY `uq_permissions_1` (`code`)
) ENGINE=InnoDB;

-- role_permissions / P0 / Gán từng quyền cho từng vai trò.
CREATE TABLE `role_permissions` (
  `role_id` BIGINT UNSIGNED NOT NULL COMMENT 'Vai trò nhận quyền.',
  `permission_id` BIGINT UNSIGNED NOT NULL COMMENT 'Quyền được cấp.',
  PRIMARY KEY (`role_id`, `permission_id`),
  KEY `idx_role_permissions_1` (`permission_id`),
  CONSTRAINT `fk_role_permissions_1` FOREIGN KEY (`role_id`) REFERENCES `roles` (`id`),
  CONSTRAINT `fk_role_permissions_2` FOREIGN KEY (`permission_id`) REFERENCES `permissions` (`id`)
) ENGINE=InnoDB;

-- account_roles / P0 / Vai trò được cấp cho tài khoản.
CREATE TABLE `account_roles` (
  `account_id` BIGINT UNSIGNED NOT NULL COMMENT 'Tài khoản nhận quyền.',
  `role_id` BIGINT UNSIGNED NOT NULL COMMENT 'Vai trò được gán.',
  `granted_by` BIGINT UNSIGNED NULL COMMENT 'Người cấp. Để trống khi khởi tạo tự động.',
  `granted_at` DATETIME(6) NOT NULL DEFAULT CURRENT_TIMESTAMP(6) COMMENT 'Thời điểm cấp.',
  PRIMARY KEY (`account_id`, `role_id`),
  KEY `idx_account_roles_1` (`role_id`),
  KEY `idx_account_roles_2` (`granted_by`),
  CONSTRAINT `fk_account_roles_1` FOREIGN KEY (`account_id`) REFERENCES `accounts` (`id`),
  CONSTRAINT `fk_account_roles_2` FOREIGN KEY (`role_id`) REFERENCES `roles` (`id`),
  CONSTRAINT `fk_account_roles_3` FOREIGN KEY (`granted_by`) REFERENCES `accounts` (`id`)
) ENGINE=InnoDB;

-- account_permissions / P0 / Ngoại lệ cấp hoặc thu hồi quyền riêng cho nhân viên.
CREATE TABLE `account_permissions` (
  `account_id` BIGINT UNSIGNED NOT NULL COMMENT 'Nhân viên áp dụng ngoại lệ.',
  `permission_id` BIGINT UNSIGNED NOT NULL COMMENT 'Quyền cần điều chỉnh.',
  `effect` ENUM('ALLOW','DENY') NOT NULL COMMENT 'Cho phép hoặc chặn sau khi xét vai trò.',
  `actor_id` BIGINT UNSIGNED NOT NULL COMMENT 'Quản trị viên thực hiện.',
  `reason` VARCHAR(255) NOT NULL COMMENT 'Lý do điều chỉnh.',
  `changed_at` DATETIME(6) NOT NULL DEFAULT CURRENT_TIMESTAMP(6) COMMENT 'Thời điểm cập nhật.',
  PRIMARY KEY (`account_id`, `permission_id`),
  KEY `idx_account_permissions_1` (`permission_id`),
  KEY `idx_account_permissions_2` (`actor_id`),
  CONSTRAINT `fk_account_permissions_1` FOREIGN KEY (`account_id`) REFERENCES `accounts` (`id`),
  CONSTRAINT `fk_account_permissions_2` FOREIGN KEY (`permission_id`) REFERENCES `permissions` (`id`),
  CONSTRAINT `fk_account_permissions_3` FOREIGN KEY (`actor_id`) REFERENCES `accounts` (`id`),
  CONSTRAINT `ck_account_permissions_1` CHECK (actor_id <> account_id)
) ENGINE=InnoDB;

-- sessions / P0 / Phiên đăng nhập, không lưu token gốc.
CREATE TABLE `sessions` (
  `id` BIGINT UNSIGNED NOT NULL AUTO_INCREMENT COMMENT 'Khóa nội bộ tự tăng.',
  `account_id` BIGINT UNSIGNED NOT NULL COMMENT 'Chủ phiên.',
  `token_hash` BINARY(32) NOT NULL COMMENT 'Dấu băm 32 byte duy nhất.',
  `created_at` DATETIME(6) NOT NULL DEFAULT CURRENT_TIMESTAMP(6) COMMENT 'Bắt đầu phiên.',
  `expires_at` DATETIME(6) NOT NULL COMMENT 'Hạn sử dụng.',
  `revoked_at` DATETIME(6) NULL COMMENT 'Thời điểm đăng xuất hoặc thu hồi.',
  PRIMARY KEY (`id`),
  UNIQUE KEY `uq_sessions_1` (`token_hash`),
  KEY `idx_sessions_1` (`account_id`, `expires_at`),
  CONSTRAINT `fk_sessions_1` FOREIGN KEY (`account_id`) REFERENCES `accounts` (`id`),
  CONSTRAINT `ck_sessions_1` CHECK (expires_at > created_at)
) ENGINE=InnoDB;

-- categories / P0 / Nhóm sản phẩm và món, ghép theo slug đã duyệt.
CREATE TABLE `categories` (
  `id` BIGINT UNSIGNED NOT NULL AUTO_INCREMENT COMMENT 'Khóa nội bộ tự tăng.',
  `slug` VARCHAR(100) NOT NULL COMMENT 'Mã ổn định, không phụ thuộc ID cũ.',
  `name` VARCHAR(120) NOT NULL COMMENT 'Tên hiển thị.',
  PRIMARY KEY (`id`),
  UNIQUE KEY `uq_categories_1` (`slug`)
) ENGINE=InnoDB;

-- brands / P0 / Hãng thiết bị sau khi chuẩn hóa.
CREATE TABLE `brands` (
  `id` BIGINT UNSIGNED NOT NULL AUTO_INCREMENT COMMENT 'Khóa nội bộ tự tăng.',
  `name` VARCHAR(150) NOT NULL COMMENT 'Tên hãng duy nhất.',
  `logo_url` VARCHAR(700) NULL COMMENT 'URL logo đã kiểm tra.',
  PRIMARY KEY (`id`),
  UNIQUE KEY `uq_brands_1` (`name`)
) ENGINE=InnoDB;

-- products / P0 / Mẫu hàng, món hoặc gói thuê mô phỏng.
CREATE TABLE `products` (
  `id` BIGINT UNSIGNED NOT NULL AUTO_INCREMENT COMMENT 'Khóa nội bộ tự tăng.',
  `category_id` BIGINT UNSIGNED NOT NULL COMMENT 'Nhóm hiển thị.',
  `brand_id` BIGINT UNSIGNED NULL COMMENT 'Hãng của thiết bị. Có thể trống với món ăn.',
  `name` VARCHAR(255) NOT NULL COMMENT 'Tên mẫu sản phẩm.',
  `slug` VARCHAR(255) NOT NULL COMMENT 'Định danh trang chi tiết.',
  `kind` ENUM('GEAR','FOOD','COMBO','RENTAL') NOT NULL COMMENT 'Quy tắc tính tồn và giá.',
  `description` TEXT NULL COMMENT 'Mô tả.',
  `image_url` VARCHAR(700) NULL COMMENT 'Ảnh chính, có thể dùng ảnh dự phòng.',
  PRIMARY KEY (`id`),
  UNIQUE KEY `uq_products_1` (`slug`),
  KEY `idx_products_1` (`category_id`, `brand_id`),
  KEY `idx_products_2` (`name`),
  KEY `idx_products_3` (`brand_id`),
  CONSTRAINT `fk_products_1` FOREIGN KEY (`category_id`) REFERENCES `categories` (`id`),
  CONSTRAINT `fk_products_2` FOREIGN KEY (`brand_id`) REFERENCES `brands` (`id`)
) ENGINE=InnoDB;

-- skus / P0 / Biến thể có mã bán riêng và giá cửa hàng bằng VND.
CREATE TABLE `skus` (
  `id` BIGINT UNSIGNED NOT NULL AUTO_INCREMENT COMMENT 'Khóa nội bộ tự tăng.',
  `product_id` BIGINT UNSIGNED NOT NULL COMMENT 'Mẫu hàng gốc.',
  `code` VARCHAR(96) NOT NULL COMMENT 'Mã SKU duy nhất.',
  `variant` VARCHAR(180) NOT NULL COMMENT 'Tên biến thể hoặc đơn vị bán.',
  `specs` JSON NOT NULL COMMENT 'Thông số linh kiện hoặc thuộc tính món. Kiểm tra theo loại.',
  `unit_price` DECIMAL(18,0) NULL COMMENT 'Giá bán theo đồng. Chưa xác minh để trống.',
  `status` ENUM('DRAFT','LIVE','HIDDEN') NOT NULL DEFAULT 'DRAFT' COMMENT 'Chỉ LIVE được cân nhắc đặt.',
  `approved_by` BIGINT UNSIGNED NULL COMMENT 'Quản trị viên duyệt bán.',
  `approved_at` DATETIME(6) NULL COMMENT 'Thời điểm duyệt giá hiện hành.',
  `version` BIGINT UNSIGNED NOT NULL DEFAULT 1 COMMENT 'Phiên bản để phát hiện thay đổi giữa lúc duyệt.',
  PRIMARY KEY (`id`),
  UNIQUE KEY `uq_skus_1` (`code`),
  KEY `idx_skus_1` (`product_id`, `status`),
  KEY `idx_skus_2` (`status`, `unit_price`),
  KEY `idx_skus_3` (`approved_by`),
  CONSTRAINT `fk_skus_1` FOREIGN KEY (`product_id`) REFERENCES `products` (`id`),
  CONSTRAINT `fk_skus_2` FOREIGN KEY (`approved_by`) REFERENCES `accounts` (`id`),
  CONSTRAINT `ck_skus_1` CHECK (unit_price IS NULL OR unit_price >= 0),
  CONSTRAINT `ck_skus_2` CHECK (status <> 'LIVE' OR (unit_price IS NOT NULL AND approved_by IS NOT NULL AND approved_at IS NOT NULL))
) ENGINE=InnoDB;

-- source_map / P0 / Vùng đối chiếu mã sản phẩm nguồn trước khi công bố.
CREATE TABLE `source_map` (
  `source_name` VARCHAR(48) NOT NULL COMMENT 'Định danh nguồn, ví dụ PC_PICKER.',
  `external_id` VARCHAR(96) NOT NULL COMMENT 'ID tại nguồn, không phải SKU mới.',
  `sku_id` BIGINT UNSIGNED NULL COMMENT 'Chỉ liên kết sau khi so biến thể.',
  `raw_price` DECIMAL(19,4) NULL COMMENT 'Giá thô, không quy đổi tự động.',
  `currency` VARCHAR(3) NULL COMMENT 'Mã tiền tệ đã xác minh, để trống nếu chưa biết.',
  `state` ENUM('PENDING','MATCHED','REJECTED') NOT NULL DEFAULT 'PENDING' COMMENT 'Kết quả rà soát.',
  `reviewer_id` BIGINT UNSIGNED NULL COMMENT 'Người kiểm duyệt ánh xạ.',
  `reviewed_at` DATETIME(6) NULL COMMENT 'Lúc đối chiếu.',
  PRIMARY KEY (`source_name`, `external_id`),
  KEY `idx_source_map_1` (`sku_id`),
  KEY `idx_source_map_2` (`reviewer_id`),
  CONSTRAINT `fk_source_map_1` FOREIGN KEY (`sku_id`) REFERENCES `skus` (`id`),
  CONSTRAINT `fk_source_map_2` FOREIGN KEY (`reviewer_id`) REFERENCES `accounts` (`id`),
  CONSTRAINT `ck_source_map_1` CHECK (state <> 'MATCHED' OR (sku_id IS NOT NULL AND reviewer_id IS NOT NULL AND reviewed_at IS NOT NULL))
) ENGINE=InnoDB;

-- retailers / P0 / Nguồn giá tham khảo, không đại diện kho nội bộ.
CREATE TABLE `retailers` (
  `id` BIGINT UNSIGNED NOT NULL AUTO_INCREMENT COMMENT 'Khóa nội bộ tự tăng.',
  `name` VARCHAR(150) NOT NULL COMMENT 'Tên địa điểm bán.',
  `website_url` VARCHAR(700) NULL COMMENT 'Trang chủ theo nguồn.',
  PRIMARY KEY (`id`),
  UNIQUE KEY `uq_retailers_1` (`name`)
) ENGINE=InnoDB;

-- offers / P0 / Giá tham khảo theo nhà bán và thời điểm ghi nhận.
CREATE TABLE `offers` (
  `id` BIGINT UNSIGNED NOT NULL AUTO_INCREMENT COMMENT 'Khóa nội bộ tự tăng.',
  `sku_id` BIGINT UNSIGNED NOT NULL COMMENT 'Mã đã ghép chính xác.',
  `retailer_id` BIGINT UNSIGNED NOT NULL COMMENT 'Nhà bán cung cấp giá.',
  `amount` DECIMAL(19,4) NOT NULL COMMENT 'Giá nguyên bản.',
  `currency` VARCHAR(3) NULL COMMENT 'Tiền tệ chưa rõ thì không dùng để so giá.',
  `product_url` VARCHAR(1000) NULL COMMENT 'Đường dẫn sản phẩm cụ thể.',
  `observed_at` DATETIME(6) NOT NULL COMMENT 'Mốc lấy giá.',
  `verified_by` BIGINT UNSIGNED NULL COMMENT 'Người xác minh mặt hàng và tiền tệ.',
  PRIMARY KEY (`id`),
  UNIQUE KEY `uq_offers_1` (`sku_id`, `retailer_id`, `observed_at`),
  KEY `idx_offers_1` (`retailer_id`),
  KEY `idx_offers_2` (`verified_by`),
  CONSTRAINT `fk_offers_1` FOREIGN KEY (`sku_id`) REFERENCES `skus` (`id`),
  CONSTRAINT `fk_offers_2` FOREIGN KEY (`retailer_id`) REFERENCES `retailers` (`id`),
  CONSTRAINT `fk_offers_3` FOREIGN KEY (`verified_by`) REFERENCES `accounts` (`id`),
  CONSTRAINT `ck_offers_1` CHECK (amount >= 0),
  CONSTRAINT `ck_offers_2` CHECK (verified_by IS NULL OR currency IS NOT NULL)
) ENGINE=InnoDB;

-- pc_builds / P0 / Hồ sơ cấu hình, riêng tư theo mặc định.
CREATE TABLE `pc_builds` (
  `id` BIGINT UNSIGNED NOT NULL AUTO_INCREMENT COMMENT 'Khóa nội bộ tự tăng.',
  `owner_id` BIGINT UNSIGNED NOT NULL COMMENT 'Chủ cấu hình.',
  `title` VARCHAR(180) NOT NULL COMMENT 'Tên cấu hình.',
  `created_at` DATETIME(6) NOT NULL DEFAULT CURRENT_TIMESTAMP(6) COMMENT 'Lúc tạo.',
  PRIMARY KEY (`id`),
  KEY `idx_pc_builds_1` (`owner_id`, `created_at`),
  CONSTRAINT `fk_pc_builds_1` FOREIGN KEY (`owner_id`) REFERENCES `accounts` (`id`)
) ENGINE=InnoDB;

-- build_versions / P0 / Phiên bản lưu bất biến của cấu hình.
CREATE TABLE `build_versions` (
  `id` BIGINT UNSIGNED NOT NULL AUTO_INCREMENT COMMENT 'Khóa nội bộ tự tăng.',
  `build_id` BIGINT UNSIGNED NOT NULL COMMENT 'Cấu hình gốc.',
  `version_no` INT UNSIGNED NOT NULL COMMENT 'Thứ tự lưu.',
  `saved_at` DATETIME(6) NOT NULL DEFAULT CURRENT_TIMESTAMP(6) COMMENT 'Thời điểm lưu.',
  PRIMARY KEY (`id`),
  UNIQUE KEY `uq_build_versions_1` (`build_id`, `version_no`),
  CONSTRAINT `fk_build_versions_1` FOREIGN KEY (`build_id`) REFERENCES `pc_builds` (`id`),
  CONSTRAINT `ck_build_versions_1` CHECK (version_no > 0)
) ENGINE=InnoDB;

-- build_items / P0 / Dòng linh kiện thuộc đúng một phiên bản.
CREATE TABLE `build_items` (
  `version_id` BIGINT UNSIGNED NOT NULL COMMENT 'Phiên bản cấu hình.',
  `sku_id` BIGINT UNSIGNED NOT NULL COMMENT 'Linh kiện sử dụng.',
  `quantity` INT UNSIGNED NOT NULL COMMENT 'Số đơn vị, tính đủ số thanh trong bộ RAM.',
  `ref_price` DECIMAL(18,0) NULL COMMENT 'Giá tham khảo lúc lưu.',
  PRIMARY KEY (`version_id`, `sku_id`),
  KEY `idx_build_items_1` (`sku_id`),
  CONSTRAINT `fk_build_items_1` FOREIGN KEY (`version_id`) REFERENCES `build_versions` (`id`),
  CONSTRAINT `fk_build_items_2` FOREIGN KEY (`sku_id`) REFERENCES `skus` (`id`),
  CONSTRAINT `ck_build_items_1` CHECK (quantity > 0),
  CONSTRAINT `ck_build_items_2` CHECK (ref_price IS NULL OR ref_price >= 0)
) ENGINE=InnoDB;

-- build_shares / P1/P2 / Liên kết chỉ đọc, có thể thu hồi hoặc đăng cộng đồng.
CREATE TABLE `build_shares` (
  `id` BIGINT UNSIGNED NOT NULL AUTO_INCREMENT COMMENT 'Khóa nội bộ tự tăng.',
  `version_id` BIGINT UNSIGNED NOT NULL COMMENT 'Phiên bản được chọn.',
  `token_hash` BINARY(32) NOT NULL COMMENT 'Dấu băm liên kết.',
  `created_at` DATETIME(6) NOT NULL DEFAULT CURRENT_TIMESTAMP(6) COMMENT 'Lúc tạo liên kết.',
  `revoked_at` DATETIME(6) NULL COMMENT 'Lúc ngừng chia sẻ.',
  `listed` TINYINT UNSIGNED NOT NULL DEFAULT 0 COMMENT 'Hiện trên danh sách cộng đồng P2 khi bằng 1.',
  PRIMARY KEY (`id`),
  UNIQUE KEY `uq_build_shares_1` (`token_hash`),
  KEY `idx_build_shares_1` (`version_id`),
  CONSTRAINT `fk_build_shares_1` FOREIGN KEY (`version_id`) REFERENCES `build_versions` (`id`),
  CONSTRAINT `ck_build_shares_1` CHECK (listed IN (0,1)),
  CONSTRAINT `ck_build_shares_2` CHECK (revoked_at IS NULL OR listed = 0)
) ENGINE=InnoDB;

-- rooms / P0 / Phòng nhóm với hạn mức và chủ phòng.
CREATE TABLE `rooms` (
  `id` BIGINT UNSIGNED NOT NULL AUTO_INCREMENT COMMENT 'Khóa nội bộ tự tăng.',
  `host_id` BIGINT UNSIGNED NOT NULL COMMENT 'Tài khoản tạo phòng, phải là thành viên thứ nhất.',
  `name` VARCHAR(140) NOT NULL COMMENT 'Tên buổi chơi.',
  `starts_at` DATETIME(6) NOT NULL COMMENT 'Thời gian dự kiến theo UTC.',
  `budget` DECIMAL(18,0) NOT NULL COMMENT 'Trần chi tiêu VND.',
  `state` ENUM('OPEN','LOCKED','ORDERED','CANCELLED') NOT NULL DEFAULT 'OPEN' COMMENT 'Trạng thái phòng.',
  `version` BIGINT UNSIGNED NOT NULL DEFAULT 1 COMMENT 'Tăng sau mỗi thay đổi thành công.',
  `created_at` DATETIME(6) NOT NULL DEFAULT CURRENT_TIMESTAMP(6) COMMENT 'Lúc tạo phòng.',
  PRIMARY KEY (`id`),
  UNIQUE KEY `uq_rooms_1` (`id`, `host_id`),
  KEY `idx_rooms_1` (`host_id`, `state`),
  CONSTRAINT `fk_rooms_1` FOREIGN KEY (`host_id`) REFERENCES `accounts` (`id`),
  CONSTRAINT `ck_rooms_1` CHECK (budget > 0),
  CONSTRAINT `ck_rooms_2` CHECK (version > 0)
) ENGINE=InnoDB;

-- room_members / P0 / Một tư cách thành viên hiện hành cho mỗi cặp phòng và tài khoản.
CREATE TABLE `room_members` (
  `room_id` BIGINT UNSIGNED NOT NULL COMMENT 'Phòng tham gia.',
  `account_id` BIGINT UNSIGNED NOT NULL COMMENT 'Tài khoản tham gia.',
  `join_seq` INT UNSIGNED NOT NULL COMMENT 'Thứ tự chia tiền, bắt đầu từ 1.',
  `joined_at` DATETIME(6) NOT NULL DEFAULT CURRENT_TIMESTAMP(6) COMMENT 'Mốc tham gia.',
  PRIMARY KEY (`room_id`, `account_id`),
  UNIQUE KEY `uq_room_members_1` (`room_id`, `join_seq`),
  KEY `idx_room_members_1` (`account_id`),
  CONSTRAINT `fk_room_members_1` FOREIGN KEY (`room_id`) REFERENCES `rooms` (`id`),
  CONSTRAINT `fk_room_members_2` FOREIGN KEY (`account_id`) REFERENCES `accounts` (`id`),
  CONSTRAINT `ck_room_members_1` CHECK (join_seq > 0)
) ENGINE=InnoDB;

-- room_invites / P0 / Mã mời dùng chung cho QR và đường dẫn.
CREATE TABLE `room_invites` (
  `id` BIGINT UNSIGNED NOT NULL AUTO_INCREMENT COMMENT 'Khóa nội bộ tự tăng.',
  `room_id` BIGINT UNSIGNED NOT NULL COMMENT 'Phòng đích.',
  `token_hash` BINARY(32) NOT NULL COMMENT 'Dấu băm mã mời.',
  `created_at` DATETIME(6) NOT NULL DEFAULT CURRENT_TIMESTAMP(6) COMMENT 'Khi phát hành.',
  `expires_at` DATETIME(6) NULL COMMENT 'Hết hiệu lực theo thời hạn được duyệt.',
  `revoked_at` DATETIME(6) NULL COMMENT 'Thời điểm thu hồi.',
  PRIMARY KEY (`id`),
  UNIQUE KEY `uq_room_invites_1` (`token_hash`),
  KEY `idx_room_invites_1` (`room_id`),
  CONSTRAINT `fk_room_invites_1` FOREIGN KEY (`room_id`) REFERENCES `rooms` (`id`),
  CONSTRAINT `ck_room_invites_1` CHECK (expires_at IS NULL OR expires_at > created_at)
) ENGINE=InnoDB;

-- game_results / P1 / Chỉ lưu ván đã hoàn tất. Một mã ván cho một kết quả.
CREATE TABLE `game_results` (
  `id` BIGINT UNSIGNED NOT NULL AUTO_INCREMENT COMMENT 'Khóa nội bộ tự tăng.',
  `round_key` VARCHAR(64) NOT NULL COMMENT 'ID ván bất biến.',
  `room_id` BIGINT UNSIGNED NOT NULL COMMENT 'Phòng chơi.',
  `player_id` BIGINT UNSIGNED NOT NULL COMMENT 'Người chơi đã tham gia.',
  `moves` INT UNSIGNED NOT NULL COMMENT 'Số lượt thực hiện.',
  `duration_ms` INT UNSIGNED NOT NULL COMMENT 'Thời lượng mili giây.',
  `score` INT UNSIGNED NOT NULL COMMENT 'Điểm theo công thức của BRS.',
  `finished_at` DATETIME(6) NOT NULL COMMENT 'Thời điểm hoàn tất.',
  PRIMARY KEY (`id`),
  UNIQUE KEY `uq_game_results_1` (`round_key`),
  KEY `idx_game_results_1` (`room_id`, `score`, `duration_ms`),
  KEY `idx_game_results_2` (`player_id`),
  CONSTRAINT `fk_game_results_1` FOREIGN KEY (`room_id`) REFERENCES `rooms` (`id`),
  CONSTRAINT `fk_game_results_2` FOREIGN KEY (`player_id`) REFERENCES `accounts` (`id`),
  CONSTRAINT `ck_game_results_1` CHECK (moves > 0),
  CONSTRAINT `ck_game_results_2` CHECK (duration_ms > 0),
  CONSTRAINT `ck_game_results_3` CHECK (score = CASE WHEN moves >= 99 THEN 1 ELSE 100 - moves END)
) ENGINE=InnoDB;

-- combo_parts / P1 / Thành phần quy đổi theo phần ăn.
CREATE TABLE `combo_parts` (
  `combo_id` BIGINT UNSIGNED NOT NULL COMMENT 'SKU combo.',
  `part_id` BIGINT UNSIGNED NOT NULL COMMENT 'SKU món thành phần.',
  `quantity` INT UNSIGNED NOT NULL COMMENT 'Số phần cần cho một combo.',
  PRIMARY KEY (`combo_id`, `part_id`),
  KEY `idx_combo_parts_1` (`part_id`),
  CONSTRAINT `fk_combo_parts_1` FOREIGN KEY (`combo_id`) REFERENCES `skus` (`id`),
  CONSTRAINT `fk_combo_parts_2` FOREIGN KEY (`part_id`) REFERENCES `skus` (`id`),
  CONSTRAINT `ck_combo_parts_1` CHECK (quantity > 0),
  CONSTRAINT `ck_combo_parts_2` CHECK (combo_id <> part_id)
) ENGINE=InnoDB;

-- carts / P0 / Một giỏ cá nhân đang dùng hoặc giỏ của một phòng.
CREATE TABLE `carts` (
  `id` BIGINT UNSIGNED NOT NULL AUTO_INCREMENT COMMENT 'Khóa nội bộ tự tăng.',
  `account_id` BIGINT UNSIGNED NULL COMMENT 'Chủ giỏ cá nhân.',
  `room_id` BIGINT UNSIGNED NULL COMMENT 'Phòng sở hữu giỏ chung.',
  `version` BIGINT UNSIGNED NOT NULL DEFAULT 1 COMMENT 'Phiên bản nội dung giỏ.',
  PRIMARY KEY (`id`),
  UNIQUE KEY `uq_carts_1` (`account_id`),
  UNIQUE KEY `uq_carts_2` (`room_id`),
  CONSTRAINT `fk_carts_1` FOREIGN KEY (`account_id`) REFERENCES `accounts` (`id`),
  CONSTRAINT `fk_carts_2` FOREIGN KEY (`room_id`) REFERENCES `rooms` (`id`),
  CONSTRAINT `ck_carts_1` CHECK ((account_id IS NULL) <> (room_id IS NULL)),
  CONSTRAINT `ck_carts_2` CHECK (version > 0)
) ENGINE=InnoDB;

-- cart_lines / P0 / Giữ riêng lựa chọn của từng người theo SKU.
CREATE TABLE `cart_lines` (
  `id` BIGINT UNSIGNED NOT NULL AUTO_INCREMENT COMMENT 'Khóa nội bộ tự tăng.',
  `cart_id` BIGINT UNSIGNED NOT NULL COMMENT 'Giỏ đích.',
  `added_by` BIGINT UNSIGNED NOT NULL COMMENT 'Người tạo dòng.',
  `sku_id` BIGINT UNSIGNED NOT NULL COMMENT 'Biến thể chọn.',
  `quantity` INT UNSIGNED NOT NULL COMMENT 'Số lượng nguyên dương.',
  `seen_price` DECIMAL(18,0) NOT NULL COMMENT 'Giá khi thêm để phát hiện thay đổi.',
  PRIMARY KEY (`id`),
  UNIQUE KEY `uq_cart_lines_1` (`cart_id`, `added_by`, `sku_id`),
  KEY `idx_cart_lines_1` (`added_by`),
  KEY `idx_cart_lines_2` (`sku_id`),
  CONSTRAINT `fk_cart_lines_1` FOREIGN KEY (`cart_id`) REFERENCES `carts` (`id`),
  CONSTRAINT `fk_cart_lines_2` FOREIGN KEY (`added_by`) REFERENCES `accounts` (`id`),
  CONSTRAINT `fk_cart_lines_3` FOREIGN KEY (`sku_id`) REFERENCES `skus` (`id`),
  CONSTRAINT `ck_cart_lines_1` CHECK (quantity > 0),
  CONSTRAINT `ck_cart_lines_2` CHECK (seen_price >= 0)
) ENGINE=InnoDB;

-- food_polls / P1 / Lượt bình chọn món theo phòng.
CREATE TABLE `food_polls` (
  `id` BIGINT UNSIGNED NOT NULL AUTO_INCREMENT COMMENT 'Khóa nội bộ tự tăng.',
  `room_id` BIGINT UNSIGNED NOT NULL COMMENT 'Phòng tạo bình chọn.',
  `closed_at` DATETIME(6) NULL COMMENT 'Lúc chốt bình chọn.',
  `approved_sku` BIGINT UNSIGNED NULL COMMENT 'Món được chủ phòng duyệt.',
  PRIMARY KEY (`id`),
  KEY `idx_food_polls_1` (`room_id`),
  KEY `idx_food_polls_2` (`approved_sku`),
  CONSTRAINT `fk_food_polls_1` FOREIGN KEY (`room_id`) REFERENCES `rooms` (`id`),
  CONSTRAINT `fk_food_polls_2` FOREIGN KEY (`approved_sku`) REFERENCES `skus` (`id`),
  CONSTRAINT `ck_food_polls_1` CHECK (approved_sku IS NULL OR closed_at IS NOT NULL)
) ENGINE=InnoDB;

-- food_votes / P1 / Một lựa chọn hiện hành cho mỗi người mỗi lượt.
CREATE TABLE `food_votes` (
  `poll_id` BIGINT UNSIGNED NOT NULL COMMENT 'Bình chọn.',
  `account_id` BIGINT UNSIGNED NOT NULL COMMENT 'Người bỏ phiếu.',
  `sku_id` BIGINT UNSIGNED NOT NULL COMMENT 'Món được chọn.',
  PRIMARY KEY (`poll_id`, `account_id`),
  KEY `idx_food_votes_1` (`account_id`),
  KEY `idx_food_votes_2` (`sku_id`),
  CONSTRAINT `fk_food_votes_1` FOREIGN KEY (`poll_id`) REFERENCES `food_polls` (`id`),
  CONSTRAINT `fk_food_votes_2` FOREIGN KEY (`account_id`) REFERENCES `accounts` (`id`),
  CONSTRAINT `fk_food_votes_3` FOREIGN KEY (`sku_id`) REFERENCES `skus` (`id`)
) ENGINE=InnoDB;

-- coupons / P1 / Mã giảm số tiền cố định cho bản mở rộng.
CREATE TABLE `coupons` (
  `id` BIGINT UNSIGNED NOT NULL AUTO_INCREMENT COMMENT 'Khóa nội bộ tự tăng.',
  `code` VARCHAR(40) NOT NULL COMMENT 'Mã ưu đãi.',
  `amount` DECIMAL(18,0) NOT NULL COMMENT 'Số đồng giảm.',
  `valid_from` DATETIME(6) NOT NULL COMMENT 'Bắt đầu hiệu lực.',
  `valid_until` DATETIME(6) NOT NULL COMMENT 'Kết thúc hiệu lực.',
  PRIMARY KEY (`id`),
  UNIQUE KEY `uq_coupons_1` (`code`),
  CONSTRAINT `ck_coupons_1` CHECK (amount > 0),
  CONSTRAINT `ck_coupons_2` CHECK (valid_until > valid_from)
) ENGINE=InnoDB;

-- checkout_attempts / P0 / Khóa xác nhận và kết quả mô phỏng theo người đặt.
CREATE TABLE `checkout_attempts` (
  `id` BIGINT UNSIGNED NOT NULL AUTO_INCREMENT COMMENT 'Khóa nội bộ tự tăng.',
  `buyer_id` BIGINT UNSIGNED NOT NULL COMMENT 'Người gửi.',
  `request_key` BINARY(32) NOT NULL COMMENT 'Dấu băm khóa chống gửi lặp.',
  `payload_hash` BINARY(32) NOT NULL COMMENT 'Băm nội dung đã chuẩn hóa, gồm giá và phí.',
  `cart_id` BIGINT UNSIGNED NOT NULL COMMENT 'Giỏ được xác nhận.',
  `cart_version` BIGINT UNSIGNED NOT NULL COMMENT 'Phiên bản giỏ đã duyệt.',
  `state` ENUM('PENDING','FAILED','COMMITTED') NOT NULL DEFAULT 'PENDING' COMMENT 'Kết quả cuối của lần ghi.',
  `sim_result` ENUM('SUCCESS','FAILURE') NULL COMMENT 'Kết quả mô phỏng nếu có.',
  `failure_code` VARCHAR(64) NULL COMMENT 'Mã lỗi an toàn.',
  `created_at` DATETIME(6) NOT NULL DEFAULT CURRENT_TIMESTAMP(6) COMMENT 'Mốc khởi tạo khóa.',
  PRIMARY KEY (`id`),
  UNIQUE KEY `uq_checkout_attempts_1` (`buyer_id`, `request_key`),
  UNIQUE KEY `uq_checkout_attempts_2` (`id`, `buyer_id`),
  KEY `idx_checkout_attempts_1` (`cart_id`),
  CONSTRAINT `fk_checkout_attempts_1` FOREIGN KEY (`buyer_id`) REFERENCES `accounts` (`id`),
  CONSTRAINT `fk_checkout_attempts_2` FOREIGN KEY (`cart_id`) REFERENCES `carts` (`id`),
  CONSTRAINT `ck_checkout_attempts_1` CHECK (cart_version > 0),
  CONSTRAINT `ck_checkout_attempts_2` CHECK (state <> 'COMMITTED' OR (sim_result IS NOT NULL AND sim_result='SUCCESS'))
) ENGINE=InnoDB;

-- orders / P0 / Đơn duy nhất theo lần gửi và phòng, giá tiền theo đồng.
CREATE TABLE `orders` (
  `id` BIGINT UNSIGNED NOT NULL AUTO_INCREMENT COMMENT 'Khóa nội bộ tự tăng.',
  `attempt_id` BIGINT UNSIGNED NOT NULL COMMENT 'Lần xác nhận đã duyệt.',
  `buyer_id` BIGINT UNSIGNED NOT NULL COMMENT 'Chủ đơn cá nhân hoặc chủ phòng.',
  `room_id` BIGINT UNSIGNED NULL COMMENT 'Trống với đơn cá nhân.',
  `room_version` BIGINT UNSIGNED NULL COMMENT 'Phiên bản khóa phòng đã duyệt.',
  `coupon_id` BIGINT UNSIGNED NULL COMMENT 'Tối đa một ưu đãi.',
  `subtotal` DECIMAL(18,0) NOT NULL COMMENT 'Tổng tiền hàng, món và gói.',
  `delivery_fee` DECIMAL(18,0) NOT NULL COMMENT 'Một phí giao duy nhất.',
  `discount` DECIMAL(18,0) NOT NULL DEFAULT 0 COMMENT 'Khoản giảm đã duyệt.',
  `total` DECIMAL(18,0) NOT NULL COMMENT 'Giá trị chốt.',
  `state` ENUM('PENDING','PREPARING','SHIPPING','COMPLETED','CANCELLED') NOT NULL DEFAULT 'PENDING' COMMENT 'Trạng thái đơn.',
  `version` BIGINT UNSIGNED NOT NULL DEFAULT 1 COMMENT 'Phiên bản cập nhật trạng thái.',
  `placed_at` DATETIME(6) NOT NULL DEFAULT CURRENT_TIMESTAMP(6) COMMENT 'Ngày đặt.',
  `completed_at` DATETIME(6) NULL COMMENT 'Thời điểm hoàn tất tính báo cáo.',
  `sim_voided_at` DATETIME(6) NULL COMMENT 'Mốc hủy mô phỏng.',
  PRIMARY KEY (`id`),
  UNIQUE KEY `uq_orders_1` (`attempt_id`),
  UNIQUE KEY `uq_orders_2` (`room_id`),
  KEY `idx_orders_1` (`buyer_id`, `placed_at`),
  KEY `idx_orders_2` (`state`, `placed_at`),
  KEY `idx_orders_3` (`state`, `completed_at`),
  KEY `idx_orders_4` (`coupon_id`),
  KEY `idx_orders_5` (`attempt_id`, `buyer_id`),
  KEY `idx_orders_6` (`room_id`, `buyer_id`),
  CONSTRAINT `fk_orders_1` FOREIGN KEY (`buyer_id`) REFERENCES `accounts` (`id`),
  CONSTRAINT `fk_orders_2` FOREIGN KEY (`coupon_id`) REFERENCES `coupons` (`id`),
  CONSTRAINT `fk_orders_3` FOREIGN KEY (`attempt_id`, `buyer_id`) REFERENCES `checkout_attempts` (`id`, `buyer_id`),
  CONSTRAINT `fk_orders_4` FOREIGN KEY (`room_id`, `buyer_id`) REFERENCES `rooms` (`id`, `host_id`),
  CONSTRAINT `ck_orders_1` CHECK ((room_id IS NULL) = (room_version IS NULL)),
  CONSTRAINT `ck_orders_2` CHECK (subtotal >= 0 AND delivery_fee >= 0 AND discount >= 0 AND total >= 0),
  CONSTRAINT `ck_orders_3` CHECK (total = subtotal + delivery_fee - discount),
  CONSTRAINT `ck_orders_4` CHECK (coupon_id IS NOT NULL OR discount = 0),
  CONSTRAINT `ck_orders_5` CHECK ((state='COMPLETED') = (completed_at IS NOT NULL)),
  CONSTRAINT `ck_orders_6` CHECK ((state='CANCELLED') = (sim_voided_at IS NOT NULL)),
  CONSTRAINT `ck_orders_7` CHECK (version > 0)
) ENGINE=InnoDB;

-- order_lines / P0 / Dòng hàng theo tên, loại và đơn giá tại thời điểm đặt.
CREATE TABLE `order_lines` (
  `id` BIGINT UNSIGNED NOT NULL AUTO_INCREMENT COMMENT 'Khóa nội bộ tự tăng.',
  `order_id` BIGINT UNSIGNED NOT NULL COMMENT 'Đơn.',
  `sku_id` BIGINT UNSIGNED NOT NULL COMMENT 'Mã hàng.',
  `line_name` VARCHAR(255) NOT NULL COMMENT 'Tên và biến thể đã chốt.',
  `kind` ENUM('GEAR','FOOD','COMBO','RENTAL') NOT NULL COMMENT 'Cách tính tồn tại thời điểm bán.',
  `quantity` INT UNSIGNED NOT NULL COMMENT 'Số đơn vị.',
  `unit_price` DECIMAL(18,0) NOT NULL COMMENT 'Đơn giá đã duyệt.',
  `rental_time` DATETIME(6) NULL COMMENT 'Lịch dự kiến cho gói mẫu P1.',
  PRIMARY KEY (`id`),
  KEY `idx_order_lines_1` (`order_id`),
  KEY `idx_order_lines_2` (`sku_id`),
  CONSTRAINT `fk_order_lines_1` FOREIGN KEY (`order_id`) REFERENCES `orders` (`id`),
  CONSTRAINT `fk_order_lines_2` FOREIGN KEY (`sku_id`) REFERENCES `skus` (`id`),
  CONSTRAINT `ck_order_lines_1` CHECK (quantity > 0),
  CONSTRAINT `ck_order_lines_2` CHECK (unit_price >= 0),
  CONSTRAINT `ck_order_lines_3` CHECK (kind='RENTAL' OR rental_time IS NULL)
) ENGINE=InnoDB;

-- delivery_snapshots / P0 / Địa chỉ và cách tính phí đã xác nhận. Không tự sửa sau khi chốt.
CREATE TABLE `delivery_snapshots` (
  `order_id` BIGINT UNSIGNED NOT NULL COMMENT 'Đơn được giao.',
  `recipient` VARCHAR(120) NOT NULL COMMENT 'Tên người nhận.',
  `phone` VARCHAR(32) NOT NULL COMMENT 'Số liên hệ, giữ được số 0 đầu.',
  `address_text` VARCHAR(500) NOT NULL COMMENT 'Địa chỉ riêng của đơn.',
  `fee_mode` ENUM('FIXED','DISTANCE','FALLBACK') NOT NULL COMMENT 'Chỉ một phương pháp tính.',
  `distance_km` DECIMAL(10,3) NULL COMMENT 'Quãng đường mẫu cho P1.',
  `fuel_cost` DECIMAL(18,0) NULL COMMENT 'Chi phí nội bộ, không cộng vào đơn.',
  PRIMARY KEY (`order_id`),
  CONSTRAINT `fk_delivery_snapshots_1` FOREIGN KEY (`order_id`) REFERENCES `orders` (`id`),
  CONSTRAINT `ck_delivery_snapshots_1` CHECK (CHAR_LENGTH(TRIM(recipient)) > 0 AND CHAR_LENGTH(TRIM(phone)) > 0 AND CHAR_LENGTH(TRIM(address_text)) > 0),
  CONSTRAINT `ck_delivery_snapshots_2` CHECK (fee_mode <> 'DISTANCE' OR (distance_km IS NOT NULL AND distance_km >= 0)),
  CONSTRAINT `ck_delivery_snapshots_3` CHECK (fuel_cost IS NULL OR fuel_cost >= 0)
) ENGINE=InnoDB;

-- order_shares / P0 / Bảng chia tham khảo của đơn nhóm.
CREATE TABLE `order_shares` (
  `order_id` BIGINT UNSIGNED NOT NULL COMMENT 'Đơn nhóm.',
  `account_id` BIGINT UNSIGNED NOT NULL COMMENT 'Thành viên tại thời điểm khóa.',
  `join_seq` INT UNSIGNED NOT NULL COMMENT 'Thứ tự dùng để chia số dư.',
  `amount` DECIMAL(18,0) NOT NULL COMMENT 'Số tiền hiển thị, không thu riêng.',
  PRIMARY KEY (`order_id`, `account_id`),
  UNIQUE KEY `uq_order_shares_1` (`order_id`, `join_seq`),
  KEY `idx_order_shares_1` (`account_id`),
  CONSTRAINT `fk_order_shares_1` FOREIGN KEY (`order_id`) REFERENCES `orders` (`id`),
  CONSTRAINT `fk_order_shares_2` FOREIGN KEY (`account_id`) REFERENCES `accounts` (`id`),
  CONSTRAINT `ck_order_shares_1` CHECK (join_seq > 0),
  CONSTRAINT `ck_order_shares_2` CHECK (amount >= 0)
) ENGINE=InnoDB;

-- inventory / P0 / Tồn hiện hành theo SKU bán hoặc món lẻ.
CREATE TABLE `inventory` (
  `sku_id` BIGINT UNSIGNED NOT NULL COMMENT 'Không tạo dòng cho gói mẫu hoặc combo.',
  `on_hand` INT UNSIGNED NOT NULL DEFAULT 0 COMMENT 'Số lượng còn khả dụng.',
  `version` BIGINT UNSIGNED NOT NULL DEFAULT 1 COMMENT 'Phiên bản kho.',
  PRIMARY KEY (`sku_id`),
  CONSTRAINT `fk_inventory_1` FOREIGN KEY (`sku_id`) REFERENCES `skus` (`id`),
  CONSTRAINT `ck_inventory_1` CHECK (version > 0)
) ENGINE=InnoDB;

-- stock_moves / P0 / Sổ kho, gộp theo đơn và SKU thực trừ để tránh hoàn trùng.
CREATE TABLE `stock_moves` (
  `id` BIGINT UNSIGNED NOT NULL AUTO_INCREMENT COMMENT 'Khóa nội bộ tự tăng.',
  `sku_id` BIGINT UNSIGNED NOT NULL COMMENT 'SKU vật lý.',
  `order_id` BIGINT UNSIGNED NULL COMMENT 'Đơn gốc với bán hoặc hoàn.',
  `actor_id` BIGINT UNSIGNED NOT NULL COMMENT 'Tài khoản thực hiện.',
  `kind` ENUM('RECEIPT','SALE','RETURN') NOT NULL COMMENT 'Nhập bổ sung, bán hoặc trả.',
  `before_qty` INT UNSIGNED NOT NULL COMMENT 'Tồn trước.',
  `delta` BIGINT NOT NULL COMMENT 'Lượng có dấu.',
  `after_qty` INT UNSIGNED NOT NULL COMMENT 'Tồn sau.',
  `reason` VARCHAR(255) NOT NULL COMMENT 'Lý do biến động.',
  `created_at` DATETIME(6) NOT NULL DEFAULT CURRENT_TIMESTAMP(6) COMMENT 'Mốc ghi.',
  PRIMARY KEY (`id`),
  UNIQUE KEY `uq_stock_moves_1` (`order_id`, `sku_id`, `kind`),
  KEY `idx_stock_moves_1` (`sku_id`, `created_at`),
  KEY `idx_stock_moves_2` (`actor_id`),
  CONSTRAINT `fk_stock_moves_1` FOREIGN KEY (`order_id`) REFERENCES `orders` (`id`),
  CONSTRAINT `fk_stock_moves_2` FOREIGN KEY (`actor_id`) REFERENCES `accounts` (`id`),
  CONSTRAINT `fk_stock_moves_3` FOREIGN KEY (`sku_id`) REFERENCES `inventory` (`sku_id`),
  CONSTRAINT `ck_stock_moves_1` CHECK (CAST(before_qty AS SIGNED) + delta = after_qty),
  CONSTRAINT `ck_stock_moves_2` CHECK (CHAR_LENGTH(TRIM(reason)) > 0),
  CONSTRAINT `ck_stock_moves_3` CHECK ((kind='RECEIPT' AND order_id IS NULL AND delta>0) OR (kind='SALE' AND order_id IS NOT NULL AND delta<0) OR (kind='RETURN' AND order_id IS NOT NULL AND delta>0))
) ENGINE=InnoDB;

-- order_history / P0 / Lịch sử tuần tự của từng đơn.
CREATE TABLE `order_history` (
  `order_id` BIGINT UNSIGNED NOT NULL COMMENT 'Đơn tác động.',
  `version` BIGINT UNSIGNED NOT NULL COMMENT 'Phiên bản sau cập nhật.',
  `actor_id` BIGINT UNSIGNED NOT NULL COMMENT 'Tài khoản thao tác.',
  `from_state` VARCHAR(20) NULL COMMENT 'Bỏ trống khi khởi tạo.',
  `to_state` VARCHAR(20) NOT NULL COMMENT 'Trạng thái mới.',
  `reason` VARCHAR(255) NULL COMMENT 'Bắt buộc với hủy của nhân viên ở dịch vụ.',
  `changed_at` DATETIME(6) NOT NULL DEFAULT CURRENT_TIMESTAMP(6) COMMENT 'Thời điểm sự kiện.',
  PRIMARY KEY (`order_id`, `version`),
  KEY `idx_order_history_1` (`actor_id`),
  CONSTRAINT `fk_order_history_1` FOREIGN KEY (`order_id`) REFERENCES `orders` (`id`),
  CONSTRAINT `fk_order_history_2` FOREIGN KEY (`actor_id`) REFERENCES `accounts` (`id`),
  CONSTRAINT `ck_order_history_1` CHECK (version > 0)
) ENGINE=InnoDB;

-- audit_events / P0 / Đối chiếu thao tác phân quyền và quản trị dữ liệu.
CREATE TABLE `audit_events` (
  `id` BIGINT UNSIGNED NOT NULL AUTO_INCREMENT COMMENT 'Khóa nội bộ tự tăng.',
  `actor_id` BIGINT UNSIGNED NOT NULL COMMENT 'Tài khoản thao tác.',
  `action_code` VARCHAR(64) NOT NULL COMMENT 'Tên thao tác.',
  `resource_key` VARCHAR(128) NOT NULL COMMENT 'Loại và mã bản ghi.',
  `before_data` JSON NULL COMMENT 'Trạng thái cũ đã lọc thông tin riêng.',
  `after_data` JSON NULL COMMENT 'Trạng thái mới đã lọc thông tin riêng.',
  `occurred_at` DATETIME(6) NOT NULL DEFAULT CURRENT_TIMESTAMP(6) COMMENT 'Mốc sự kiện.',
  PRIMARY KEY (`id`),
  KEY `idx_audit_events_1` (`resource_key`, `occurred_at`),
  KEY `idx_audit_events_2` (`actor_id`, `occurred_at`),
  CONSTRAINT `fk_audit_events_1` FOREIGN KEY (`actor_id`) REFERENCES `accounts` (`id`)
) ENGINE=InnoDB;
