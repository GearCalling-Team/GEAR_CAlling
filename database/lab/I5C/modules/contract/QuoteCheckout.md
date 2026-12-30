# I5A • API-ORD-041 và API-ORD-042

Đề xuất LAB, chờ chạy MySQL và duyệt nghiệp vụ. Giữ API HOLD.

1. Dùng checkout_preview ở chế độ ISSUE qua i4n_api. Giữ nguyên chuỗi quoteToken 64 ký tự. Preview không giữ tồn. Hạn dùng tối đa 5 phút, có thể ngắn hơn do phiên, coupon hoặc vùng giao.
2. Dùng i5a_api cho gear_service.quoted_order hoặc gear_service.quoted_room với autocommit bật. Truyền biến có tham số theo thứ tự trong consume.sql. Phiên do server xác định. Gửi cartId, cartVersion, requestKey, coupon, tổng VND nguyên, kết quả thanh toán giả lập, người nhận, điện thoại, địa chỉ, phí và token. Với phòng, thêm roomId và roomVersion ngay sau phiên. Không ghi token hoặc dữ liệu nhận hàng vào log.
3. Khi mất phản hồi, gửi lại đúng key và dữ liệu gốc. CREATED/id và REPLAY/id cùng chỉ một đơn. Kiểm tra phiên và quyền vẫn bắt buộc. Đổi nội dung cùng key trả REQUEST_CONFLICT. Trạng thái lần thử chỉ được lưu theo thời hạn của checkout gốc.
4. Với key mới, claim_quote khóa bản ghi báo giá theo người mua, kiểm tra giỏ và phòng, đối chiếu giá, thành viên, địa chỉ, phí, coupon và hạn. QUOTE_USED, EXPIRED, QUOTE_CHANGED hoặc APPROVAL_MISMATCH yêu cầu xem lại báo giá. Không tự gửi đơn với tổng mới.
5. Trong LAB, PAYMENT_FAILED lưu lần thử thất bại và dùng hết token. Thử thanh toán mới cần báo giá và key mới. Lỗi SQL khi ghi lịch sử phải hoàn tác cả token và đơn. Đơn cá nhân thử lưu địa chỉ FIXED phí 0, phòng FIXED 30.000 VND. Đây là lựa chọn cần duyệt.
6. Bộ thử chạy hai client song song cho từng cặp yêu cầu. Không đảm bảo lịch xen kẽ cụ thể. Hai đường checkout cũ vẫn tồn tại cho hồi quy và i5a_api không được cấp quyền gọi chúng. Trước triển khai cần chốt thay thế đường cũ, phân quyền, lưu và dọn báo giá, chính sách giao hàng, dữ liệu cá nhân và kiểm thử resolver. Không dùng tài khoản LAB cho ứng dụng.
