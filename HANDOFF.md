# GEAR_CAlling · 27/12/2026

**[Bàn giao toàn dự án](handoff/PROJECT.md)** · [Việc cho Claude](handoff/CLAUDE-FE.md) · [Quy ước frontend](CLAUDE.md) · [Lộ trình Dev 3309](handoff/DB-3309.md). PR #12 đã vào develop tại `81705b3`. Ưu tiên rà FE-B trước khi viết mã.

**17.11E R1 đạt trên LAB · Dev HOLD · PAUSE.** Đã dừng sau E. Chưa chạy migration 17.12, chưa chuyển quyền Dev hoặc bàn giao chính thức cho API. Các tệp dưới đây phục vụ đối chiếu thiết kế.

| Người đọc | Mở trước | Cần để lại |
| --- | --- | --- |
| DB | [Bằng chứng và điều kiện chuyển bước](database/docs/reviews/17.11E_LAB.md) | Phạm vi dữ liệu đã duyệt và bộ ca migration cùng phiên bản. Chưa tính được tỷ lệ. |
| API | [6 thao tác đầu và D1–D7](handoff/API-INTEGRATION.md) · [60 thao tác Git ↔ SQL](handoff/API-SQL.csv) | Chốt giá người dùng đã xem, đọc giỏ không tạo, tồn và phiên. |
| Frontend | [Màn hình và trạng thái](handoff/FE-TASKS.md) | Đối chiếu Guest → Shop → đăng nhập → giỏ cá nhân. Tách mock và API thật. |
| QA | [14 ca đề xuất](handoff/FE-ACCEPTANCE.md) | Ghi riêng kết quả từng lớp. Chưa chạy Web. |

Dev gần nhất tại K/L có 42 bảng. LAB có 43 bảng nghiệp vụ, nhóm mới 38 SKU, 368 đơn vị, kiểm tra lại 38/38 sau hủy. Chưa nhập PC_Picker vào Dev. Điều kiện đề nghị bàn giao chính thức là dữ liệu đầy đủ theo phạm vi duyệt và **trên 90% ca migration đạt**. Giữ HOLD đến khi chủ dự án quyết định.

[Checklist](handoff/CHECKLIST.md) · [Danh mục bàn giao](handoff/README.md) · [100 FR và 181 AC](handoff/FR-INDEX.csv) · [15 ca Web](handoff/WEB-Trace.csv). Giữ dữ liệu gốc, bản sao và bằng chứng riêng ngoài Git.
