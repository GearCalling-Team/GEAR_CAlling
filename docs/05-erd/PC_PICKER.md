# PC_PICKER · Cấu trúc nguồn

MySQL 8.0.46. Tổng hợp từ 9 tệp CSV ban đầu và 4 kết quả truy vấn danh mục. Metadata cho thấy 8 bảng và 2 view. Kiểu trong tệp nguồn chỉ ở mức tên, chưa có độ dài, khóa, biểu thức sinh cột hay cấu hình quyền MySQL. Ba trigger đều liên quan đến build_items. Chưa có bằng chứng về việc tự duyệt địa chỉ.

| Đối tượng | Loại | Cột và kiểu |
| --- | --- | --- |
| brands | BASE TABLE | id (int), name (varchar), logo_url (varchar) |
| build_items | BASE TABLE | build_id (varchar), product_id (bigint), quantity (int) |
| builds | BASE TABLE | id (varchar), user_id (bigint), title (varchar), total_price (decimal), total_tdp (int), is_public (tinyint), created_at (timestamp), updated_at (timestamp) |
| categories | BASE TABLE | id (int), name (varchar), slug (varchar) |
| product_prices | BASE TABLE | id (bigint), product_id (bigint), retailer_id (int), price (decimal), product_url (varchar), updated_at (timestamp) |
| products | BASE TABLE | id (bigint), category_id (int), brand_id (int), name (varchar), slug (varchar), image_url (varchar), base_price (decimal), specs (json), v_socket (varchar), v_ram_type (varchar), v_form_factor (varchar), v_tdp (int), created_at (timestamp), v_wattage (int), v_chipset (varchar), v_capacity (varchar) |
| retailers | BASE TABLE | id (int), name (varchar), website_url (varchar) |
| users | BASE TABLE | id (bigint), email (varchar), password_hash (varchar), username (varchar), created_at (timestamp), avatar_url (varchar) |
| vw_build_details | VIEW | build_id (varchar), build_title (varchar), total_price (decimal), total_tdp (int), product_id (bigint), product_name (varchar), image_url (varchar), category_name (varchar), base_price (decimal), quantity (int), subtotal (decimal) |
| vw_product_catalog | VIEW | id (bigint), product_name (varchar), image_url (varchar), category_id (int), category_name (varchar), brand_id (int), brand_name (varchar), base_price (decimal), v_socket (varchar), v_ram_type (varchar), v_chipset (varchar), v_tdp (int), specs (json) |

## Routine và trigger

- FUNCTION · fn_get_build_total_price · READS SQL DATA
- FUNCTION · fn_get_build_total_tdp · READS SQL DATA
- PROCEDURE · sp_check_build_compatibility · CONTAINS SQL
- PROCEDURE · sp_recalculate_build · CONTAINS SQL
- TRIGGER · trg_after_build_item_delete · AFTER DELETE ON build_items
- TRIGGER · trg_after_build_item_insert · AFTER INSERT ON build_items
- TRIGGER · trg_after_build_item_update · AFTER UPDATE ON build_items

## Đối chiếu đề xuất

| Nguồn | Đích | Điều kiện |
| --- | --- | --- |
| categories, brands, retailers | Bảng cùng tên | Danh mục theo slug, tên hãng và nhà bán cần chuẩn hóa. ID 11 ở seed cũ là CPU Cooler, CSV là Speaker. CPU Cooler nay là ID 14. |
| products | products, skus, source_map | Giữ mã ngoài theo nguồn. Đối chiếu hãng, danh mục, model và biến thể. Giữ nguyên giá thô. Dòng chưa rõ để PENDING. |
| product_prices | offers | Ba báo giá cho ID 5. So tên sản phẩm, biến thể, URL, thời điểm và tiền tệ. Giá nguồn không tự cập nhật đơn giá bán. |
| users, builds, build_items | accounts, pc_builds, build_versions, build_items | Chưa nhập. Chỉ ánh xạ khi xác nhận quyền sở hữu tài khoản, SKU và phạm vi sử dụng dữ liệu. |
| View và routine | Truy vấn và dịch vụ mới | Không dùng lại quy tắc theo ID danh mục. Kiểm tra dữ liệu thông số trước khi đánh giá tương thích. |

## Danh mục MySQL đã xuất ngày 15/12/2026

Đã đọc 38.968 bản ghi từ almost product on category.csv, tương ứng với products_latest.csv được đề nghị trước đây. Có 38.968 ID và 38.968 slug không trùng theo văn bản. Kiểm tra từng đối tượng specs bằng bộ phân tích JSON cho kết quả 38.968 đối tượng đọc được. Có hai tên sản phẩm xuống dòng và dấu nháy trong JSON cần xử lý khi nhập CSV. Không tách theo từng dòng vật lý hoặc cắt bằng dấu phẩy đơn giản. Đối chiếu được số dòng và số giá dương của cả 16 danh mục với total_category_detail.csv. Tệp JSON cũ có 38.465 dòng thuộc 9 nhóm.

| Danh mục | Tổng | Giá dương | Giá 0 | Có socket | Có TDP | Có loại RAM | Có wattage |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| cpu | 1340 | 565 | 775 | 0 | 1340 | 0 | 0 |
| mainboard | 4249 | 725 | 3524 | 4249 | 0 | 0 | 0 |
| ram | 11323 | 3034 | 8289 | 0 | 0 | 0 | 0 |
| gpu | 5669 | 903 | 4766 | 0 | 0 | 0 | 0 |
| psu | 2681 | 611 | 2070 | 0 | 0 | 0 | 2681 |
| case | 5293 | 1015 | 4278 | 0 | 0 | 0 | 0 |
| case-fan | 100 | 100 | 0 | 0 | 0 | 0 | 0 |
| monitor | 103 | 103 | 0 | 0 | 0 | 0 | 1 |
| keyboard | 100 | 100 | 0 | 0 | 0 | 0 | 0 |
| mouse | 100 | 100 | 0 | 0 | 0 | 0 | 0 |
| speaker | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| microphone | 100 | 100 | 0 | 0 | 0 | 0 | 0 |
| stream-deck | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| cpu-cooler | 1967 | 695 | 1272 | 0 | 0 | 0 | 0 |
| internal-storage | 5473 | 2126 | 3347 | 0 | 0 | 0 | 0 |
| external-storage | 470 | 199 | 271 | 0 | 0 | 0 | 0 |

Các cột thông số là số giá trị khác NULL của cột sinh trong nguồn. Ô bằng 0 có thể là trường không áp dụng cho nhóm đó. Không tự quy đổi thành giá trị kỹ thuật bằng 0.

## Điều kiện nhập thử và công bố

1. Lưu bản xuất gốc nội bộ. Gắn PC_PICKER và source_product_id vào khóa ghép của source_map. Chỉ cập nhật lại bản ghi khi xác định đúng phiên bản nguồn. Lần nhập lặp không tự ghi đè quyết định đã duyệt.
2. Kiểm tra xung đột theo danh mục, hãng, model và biến thể. 14 nhóm có hàng, speaker và stream-deck chưa có hàng. ID 41466 mang tên Asus TUF Gaming VG27AQ nhưng hãng AMD. ID 7 là AMD Ryzen 5 5600 lại có chipset NVIDIA RTX 4070 Ti SUPER và form_factor ATX. Giữ PENDING đến khi có căn cứ sửa.
3. Có 10.376 giá dương và 28.592 giá 0. Không có giá âm hoặc NULL. 9.081 giá có phần thập phân. Chưa xác định tiền tệ. Tách raw_price khỏi unit_price VND. Chỉ chuyển LIVE sau khi có giá bán và người duyệt. Cả ba báo giá đều thuộc ID 5 AMD Ryzen 7 7800X3D. URL Phong Vũ gợi ý Intel i7, hai URL còn lại chỉ dẫn đến trang chủ. Chưa sử dụng làm căn cứ so sánh chính thức.
4. Có 502 đường dẫn ảnh thuộc example.com. Chọn ảnh dự phòng, kiểm tra quyền dùng và khả năng tải trước khi công bố. Chưa kiểm tra từng URL qua mạng.
5. Không nhập dữ liệu tài khoản hoặc avatar theo luồng này. Chưa có căn cứ để xác nhận SKU nào sẵn sàng bán chỉ từ 4 kết quả xuất.

## Kiểm tra PC Builder trước khi chuyển cả bộ vào giỏ

| FR | Quan sát từ dữ liệu và mã nguồn | Hành vi đề xuất |
| --- | --- | --- |
| FR-PCB-001 | productService.js dòng 50–68 trên main chỉ so socket khi có cả hai phía. Cả 1.340 CPU đều thiếu socket. | Thiếu một phía trả UNKNOWN, khác nhau trả INCOMPATIBLE. Chỉ xác nhận quy tắc này đạt khi hai giá trị chuẩn hóa khớp. |
| FR-PCB-002 | buildService.js dòng 43–49 đọc v_ram_type. Tất cả bo và RAM đều thiếu trường này. RAM có speed và modules, bo có memory_slots. | Chỉ dùng chuẩn DDR đã xác minh. Kiểm tra cách ghi số thanh và dung lượng theo đơn vị bán trước khi tính. Xem ví dụ bên dưới. |
| FR-PCB-003 | 5.009/5.669 GPU có length, chỉ 1/5.293 vỏ có max_gpu_length_mm. | Kiểm tra chuẩn bo, vỏ và iGPU theo SRS. Kiểm tra kích thước GPU là đề xuất mở rộng, cần thống nhất đơn vị. |
| FR-PCB-004 | 1.340 CPU có TDP, 2.681 nguồn có wattage. GPU chưa có TDP theo bảng đếm. | Khi có GPU cần TDP mà chưa biết, trả UNKNOWN. Chỉ dùng quy tắc demo tổng TDP cộng 100 W khi đủ thông số. |
| FR-PCB-005 và 006 | Giá và thông số còn thiếu. | Lưu được nháp của chủ sở hữu. Khi thêm trọn bộ phải kiểm tra lại tương thích, giá, SKU, tồn và từng lỗi. Nếu bị chặn thì giỏ không đổi. |

Các nhãn UNKNOWN và INCOMPATIBLE là đề xuất cho dịch vụ ở bước 06. Chưa sửa ứng dụng hoặc nhập dữ liệu vào MySQL.

## FR-PCB-002 · Đếm theo đơn vị bán

Đề xuất lưu thông số đã xác minh trong `skus.specs`. Với bo mạch, cần chuẩn DDR và số khe. Với RAM, cần chuẩn DDR và số thanh mỗi đơn vị bán. Để hiển thị tổng GB, phân biệt dung lượng của cả bộ với dung lượng từng thanh. Chưa xác minh được chuẩn DDR thì giữ giá trị chưa biết.

| Dòng trong cùng phiên bản cấu hình | build_items.quantity | Thanh trên một đơn vị bán | Dung lượng một đơn vị bán |
| --- | --- | --- | --- |
| Bộ DDR5 2 × 8 GB | 1 | 2 | 16 GB |
| Thanh DDR5 8 GB | 1 | 1 | 8 GB |

Hai dòng chiếm 3 khe và có tổng 24 GB. Nếu chọn hai bộ cùng SKU thì một dòng có quantity bằng 2, chiếm 4 khe và có tổng 32 GB. Giá tính theo số đơn vị bán. Không nhân lại dung lượng cả bộ với số thanh. Ví dụ dùng dữ liệu giả và giữ nguyên DDL.
