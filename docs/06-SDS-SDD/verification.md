# Kiểm chứng và bàn giao

Mọi ca bên dưới là mục tiêu kiểm thử. Chưa có kết quả chạy ứng dụng. Gắn mã FR, SHA triển khai và bằng chứng đã lọc thông tin riêng tư vào từng lần chạy.

| Mã | Phép thử | Điều kiện đạt |
| --- | --- | --- |
| AT-01, NFR-05 | Guest, hai Member, Staff và Admin cùng truy cập đơn | Không lộ đơn của người khác. Admin thực hiện được cả luồng mua cá nhân và vận hành theo quyền. |
| AT-02 | Đổi CPU, thiếu thông số RAM, ẩn một SKU rồi thử cả bộ hợp lệ | Giỏ không đổi trong các ca bị chặn. Ca hợp lệ thêm đủ SKU, số lượng và tổng tiền. |
| AT-03, NFR-02 | Hai thiết bị quét lại lời mời rồi sửa giỏ nhóm | Đếm đúng 5 người. Ít nhất 19/20 thao tác hợp lệ từ bấm gửi đến hiển thị ở máy nhận trong ≤ 3 giây. Báo quá hạn nếu sau 60 giây vẫn chưa đồng bộ. Thử lại không ghi trùng. |
| AT-04 | Xác nhận bằng trần, vượt 1 đồng và ghi bằng phiên cũ | Theo Q02, trường hợp bằng trần đủ điều kiện về ngân sách. Hai trường hợp còn lại bị chặn. |
| AT-05 | Ngắt phản hồi sau commit và gửi lại cùng khóa | Nhận một mã đơn, không ghi thêm biến động kho. |
| AT-06, NFR-03 | Hai người tranh đơn vị cuối, khởi tạo lại 10 vòng | Mỗi vòng có đúng một đơn, tồn 0. Hủy lặp chỉ hoàn một lần. |
| AT-07, NFR-06/07 | Khôi phục dữ liệu vào môi trường riêng | Đối chiếu số đơn, tổng tiền, tồn từng SKU và lịch sử theo người thực hiện. |
| NFR-01/04 | 200 SKU, 10 người đồng thời trong 5 phút. Kiểm tra màn hình 360 và 1366 px. | Ít nhất 95% lượt đọc danh mục thành công trong 2 giây. Luồng nhóm không cuộn ngang toàn trang. |

## Cách làm việc với AI

Đọc AGENTS.md và HANDOFF.md. Chọn đúng một nhiệm vụ, mở tệp specs và mục SRS liên quan. Chỉ mở phần DDL cần đối chiếu. Ghi lại quyết định, thay đổi, kiểm tra đã chạy và bước tiếp theo trong một tệp handoff theo mã việc.

Ví dụ giao việc cho phiên kế tiếp

> Đọc specs/PCB-001.md và handoff/PCB-001.md. Đối chiếu FR-PCB-001 trong SRS và đề xuất dữ liệu mẫu cho ba trạng thái socket. Đánh dấu mọi giả định. Không sửa DDL, không kết nối nguồn thật. Ghi kết quả kiểm tra tài liệu và phần chưa chạy.

## Điểm cần quyết định

Xem [ca mới](changes-v02.md) về RAM, chuyển chủ và chat. Chốt quyền chi tiết của chủ phụ và thời gian giữ tin nhắn trước khi triển khai. R05 và GAM-OPEN vẫn mở.
