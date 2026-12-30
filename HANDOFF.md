# GEAR_CAlling · 28/12/2026

> [I7A · Mock cho Backend và Frontend](handoff/I7A/README.md) · 5 truy vấn mẫu, 14 ca HTTP đạt, 60 tên thao tác khớp. API HOLD, 0/60 resolver đã kiểm thử.

> 2026-12-29 | [I5C SQL LAB and API review](handoff/DB-I5C.md) | 43 core tables, 81 procedures in LAB. Dev43 remains at 64 procedures as of H6. API HOLD.


[Bàn giao toàn dự án](handoff/PROJECT.md) · [Việc cho Claude](handoff/CLAUDE-FE.md) · [Quy ước frontend](CLAUDE.md) · [Điều kiện API](handoff/DB-3309.md).

**Dev43 chỉ đọc · API HOLD** · E.8 đạt trên LAB. H.3 chuyển cổng 3309, H.5 tự khóa ghi sau restart, H.6 khôi phục độc lập đạt. FE-B chỉ rà thiết kế cho Guest.

| Người đọc | Mở trước | Cần để lại |
| --- | --- | --- |
| DB | [Dev43](database/docs/reviews/17.12H_DEV43.md) | Rà DDL, EER và cấu hình Dev. Không khởi động v2 cùng Dev43. |
| API | [6 thao tác đầu và D1–D7](handoff/API-INTEGRATION.md) · [60 thao tác Git ↔ SQL](handoff/API-SQL.csv) | Chốt giá người dùng đã xem, đọc giỏ không tạo, tồn và phiên. |
| Frontend | [Màn hình và trạng thái](handoff/FE-TASKS.md) | Đối chiếu Guest → Shop → đăng nhập → giỏ cá nhân. Tách mock và API thật. |
| QA | [14 ca đề xuất](handoff/FE-ACCEPTANCE.md) | Ghi riêng kết quả từng lớp. Chưa chạy Web. |

Chấm từng [nhóm điều kiện](handoff/DB-3309.md) khi đã duyệt mẫu số và có bằng chứng. Chưa đủ cơ sở mở API hoặc bật ghi lâu dài.

[Checklist](handoff/CHECKLIST.md) · [Danh mục bàn giao](handoff/README.md) · [100 FR và 181 AC](handoff/FR-INDEX.csv) · [15 ca Web](handoff/WEB-Trace.csv). Giữ dữ liệu gốc, bản sao và bằng chứng riêng ngoài Git.
