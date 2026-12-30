# API-CAT-006 • Đề xuất danh mục công khai

GraphQL tại ab39c9e khai báo categories không có tham số. Đề xuất dùng hợp của Shop (GEAR) và Food (FOOD, COMBO). Chưa có quyết định đưa RENTAL vào danh sách. Nếu giao diện cần lọc từng khu vực, hai cờ in_shop và in_food chỉ dùng trong SQL. Mọi thay đổi SDL cần được duyệt riêng.

Dùng tài khoản i4k_api trong LAB. Chỉ trả id dạng chuỗi, slug và name. Không cấp tài khoản MySQL trực tiếp cho trình duyệt.

```sql
SELECT id, slug, name
FROM gear_read_lab.public_categories
ORDER BY name, id;
```

Danh mục phải có ít nhất một SKU LIVE, có giá và thông tin duyệt. Không lọc theo số lượng tồn vì đây là danh sách để duyệt hàng. Khả năng đặt combo còn phụ thuộc nguyên liệu. Một danh mục có nhiều SKU hoặc nhiều loại hàng chỉ hiện một lần. Giữ riêng hai ID có cùng tên. Khi không còn SKU công khai, danh mục biến mất. Nếu không có dòng, trả mảng rỗng. Lỗi truy vấn cần được ghi nhận riêng.

Kiểm tra danh sách Shop bằng shop_live, Food bằng vw_food_menu và danh sách hợp bằng vw_product_catalog. Các trường hợp giả lập chạy trong một giao dịch quản trị, so khớp từng kết quả rồi rollback. So sánh dữ liệu 7 bảng trước và sau, không so bộ đếm AUTO_INCREMENT. Không đưa các bản ghi mẫu vào Dev.

Chưa chốt chính sách sản phẩm thuê, chưa thử resolver hay giao diện. Nếu chọn categories chỉ cho Shop, giữ truy vấn I.4B và chốt đường đọc riêng cho Food trước khi triển khai.
