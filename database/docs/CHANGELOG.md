# Nhật ký xác minh database

Các mốc ghi ngày đối chiếu bằng chứng. Thay đổi trên nhánh này chỉ cập nhật tài liệu.

## 20/12/2026

- 17.8.2E r4 · Có 1.381 SKU nháp, chưa duyệt nhập. [F/G](reviews/17.8.2G_LAB.md) đã đạt trên Docker cách ly với 34 SKU giả lập.
- [17.8.3](reviews/17.8.3_OPS005.md) · Dự thảo chống trùng theo yêu cầu và dòng chứng từ. Giữ nguyên database Dev, quyền và API.
- [17.8.3A](reviews/17.8.3A_LAB.md) · Migration thử đạt trên MySQL 8.0.46. Sổ kho có 36 phiếu, 248 đơn vị. Khôi phục riêng 42 bảng. Chưa thử phục hồi toàn bộ đối tượng trên máy chủ thứ hai.

| Ngày | Mốc | Kết quả và phạm vi |
|---|---|---|
| 18/12/2026 | [17.8.1](reviews/17.8.1_CHECK_REVIEW.md) | Đối chiếu 66 CHECK trên 31 bảng, 5 CHECK thuộc hai bảng IAM. Cùng máy chủ, root thấy SP01 khớp mốc 17.6.3, gear_dev không thấy. Phiên quản trị ghi nhận 0 trigger. |
| 18/12/2026 | [17.7.5](reviews/17.7.5_EER_REVIEW.md) | Chốt EER v0.7 với 7 sơ đồ, 42 bảng, 247 cột bảng, 69 FK, 18 view và SP01. Ghi nhận giới hạn CHECK của mô hình. |
| 18/12/2026 | [17.6.3](DATABASE_STATUS.md) | Sao lưu có thủ tục và phục hồi cách ly thành công. Xác nhận quyền ứng dụng khi gọi SP01, giữ bản sao và báo cáo bên ngoài Git. |

**Chênh lệch còn mở** · DDL tạo mới trên Git vẫn có 37 bảng. [Lộ trình](SQL_ROADMAP.md) ghi công việc trước khi nâng cấp và kiểm thử.
