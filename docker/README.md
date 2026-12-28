# Docker · MySQL 8.0.46

**28/12/2026 · Dev 3309 HOLD**. Xem [bằng chứng LAB](../database/docs/reviews/17.12E_LAB.md) và [điều kiện chuyển Dev](../handoff/DB-3309.md) trước khi nhận việc.

| Môi trường | Nhận diện | Mục đích |
| --- | --- | --- |
| Dev | `gear-calling-mysql`, `127.0.0.1:3309` trên Windows → 3306 trong container | Kết nối Workbench hiện có. Đã kiểm kê và sao lưu. Chưa chuyển bản LAB. |
| LAB J | Cổng 3310 riêng | Không dùng làm nguồn hoặc đích của lượt E.7 R1. |
| LAB Compose dùng một lần | Project và volume riêng, không công bố cổng | Phục hồi, restart và recreate trên cùng volume. Dữ liệu thử không xuất hiện ở Dev. |

## Đọc kết quả

- **Import** kiểm tra bản xuất có thể nạp vào máy mới. Kiểm UUID máy, cấu trúc, quyền và dữ liệu. B là bản sao đã kiểm tra của phạm vi Dev, không phải ảnh toàn máy.
- **Restart** kiểm tra khi khởi động lại container. **Recreate** kiểm tra tạo lại container gắn đúng volume dữ liệu. Đạt cả hai vẫn cần phương án phục hồi khi mất volume.
- **E.8** dự kiến thử ghi sau recreate. Không coi kết quả E.7 R1 là bằng chứng cho việc khởi động lại sau các ghi E.8.

## Khi có vấn đề

Giữ nguyên Dev, bản sao B, volume và báo cáo đầy đủ tại máy. Khi có STOP, ghi mốc, bước, lỗi và nhóm đối chiếu lệch đã lọc. Không bỏ kiểm tra checksum, không xóa hàng loạt volume. Mẫu Compose Dev trong gói chỉ được kiểm tra cấu hình. Chưa dùng mẫu này để khởi chạy Dev, đổi cổng hoặc thay volume. Không đưa thông tin xác thực, bản xuất hay dữ liệu người dùng lên Git.
