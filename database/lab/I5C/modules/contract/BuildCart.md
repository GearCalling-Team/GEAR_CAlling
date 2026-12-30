# API-PCB-017 • addBuildToCart

Dùng s_builder_api với kết nối sạch bật autocommit. Phiên do server cung cấp. Bind versionId của bản đã lưu, cartId cá nhân và expectedCartVersion. Ở đây cần ID phiên bản, khác với version_no trong build_save. Không âm thầm bỏ expectedRoomVersion khi client yêu cầu giỏ phòng. Phạm vi LAB chỉ hỗ trợ giỏ cá nhân.

```sql
CALL gear_write.build_to_cart(?, ?, ?, ?);
```

Đọc hết các tập kết quả. ADDED/version xác nhận đã thay đổi. Đọc lại myCart bằng pool đọc đúng quyền để dựng CartPayload. API cần xử lý snapshot mới hơn nếu có thay đổi xen kẽ.

| Mã | Cách xử lý đề xuất |
|---|---|
| DENIED | Kiểm tra phiên và sở hữu. Không tiết lộ tài nguyên người khác. |
| STALE_CART | Tải lại giỏ. Không tự tăng version rồi gọi lại vì mỗi lần thành công đều cộng số lượng. |
| INCOMPATIBLE | Hiển thị lại kiểm tra cấu hình. SQL có thể dùng cùng mã cho cấu hình thiếu linh kiện. |
| PRICE_CHANGED | Yêu cầu xác nhận giá và lưu phiên bản mới nếu giá tham khảo đã cũ. |
| SHORT hoặc UNAVAILABLE | Xem lại tồn có sẵn và lượng đã có trong giỏ. Không giữ chỗ khi thêm giỏ. |
| Lỗi SQL hoặc mất phản hồi | Đọc lại giỏ và phiên bản trước khi thử tiếp. Không trả lỗi SQL thô. |

Phép thử I.4J dùng CPU, bo mạch, hai bộ RAM, SSD, nguồn và vỏ với tổng 12.500.000 VND. Giỏ có sẵn một CPU 3.200.000 VND. Kỳ vọng sau khi thêm là 6 dòng, 8 đơn vị, tổng 15.700.000 VND. Hai lần gọi cùng phiên bản chỉ được cộng một lần. Không sinh đơn hoặc trừ kho. Kịch bản không xác nhận thanh toán cấu hình, giỏ phòng hoặc chống phát lại với phiên bản mới.
