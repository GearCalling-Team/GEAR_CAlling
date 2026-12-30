# I6E R1 · Thực đơn, combo và giỏ cá nhân

Bằng chứng từ MySQL 8.0.46 trong LAB tạm. SQL ứng dụng và dữ liệu Dev chưa thay đổi.

| Thao tác | Đường thử SQL | Việc còn mở trước bàn giao |
|---|---|---|
| API-FOD-018 foodMenu | Xem vw_food_menu và vw_food_combo_details bằng tài khoản đọc kiểm thử. Đối chiếu khả năng bán với công thức. | Cần quyền đọc riêng cho API công khai, lọc theo sản phẩm, phân trang 9/12 và giới hạn trường trả về. Không dùng gear_dev cho ứng dụng. |
| API-FOD-019 setFoodLine | cart_api gọi gear_service.cart_set_line trên giỏ cá nhân. Phiên phải thuộc chủ giỏ. Giá không khớp trả PRICE_CHANGED. | CartLineInput chưa có giá đã xem. Chốt nguồn giá và kiểm tra loại SKU vì cart_set_line còn nhận GEAR. Giỏ phòng có đường riêng tại I4C. |
| API-FOD-020 saveCombo | y_catalog_api gọi combo_draft với version 0 để tạo, version hiện tại để sửa bản nháp. combo_status duyệt giá và ẩn. | ComboInput chưa chứa đủ thuộc tính tạo mới. Cần chốt cách lấy category, slug, tên và mã. Không đồng nhất comboId với productId. |
| API-ORD-039 removeCartLine | Trong LAB, ánh xạ lineId sang sku_id từ my_cart_read sau khi kiểm tra chủ, cartId và version. Gửi lượng 0, giá NULL. | Logic ánh xạ hiện ở script. Resolver cần xử lý lineId không tồn tại, đổi phiên bản và phân biệt phòng với giỏ cá nhân. |

## Ca biên dùng chung thành phần

I4E bán 3 phần cơm và I5A bán thêm 3 phần cho đơn phòng khác. Bản cũ chỉ trừ lần đầu. R1 kiểm tra từng phiếu bán, tổng biến động và số dư thực tế 24 − 3 − 3 = 18. Không điều chỉnh dữ liệu kho.

Mỗi combo dùng 2 cơm và 1 trà. Với 18 cơm và 18 trà có thể bán tối đa 9 combo. Dùng 8 combo để thử thêm cơm lẻ. Thêm 3 cơm cần 19 phần, kỳ vọng SHORT. Giảm xuống 2 cơm cần vừa đủ 18 phần, tổng 8 × 75.000 + 2 × 35.000 = 670.000 VND. Không tạo đơn, không trừ kho.

Trong my_cart_read, available có thể NULL cho COMBO. GraphQL Sku.available yêu cầu Boolean. Cần chốt cách tính và xử lý UNKNOWN. Chưa kiểm tra quyền đọc menu dành riêng cho API, phân trang hoặc resolver.
