# BE-22A · Đối chiếu tham số trước khi tích hợp ghi

02/01/2027 · FR-IAM-005. Đã đóng BE-21B ở phạm vi Shop chỉ đọc. Không chạy lại seed hoặc reset. BE-22A chỉ đọc information_schema trong giao dịch READ ONLY. Không thay đổi quyền, cấu hình hay dữ liệu.

## Đính chính BE-20 và BE-20B

Bộ lọc trước bỏ sót 8 tên trong chuỗi dùng nháy kép. Đã bổ sung gear_room_lab.party_read, room_read, room_change cùng gear_write.room_create, room_invite, invite_reply, room_manage, food_poll. Hai CSV cũ vẫn là bằng chứng cho danh sách cũ. Không dùng số liệu cũ để đánh giá 8 tên bổ sung.

- BE-20 hiện có 49 thủ tục ứng dụng và 3 view. Loại quyền riêng cho fixture, verify và audit. Tách 26 thủ tục thuộc schema LAB cùng 3 view ra khỏi 6 schema của Dev43.
- BE-20B và BE-22A có 23 thủ tục gồm 3 gear_identity, 12 gear_service và 8 gear_write. Đã thêm kiểm thử đối chiếu cả ba danh sách với GRANT của backend.
- Mẫu hướng, thứ tự và kiểu tham số lấy từ MySQL LAB 8.0.46. SIGNAL, quyền EXECUTE, kết quả, giao dịch và hành vi nghiệp vụ cần kiểm tra riêng.

## Cách chạy

Trong PowerShell ở gốc repo, chạy npm run check:procedures:dev43. Nhập mật khẩu root hiện tại tại lời nhắc của mysql bên trong container. Chỉ chia sẻ 23 dòng kết quả. Tài khoản root dùng cho kiểm kê, backend giữ nguyên gear_dev. Không truyền mật khẩu qua đối số.

| Kết quả | Cách xử lý |
|---|---|
| SIGNATURE_MATCH | Khớp thứ tự, mode và kiểu. Rà tiếp quy tắc, quyền tối thiểu và ca lỗi trước khi ghi. |
| REVIEW_PARAMETERS | So định nghĩa cụ thể. Không tự thay thủ tục. |
| MISSING_OR_NOT_VISIBLE | Kiểm tra quyền xem, tên đối tượng và lựa chọn tương đương. |
| TARGET_MISMATCH | Dừng. Đối chiếu phiên, cổng nội bộ 3306, MySQL 8.0.46, hai cờ chỉ đọc và scheduler OFF. |

Trên Linux, 32/32 Node, 14/14 HTTP mock và 60 mã khớp. MySQL LAB 8.0.46 chạy BE-20 đủ 52 tên, BE-20B đủ 23 hàng API, BE-22A có 23 SIGNATURE_MATCH khi đúng cờ và 23 TARGET_MISMATCH khi scheduler ON. Lệnh npm đã thử với Docker CLI mô phỏng chuyển tới mysql TCP cục bộ. Chưa chạy Docker Desktop trên Dev43. Tiếp theo ưu tiên IAM, giỏ, đơn hàng và kho.

## Windows · develop a32b28f · 02/01/2027

Log của chủ dự án xác nhận đã kiểm tra 23 tên trên Dev43. Không có TARGET_MISMATCH. Có 14 SIGNATURE_MATCH, 3 REVIEW_PARAMETERS và 6 MISSING_OR_NOT_VISIBLE. [Phân tích và bước tiếp](BE-22B.md).

- gear_identity khớp credential_snapshot, enroll_member, open_session.
- gear_service khớp cart_open, cart_set_line, catalog_status, receive_stock, room_lock, session_logout.
- gear_write khớp build_save, build_to_cart, food_poll, room_create, room_manage.

Chưa chạy nghiệp vụ ghi hoặc chứng minh tài khoản ứng dụng được phép EXECUTE.
