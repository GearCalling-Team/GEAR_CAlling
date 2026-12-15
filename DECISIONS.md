# Quyết định của nhóm

## Mốc ngày 15/12/2026

- Git · main là nhánh ổn định, develop tích hợp chung. Sáu nhánh feature ban đầu, docs/specification và test/automation đã được tạo. Hai người làm theo từng nhiệm vụ và rà soát thay đổi trước khi tích hợp.
- Phạm vi · BRS và HLR v0.1 giữ nguyên cho việc truy vết. Ước lượng một người trong BRS cũ cần được cập nhật khi lập kế hoạch cho hai người. Không tự nhân đôi công suất.
- Quyền · Áp dụng [ma trận SRS v0.2](docs/04-srs/ACCESS.md) và [phạm vi Admin](docs/04-srs/ADMIN.md) cho các khác biệt về Guest, Member và Admin giữa các tài liệu.
- GAM-OPEN · Đã có nhánh Gaming. SRS v0.2 và game_results hiện yêu cầu phòng. Giao diện v0.7 có khu Gaming riêng. Cần ghi nhận quyết định cụ thể về chơi solo, lưu lịch sử và quyền của Guest trước khi đổi khóa phòng. Đề xuất tách điểm phòng khỏi chơi thử cá nhân.

## Quyết định từ SRS v0.2

Cả 11 mục đang chờ duyệt. Q là phương án từ BRS, R là câu hỏi phát hiện ở 03 kèm hướng đề xuất tại 04. UX-01 là đề xuất về trải nghiệm khách.

### Danh sách mở

| Mã | Nội dung | Ảnh hưởng |
| --- | --- | --- |
| Q01 | Đăng nhập trước khi vào phòng, tính cả chủ và không tính trùng. | IAM, ROM, BUD |
| Q02 | Bằng trần được chốt. Chia phần dư theo thứ tự tham gia, chủ đầu tiên. | BUD, ORD |
| Q03 | Gói mẫu tính theo buổi, không giữ máy. Thanh toán chỉ mô phỏng. | ROM, ORD, OPS |
| Q04 | Người đặt hủy lúc chờ. Nhân viên được hủy đến hết bước chuẩn bị nếu ghi lý do. | OPS |
| Q05 | Phí cố định ở P0. Dự toán xăng dùng nội bộ. Cần chốt mức mẫu và môi trường đo. | DEL, NFR |
| R01 | Chủ phòng muốn rời khi phòng mở. Đề xuất yêu cầu hủy phòng trước, chưa hỗ trợ chuyển chủ. | ROM, BUD |
| R02 | Giá đổi khi đã khóa. Đề xuất chủ mở lại, xem chênh lệch, khóa và duyệt phiên bản mới. | ROM, BUD, ORD |
| R03 | Cần chốt thời hạn giữ kết quả theo khóa. Khi đang xử lý, đề xuất cho tra lại và chặn lần ghi mới. | ORD |
| R04 | Mô phỏng thành công nhưng lỗi ghi. Đề xuất thông báo chưa tạo đơn, kiểm tra kết quả cũ trước khi cho thử mới. | ORD, OPS |
| UX-01 | Sau đăng nhập, đề xuất giữ biến thể, tải giá và tồn mới, chờ xác nhận trước khi thêm giỏ. | IAM, CAT |
| R05 | Địa chỉ cá nhân và địa chỉ đơn đã đặt. Chốt quy tắc áp dụng ngay, phạm vi sửa sau đặt và khả năng tự duyệt ở trang 23. | IAM, DEL, OPS |

Khi duyệt, ghi lựa chọn, lý do, người quyết định, ngày, phiên bản và FR cần cập nhật. Cần xác định thêm thời hạn phiên, hạn mời, chuẩn số điện thoại và làm tròn phí. Đăng nhập Google và Facebook chưa có HLR riêng.
