# I6D · Danh mục GEAR và SKU

Bằng chứng từ MySQL 8.0.46 trong LAB tạm. SQL ứng dụng và dữ liệu Dev chưa thay đổi.

| Thao tác | Bài thử | Phạm vi còn mở |
|---|---|---|
| API-CAT-009 sku | i4_shop_api đọc gear_read_lab.shop_live theo sku_id. DRAFT và HIDDEN không có hàng trả về. SKU LIVE chưa nhập kho có available = 0. | Chỉ GEAR. Cần chốt phạm vi FOOD, COMBO, RENTAL và cách lọc specs công khai. Không trả tồn chính xác hoặc giá vốn. |
| API-CAT-010 saveProduct | catalog_api gọi gear_service.catalog_draft cho mẫu mới kèm biến thể đầu tiên. Kiểm tra slug xung đột và rollback khi audit lỗi. | ProductInput thiếu slug, kind và SKU đầu tiên. SQL này không lưu imageUrl, không sửa theo id và không tạo mẫu rỗng. |
| API-CAT-011 saveSku | Dùng lại catalog_draft với cùng slug, category, brand, kind và tên để thêm biến thể thứ hai. Mã trùng phải bị từ chối. | Chưa có bằng chứng cập nhật specs theo id và expectedVersion. Không coi SLUG_CONFLICT là yêu cầu sửa tên. |
| API-CAT-012 publishSku | catalog_api gọi gear_service.catalog_status. LIVE dùng giá VND nguyên dương. HIDDEN gửi NULL. Cùng phiên bản chỉ một lần công khai thành công. | Chưa kiểm tra nhánh combo_status hoặc quy đổi tiền. |

Đề xuất thảo luận trước khi tích hợp. Nếu giữ hai mutation riêng, cần đường tạo mẫu độc lập và thêm SKU theo productId. Nếu yêu cầu mỗi mẫu có ít nhất một biến thể, cân nhắc mutation tạo đồng thời. Không tự tạo SKU giả để khớp input. Chỉ gán bằng chứng cho phần thực sự chạy qua SQL. GraphQL resolver vẫn NOT_RUN.
