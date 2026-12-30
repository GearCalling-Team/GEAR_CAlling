# Tuần 53 · 28/12/2026–03/01/2027

- [x] [I7A · Mock cho Backend và Frontend](I7A/README.md) · 5 truy vấn mẫu, 14 ca HTTP đạt, 60 tên thao tác khớp. API HOLD, 0/60 resolver đã kiểm thử.

> 2026-12-29 | [I5C SQL LAB and API review](DB-I5C.md) | 43 core tables, 81 procedures in LAB. Dev43 remains at 64 procedures as of H6. API HOLD.


28/12 · [Bàn giao toàn dự án](PROJECT.md) · **Dev43 chỉ đọc · API HOLD**.

## Ngày 28/12 · SQL trước khi bàn giao API

- [x] Đã đối chiếu [17.11F–H, 17.12A–D và E.1–E.7 R1](../database/docs/reviews/17.12E_LAB.md). E.7 R1 đạt trên Compose cách ly.
- [x] Đã ghi điều kiện của 12 nhóm và các điểm ảnh hưởng đến Claude. Chưa chấm tỷ lệ.
- [x] DB-17 · Đã đối chiếu log E.8 và các mốc chuyển cổng, restart, phục hồi đến [Dev43 · H.6](../database/docs/reviews/17.12H_DEV43.md).
- [ ] QA-10 · Gắn yêu cầu bắt buộc và bằng chứng cho từng nhóm. Rà quyền sau thu hồi, tranh mua, mã giảm và hoàn một phần.
- [ ] SHOP-03 · Chốt dữ liệu được nhập. Xử lý 15 mẫu nguồn chờ, gồm hai mẫu cần so hãng. Không nâng DRAFT chỉ vì đã ghép mã.
- [ ] FE-B · Rà giá bán, báo giá, trạng thái SKU và tồn chưa biết. Chờ giao code và hợp đồng dịch vụ.

## Bằng chứng tuần trước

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
| [DB-17](DB-3309.md) | Rà chênh lệch Git 37 bảng, EER 42 bảng và Dev43. Kiểm tra khả năng dựng mới từ mã nguồn. | — / — | Chờ đối chiếu |

## Khi nhận và trả việc

- [ ] Ghi người làm, người duyệt, ngày, nhánh từ develop và SHA. Giữ nguyên tệp cục bộ chưa theo dõi.
- [ ] Dùng [12 nhóm điều kiện](DB-3309.md). Migration Dev cần 100%. Không lấy điểm trung bình, không tự chuyển Dev.
- [ ] Trả kết quả thật, phần chưa chạy, PR và một bước tiếp theo theo [mẫu](TEMPLATE.md).
