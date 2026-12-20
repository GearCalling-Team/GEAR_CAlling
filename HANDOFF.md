# GEAR_CAlling · Bàn giao 20/12/2026

**Ưu tiên** · [17.8.3A](database/docs/reviews/17.8.3A_LAB.md) đã đạt trên Docker cách ly. [OPS-005](handoff/OPS-005.md) cần thử phục hồi đủ đối tượng và đường ghi của dịch vụ trước khi nâng cấp Dev. [Checklist tuần 52](handoff/CHECKLIST.md).

- [SHOP-03](handoff/SHOP-03.md) · Sau PR #9, 17.8.2B r3 đã duyệt phân nhóm 01–11 và hướng kiểm tra [card mạng](handoff/CAT-02-11.md), hoãn 12. 17.8.2C đã chuyển thử 38.968 dòng ngoài Git, 17.8.2D đã phân loại chất lượng. Chưa duyệt nhập dữ liệu hoặc mở bán.
- [DB-17](handoff/DB-17.md) · PR #8 tại `6fd0382` ghi nhận 42 bảng, 18 view, SP01, 66 CHECK đang bật và 0 trigger. Lần đọc 17.8.2 trên GEAR chưa thấy danh mục. Số liệu PC_Picker là nguồn riêng.
- [FE-11](handoff/FE-11.md) và [API-08](handoff/API-08.md) · React + Vite + TypeScript và SEO theo Master v0.7. Chờ thống nhất slug sản phẩm và trạng thái tồn chưa rõ.
- [SYNC-01-09](handoff/SYNC-01-09.md) · Các tài liệu cũ trong Git còn chênh với Master. Tra [100 FR và 181 AC](handoff/FR-INDEX.csv) và [15 kiểm tra Web](handoff/WEB-Trace.csv) riêng. Chưa chạy kiểm thử ứng dụng trong lần cập nhật này.

**Giới hạn** · Dữ liệu PC_Picker giữ ngoài Git. Mẫu thử là dữ liệu giả. Chưa duyệt bán, thay API, triển khai SP02, trigger hay migration trên Dev. [Danh mục công việc](handoff/README.md).
