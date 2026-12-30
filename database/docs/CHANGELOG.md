# Nhật ký xác minh database

> 2026-12-29 | [I5C SQL LAB and API review](../../handoff/DB-I5C.md) | 43 core tables, 81 procedures in LAB. Dev43 remains at 64 procedures as of H6. API HOLD.


Các mốc ghi ngày đối chiếu bằng chứng. Thay đổi trên nhánh này chỉ cập nhật tài liệu.

## 28/12/2026 · Dev43

[E.8 đến H.6](reviews/17.12H_DEV43.md) · Đã chuyển cổng 3309 và kiểm tra khôi phục. Bổ sung truy vấn kiểm kê chỉ đọc. Giữ API HOLD.

## 28/12/2026 · Lịch sử đến E.7 R1

[Diễn tập SQL và Compose](reviews/17.12E_LAB.md) từ 17.11F–H đến phục hồi tích hợp E.7 R1. Khi đó Dev còn 42 bảng.

## 27/12/2026 · Đối chiếu P–Z, 17.10 và 17.11B–E R1

[LAB đạt và tạm dừng sau E](reviews/17.11E_LAB.md). Ghi nhận 38 SKU mới và 368 đơn vị trong thử nghiệm. Chưa có tỷ lệ migration. Chỉ bổ sung thông tin cho API và Web, không áp dụng SQL.

## 22/12/2026 · Đồng bộ bằng chứng đến tối 21/12

- [17.8.3B–17.9.4O](reviews/17.9.4O_LAB.md) · Thử giới hạn hoàn, bảo vệ lịch sử, IAM, phục hồi, quyền dịch vụ, giỏ, phiếu đầu và duyệt giá. O đạt 128/128 kiểm tra quyền và 45/45 đối soát.
- K/L xác nhận Dev giữ 42 bảng. Giữ HOLD. [Kế hoạch 23/12](../../handoff/PLAN-2026-12-23.md) ghi việc còn lại trước khi đề xuất đổi quyền.

## 20/12/2026

- 17.8.2E r4 · Có 1.381 SKU nháp, chưa duyệt nhập. [F/G](reviews/17.8.2G_LAB.md) đã đạt trên Docker cách ly với 34 SKU giả lập.
- [17.8.3](reviews/17.8.3_OPS005.md) · Dự thảo chống trùng theo yêu cầu và dòng chứng từ. Giữ nguyên database Dev, quyền và API.
- [17.8.3A](reviews/17.8.3A_LAB.md) · Migration thử đạt trên MySQL 8.0.46. Sổ kho có 36 phiếu, 248 đơn vị. Khôi phục riêng 42 bảng. Ở bước A mới thử phục hồi bảng. Xem kết quả phục hồi toàn bộ ở H và L phía trên.

| Ngày | Mốc | Kết quả và phạm vi |
|---|---|---|
| 18/12/2026 | [17.8.1](reviews/17.8.1_CHECK_REVIEW.md) | Đối chiếu 66 CHECK trên 31 bảng, 5 CHECK thuộc hai bảng IAM. Cùng máy chủ, root thấy SP01 khớp mốc 17.6.3, gear_dev không thấy. Phiên quản trị ghi nhận 0 trigger. |
| 18/12/2026 | [17.7.5](reviews/17.7.5_EER_REVIEW.md) | Chốt EER v0.7 với 7 sơ đồ, 42 bảng, 247 cột bảng, 69 FK, 18 view và SP01. Ghi nhận giới hạn CHECK của mô hình. |
| 18/12/2026 | [17.6.3](DATABASE_STATUS.md) | Sao lưu có thủ tục và phục hồi cách ly thành công. Xác nhận quyền ứng dụng khi gọi SP01, giữ bản sao và báo cáo bên ngoài Git. |

**Chênh lệch còn mở** · DDL tạo mới trên Git vẫn có 37 bảng. [Lộ trình](SQL_ROADMAP.md) ghi công việc trước khi nâng cấp và kiểm thử.
