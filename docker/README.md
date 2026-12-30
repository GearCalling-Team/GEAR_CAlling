# Docker · MySQL 8.0.46

30/12 · [Bàn giao API và QA](../handoff/I7A/API-QA.md). Để thử giao diện với I7A chỉ cần Node và mock HTTP cổng 4017 trên máy cá nhân. Không cần khởi động MySQL. [I5C](../handoff/DB-I5C.md) dùng container tạm với tmpfs, không mở cổng, tự xóa. Tách kết quả này khỏi thử nghiệm lưu volume Compose và Dev43.

28/12/2026 · [Dev43 · H.6](../database/docs/reviews/17.12H_DEV43.md) · **Dev43 chỉ đọc · API HOLD**.

| Môi trường | Nhận diện | Mục đích |
| --- | --- | --- |
| Dev | `gear-calling-mysql-dev43`, `127.0.0.1:3309` → 3306 | MySQL 8.0.46, restart=no, hai cờ chỉ đọc bật, event scheduler tắt. |
| Hai container cũ | `gear-calling-mysql` và `gear-calling-mysql-v2` đều dừng | Không bấm Start all. v2 dùng chung volume với Dev43. |
| LAB Compose dùng một lần | Project và volume riêng, không công bố cổng | Phục hồi, restart và recreate trên cùng volume. Dữ liệu thử không xuất hiện ở Dev. |

## Đọc kết quả

- **Import** kiểm tra bản xuất có thể nạp vào máy mới. Kiểm UUID máy, cấu trúc, quyền và dữ liệu. B là bản sao đã kiểm tra của phạm vi Dev, không phải ảnh toàn máy.
- **Restart** kiểm tra khi khởi động lại container. **Recreate** kiểm tra tạo lại container gắn đúng volume dữ liệu. Đạt cả hai vẫn cần phương án phục hồi khi mất volume.
- **E.8** đạt trên LAB. H.5 xác minh restart Dev43. H.6 nhập lại bản sao vào tmpfs tách biệt. Chưa xác minh tạo lại Dev43 bằng Compose.

## Khi có vấn đề

Giữ nguyên Dev, bản sao B, volume và báo cáo đầy đủ tại máy. Khi có STOP, ghi mốc, bước, lỗi và nhóm đối chiếu lệch đã lọc. Không bỏ kiểm tra checksum, không xóa hàng loạt volume. Mẫu Compose Dev trong gói chỉ được kiểm tra cấu hình. Chưa dùng mẫu này để khởi chạy Dev, đổi cổng hoặc thay volume. Không đưa thông tin xác thực, bản xuất hay dữ liệu người dùng lên Git.
