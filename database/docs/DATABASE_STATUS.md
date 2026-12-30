# Trạng thái MySQL · 28/12/2026

> 2026-12-29 | [I5C SQL LAB and API review](../../handoff/DB-I5C.md) | 43 core tables, 81 procedures in LAB. Dev43 remains at 64 procedures as of H6. API HOLD.


[H.6 đạt](reviews/17.12H_DEV43.md) · MySQL 8.0.46, 43 bảng lõi, 267 cột, 73 FK, 64 thủ tục và 9 hàm trên 6 schema. **Dev43 chỉ đọc · API HOLD**.

## Lịch sử trước H.3 · Các bảng và tên container bên dưới thuộc các lần thử cũ

### Đối chiếu cấu trúc cũ

| Thành phần | DDL trong Git tại `f318a4b` | Dev và bằng chứng |
|---|---:|---|
| Bảng | 37 | 42 trên cả hai phiên 17.8.1 |
| Cột bảng | 214 | 247 theo EER v0.7 và phục hồi 17.6.3 |
| Khóa ngoại | 59 | 69 theo EER và phục hồi |
| CHECK | 51 khai báo | 66 đang bật trên 31 bảng, 0 tắt |
| View | — | 18 trên cả hai phiên, 230 cột theo lần kiểm tra trước |
| Thủ tục | — | SP01 khớp phần thân của 17.6.3 |
| Trigger | — | 0 theo phiên quản trị 17.8.1 |

Dấu gạch ngang là hạng mục không so sánh với DDL trong bảng này. Xem [đối chiếu EER](reviews/17.7.5_EER_REVIEW.md) và [kiểm kê CHECK](reviews/17.8.1_CHECK_REVIEW.md) để biết những thay đổi cần xem xét trước khi viết migration.

## Kết nối và SP01

Tại 17.8.1, Workbench dùng `gear-calling-mysql` trên cổng 3309. H.3 đã thay đích này bằng `gear-calling-mysql-dev43`.

| Phiên MySQL | SP01 trong metadata 17.8.1 | Lần thử gọi trước đó |
|---|---|---|
| `root` | 1 · `MATCH_17_6_3` · `INVOKER` · `READS SQL DATA` | 23/23 với `GEAR_42V18` |
| `gear_dev` | 0 · `NOT_VISIBLE` | Từ chối EXECUTE với mã 1370 như dự kiến |

Giữ quyền ứng dụng hiện có. Khi thấy 0 thủ tục trong phiên ứng dụng, kiểm tra tài khoản và máy chủ, sau đó đối chiếu bằng phiên quản trị trước khi cân nhắc khôi phục. Lần kiểm kê 17.8.1 đọc metadata và so mã băm. Kết quả thực thi SP01 thuộc lần kiểm tra trước.

## Mức độ xác minh

- **Khôi phục 17.6.3** · SHA-256 bản sao hợp lệ, máy chủ thử có UUID khác Dev. Có 36 dòng nền, 0 tham chiếu mồ côi, Workbench 29/29, SP01 23/23 và mã 1370 theo đúng tài khoản.
- **Mô hình 17.7.5** · 7 sơ đồ trong `GEAR_CAlling_EER_Full_v0.7.mwb`. Bản này không lưu đầy đủ các CHECK. Dùng metadata MySQL để xác minh CHECK.
- **Đã thử trên clone** · 18 view và đối chiếu tồn đạt 19/19, mở bán thử và hoàn tác đạt 6/6. Không phải mọi view đều có dữ liệu nghiệp vụ. Cần kiểm tra công thức và phân quyền trên bộ dữ liệu nghiệp vụ được duyệt. Chưa xác nhận SP02–12, FN01–09 hay triển khai trigger trên Dev.

[Nhật ký](CHANGELOG.md) · [Bàn giao DB-17](../../handoff/DB-17.md)
