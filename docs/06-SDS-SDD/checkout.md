# Đặt đơn, thử lại và hoàn tồn

BP-07 đến BP-09 · FR-ORD-002 đến 007 · FR-OPS-002 đến 006 · AT-05 đến 07

Mục tiêu là một lần xác nhận tạo tối đa một đơn, kể cả khi mất mạng sau lúc ghi. Phạm vi hiện tại chỉ mô phỏng thanh toán trong hệ thống. Không tích hợp cổng thanh toán thực.

## Luồng xác nhận đề xuất

1. Xác thực người đặt. Chuẩn hóa yêu cầu gồm giỏ, phiên bản, phòng nếu có, lựa chọn giao hàng, ưu đãi và số tiền đã duyệt. Tính payload_hash ở máy chủ. Tra checkout_attempts bằng buyer_id và request_key trước khi đánh giá lại tồn.
2. Nếu là yêu cầu mới, tạo bản ghi PENDING với khóa duy nhất trong giao dịch ngắn. Khi hai yêu cầu đụng khóa, đọc lại lần ghi đã tồn tại. Giữ nguyên khóa khi mất phản hồi.
3. Trong giao dịch xử lý, khóa lần gửi và kiểm tra trạng thái. Với đơn nhóm, khóa phòng và kiểm tra chủ chính hiện tại. Khóa giỏ, SKU và tồn theo thứ tự cố định. Đọc lại quyền, phiên bản, giá, phí, trần và tồn. Gộp phần combo và món lẻ theo thành phần. Loại gói thuê mẫu khỏi lượng bán.
4. Nếu mô phỏng thất bại, lưu FAILED cùng lý do, giữ giỏ và kho. Nếu thành công, ghi đơn, dòng hàng, địa chỉ, phần chia, xuất kho và lịch sử. Đánh dấu COMMITTED, đặt phòng thành ORDERED nếu có, làm rỗng giỏ đã xử lý và tăng phiên bản trước khi commit.
5. Nếu ghi lỗi, rollback toàn bộ giao dịch xử lý. Nếu kết quả commit chưa rõ, tra lại đúng khóa trước khi báo lỗi cuối. Không tự giải phóng PENDING chỉ vì mất phản hồi. Cách phục hồi và thời hạn giữ khóa chờ R03, R04.

## Quy tắc phản hồi

| Trường hợp | Hành vi |
| --- | --- |
| Cùng khóa, cùng nội dung | Trả kết quả cuối đã lưu hoặc trạng thái đang xử lý. Không tạo lần ghi thứ hai. |
| Cùng khóa, nội dung khác | Báo xung đột. Yêu cầu tra kết quả cũ và duyệt lại trước khi bắt đầu lần mới. |
| Giá thay đổi hoặc thiếu tồn | Kết thúc lần gửi với lý do cụ thể. Không ghi đơn một phần. Giá đổi sau khóa còn chờ R02. |
| Hai khóa khác nhau | Kiểm tra lại phiên bản giỏ sau khóa. Phòng đã có đơn hoặc giỏ đã xử lý không tạo đơn nữa. |

## Hủy đơn

Khóa đơn trước khi đổi trạng thái. Kiểm tra quyền và phiên bản rồi hoàn theo từng dòng SALE của chính đơn đó. Mỗi SKU chỉ ghi một RETURN. Lưu lịch sử, lý do và thời điểm hủy mô phỏng trong cùng giao dịch. Không mở lại phòng đã đặt. Xem [điều kiện hủy](../04-srs/ORDER_RULES.md) và Q04.
