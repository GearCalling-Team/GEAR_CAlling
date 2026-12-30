# API-ORD-041 • Checkout preview

Đề xuất LAB, chưa áp dụng cho Dev43. Chỉ backend dùng i4n_api, kết nối sạch bật autocommit. Bind token phiên từ ngữ cảnh xác thực. Đọc hết các tập kết quả CALL và chỉ dùng kết quả sau khi lệnh hoàn tất không lỗi. Không ghi thông tin người nhận hay token vào log.

```sql
-- session, cartId, recipient, phone, address, cartVersion, roomVersion, coupon
CALL gear_delivery_lab.checkout_preview(?,?,?,?,?,?,?,?,'ISSUE',NULL,NULL,NULL);
-- Bổ sung quoteToken, approvedTotal, approvedDeliveryFee ở cuối
CALL gear_delivery_lab.checkout_preview(?,?,?,?,?,?,?,?,'VERIFY',?,?,?);
```

ISSUE trả quoteToken, cartId, cartVersion, roomVersion, subtotal, deliveryFee, discount và total. Với phòng, tập thứ hai trả account_id và amount theo join_seq, phần dư chia cho những người đầu tiên. Bổ sung AccountSummary theo quyền ở resolver. Giỏ cá nhân dùng shares rỗng và roomVersion NULL. Giữ ID, phiên bản và số tiền dưới dạng chuỗi nguyên chính xác khi đi qua JavaScript.

- LAB dùng mã vùng giả A và B, phí phòng cố định 30.000 VND và giỏ cá nhân 0 VND theo baseline. Không áp dụng miễn phí giao hàng ngoài LAB. Checkout cá nhân gốc chưa lưu địa chỉ. Chỉ Host chính của phòng LOCKED được xem trước.
- LAB8 giảm tối đa 50.000 VND trên tiền hàng. Với phòng, 105.000 + 30.000 − 50.000 = 85.000 VND. Với giỏ cá nhân, 15.700.000 − 50.000 = 15.650.000 VND.
- ISSUE ghi bản ghi phụ có mã băm token, tài khoản, mã băm ngữ cảnh và hạn dùng. Không lưu địa chỉ thô trong bảng này. Thời hạn đề xuất tối đa 5 phút và kết thúc sớm khi phiên, coupon hoặc chính sách hết hạn. Cần cơ chế dọn bản ghi nếu tích hợp lâu dài.
- VERIFY tính lại ngữ cảnh và kiểm tra số tiền đã đồng ý. INVALID_TOKEN, EXPIRED, QUOTE_CHANGED, APPROVAL_MISMATCH, STALE_CART, STALE_ROOM, PRICE_CHANGED và SHORT yêu cầu xử lý riêng. Không tự chấp nhận mức tiền mới. DENIED không tiết lộ thông tin giỏ. Cần duyệt cách trả lỗi vì CheckoutPreview! có nhiều trường bắt buộc kể cả khi không tính được tổng.
- VERIFY có thể gọi lại. Không coi kết quả này là quyền tạo đơn. Chưa có kiểm tra và tiêu thụ token nguyên tử trong checkout_order hoặc checkout_room. Trong bước tích hợp, xử lý replay theo requestKey trước khi yêu cầu token còn hạn cho đơn mới, khóa dữ liệu liên quan, tính lại, đối chiếu token và tiêu thụ trong cùng giao dịch tạo đơn. Hai yêu cầu với khóa khác nhau không được dùng chung token để đặt hai đơn.
- Chưa thử mua combo, thuê, ngân sách vượt hạn, thanh toán đồng thời bằng token hoặc hết hạn theo thời gian thực. Script chủ động đặt hạn token về quá khứ. Giá thử thay đổi là seen_price của dòng giỏ, không sửa giá danh mục. Không triển khai resolver GraphQL trong gói này.
