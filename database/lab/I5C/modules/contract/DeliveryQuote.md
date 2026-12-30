# API-DEL-040 • deliveryQuote

Hợp đồng GraphQL tại ab39c9e nhận cartId và address gồm recipient, phone, address. Kết quả chỉ có fee, mode, requiresApproval. Dùng i4m_api trong LAB với kết nối sạch, autocommit bật. Bind token phiên do server xác thực và bốn tham số còn lại theo đúng thứ tự. Không ghi token, số điện thoại hoặc địa chỉ vào log.

```sql
CALL gear_delivery_lab.delivery_quote(?, ?, ?, ?, ?);
```

| Phạm vi | LAB hiện có | Quyết định còn thiếu |
|---|---|---|
| Giỏ cá nhân | Chủ giỏ, phí 0 VND theo checkout_order. Đơn tham chiếu không có delivery_snapshots. | Không dùng để hứa giao miễn phí. Phải thống nhất phí và bổ sung lưu địa chỉ trước khi cho đặt giao tận nơi. |
| Giỏ phòng | Host chính còn trong phòng OPEN hoặc LOCKED, phí cố định 30.000 VND theo checkout_room. | Báo phí khi OPEN chỉ để tham khảo. Chốt đơn vẫn cần LOCKED và xác nhận tổng. |

Bản thử trả fee, fee_mode FIXED, requiresApproval 0 và hai phiên bản nội bộ cartVersion, roomVersion. Ánh xạ fee_mode sang mode và cờ 0 sang false. Không trả hai phiên bản dưới dạng trường mới trong DeliveryQuote. Vẫn cần approvedDeliveryFee khi checkout. Không có tuyến dự phòng hay tự động chấp nhận phí khi lỗi.

## Phạm vi dữ liệu thử

Dùng LAB-ZONE-A làm chuỗi địa chỉ tổng hợp. Khớp chính xác sau khi bỏ khoảng trắng hai đầu. LAB-EXPIRED và LAB-FUTURE mô phỏng chính sách ngoài khoảng hiệu lực UTC [starts_at, ends_at). Chuỗi khác trả OUT_OF_ZONE. Không suy ra khoảng cách hoặc vùng địa lý từ địa chỉ thật. Script không gọi bản đồ hay dịch vụ vận chuyển.

Kiểm tra tên 1–120 ký tự, địa chỉ 1–500 ký tự, điện thoại 9–15 chữ số ASCII có thể bắt đầu bằng dấu cộng. Giữ số 0 đầu. Loại ký tự điều khiển. Khi triển khai, áp dụng cùng quy tắc chuẩn hóa ở báo giá và checkout.

- DENIED, ROOM_CLOSED, EMPTY_CART và INVALID_ADDRESS cần xử lý riêng. Tránh tiết lộ chủ giỏ.
- OUT_OF_ZONE hoặc POLICY_INACTIVE phải dừng báo phí. Không dùng số 0 để thay thế lỗi. Vì DeliveryQuote! chưa có trường lỗi, nhóm API cần thống nhất mã lỗi GraphQL hoặc payload mới.
- Chưa kiểm tra TTL của từng quoteToken. I.4N cần gắn báo giá với người mua, giỏ và phiên bản, phòng, địa chỉ, biểu phí, coupon, tiền tệ và hạn dùng. Khi thay đổi giá hoặc hết hạn, yêu cầu xác nhận lại.

## Bằng chứng

Kiểm tra phí và sự tồn tại của địa chỉ trên hai đơn đã tạo trong I.2I và I.4E. Truy vấn báo phí trên các giỏ thử khác còn sử dụng được. Đối chiếu dữ liệu 9 bảng trước và sau từng nhóm đọc. Việc khóa phòng có chủ đích nằm giữa hai nhóm. Chưa chạy checkout bằng chính báo giá mới hoặc kiểm thử resolver.
