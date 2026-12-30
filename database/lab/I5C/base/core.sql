-- DB-17 local review only. MySQL 8.0.46. Fresh isolated database only.
SET NAMES utf8mb4;
SET @previous_fk_checks=@@SESSION.foreign_key_checks;
SET SESSION foreign_key_checks=0;
CREATE TABLE `account_identities` (
  `id` bigint unsigned NOT NULL AUTO_INCREMENT,
  `account_id` bigint unsigned NOT NULL,
  `provider` enum('GOOGLE','FACEBOOK') NOT NULL,
  `provider_subject` varchar(255) CHARACTER SET utf8mb4 COLLATE utf8mb4_0900_bin NOT NULL COMMENT 'Stable provider subject. Never use email as the key.',
  `linked_at` datetime(6) NOT NULL DEFAULT CURRENT_TIMESTAMP(6),
  PRIMARY KEY (`id`),
  UNIQUE KEY `uq_ai_subject` (`provider`,`provider_subject`),
  KEY `ix_ai_account` (`account_id`),
  CONSTRAINT `fk_ai_account` FOREIGN KEY (`account_id`) REFERENCES `accounts` (`id`),
  CONSTRAINT `ck_ai_provider` CHECK ((`provider` in (_utf8mb4'GOOGLE',_utf8mb4'FACEBOOK'))),
  CONSTRAINT `ck_ai_subject` CHECK ((char_length(trim(`provider_subject`)) > 0))
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;

CREATE TABLE `account_permissions` (
  `account_id` bigint unsigned NOT NULL COMMENT 'Nhân viên áp dụng ngoại lệ.',
  `permission_id` bigint unsigned NOT NULL COMMENT 'Quyền cần điều chỉnh.',
  `effect` enum('ALLOW','DENY') NOT NULL COMMENT 'Cho phép hoặc chặn sau khi xét vai trò.',
  `actor_id` bigint unsigned NOT NULL COMMENT 'Quản trị viên thực hiện.',
  `reason` varchar(255) NOT NULL COMMENT 'Lý do điều chỉnh.',
  `changed_at` datetime(6) NOT NULL DEFAULT CURRENT_TIMESTAMP(6) COMMENT 'Thời điểm cập nhật.',
  PRIMARY KEY (`account_id`,`permission_id`),
  KEY `idx_account_permissions_1` (`permission_id`),
  KEY `idx_account_permissions_2` (`actor_id`),
  CONSTRAINT `fk_account_permissions_1` FOREIGN KEY (`account_id`) REFERENCES `accounts` (`id`),
  CONSTRAINT `fk_account_permissions_2` FOREIGN KEY (`permission_id`) REFERENCES `permissions` (`id`),
  CONSTRAINT `fk_account_permissions_3` FOREIGN KEY (`actor_id`) REFERENCES `accounts` (`id`),
  CONSTRAINT `ck_account_permissions_1` CHECK ((`actor_id` <> `account_id`))
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;

CREATE TABLE `account_roles` (
  `account_id` bigint unsigned NOT NULL COMMENT 'Tài khoản nhận quyền.',
  `role_id` bigint unsigned NOT NULL COMMENT 'Vai trò được gán.',
  `granted_by` bigint unsigned DEFAULT NULL COMMENT 'Người cấp. Để trống khi khởi tạo tự động.',
  `granted_at` datetime(6) NOT NULL DEFAULT CURRENT_TIMESTAMP(6) COMMENT 'Thời điểm cấp.',
  PRIMARY KEY (`account_id`,`role_id`),
  KEY `idx_account_roles_1` (`role_id`),
  KEY `idx_account_roles_2` (`granted_by`),
  CONSTRAINT `fk_account_roles_1` FOREIGN KEY (`account_id`) REFERENCES `accounts` (`id`),
  CONSTRAINT `fk_account_roles_2` FOREIGN KEY (`role_id`) REFERENCES `roles` (`id`),
  CONSTRAINT `fk_account_roles_3` FOREIGN KEY (`granted_by`) REFERENCES `accounts` (`id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;

CREATE TABLE `account_tokens` (
  `id` bigint unsigned NOT NULL AUTO_INCREMENT,
  `account_id` bigint unsigned NOT NULL,
  `purpose` enum('VERIFY_EMAIL','RESET_PASSWORD') NOT NULL,
  `token_hash` binary(32) NOT NULL COMMENT 'Digest only. No plaintext tokens.',
  `expires_at` datetime(6) NOT NULL,
  `used_at` datetime(6) DEFAULT NULL,
  `created_at` datetime(6) NOT NULL DEFAULT CURRENT_TIMESTAMP(6),
  `revoked_at` datetime(6) DEFAULT NULL,
  PRIMARY KEY (`id`),
  UNIQUE KEY `uq_at_hash` (`token_hash`),
  KEY `ix_at_account_purpose_expiry` (`account_id`,`purpose`,`expires_at`),
  CONSTRAINT `fk_at_account` FOREIGN KEY (`account_id`) REFERENCES `accounts` (`id`),
  CONSTRAINT `ck_at_expiry` CHECK ((`expires_at` > `created_at`)),
  CONSTRAINT `ck_at_purpose` CHECK ((`purpose` in (_utf8mb4'VERIFY_EMAIL',_utf8mb4'RESET_PASSWORD'))),
  CONSTRAINT `ck_at_used` CHECK (((`used_at` is null) or ((`used_at` >= `created_at`) and (`used_at` < `expires_at`))))
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;

CREATE TABLE `accounts` (
  `id` bigint unsigned NOT NULL AUTO_INCREMENT COMMENT 'Khóa nội bộ tự tăng.',
  `email` varchar(254) NOT NULL COMMENT 'Email đăng nhập duy nhất, chuẩn hóa trước khi lưu.',
  `display_name` varchar(100) NOT NULL COMMENT 'Tên hiển thị.',
  `password_hash` varchar(255) DEFAULT NULL COMMENT 'Local password hash. NULL for a linked social-only account.',
  `avatar_url` varchar(500) DEFAULT NULL COMMENT 'Đường dẫn ảnh đại diện.',
  `status` enum('ACTIVE','LOCKED') NOT NULL DEFAULT 'ACTIVE' COMMENT 'Trạng thái truy cập.',
  `created_at` datetime(6) NOT NULL DEFAULT CURRENT_TIMESTAMP(6) COMMENT 'Thời điểm đăng ký theo UTC.',
  `email_verified_at` datetime(6) DEFAULT NULL COMMENT 'UTC verification time. NULL blocks business sessions.',
  `status_version` bigint unsigned NOT NULL DEFAULT '1',
  PRIMARY KEY (`id`),
  UNIQUE KEY `uq_accounts_1` (`email`),
  CONSTRAINT `ck_accounts_1` CHECK ((char_length(trim(`email`)) > 0))
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;

CREATE TABLE `audit_events` (
  `id` bigint unsigned NOT NULL AUTO_INCREMENT COMMENT 'Khóa nội bộ tự tăng.',
  `actor_id` bigint unsigned NOT NULL COMMENT 'Tài khoản thao tác.',
  `action_code` varchar(64) NOT NULL COMMENT 'Tên thao tác.',
  `resource_key` varchar(128) NOT NULL COMMENT 'Loại và mã bản ghi.',
  `before_data` json DEFAULT NULL COMMENT 'Trạng thái cũ đã lọc thông tin riêng.',
  `after_data` json DEFAULT NULL COMMENT 'Trạng thái mới đã lọc thông tin riêng.',
  `occurred_at` datetime(6) NOT NULL DEFAULT CURRENT_TIMESTAMP(6) COMMENT 'Mốc sự kiện.',
  PRIMARY KEY (`id`),
  KEY `idx_audit_events_1` (`resource_key`,`occurred_at`),
  KEY `idx_audit_events_2` (`actor_id`,`occurred_at`),
  CONSTRAINT `fk_audit_events_1` FOREIGN KEY (`actor_id`) REFERENCES `accounts` (`id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;

CREATE TABLE `brands` (
  `id` bigint unsigned NOT NULL AUTO_INCREMENT COMMENT 'Khóa nội bộ tự tăng.',
  `name` varchar(150) NOT NULL COMMENT 'Tên hãng duy nhất.',
  `logo_url` varchar(700) DEFAULT NULL COMMENT 'URL logo đã kiểm tra.',
  PRIMARY KEY (`id`),
  UNIQUE KEY `uq_brands_1` (`name`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;

CREATE TABLE `build_items` (
  `version_id` bigint unsigned NOT NULL COMMENT 'Phiên bản cấu hình.',
  `sku_id` bigint unsigned NOT NULL COMMENT 'Linh kiện sử dụng.',
  `quantity` int unsigned NOT NULL COMMENT 'Số đơn vị, tính đủ số thanh trong bộ RAM.',
  `ref_price` decimal(18,0) DEFAULT NULL COMMENT 'Giá tham khảo lúc lưu.',
  PRIMARY KEY (`version_id`,`sku_id`),
  KEY `idx_build_items_1` (`sku_id`),
  CONSTRAINT `fk_build_items_1` FOREIGN KEY (`version_id`) REFERENCES `build_versions` (`id`),
  CONSTRAINT `fk_build_items_2` FOREIGN KEY (`sku_id`) REFERENCES `skus` (`id`),
  CONSTRAINT `ck_build_items_1` CHECK ((`quantity` > 0)),
  CONSTRAINT `ck_build_items_2` CHECK (((`ref_price` is null) or (`ref_price` >= 0)))
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;

CREATE TABLE `build_shares` (
  `id` bigint unsigned NOT NULL AUTO_INCREMENT COMMENT 'Khóa nội bộ tự tăng.',
  `version_id` bigint unsigned NOT NULL COMMENT 'Phiên bản được chọn.',
  `token_hash` binary(32) NOT NULL COMMENT 'Dấu băm liên kết.',
  `created_at` datetime(6) NOT NULL DEFAULT CURRENT_TIMESTAMP(6) COMMENT 'Lúc tạo liên kết.',
  `revoked_at` datetime(6) DEFAULT NULL COMMENT 'Lúc ngừng chia sẻ.',
  `listed` tinyint unsigned NOT NULL DEFAULT '0' COMMENT 'Hiện trên danh sách cộng đồng P2 khi bằng 1.',
  PRIMARY KEY (`id`),
  UNIQUE KEY `uq_build_shares_1` (`token_hash`),
  KEY `idx_build_shares_1` (`version_id`),
  CONSTRAINT `fk_build_shares_1` FOREIGN KEY (`version_id`) REFERENCES `build_versions` (`id`),
  CONSTRAINT `ck_build_shares_1` CHECK ((`listed` in (0,1))),
  CONSTRAINT `ck_build_shares_2` CHECK (((`revoked_at` is null) or (`listed` = 0)))
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;

CREATE TABLE `build_versions` (
  `id` bigint unsigned NOT NULL AUTO_INCREMENT COMMENT 'Khóa nội bộ tự tăng.',
  `build_id` bigint unsigned NOT NULL COMMENT 'Cấu hình gốc.',
  `version_no` int unsigned NOT NULL COMMENT 'Thứ tự lưu.',
  `saved_at` datetime(6) NOT NULL DEFAULT CURRENT_TIMESTAMP(6) COMMENT 'Thời điểm lưu.',
  PRIMARY KEY (`id`),
  UNIQUE KEY `uq_build_versions_1` (`build_id`,`version_no`),
  CONSTRAINT `fk_build_versions_1` FOREIGN KEY (`build_id`) REFERENCES `pc_builds` (`id`),
  CONSTRAINT `ck_build_versions_1` CHECK ((`version_no` > 0))
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;

CREATE TABLE `cart_lines` (
  `id` bigint unsigned NOT NULL AUTO_INCREMENT COMMENT 'Khóa nội bộ tự tăng.',
  `cart_id` bigint unsigned NOT NULL COMMENT 'Giỏ đích.',
  `added_by` bigint unsigned NOT NULL COMMENT 'Người tạo dòng.',
  `sku_id` bigint unsigned NOT NULL COMMENT 'Biến thể chọn.',
  `quantity` int unsigned NOT NULL COMMENT 'Số lượng nguyên dương.',
  `seen_price` decimal(18,0) NOT NULL COMMENT 'Giá khi thêm để phát hiện thay đổi.',
  PRIMARY KEY (`id`),
  UNIQUE KEY `uq_cart_lines_1` (`cart_id`,`added_by`,`sku_id`),
  KEY `idx_cart_lines_1` (`added_by`),
  KEY `idx_cart_lines_2` (`sku_id`),
  CONSTRAINT `fk_cart_lines_1` FOREIGN KEY (`cart_id`) REFERENCES `carts` (`id`),
  CONSTRAINT `fk_cart_lines_2` FOREIGN KEY (`added_by`) REFERENCES `accounts` (`id`),
  CONSTRAINT `fk_cart_lines_3` FOREIGN KEY (`sku_id`) REFERENCES `skus` (`id`),
  CONSTRAINT `ck_cart_lines_1` CHECK ((`quantity` > 0)),
  CONSTRAINT `ck_cart_lines_2` CHECK ((`seen_price` >= 0))
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;

CREATE TABLE `carts` (
  `id` bigint unsigned NOT NULL AUTO_INCREMENT COMMENT 'Khóa nội bộ tự tăng.',
  `account_id` bigint unsigned DEFAULT NULL COMMENT 'Chủ giỏ cá nhân.',
  `room_id` bigint unsigned DEFAULT NULL COMMENT 'Phòng sở hữu giỏ chung.',
  `version` bigint unsigned NOT NULL DEFAULT '1' COMMENT 'Phiên bản nội dung giỏ.',
  PRIMARY KEY (`id`),
  UNIQUE KEY `uq_carts_1` (`account_id`),
  UNIQUE KEY `uq_carts_2` (`room_id`),
  CONSTRAINT `fk_carts_1` FOREIGN KEY (`account_id`) REFERENCES `accounts` (`id`),
  CONSTRAINT `fk_carts_2` FOREIGN KEY (`room_id`) REFERENCES `rooms` (`id`),
  CONSTRAINT `ck_carts_1` CHECK (((`account_id` is null) <> (`room_id` is null))),
  CONSTRAINT `ck_carts_2` CHECK ((`version` > 0))
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;

CREATE TABLE `categories` (
  `id` bigint unsigned NOT NULL AUTO_INCREMENT COMMENT 'Khóa nội bộ tự tăng.',
  `slug` varchar(100) NOT NULL COMMENT 'Mã ổn định, không phụ thuộc ID cũ.',
  `name` varchar(120) NOT NULL COMMENT 'Tên hiển thị.',
  PRIMARY KEY (`id`),
  UNIQUE KEY `uq_categories_1` (`slug`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;

CREATE TABLE `checkout_attempts` (
  `id` bigint unsigned NOT NULL AUTO_INCREMENT COMMENT 'Khóa nội bộ tự tăng.',
  `buyer_id` bigint unsigned NOT NULL COMMENT 'Người gửi.',
  `request_key` binary(32) NOT NULL COMMENT 'Dấu băm khóa chống gửi lặp.',
  `payload_hash` binary(32) NOT NULL COMMENT 'Băm nội dung đã chuẩn hóa, gồm giá và phí.',
  `cart_id` bigint unsigned NOT NULL COMMENT 'Giỏ được xác nhận.',
  `cart_version` bigint unsigned NOT NULL COMMENT 'Phiên bản giỏ đã duyệt.',
  `state` enum('PENDING','FAILED','COMMITTED') NOT NULL DEFAULT 'PENDING' COMMENT 'Kết quả cuối của lần ghi.',
  `sim_result` enum('SUCCESS','FAILURE') DEFAULT NULL COMMENT 'Kết quả mô phỏng nếu có.',
  `failure_code` varchar(64) DEFAULT NULL COMMENT 'Mã lỗi an toàn.',
  `created_at` datetime(6) NOT NULL DEFAULT CURRENT_TIMESTAMP(6) COMMENT 'Mốc khởi tạo khóa.',
  `completed_at` datetime(6) DEFAULT NULL COMMENT 'Mốc kết thúc COMMITTED/FAILED; NULL khi PENDING.',
  `retain_until` datetime(6) DEFAULT NULL COMMENT 'Mốc tối thiểu lưu kết quả; không dùng để xóa khóa.',
  PRIMARY KEY (`id`),
  UNIQUE KEY `uq_checkout_attempts_1` (`buyer_id`,`request_key`),
  UNIQUE KEY `uq_checkout_attempts_2` (`id`,`buyer_id`),
  KEY `idx_checkout_attempts_1` (`cart_id`),
  CONSTRAINT `fk_checkout_attempts_1` FOREIGN KEY (`buyer_id`) REFERENCES `accounts` (`id`),
  CONSTRAINT `fk_checkout_attempts_2` FOREIGN KEY (`cart_id`) REFERENCES `carts` (`id`),
  CONSTRAINT `ck_checkout_attempts_1` CHECK ((`cart_version` > 0)),
  CONSTRAINT `ck_checkout_attempts_2` CHECK (((`state` <> _utf8mb4'COMMITTED') or ((`sim_result` is not null) and (`sim_result` = _utf8mb4'SUCCESS')))),
  CONSTRAINT `ck_checkout_attempts_terminal` CHECK ((((`state` = _utf8mb4'PENDING') and (`completed_at` is null) and (`retain_until` is null)) or ((`state` <> _utf8mb4'PENDING') and (`completed_at` is not null) and (`retain_until` is not null) and (`completed_at` >= `created_at`) and (`retain_until` >= `completed_at`))))
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;

CREATE TABLE `combo_parts` (
  `combo_id` bigint unsigned NOT NULL COMMENT 'SKU combo.',
  `part_id` bigint unsigned NOT NULL COMMENT 'SKU món thành phần.',
  `quantity` int unsigned NOT NULL COMMENT 'Số phần cần cho một combo.',
  PRIMARY KEY (`combo_id`,`part_id`),
  KEY `idx_combo_parts_1` (`part_id`),
  CONSTRAINT `fk_combo_parts_1` FOREIGN KEY (`combo_id`) REFERENCES `skus` (`id`),
  CONSTRAINT `fk_combo_parts_2` FOREIGN KEY (`part_id`) REFERENCES `skus` (`id`),
  CONSTRAINT `ck_combo_parts_1` CHECK ((`quantity` > 0)),
  CONSTRAINT `ck_combo_parts_2` CHECK ((`combo_id` <> `part_id`))
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;

CREATE TABLE `coupons` (
  `id` bigint unsigned NOT NULL AUTO_INCREMENT COMMENT 'Khóa nội bộ tự tăng.',
  `code` varchar(40) NOT NULL COMMENT 'Mã ưu đãi.',
  `amount` decimal(18,0) NOT NULL COMMENT 'Số đồng giảm.',
  `valid_from` datetime(6) NOT NULL COMMENT 'Bắt đầu hiệu lực.',
  `valid_until` datetime(6) NOT NULL COMMENT 'Kết thúc hiệu lực.',
  `revision` bigint unsigned NOT NULL DEFAULT '1',
  PRIMARY KEY (`id`),
  UNIQUE KEY `uq_coupons_1` (`code`),
  CONSTRAINT `ck_coupons_1` CHECK ((`amount` > 0)),
  CONSTRAINT `ck_coupons_2` CHECK ((`valid_until` > `valid_from`))
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;

CREATE TABLE `delivery_snapshots` (
  `order_id` bigint unsigned NOT NULL COMMENT 'Đơn được giao.',
  `recipient` varchar(120) NOT NULL COMMENT 'Tên người nhận.',
  `phone` varchar(32) NOT NULL COMMENT 'Số liên hệ, giữ được số 0 đầu.',
  `address_text` varchar(500) NOT NULL COMMENT 'Địa chỉ riêng của đơn.',
  `fee_mode` enum('FIXED','DISTANCE','FALLBACK') NOT NULL COMMENT 'Chỉ một phương pháp tính.',
  `distance_km` decimal(10,3) DEFAULT NULL COMMENT 'Quãng đường mẫu cho P1.',
  `fuel_cost` decimal(18,0) DEFAULT NULL COMMENT 'Chi phí nội bộ, không cộng vào đơn.',
  PRIMARY KEY (`order_id`),
  CONSTRAINT `fk_delivery_snapshots_1` FOREIGN KEY (`order_id`) REFERENCES `orders` (`id`),
  CONSTRAINT `ck_delivery_snapshots_1` CHECK (((char_length(trim(`recipient`)) > 0) and (char_length(trim(`phone`)) > 0) and (char_length(trim(`address_text`)) > 0))),
  CONSTRAINT `ck_delivery_snapshots_2` CHECK (((`fee_mode` <> _utf8mb4'DISTANCE') or ((`distance_km` is not null) and (`distance_km` >= 0)))),
  CONSTRAINT `ck_delivery_snapshots_3` CHECK (((`fuel_cost` is null) or (`fuel_cost` >= 0)))
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;

CREATE TABLE `food_polls` (
  `id` bigint unsigned NOT NULL AUTO_INCREMENT COMMENT 'Khóa nội bộ tự tăng.',
  `room_id` bigint unsigned NOT NULL COMMENT 'Phòng tạo bình chọn.',
  `closed_at` datetime(6) DEFAULT NULL COMMENT 'Lúc chốt bình chọn.',
  `approved_sku` bigint unsigned DEFAULT NULL COMMENT 'Món được chủ phòng duyệt.',
  PRIMARY KEY (`id`),
  KEY `idx_food_polls_1` (`room_id`),
  KEY `idx_food_polls_2` (`approved_sku`),
  CONSTRAINT `fk_food_polls_1` FOREIGN KEY (`room_id`) REFERENCES `rooms` (`id`),
  CONSTRAINT `fk_food_polls_2` FOREIGN KEY (`approved_sku`) REFERENCES `skus` (`id`),
  CONSTRAINT `ck_food_polls_1` CHECK (((`approved_sku` is null) or (`closed_at` is not null)))
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;

CREATE TABLE `food_votes` (
  `poll_id` bigint unsigned NOT NULL COMMENT 'Bình chọn.',
  `account_id` bigint unsigned NOT NULL COMMENT 'Người bỏ phiếu.',
  `sku_id` bigint unsigned NOT NULL COMMENT 'Món được chọn.',
  PRIMARY KEY (`poll_id`,`account_id`),
  KEY `idx_food_votes_1` (`account_id`),
  KEY `idx_food_votes_2` (`sku_id`),
  CONSTRAINT `fk_food_votes_1` FOREIGN KEY (`poll_id`) REFERENCES `food_polls` (`id`),
  CONSTRAINT `fk_food_votes_2` FOREIGN KEY (`account_id`) REFERENCES `accounts` (`id`),
  CONSTRAINT `fk_food_votes_3` FOREIGN KEY (`sku_id`) REFERENCES `skus` (`id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;

CREATE TABLE `game_attempts` (
  `result_id` bigint unsigned NOT NULL COMMENT 'Ván đã hoàn tất.',
  `attempt_no` tinyint unsigned NOT NULL COMMENT 'Thứ tự lượt hợp lệ 1 đến 5.',
  `reaction_ms` int unsigned NOT NULL COMMENT 'Thời gian phản xạ tại client, nguyên ms dương.',
  PRIMARY KEY (`result_id`,`attempt_no`),
  CONSTRAINT `fk_game_attempts_result` FOREIGN KEY (`result_id`) REFERENCES `game_results` (`id`),
  CONSTRAINT `ck_game_attempts_ms` CHECK ((`reaction_ms` > 0)),
  CONSTRAINT `ck_game_attempts_no` CHECK ((`attempt_no` between 1 and 5))
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;

CREATE TABLE `game_results` (
  `id` bigint unsigned NOT NULL AUTO_INCREMENT COMMENT 'Khóa nội bộ tự tăng.',
  `round_key` varchar(64) NOT NULL COMMENT 'ID ván bất biến do server cấp; chống gửi trùng.',
  `room_id` bigint unsigned NOT NULL COMMENT 'Phòng chơi.',
  `player_id` bigint unsigned NOT NULL COMMENT 'Người chơi; giữ lịch sử sau khi rời phòng.',
  `total_reaction_ms` bigint unsigned NOT NULL COMMENT 'Tổng năm lượt nguyên ms, không tính độ trễ mạng.',
  `average_reaction_ms` decimal(12,1) GENERATED ALWAYS AS ((`total_reaction_ms` / 5.0)) STORED COMMENT 'Trung bình chính xác; càng thấp càng tốt.',
  `finished_at` datetime(6) NOT NULL COMMENT 'Mốc hoàn tất UTC.',
  PRIMARY KEY (`id`),
  UNIQUE KEY `uq_game_results_1` (`round_key`),
  KEY `idx_game_results_1` (`room_id`,`player_id`,`average_reaction_ms`),
  KEY `idx_game_results_2` (`player_id`,`finished_at`),
  CONSTRAINT `fk_game_results_1` FOREIGN KEY (`room_id`) REFERENCES `rooms` (`id`),
  CONSTRAINT `fk_game_results_2` FOREIGN KEY (`player_id`) REFERENCES `accounts` (`id`),
  CONSTRAINT `ck_game_results_total` CHECK ((`total_reaction_ms` between 5 and 21474836475))
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;

CREATE TABLE `inventory` (
  `sku_id` bigint unsigned NOT NULL COMMENT 'Không tạo dòng cho gói mẫu hoặc combo.',
  `on_hand` int unsigned NOT NULL DEFAULT '0' COMMENT 'Số lượng còn khả dụng.',
  `version` bigint unsigned NOT NULL DEFAULT '1' COMMENT 'Phiên bản kho.',
  PRIMARY KEY (`sku_id`),
  CONSTRAINT `fk_inventory_1` FOREIGN KEY (`sku_id`) REFERENCES `skus` (`id`),
  CONSTRAINT `ck_inventory_1` CHECK ((`version` > 0))
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;

CREATE TABLE `notifications` (
  `id` bigint unsigned NOT NULL AUTO_INCREMENT COMMENT 'Khóa nội bộ tự tăng.',
  `recipient_id` bigint unsigned NOT NULL COMMENT 'Chủ hộp thư.',
  `invite_id` bigint unsigned NOT NULL COMMENT 'Lời mời DIRECT của đúng người nhận.',
  `event_type` varchar(48) NOT NULL COMMENT 'INVITATION_RECEIVED trong MVP; mở rộng cần duyệt.',
  `payload` json NOT NULL COMMENT 'Dữ liệu hiển thị tối thiểu; không có token, địa chỉ hoặc dữ liệu riêng.',
  `created_at` datetime(6) NOT NULL DEFAULT CURRENT_TIMESTAMP(6) COMMENT 'Mốc lưu UTC.',
  `read_at` datetime(6) DEFAULT NULL COMMENT 'NULL là chưa đọc; đóng popup không đổi phản hồi lời mời.',
  PRIMARY KEY (`id`),
  UNIQUE KEY `uq_notifications_event` (`recipient_id`,`invite_id`,`event_type`),
  KEY `idx_notifications_inbox` (`recipient_id`,`read_at`,`created_at`,`id`),
  KEY `idx_notifications_invite` (`invite_id`,`recipient_id`),
  CONSTRAINT `fk_notifications_invite` FOREIGN KEY (`invite_id`, `recipient_id`) REFERENCES `room_invites` (`id`, `recipient_id`),
  CONSTRAINT `fk_notifications_recipient` FOREIGN KEY (`recipient_id`) REFERENCES `accounts` (`id`),
  CONSTRAINT `ck_notifications_event` CHECK ((`event_type` = _utf8mb4'INVITATION_RECEIVED')),
  CONSTRAINT `ck_notifications_read` CHECK (((`read_at` is null) or (`read_at` >= `created_at`)))
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;

CREATE TABLE `offers` (
  `id` bigint unsigned NOT NULL AUTO_INCREMENT COMMENT 'Khóa nội bộ tự tăng.',
  `sku_id` bigint unsigned NOT NULL COMMENT 'Mã đã ghép chính xác.',
  `retailer_id` bigint unsigned NOT NULL COMMENT 'Nhà bán cung cấp giá.',
  `amount` decimal(19,4) NOT NULL COMMENT 'Giá nguyên bản.',
  `currency` varchar(3) DEFAULT NULL COMMENT 'Tiền tệ chưa rõ thì không dùng để so giá.',
  `product_url` varchar(1000) DEFAULT NULL COMMENT 'Đường dẫn sản phẩm cụ thể.',
  `observed_at` datetime(6) NOT NULL COMMENT 'Mốc lấy giá.',
  `verified_by` bigint unsigned DEFAULT NULL COMMENT 'Người xác minh mặt hàng và tiền tệ.',
  `revision` bigint unsigned NOT NULL DEFAULT '1',
  PRIMARY KEY (`id`),
  UNIQUE KEY `uq_offers_1` (`sku_id`,`retailer_id`,`observed_at`),
  KEY `idx_offers_1` (`retailer_id`),
  KEY `idx_offers_2` (`verified_by`),
  CONSTRAINT `fk_offers_1` FOREIGN KEY (`sku_id`) REFERENCES `skus` (`id`),
  CONSTRAINT `fk_offers_2` FOREIGN KEY (`retailer_id`) REFERENCES `retailers` (`id`),
  CONSTRAINT `fk_offers_3` FOREIGN KEY (`verified_by`) REFERENCES `accounts` (`id`),
  CONSTRAINT `ck_offers_1` CHECK ((`amount` >= 0)),
  CONSTRAINT `ck_offers_2` CHECK (((`verified_by` is null) or (`currency` is not null)))
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;

CREATE TABLE `order_history` (
  `order_id` bigint unsigned NOT NULL COMMENT 'Đơn tác động.',
  `version` bigint unsigned NOT NULL COMMENT 'Phiên bản sau cập nhật.',
  `actor_id` bigint unsigned NOT NULL COMMENT 'Tài khoản thao tác.',
  `from_state` varchar(20) DEFAULT NULL COMMENT 'Bỏ trống khi khởi tạo.',
  `to_state` varchar(20) NOT NULL COMMENT 'Trạng thái mới.',
  `reason` varchar(255) DEFAULT NULL COMMENT 'Bắt buộc với hủy của nhân viên ở dịch vụ.',
  `changed_at` datetime(6) NOT NULL DEFAULT CURRENT_TIMESTAMP(6) COMMENT 'Thời điểm sự kiện.',
  PRIMARY KEY (`order_id`,`version`),
  KEY `idx_order_history_1` (`actor_id`),
  CONSTRAINT `fk_order_history_1` FOREIGN KEY (`order_id`) REFERENCES `orders` (`id`),
  CONSTRAINT `fk_order_history_2` FOREIGN KEY (`actor_id`) REFERENCES `accounts` (`id`),
  CONSTRAINT `ck_order_history_1` CHECK ((`version` > 0))
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;

CREATE TABLE `order_lines` (
  `id` bigint unsigned NOT NULL AUTO_INCREMENT COMMENT 'Khóa nội bộ tự tăng.',
  `order_id` bigint unsigned NOT NULL COMMENT 'Đơn.',
  `sku_id` bigint unsigned NOT NULL COMMENT 'Mã hàng.',
  `line_name` varchar(255) NOT NULL COMMENT 'Tên và biến thể đã chốt.',
  `kind` enum('GEAR','FOOD','COMBO','RENTAL') NOT NULL COMMENT 'Cách tính tồn tại thời điểm bán.',
  `quantity` int unsigned NOT NULL COMMENT 'Số đơn vị.',
  `unit_price` decimal(18,0) NOT NULL COMMENT 'Đơn giá đã duyệt.',
  `rental_time` datetime(6) DEFAULT NULL COMMENT 'Lịch dự kiến cho gói mẫu P1.',
  PRIMARY KEY (`id`),
  KEY `idx_order_lines_1` (`order_id`),
  KEY `idx_order_lines_2` (`sku_id`),
  CONSTRAINT `fk_order_lines_1` FOREIGN KEY (`order_id`) REFERENCES `orders` (`id`),
  CONSTRAINT `fk_order_lines_2` FOREIGN KEY (`sku_id`) REFERENCES `skus` (`id`),
  CONSTRAINT `ck_order_lines_1` CHECK ((`quantity` > 0)),
  CONSTRAINT `ck_order_lines_2` CHECK ((`unit_price` >= 0)),
  CONSTRAINT `ck_order_lines_3` CHECK (((`kind` = _utf8mb4'RENTAL') or (`rental_time` is null)))
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;

CREATE TABLE `order_shares` (
  `order_id` bigint unsigned NOT NULL COMMENT 'Đơn nhóm.',
  `account_id` bigint unsigned NOT NULL COMMENT 'Thành viên tại thời điểm khóa.',
  `join_seq` int unsigned NOT NULL COMMENT 'Thứ tự dùng để chia số dư.',
  `amount` decimal(18,0) NOT NULL COMMENT 'Số tiền hiển thị, không thu riêng.',
  PRIMARY KEY (`order_id`,`account_id`),
  UNIQUE KEY `uq_order_shares_1` (`order_id`,`join_seq`),
  KEY `idx_order_shares_1` (`account_id`),
  CONSTRAINT `fk_order_shares_1` FOREIGN KEY (`order_id`) REFERENCES `orders` (`id`),
  CONSTRAINT `fk_order_shares_2` FOREIGN KEY (`account_id`) REFERENCES `accounts` (`id`),
  CONSTRAINT `ck_order_shares_1` CHECK ((`join_seq` > 0)),
  CONSTRAINT `ck_order_shares_2` CHECK ((`amount` >= 0))
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;

CREATE TABLE `orders` (
  `id` bigint unsigned NOT NULL AUTO_INCREMENT COMMENT 'Khóa nội bộ tự tăng.',
  `attempt_id` bigint unsigned NOT NULL COMMENT 'Lần xác nhận đã duyệt.',
  `buyer_id` bigint unsigned NOT NULL COMMENT 'Chủ đơn cá nhân hoặc chủ phòng.',
  `room_id` bigint unsigned DEFAULT NULL COMMENT 'Trống với đơn cá nhân.',
  `room_version` bigint unsigned DEFAULT NULL COMMENT 'Phiên bản khóa phòng đã duyệt.',
  `coupon_id` bigint unsigned DEFAULT NULL COMMENT 'Tối đa một ưu đãi.',
  `subtotal` decimal(18,0) NOT NULL COMMENT 'Tổng tiền hàng, món và gói.',
  `delivery_fee` decimal(18,0) NOT NULL COMMENT 'Một phí giao duy nhất.',
  `discount` decimal(18,0) NOT NULL DEFAULT '0' COMMENT 'Khoản giảm đã duyệt.',
  `total` decimal(18,0) NOT NULL COMMENT 'Giá trị chốt.',
  `state` enum('PENDING','PREPARING','SHIPPING','COMPLETED','CANCELLED') NOT NULL DEFAULT 'PENDING' COMMENT 'Trạng thái đơn.',
  `version` bigint unsigned NOT NULL DEFAULT '1' COMMENT 'Phiên bản cập nhật trạng thái.',
  `placed_at` datetime(6) NOT NULL DEFAULT CURRENT_TIMESTAMP(6) COMMENT 'Ngày đặt.',
  `completed_at` datetime(6) DEFAULT NULL COMMENT 'Thời điểm hoàn tất tính báo cáo.',
  `sim_voided_at` datetime(6) DEFAULT NULL COMMENT 'Mốc hủy mô phỏng.',
  PRIMARY KEY (`id`),
  UNIQUE KEY `uq_orders_1` (`attempt_id`),
  UNIQUE KEY `uq_orders_2` (`room_id`),
  KEY `idx_orders_1` (`buyer_id`,`placed_at`),
  KEY `idx_orders_2` (`state`,`placed_at`),
  KEY `idx_orders_3` (`state`,`completed_at`),
  KEY `idx_orders_4` (`coupon_id`),
  KEY `idx_orders_5` (`attempt_id`,`buyer_id`),
  KEY `idx_orders_6` (`room_id`,`buyer_id`),
  CONSTRAINT `fk_orders_1` FOREIGN KEY (`buyer_id`) REFERENCES `accounts` (`id`),
  CONSTRAINT `fk_orders_2` FOREIGN KEY (`coupon_id`) REFERENCES `coupons` (`id`),
  CONSTRAINT `fk_orders_3` FOREIGN KEY (`attempt_id`, `buyer_id`) REFERENCES `checkout_attempts` (`id`, `buyer_id`),
  CONSTRAINT `fk_orders_4` FOREIGN KEY (`room_id`, `buyer_id`) REFERENCES `rooms` (`id`, `host_id`),
  CONSTRAINT `ck_orders_1` CHECK (((`room_id` is null) = (`room_version` is null))),
  CONSTRAINT `ck_orders_2` CHECK (((`subtotal` >= 0) and (`delivery_fee` >= 0) and (`discount` >= 0) and (`total` >= 0))),
  CONSTRAINT `ck_orders_3` CHECK ((`total` = ((`subtotal` + `delivery_fee`) - `discount`))),
  CONSTRAINT `ck_orders_4` CHECK (((`coupon_id` is not null) or (`discount` = 0))),
  CONSTRAINT `ck_orders_5` CHECK (((`state` = _utf8mb4'COMPLETED') = (`completed_at` is not null))),
  CONSTRAINT `ck_orders_6` CHECK (((`state` = _utf8mb4'CANCELLED') = (`sim_voided_at` is not null))),
  CONSTRAINT `ck_orders_7` CHECK ((`version` > 0))
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;

CREATE TABLE `pc_builds` (
  `id` bigint unsigned NOT NULL AUTO_INCREMENT COMMENT 'Khóa nội bộ tự tăng.',
  `owner_id` bigint unsigned NOT NULL COMMENT 'Chủ cấu hình.',
  `title` varchar(180) NOT NULL COMMENT 'Tên cấu hình.',
  `created_at` datetime(6) NOT NULL DEFAULT CURRENT_TIMESTAMP(6) COMMENT 'Lúc tạo.',
  PRIMARY KEY (`id`),
  KEY `idx_pc_builds_1` (`owner_id`,`created_at`),
  CONSTRAINT `fk_pc_builds_1` FOREIGN KEY (`owner_id`) REFERENCES `accounts` (`id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;

CREATE TABLE `permissions` (
  `id` bigint unsigned NOT NULL AUTO_INCREMENT COMMENT 'Khóa nội bộ tự tăng.',
  `code` varchar(64) NOT NULL COMMENT 'Mã quyền dùng chung cho API và giao diện.',
  `label` varchar(150) NOT NULL COMMENT 'Ý nghĩa quyền.',
  PRIMARY KEY (`id`),
  UNIQUE KEY `uq_permissions_1` (`code`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;

CREATE TABLE `products` (
  `id` bigint unsigned NOT NULL AUTO_INCREMENT COMMENT 'Khóa nội bộ tự tăng.',
  `category_id` bigint unsigned NOT NULL COMMENT 'Nhóm hiển thị.',
  `brand_id` bigint unsigned DEFAULT NULL COMMENT 'Hãng của thiết bị. Có thể trống với món ăn.',
  `name` varchar(255) NOT NULL COMMENT 'Tên mẫu sản phẩm.',
  `slug` varchar(255) NOT NULL COMMENT 'Định danh trang chi tiết.',
  `kind` enum('GEAR','FOOD','COMBO','RENTAL') NOT NULL COMMENT 'Quy tắc tính tồn và giá.',
  `description` text COMMENT 'Mô tả.',
  `image_url` varchar(700) DEFAULT NULL COMMENT 'Ảnh chính, có thể dùng ảnh dự phòng.',
  PRIMARY KEY (`id`),
  UNIQUE KEY `uq_products_1` (`slug`),
  KEY `idx_products_1` (`category_id`,`brand_id`),
  KEY `idx_products_2` (`name`),
  KEY `idx_products_3` (`brand_id`),
  CONSTRAINT `fk_products_1` FOREIGN KEY (`category_id`) REFERENCES `categories` (`id`),
  CONSTRAINT `fk_products_2` FOREIGN KEY (`brand_id`) REFERENCES `brands` (`id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;

CREATE TABLE `retailers` (
  `id` bigint unsigned NOT NULL AUTO_INCREMENT COMMENT 'Khóa nội bộ tự tăng.',
  `name` varchar(150) NOT NULL COMMENT 'Tên địa điểm bán.',
  `website_url` varchar(700) DEFAULT NULL COMMENT 'Trang chủ theo nguồn.',
  `revision` bigint unsigned NOT NULL DEFAULT '1',
  PRIMARY KEY (`id`),
  UNIQUE KEY `uq_retailers_1` (`name`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;

CREATE TABLE `role_permissions` (
  `role_id` bigint unsigned NOT NULL COMMENT 'Vai trò nhận quyền.',
  `permission_id` bigint unsigned NOT NULL COMMENT 'Quyền được cấp.',
  PRIMARY KEY (`role_id`,`permission_id`),
  KEY `idx_role_permissions_1` (`permission_id`),
  CONSTRAINT `fk_role_permissions_1` FOREIGN KEY (`role_id`) REFERENCES `roles` (`id`),
  CONSTRAINT `fk_role_permissions_2` FOREIGN KEY (`permission_id`) REFERENCES `permissions` (`id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;

CREATE TABLE `roles` (
  `id` bigint unsigned NOT NULL AUTO_INCREMENT COMMENT 'Khóa nội bộ tự tăng.',
  `code` varchar(32) NOT NULL COMMENT 'Mã MEMBER, STAFF hoặc ADMIN.',
  `label` varchar(100) NOT NULL COMMENT 'Nhãn hiển thị.',
  PRIMARY KEY (`id`),
  UNIQUE KEY `uq_roles_1` (`code`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;

CREATE TABLE `room_cohosts` (
  `room_id` bigint unsigned NOT NULL COMMENT 'Phòng, duy nhất một chủ phụ.',
  `account_id` bigint unsigned NOT NULL COMMENT 'Thành viên đang được bổ nhiệm.',
  `assigned_by` bigint unsigned NOT NULL COMMENT 'Host thực hiện bổ nhiệm.',
  `assigned_at` datetime(6) NOT NULL DEFAULT CURRENT_TIMESTAMP(6) COMMENT 'Thời điểm bổ nhiệm UTC.',
  PRIMARY KEY (`room_id`),
  KEY `idx_room_cohosts_member` (`room_id`,`account_id`),
  KEY `idx_room_cohosts_actor` (`assigned_by`),
  CONSTRAINT `fk_room_cohosts_actor` FOREIGN KEY (`assigned_by`) REFERENCES `accounts` (`id`),
  CONSTRAINT `fk_room_cohosts_member` FOREIGN KEY (`room_id`, `account_id`) REFERENCES `room_members` (`room_id`, `account_id`),
  CONSTRAINT `fk_room_cohosts_room` FOREIGN KEY (`room_id`) REFERENCES `rooms` (`id`),
  CONSTRAINT `ck_room_cohosts_actor` CHECK ((`account_id` <> `assigned_by`))
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;

CREATE TABLE `room_invites` (
  `id` bigint unsigned NOT NULL AUTO_INCREMENT COMMENT 'Khóa nội bộ tự tăng.',
  `room_id` bigint unsigned NOT NULL COMMENT 'Phòng đích.',
  `token_hash` binary(32) NOT NULL COMMENT 'LINK: băm token; DIRECT: băm định danh yêu cầu ổn định, không dùng để vào phòng.',
  `created_at` datetime(6) NOT NULL DEFAULT CURRENT_TIMESTAMP(6) COMMENT 'Mốc phát hành UTC do server chọn.',
  `expires_at` datetime(6) DEFAULT NULL COMMENT 'DIRECT bắt buộc bằng created_at + 5 phút; LINK chính sách riêng.',
  `revoked_at` datetime(6) DEFAULT NULL COMMENT 'Thời điểm thu hồi.',
  `sender_id` bigint unsigned DEFAULT NULL COMMENT 'Người gửi; chỉ NULL đối với LINK lịch sử chưa xác minh người tạo.',
  `recipient_id` bigint unsigned DEFAULT NULL COMMENT 'Người nhận DIRECT; LINK không có người nhận cố định.',
  `invite_type` enum('LINK','DIRECT') NOT NULL DEFAULT 'LINK' COMMENT 'Loại lời mời.',
  `status` enum('PENDING','ACCEPTED','DECLINED','EXPIRED','REVOKED') NOT NULL DEFAULT 'PENDING' COMMENT 'Trạng thái nghiệp vụ, không lưu TIMEOUT hay DISMISSED.',
  `responded_at` datetime(6) DEFAULT NULL COMMENT 'Mốc chấp nhận hoặc từ chối DIRECT.',
  PRIMARY KEY (`id`),
  UNIQUE KEY `uq_room_invites_1` (`token_hash`),
  UNIQUE KEY `uq_room_invites_recipient` (`id`,`recipient_id`),
  KEY `idx_room_invites_1` (`room_id`),
  KEY `idx_room_invites_sender` (`sender_id`),
  KEY `idx_room_invites_recipient` (`recipient_id`,`status`,`expires_at`),
  CONSTRAINT `fk_room_invites_1` FOREIGN KEY (`room_id`) REFERENCES `rooms` (`id`),
  CONSTRAINT `fk_room_invites_recipient` FOREIGN KEY (`recipient_id`) REFERENCES `accounts` (`id`),
  CONSTRAINT `fk_room_invites_sender` FOREIGN KEY (`sender_id`) REFERENCES `accounts` (`id`),
  CONSTRAINT `ck_room_invites_1` CHECK (((`expires_at` is null) or (`expires_at` > `created_at`))),
  CONSTRAINT `ck_room_invites_expired` CHECK (((`status` <> _utf8mb4'EXPIRED') or (`expires_at` is not null))),
  CONSTRAINT `ck_room_invites_response` CHECK (((`status` in (_utf8mb4'ACCEPTED',_utf8mb4'DECLINED')) = (`responded_at` is not null))),
  CONSTRAINT `ck_room_invites_response_time` CHECK (((`responded_at` is null) or ((`responded_at` >= `created_at`) and (`responded_at` < `expires_at`)))),
  CONSTRAINT `ck_room_invites_revoke_time` CHECK (((`revoked_at` is null) or (`revoked_at` >= `created_at`))),
  CONSTRAINT `ck_room_invites_revoked` CHECK (((`status` = _utf8mb4'REVOKED') = (`revoked_at` is not null))),
  CONSTRAINT `ck_room_invites_type` CHECK ((((`invite_type` = _utf8mb4'LINK') and (`recipient_id` is null) and (`status` not in (_utf8mb4'ACCEPTED',_utf8mb4'DECLINED'))) or ((`invite_type` = _utf8mb4'DIRECT') and (`sender_id` is not null) and (`recipient_id` is not null) and (`sender_id` <> `recipient_id`) and (`expires_at` is not null))))
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;

CREATE TABLE `room_members` (
  `room_id` bigint unsigned NOT NULL COMMENT 'Phòng tham gia.',
  `account_id` bigint unsigned NOT NULL COMMENT 'Tài khoản tham gia.',
  `join_seq` int unsigned NOT NULL COMMENT 'Thứ tự chia tiền, bắt đầu từ 1.',
  `joined_at` datetime(6) NOT NULL DEFAULT CURRENT_TIMESTAMP(6) COMMENT 'Mốc tham gia.',
  PRIMARY KEY (`room_id`,`account_id`),
  UNIQUE KEY `uq_room_members_1` (`room_id`,`join_seq`),
  KEY `idx_room_members_1` (`account_id`),
  CONSTRAINT `fk_room_members_1` FOREIGN KEY (`room_id`) REFERENCES `rooms` (`id`),
  CONSTRAINT `fk_room_members_2` FOREIGN KEY (`account_id`) REFERENCES `accounts` (`id`),
  CONSTRAINT `ck_room_members_1` CHECK ((`join_seq` > 0))
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;

CREATE TABLE `rooms` (
  `id` bigint unsigned NOT NULL AUTO_INCREMENT COMMENT 'Khóa nội bộ tự tăng.',
  `host_id` bigint unsigned NOT NULL COMMENT 'Tài khoản tạo phòng, phải là thành viên thứ nhất.',
  `name` varchar(140) NOT NULL COMMENT 'Tên buổi chơi.',
  `starts_at` datetime(6) NOT NULL COMMENT 'Thời gian dự kiến theo UTC.',
  `budget` decimal(18,0) NOT NULL COMMENT 'Trần chi tiêu VND.',
  `state` enum('OPEN','LOCKED','ORDERED','CANCELLED') NOT NULL DEFAULT 'OPEN' COMMENT 'Trạng thái phòng.',
  `version` bigint unsigned NOT NULL DEFAULT '1' COMMENT 'Tăng sau mỗi thay đổi thành công.',
  `created_at` datetime(6) NOT NULL DEFAULT CURRENT_TIMESTAMP(6) COMMENT 'Lúc tạo phòng.',
  PRIMARY KEY (`id`),
  UNIQUE KEY `uq_rooms_1` (`id`,`host_id`),
  KEY `idx_rooms_1` (`host_id`,`state`),
  CONSTRAINT `fk_rooms_1` FOREIGN KEY (`host_id`) REFERENCES `accounts` (`id`),
  CONSTRAINT `ck_rooms_1` CHECK ((`budget` > 0)),
  CONSTRAINT `ck_rooms_2` CHECK ((`version` > 0))
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;

CREATE TABLE `sessions` (
  `id` bigint unsigned NOT NULL AUTO_INCREMENT COMMENT 'Khóa nội bộ tự tăng.',
  `account_id` bigint unsigned NOT NULL COMMENT 'Chủ phiên.',
  `token_hash` binary(32) NOT NULL COMMENT 'Dấu băm 32 byte duy nhất.',
  `created_at` datetime(6) NOT NULL DEFAULT CURRENT_TIMESTAMP(6) COMMENT 'Bắt đầu phiên.',
  `expires_at` datetime(6) NOT NULL COMMENT 'Hạn sử dụng.',
  `revoked_at` datetime(6) DEFAULT NULL COMMENT 'Thời điểm đăng xuất hoặc thu hồi.',
  PRIMARY KEY (`id`),
  UNIQUE KEY `uq_sessions_1` (`token_hash`),
  KEY `idx_sessions_1` (`account_id`,`expires_at`),
  CONSTRAINT `fk_sessions_1` FOREIGN KEY (`account_id`) REFERENCES `accounts` (`id`),
  CONSTRAINT `ck_sessions_1` CHECK ((`expires_at` > `created_at`))
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;

CREATE TABLE `skus` (
  `id` bigint unsigned NOT NULL AUTO_INCREMENT COMMENT 'Khóa nội bộ tự tăng.',
  `product_id` bigint unsigned NOT NULL COMMENT 'Mẫu hàng gốc.',
  `code` varchar(96) NOT NULL COMMENT 'Mã SKU duy nhất.',
  `variant` varchar(180) NOT NULL COMMENT 'Tên biến thể hoặc đơn vị bán.',
  `specs` json NOT NULL COMMENT 'Thông số JSON theo danh mục; thiếu trường bắt buộc trả UNKNOWN.',
  `unit_price` decimal(18,0) DEFAULT NULL COMMENT 'Giá bán theo đồng. Chưa xác minh để trống.',
  `status` enum('DRAFT','LIVE','HIDDEN') NOT NULL DEFAULT 'DRAFT' COMMENT 'Chỉ LIVE được cân nhắc đặt.',
  `approved_by` bigint unsigned DEFAULT NULL COMMENT 'Quản trị viên duyệt bán.',
  `approved_at` datetime(6) DEFAULT NULL COMMENT 'Thời điểm duyệt giá hiện hành.',
  `version` bigint unsigned NOT NULL DEFAULT '1' COMMENT 'Phiên bản để phát hiện thay đổi giữa lúc duyệt.',
  `code_locked` tinyint unsigned NOT NULL DEFAULT '1',
  PRIMARY KEY (`id`),
  UNIQUE KEY `uq_skus_1` (`code`),
  KEY `idx_skus_1` (`product_id`,`status`),
  KEY `idx_skus_2` (`status`,`unit_price`),
  KEY `idx_skus_3` (`approved_by`),
  CONSTRAINT `fk_skus_1` FOREIGN KEY (`product_id`) REFERENCES `products` (`id`),
  CONSTRAINT `fk_skus_2` FOREIGN KEY (`approved_by`) REFERENCES `accounts` (`id`),
  CONSTRAINT `ck_skus_1` CHECK (((`unit_price` is null) or (`unit_price` >= 0))),
  CONSTRAINT `ck_skus_2` CHECK (((`status` <> _utf8mb4'LIVE') or ((`unit_price` is not null) and (`approved_by` is not null) and (`approved_at` is not null))))
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;

CREATE TABLE `source_map` (
  `source_name` varchar(48) NOT NULL COMMENT 'Định danh nguồn, ví dụ PC_PICKER.',
  `external_id` varchar(96) NOT NULL COMMENT 'ID tại nguồn, không phải SKU mới.',
  `sku_id` bigint unsigned DEFAULT NULL COMMENT 'Chỉ liên kết sau khi so biến thể.',
  `raw_price` decimal(19,4) DEFAULT NULL COMMENT 'Giá thô, không quy đổi tự động.',
  `currency` varchar(3) DEFAULT NULL COMMENT 'Mã tiền tệ đã xác minh, để trống nếu chưa biết.',
  `state` enum('PENDING','MATCHED','REJECTED') NOT NULL DEFAULT 'PENDING' COMMENT 'Kết quả rà soát.',
  `reviewer_id` bigint unsigned DEFAULT NULL COMMENT 'Người kiểm duyệt ánh xạ.',
  `reviewed_at` datetime(6) DEFAULT NULL COMMENT 'Lúc đối chiếu.',
  PRIMARY KEY (`source_name`,`external_id`),
  KEY `idx_source_map_1` (`sku_id`),
  KEY `idx_source_map_2` (`reviewer_id`),
  CONSTRAINT `fk_source_map_1` FOREIGN KEY (`sku_id`) REFERENCES `skus` (`id`),
  CONSTRAINT `fk_source_map_2` FOREIGN KEY (`reviewer_id`) REFERENCES `accounts` (`id`),
  CONSTRAINT `ck_source_map_1` CHECK (((`state` <> _utf8mb4'MATCHED') or ((`sku_id` is not null) and (`reviewer_id` is not null) and (`reviewed_at` is not null))))
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;

CREATE TABLE `stock_moves` (
  `id` bigint unsigned NOT NULL AUTO_INCREMENT COMMENT 'Khóa nội bộ tự tăng.',
  `sku_id` bigint unsigned NOT NULL COMMENT 'SKU vật lý.',
  `order_id` bigint unsigned DEFAULT NULL COMMENT 'Đơn gốc với bán hoặc hoàn.',
  `actor_id` bigint unsigned NOT NULL COMMENT 'Tài khoản thực hiện.',
  `kind` enum('RECEIPT','SALE','RETURN','ADJUST') NOT NULL,
  `before_qty` int unsigned NOT NULL COMMENT 'Tồn trước.',
  `delta` bigint NOT NULL COMMENT 'Lượng có dấu.',
  `after_qty` int unsigned NOT NULL COMMENT 'Tồn sau.',
  `reason` varchar(255) NOT NULL COMMENT 'Lý do biến động.',
  `created_at` datetime(6) NOT NULL DEFAULT CURRENT_TIMESTAMP(6) COMMENT 'Mốc ghi.',
  `request_key` varbinary(64) DEFAULT NULL,
  `source_code` varbinary(48) DEFAULT NULL,
  `document_ref` varbinary(96) DEFAULT NULL,
  `document_line` varbinary(48) DEFAULT NULL,
  `receipt_version_after` bigint unsigned DEFAULT NULL,
  `order_line_id` bigint unsigned DEFAULT NULL,
  `source_ref` varbinary(96) DEFAULT NULL,
  `reason_code` varbinary(24) DEFAULT NULL,
  `expected_version` bigint unsigned DEFAULT NULL,
  PRIMARY KEY (`id`),
  UNIQUE KEY `uq_ops_request` (`actor_id`,`kind`,`request_key`),
  UNIQUE KEY `uq_ops_document` (`source_code`,`document_ref`,`document_line`),
  UNIQUE KEY `uq_c_source` (`kind`,`source_ref`),
  KEY `idx_stock_moves_1` (`sku_id`,`created_at`),
  KEY `idx_stock_moves_2` (`actor_id`),
  KEY `ix_c_order` (`order_id`,`sku_id`,`kind`),
  KEY `fk_move_line` (`order_line_id`),
  CONSTRAINT `fk_move_line` FOREIGN KEY (`order_line_id`) REFERENCES `order_lines` (`id`),
  CONSTRAINT `fk_stock_moves_1` FOREIGN KEY (`order_id`) REFERENCES `orders` (`id`),
  CONSTRAINT `fk_stock_moves_2` FOREIGN KEY (`actor_id`) REFERENCES `accounts` (`id`),
  CONSTRAINT `fk_stock_moves_3` FOREIGN KEY (`sku_id`) REFERENCES `inventory` (`sku_id`),
  CONSTRAINT `ck_c_kind` CHECK ((((`kind` = _utf8mb4'RECEIPT') and (`order_id` is null) and (`order_line_id` is null) and (`delta` > 0)) or ((`kind` = _utf8mb4'SALE') and (`order_id` is not null) and (`order_line_id` is not null) and (`delta` < 0)) or ((`kind` = _utf8mb4'RETURN') and (`order_id` is not null) and (`order_line_id` is not null) and (`delta` > 0)) or ((`kind` = _utf8mb4'ADJUST') and (`order_id` is null) and (`order_line_id` is null) and (`delta` <> 0)))),
  CONSTRAINT `ck_c_meta` CHECK (((`request_key` is not null) and (length(`request_key`) > 0) and (`request_key` = trim(`request_key`)) and (((`kind` = _utf8mb4'RECEIPT') and (`source_code` is not null) and (length(`source_code`) > 0) and (`source_code` = trim(`source_code`)) and (`document_ref` is not null) and (length(`document_ref`) > 0) and (`document_ref` = trim(`document_ref`)) and (`document_line` is not null) and (length(`document_line`) > 0) and (`document_line` = trim(`document_line`)) and (`receipt_version_after` is not null) and (`receipt_version_after` > 0) and (`source_ref` is null) and (`reason_code` is null) and (`expected_version` is null)) or ((`kind` <> _utf8mb4'RECEIPT') and (`source_code` is null) and (`document_ref` is null) and (`document_line` is null) and (`receipt_version_after` is null) and (`source_ref` is not null) and (length(`source_ref`) > 0) and (`source_ref` = trim(`source_ref`)) and (`expected_version` is not null) and (`expected_version` > 0) and (`reason_code` is not null) and (((`kind` = _utf8mb4'ADJUST') and (`reason_code` in (_utf8mb4'DAMAGED',_utf8mb4'LOST',_utf8mb4'EXPIRED',_utf8mb4'STOCKTAKE',_utf8mb4'DATA_CORRECTION',_utf8mb4'OTHER'))) or ((`kind` = _utf8mb4'SALE') and (`reason_code` = _utf8mb4'CHECKOUT')) or ((`kind` = _utf8mb4'RETURN') and (`reason_code` in (_utf8mb4'CUSTOMER_RETURN',_utf8mb4'CANCEL')))))))),
  CONSTRAINT `ck_stock_moves_1` CHECK (((cast(`before_qty` as signed) + `delta`) = `after_qty`)),
  CONSTRAINT `ck_stock_moves_2` CHECK ((char_length(trim(`reason`)) > 0))
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;

CREATE TABLE `stock_sale_allocations` (
  `order_line_id` bigint unsigned NOT NULL,
  `sku_id` bigint unsigned NOT NULL,
  `order_id` bigint unsigned NOT NULL,
  `sold_qty` int unsigned NOT NULL,
  `returned_qty` int unsigned NOT NULL DEFAULT '0',
  PRIMARY KEY (`order_line_id`,`sku_id`),
  KEY `ix_alloc_order` (`order_id`,`sku_id`,`order_line_id`),
  KEY `fk_alloc_sku` (`sku_id`),
  CONSTRAINT `fk_alloc_line` FOREIGN KEY (`order_line_id`) REFERENCES `order_lines` (`id`),
  CONSTRAINT `fk_alloc_order` FOREIGN KEY (`order_id`) REFERENCES `orders` (`id`),
  CONSTRAINT `fk_alloc_sku` FOREIGN KEY (`sku_id`) REFERENCES `inventory` (`sku_id`),
  CONSTRAINT `ck_alloc_qty` CHECK (((`sold_qty` > 0) and (`returned_qty` <= `sold_qty`)))
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;

SET SESSION foreign_key_checks=@previous_fk_checks;
