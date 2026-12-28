# GEAR_CAlling · 28/12/2026

**[Bàn giao toàn dự án](handoff/PROJECT.md)** · [Việc cho Claude](handoff/CLAUDE-FE.md) · [Quy ước frontend](CLAUDE.md) · [Lộ trình Dev 3309](handoff/DB-3309.md). Mốc develop trước bản cập nhật là `6eb46a6` sau PR #13. Ưu tiên rà FE-B trước khi viết mã.

**17.12E.7 R1 đạt trên LAB · E.8 chờ log · Dev 3309 và API HOLD.** Ưu tiên hoàn thiện SQL và Docker. FE-B chỉ rà thiết kế cho Guest. Chưa xác nhận migration thật hoặc tích hợp ứng dụng.

| Người đọc | Mở trước | Cần để lại |
| --- | --- | --- |
| DB | [Nhật ký SQL và Compose](database/docs/reviews/17.12E_LAB.md) | Đối chiếu báo cáo E.8, phân biệt ca kỳ vọng và kết quả thật. |
| API | [6 thao tác đầu và D1–D7](handoff/API-INTEGRATION.md) · [60 thao tác Git ↔ SQL](handoff/API-SQL.csv) | Chốt giá người dùng đã xem, đọc giỏ không tạo, tồn và phiên. |
| Frontend | [Màn hình và trạng thái](handoff/FE-TASKS.md) | Đối chiếu Guest → Shop → đăng nhập → giỏ cá nhân. Tách mock và API thật. |
| QA | [14 ca đề xuất](handoff/FE-ACCEPTANCE.md) | Ghi riêng kết quả từng lớp. Chưa chạy Web. |

Dev tại 17.12A có 42 bảng. LAB E.7 R1 có 43 bảng lõi, 267 cột lõi, 64 thủ tục. Chỉ đề nghị bàn giao API khi [12 nhóm](handoff/DB-3309.md) đạt riêng từng ngưỡng, mọi mục bắt buộc đạt và không còn lỗi nghiêm trọng. Chưa đủ bằng chứng để tính điểm. Việc chuyển Dev cần duyệt riêng.

[Checklist](handoff/CHECKLIST.md) · [Danh mục bàn giao](handoff/README.md) · [100 FR và 181 AC](handoff/FR-INDEX.csv) · [15 ca Web](handoff/WEB-Trace.csv). Giữ dữ liệu gốc, bản sao và bằng chứng riêng ngoài Git.
