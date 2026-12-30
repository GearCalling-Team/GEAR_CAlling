# API-OPS-051 và API-OPS-052 • Đề xuất cho resolver

Áp dụng đặc tả I.4A tại ab39c9e. Cả hai truy vấn cần Admin. Đề xuất kiểm tra thêm reports.read, tách quyền xem khỏi quyền nhận hàng. Không tự cấp quyền cho Staff. Chỉ tài khoản dịch vụ i4f_api trong LAB gọi được thủ tục dưới đây trong số các tài khoản ứng dụng mới của I.4F.

```sql
-- Bind token phiên dạng 32 byte, không lấy vai trò hoặc tên chế độ từ client.
CALL gear_reports_lab.admin_page(?, 'STOCK', ?, ?, ?);
CALL gear_reports_lab.admin_page(?, 'AUDIT', NULL, ?, ?);
```

Dùng kết nối sạch, autocommit bật. Đọc đủ các tập kết quả. Nếu tập đầu có một cột, DENIED là từ chối truy cập, INVALID và INVALID_PAGE là lỗi đầu vào. Không trả thông báo SQL thô. Nếu thành công, bỏ cột result ở tập đầu để lấy PageInfo, đổi cờ 0/1 thành boolean. Tập hai là items. Giữ ID dạng chuỗi và kiểm tra giới hạn Int của GraphQL.

| Truy vấn | Dữ liệu và lựa chọn cần duyệt |
|---|---|
| stockMoves | Lọc theo skuId. Trả id, skuId, orderId, before, after, reason, at. Dùng kind cho reason để tránh lộ ghi chú tự do. Không trả request_key, mã nguồn hoặc actor. |
| auditEvents | Chỉ trả id, action, at và correlationId null vì chưa có mã tương quan được duyệt. Không suy ra mã từ resource_key hay JSON. |

Mặc định trang 1, cỡ 12. LAB thử 9 và 12. Mỗi lần gọi dùng một snapshot cho tổng và dữ liệu, sắp xếp thời gian giảm dần rồi id giảm dần. Với dữ liệu trống, totalPages bằng 0. Trang vượt giới hạn trả mảng rỗng. Nếu phát sinh sự kiện giữa hai lần gọi, phân trang theo số trang có thể dịch dòng. Chưa kiểm thử khi có ghi xen kẽ.

Đối chiếu tất cả trang với dữ liệu mẫu tĩnh. Cần kiểm thử resolver, quy ước thời gian UTC và chính sách quyền trước khi bàn giao chạy thật. Không dùng thay cho báo cáo doanh thu.
