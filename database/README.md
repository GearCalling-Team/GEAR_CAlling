# MySQL · GEAR_CAlling

**Dev ngày 18/12/2026** · MySQL 8.0.46, 42 bảng, 18 view, 1 thủ tục SP01, 66 CHECK đang bật và 0 trigger. Mốc 17.8.1 đã đối chiếu xong.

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
