# Tuần 52 · Chốt 27/12/2026

Mốc Git trước cập nhật `81705b3` trên develop sau PR #12. [Bàn giao toàn dự án](PROJECT.md). [Kế hoạch 23/12](PLAN-2026-12-23.md) là lịch sử. **PAUSE sau E · Dev HOLD**. Chỉ rà tài liệu, chưa phân công triển khai. Chưa cấp quyền hay mở migration.

## Đã đối chiếu

- [x] [DB-17](DB-17.md) · Giữ mốc K/L Dev 42 bảng và [lịch sử đến O](../database/docs/reviews/17.9.4O_LAB.md). P–Z và 17.10 đã có kết quả trên LAB.
- [x] [17.11B–E R1](../database/docs/reviews/17.11E_LAB.md) · 38 SKU mới, 32 lần nhập và gửi lại, kiểm tra sau hủy 38/38, SP01_43 đạt 41/41 và FK 73/73.
- [x] [API-08](API-08.md) · Đã lập bảng 60 thao tác, 6 ví dụ và 7 điểm cần duyệt. Chưa chạy resolver.
- [x] [FE-11](FE-11.md) và [QA-10](QA-10.md) · Đã ghi màn hình và kỳ vọng. Chưa chạy mock, Web hay E2E.
- [x] Đã so 62 mục v0.12 với 52 mục Git 07. Có 10 mục riêng và 2 khác biệt route. Đã ghi quy ước Claude và phạm vi cần duyệt cho 3309.

## Phiên đối chiếu tiếp theo · Chưa ấn định ngày

| Việc | Đầu ra cần kiểm tra | Làm / duyệt | Trạng thái |
| --- | --- | --- | --- |
| [API-08](API-INTEGRATION.md) | D2–D4 về giá, tồn, quyền và version giỏ. D5 về phiên | — / — | Chờ rà |
| [Claude · FE-B](CLAUDE-FE.md) | Chỉ khảo sát SCR-CAT-002 và API-CAT-006/007. Trả danh sách trường thiếu, route và đề xuất một PR nhỏ | Claude / — | Chờ giao · REVIEW |
| [FE-11](FE-TASKS.md) | D1, D7 và trạng thái FE-A–E. Ghi rõ dữ liệu thiếu | — / — | Chờ rà |
| [ORD-001](ORD-001.md) | D6 về phí, báo giá, gửi lại và kết quả theo chủ | — / — | Chờ rà |
| [SHOP-03](SHOP-03.md) | Phân biệt E r4, 13 SSD cần căn cứ và mẫu 17.11. Trình khảo sát trước dữ liệu mới | — / — | Chưa duyệt nhập |
| [QA-10](FE-ACCEPTANCE.md) | So W01–W14 với FR và quyền. Giữ riêng 15 ca Web trước đây | — / — | NOT_RUN |
| [DB-17](DB-3309.md) | 17.11F–H và 17.12–15 chỉ là kế hoạch. Đủ dữ liệu, bộ ca có mẫu số và kế hoạch phục hồi. 91 dòng quyền ghi cũ chờ kiểm thử backend | — / — | HOLD |

## Khi được mở lại

- [ ] Ghi người làm, người duyệt, ngày, nhánh từ develop và SHA. Giữ nguyên tệp cục bộ chưa theo dõi.
- [ ] Chốt phạm vi và phiên bản trước khi tính tỷ lệ. Chỉ đề nghị bàn giao khi dữ liệu đủ và số ca migration đạt trên 90%. Không tự triển khai Dev.
- [ ] Trả kết quả thật, phần chưa chạy, PR và một bước tiếp theo theo [mẫu](TEMPLATE.md).
