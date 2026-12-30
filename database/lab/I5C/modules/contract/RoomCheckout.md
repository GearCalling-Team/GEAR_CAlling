# Checkout phòng • Hướng dẫn cho người làm API

Tham chiếu I.2H, gear_service.checkout_room và đề xuất gear_status_lab.checkout_status từ I.4D. Chỉ áp dụng cho thanh toán mô phỏng. Các schema thử chưa cài trên Dev.

Dùng party_api trên kết nối sạch bật autocommit. Bind theo thứ tự dưới đây. Không đưa thông tin phiên, địa chỉ, số điện thoại hoặc khóa yêu cầu vào log.

```sql
CALL gear_service.checkout_room(?,?,?,?,?,?,?,?,?,?,?,?,?);
-- session, roomId, roomVersion, cartId, cartVersion, requestKey, coupon,
-- total, simulation, recipient, phone, address, fee
```

Host khóa phòng rồi lấy lại cả hai phiên bản. Trong phép thử này, 3 suất × 35.000 cộng phí cố định 30.000 thành 135.000 VND. Hai người còn trong phòng được phân bổ 67.500 mỗi người. Chỉ Host thanh toán. Việc phân bổ không tạo thêm giao dịch.

| Phản hồi | Xử lý ở API |
|---|---|
| CREATED/id hoặc REPLAY/id | Trả cùng đơn. Tránh gửi lại thông báo hoặc ghi thêm giao dịch khi replay. |
| REQUEST_CONFLICT | Cùng khóa nhưng nội dung thay đổi. Dừng và đối chiếu yêu cầu gốc. |
| ROOM_ORDERED | Phòng đã đặt đơn. Tra cứu theo khóa ban đầu. |
| FEE_CHANGED, TOTAL_CHANGED hoặc phiên bản cũ | Tải lại giỏ và báo giá để Host xác nhận. |
| PAYMENT_FAILED | Thanh toán mô phỏng thất bại. |
| CHECKOUT_PENDING hoặc mất phản hồi | Giữ nguyên khóa và tra cứu theo người mua. Không tự tạo khóa khác. |
| Lỗi nội bộ | Ẩn nội dung SQL. Tra cứu lại trạng thái trước khi quyết định thử lại. |

Đọc contract/CheckoutStatus.md kèm cập nhật I.4E này. PENDING của checkout_attempts khác với PENDING của orders. Một checkout COMMITTED có thể trỏ tới đơn đang PENDING. Thủ tục phòng thường đổi trạng thái lần thử trong cùng giao dịch. Phép thử chèn một lần thử PENDING độc lập rồi xóa để kiểm chứng quyền đọc. Không kết luận client nhìn thấy thay đổi chưa commit hoặc đã kiểm thử phục hồi sau sự cố.

Phép thử lỗi lịch sử yêu cầu hoàn tác đơn và biến động kho, giữ bản ghi FAILED để phát lại đúng kết quả. checkout_status chỉ trả CHECKOUT_FAILED cho lỗi này. Phép thử đồng thời gửi hai yêu cầu giống nhau, không xác nhận thời lượng chờ khóa. Biểu phí động, checkoutPreview, ánh xạ ORDERED sang PLACED và resolver còn chờ duyệt.
