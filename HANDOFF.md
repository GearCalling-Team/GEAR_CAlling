# GEAR_CAlling · Bàn giao 22/12/2026

**Điểm dừng** · [17.9.4O đạt trên LAB](database/docs/reviews/17.9.4O_LAB.md) theo log ngày 21/12. Dev vẫn 42 bảng, 18 view, SP01, 0 trigger. **Giữ HOLD cho migration và đổi quyền Dev.**

Mở [checklist tuần 52](handoff/CHECKLIST.md) và [kế hoạch 23/12](handoff/PLAN-2026-12-23.md). Ưu tiên SQL. Rà các thao tác ghi danh mục chưa có đường xử lý trong bộ thử. Chưa có kết quả kiểm thử backend cho 91 dòng quyền ghi cũ.

- [DB-17](handoff/DB-17.md) và [OPS-005](handoff/OPS-005.md) · Bản thử 43 bảng có 7 trigger, 16 thủ tục dịch vụ và 2 thủ tục kiểm tra. Không dùng số liệu này cho Dev.
- [SHOP-03](handoff/SHOP-03.md) · 1.381 bản nháp riêng, 41 đã xác minh thông số. Còn 13/14 SSD ghi PCIe cần căn cứ. Chưa duyệt nhập hoặc bán. Giữ nguyên giá gốc USD.
- [API-08](handoff/API-08.md) và [FE-11](handoff/FE-11.md) · Giá LAB dùng VND. Hiển thị VI/EN và VND/USD để sau. Chưa xác nhận giao dịch đa tiền tệ.
- [SYNC-01-09](handoff/SYNC-01-09.md) · Tra [100 FR và 181 AC](handoff/FR-INDEX.csv) hoặc [15 kiểm tra Web](handoff/WEB-Trace.csv). Kết quả SQL không thay cho kiểm thử ứng dụng.

Chỉ cập nhật tài liệu. Giữ dữ liệu PC_Picker, bản sao và bằng chứng riêng ngoài Git. [Danh mục bàn giao](handoff/README.md).
