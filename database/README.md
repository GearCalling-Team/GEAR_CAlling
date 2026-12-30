# MySQL · GEAR_CAlling

> 2026-12-29 | [I5C SQL LAB and API review](../handoff/DB-I5C.md) | 43 core tables, 81 procedures in LAB. Dev43 remains at 64 procedures as of H6. API HOLD.


28/12/2026 · [Dev43 và phục hồi H.6](docs/reviews/17.12H_DEV43.md) · **Dev43 chỉ đọc · API HOLD**. Xem [12 nhóm điều kiện](../handoff/DB-3309.md).

| Cần tra cứu | Tài liệu |
|---|---|
| Máy chủ, quyền và chênh lệch giữa Dev với Git | [Trạng thái database](docs/DATABASE_STATUS.md) |
| Thứ tự công việc và tiêu chí kiểm tra | [Lộ trình SQL](docs/SQL_ROADMAP.md) |
| Thử trên bản sao và thiết kế kho | [CAT-02 F/G](docs/reviews/17.8.2G_LAB.md) · [OPS-005](docs/reviews/17.8.3_OPS005.md) |
| Các mốc đã xác minh | [Nhật ký](docs/CHANGELOG.md) |
| Tiếp tục công việc trong nhóm | [Bàn giao DB-17](../handoff/DB-17.md) |

## Phạm vi của các tệp SQL

[DDL](design/01_schema.sql) mô tả bản thiết kế 37 bảng. [Quyền mẫu](design/02_permissions.sql) đi kèm bản đó. Hai tệp chỉ dành cho schema thử hoàn toàn mới. Chưa xác minh khả năng tái tạo Dev từ hai tệp này.

**Không chạy hai tệp trên Dev đang có dữ liệu hoặc PC_Picker.** Cần so sánh định nghĩa thực tế, tách bản tạo mới và migration nâng cấp, sau đó thử cả hai trên bản sao độc lập. Giữ bản sao lưu, thông tin xác thực, báo cáo quyền và dữ liệu xuất MySQL ở ngoài Git.
