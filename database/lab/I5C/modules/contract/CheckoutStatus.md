# API-ORD-043 • checkoutStatus

Query hiện có tại mốc ab39c9e. Dùng khi mất phản hồi sau checkout mô phỏng. Không tạo khóa mới khi chưa xác định kết quả. Gói LAB chưa triển khai resolver.

```graphql
query RecoverCheckout($key: String!) {
  checkoutStatus(requestKey: $key) { state orderId failureCode }
}
```

Dùng tài khoản LAB i4d_api trên kết nối sạch, autocommit bật. Bind token phiên dạng 32 byte từ ngữ cảnh đăng nhập và requestKey gốc theo đúng byte UTF-8. Không nhận buyerId từ client. Không trim, đổi hoa thường hoặc băm trước. Không ghi token hay khóa vào log. Đọc hết các result set của CALL.

```sql
CALL gear_status_lab.checkout_status(?, ?);
```

| SQL | Hành vi đề xuất cho resolver |
|---|---|
| DENIED | Từ chối, kiểm tra phiên và quyền order.own. Không tiết lộ tài khoản khác. |
| INVALID_KEY | Báo lỗi đầu vào. Khóa dài 1–96 byte và không chỉ gồm dấu cách ASCII. |
| NOT_FOUND | Trả null cho cả khóa lạ và khóa người khác. Không suy ra thanh toán thất bại. |
| COMMITTED | Trả orderId dạng chuỗi. Đọc lại order để lấy trạng thái hiện tại, kể cả CANCELLED. |
| FAILED | Trả orderId null và mã lỗi giới hạn. Không trả nội dung SQL. |
| PENDING | Chưa có kết luận, chờ rồi đọc lại cùng khóa. Chưa có fixture kiểm chứng trạng thái này. |
| Lỗi SQL | Báo lỗi hệ thống, không biến thành NOT_FOUND. |

Kịch bản dùng hai người mua cá nhân I.2I. Thử lại sau đăng xuất, đăng nhập bằng phiên LAB mới, hai lần đọc đồng thời, sai chủ và khóa khác từng byte. So sánh checkout_attempts, orders, carts, cart_lines, inventory, stock_moves và audit_events trước và sau nhóm truy vấn bằng phiên mới.

Chưa thử checkout phòng, tra cứu sau khi dữ liệu được dọn hoặc resolver GraphQL. Cần chốt thời gian giữ khóa và quy tắc retry trước khi mở API. Không cấp quyền đọc bảng trực tiếp cho resolver.
