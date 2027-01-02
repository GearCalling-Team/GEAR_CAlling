# Tuần 53 · 28/12/2026–03/01/2027

**02/01 · [BE-22O](I7A/BE-22O.md)** · Đối chiếu 10 chữ ký, chủ thủ tục và 7 tài khoản API trước khi gỡ quyền trên bản sao. Chờ Windows chạy `npm run check:dev43:cart`. Dev43 gốc chỉ đọc.

**02/01 · [BE-22N](I7A/BE-22N.md)** · Windows đạt hủy đơn, hoàn kho, chuyển trạng thái và gỡ quyền.

**02/01 · [BE-22M](I7A/BE-22M.md)** · Windows đạt tra cứu đơn, phân quyền, giá chốt và dọn quyền.

**02/01 · [BE-22L](I7A/BE-22L.md)** · Windows đạt đơn phòng, quyền Host, trần, phí và chia tiền. Đã khôi phục quyền.

**02/01 · [BE-22K](I7A/BE-22K.md)** · Windows đạt đơn cá nhân, tra cứu, gửi lại và dọn quyền. Hai chữ ký nền khớp 7 và 13 tham số. Vẫn còn 10 UNSEEN.

**02/01 · [BE-22J](I7A/BE-22J.md)** · Windows đạt 55/55 Node và 14/14 mock. Qua kiểm tra trigger SKU, báo phí, xem trước và dọn quyền.

**02/01 · [BE-22I](I7A/BE-22I.md)** · Thử migration giỏ v2 trên bản sao và kiểm kê 10 thủ tục Checkout, Order. Windows đạt v2. Nguồn báo 10 UNSEEN.

**02/01 · [BE-22H](I7A/BE-22H.md)** · LAB mặc định kiểm tra lại tồn khi ghi giỏ GEAR. Windows đã qua cả hai nhánh chờ khóa. Dev43 vẫn chỉ đọc.

**02/01 · [BE-22G](I7A/BE-22G.md)** · Windows tái hiện lỗi trên thủ tục phục hồi. Ứng viên đã chặn và được gỡ sau thử.

**02/01 · [BE-22F](I7A/BE-22F.md)** · Đăng nhập và ghi giỏ qua GraphQL trên bản sao. Đạt trên Docker Windows với tồn cố định. Dev43 vẫn chỉ đọc.

**02/01 · [BE-22E](I7A/BE-22E.md)** · Phục hồi logic theo seed và đọc me, myCart qua GraphQL trên bản sao. Đạt trên Docker Windows, gồm thu hồi phiên, mất kết nối và hoàn tác. Dev43 vẫn chỉ đọc.

**02/01 · [BE-22D](I7A/BE-22D.md)** · Đối chiếu Dev43 chỉ đọc và thử IAM, giỏ, tồn với một SKU mẫu trong LAB. Đạt trên Docker Windows, gồm kiểm tra quyền, thu hồi phiên và hoàn tác. Dev43 vẫn chỉ đọc.

**02/01 · [BE-21](I7A/BE-21.md)** · Shop đọc Dev43 qua GraphQL thành công sau khi nhập mẫu. [BE-21B](I7A/BE-21B.md) đạt trên Windows. [BE-22A](I7A/BE-22A.md) đã kiểm tra Dev43, 14 khớp, 3 lệch, 6 chưa thấy. [BE-22B](I7A/BE-22B.md) đã rà 20 mục trên Dev43. [BE-22C](I7A/BE-22C.md) đạt trên Docker Windows, gồm hai lần hoàn tác trong LAB. Shop đọc lại Dev43 thành công. Dev43 vẫn chỉ đọc.

**02/01 · [BE-18](I7A/BE-18.md)** · SOC-057–060 đạt T124–T132 trên Linux và Docker Windows. [BE-19 và BE-20](I7A/BE-19-20.md) đang rà P0. BE-20B còn thiếu kiểm kê quản trị cho các thủ tục.

**02/01 · [DB-17](I7A/BE-17.md)** · SQL LAB đạt đến T123 trên MySQL 8.0.46. Docker Windows đạt, container tạm đã xóa. Chuyển LAB sang bảo trì. Dev43 chỉ đọc.

**02/01 · [BE-17](I7A/BE-17.md)** · GAM-054–056, Reaction Time và bảng hạng phòng. T115–T123 đạt trên MySQL Linux và Docker Windows. Chốt SQL + Docker LAB, Dev43 vẫn chỉ đọc.

**01/01 · [BE-16](I7A/BE-16.md)** · ROM-032–033 và BUD-034–035. T105–T114 qua MySQL Linux và Docker Windows.

**01/01 · [BE-15](I7A/BE-15.md)** · ROM-025–031, phòng và lời mời. T95–T104 qua MySQL Linux và Docker Windows.

**01/01 · [BE-14](I7A/BE-14.md)** · Bình chọn món và duyệt vào giỏ phòng. T85–T94 qua MySQL Linux và Docker Windows.

**01/01 · [BE-13](I7A/BE-13.md)** · Thực đơn, giỏ cá nhân và sửa combo nháp. T76–T84 qua MySQL Linux và Docker Windows.

**01/01 · [BE-12](I7A/BE-12.md)** · PC Builder cá nhân, PCB-013–017. T66–T75 qua MySQL Linux và Docker Windows. Dev43 vẫn HOLD.

**01/01 · [BE-11](I7A/BE-11.md)** · CAT-006 và CAT-010–012 đạt T58–T65 trên Linux và Docker Windows.

**01/01 · [BE-10](I7A/BE-10.md)** · Vai trò và nhập kho qua T50–T57 trên Linux. Đã qua Docker Windows, chờ duyệt đầu vào bổ sung.

**01/01 · [BE-09](I7A/BE-09.md)** · T42–T49 đạt trên Linux. OPS-050 dùng StockInput mở rộng riêng cho LAB. Đã qua Docker Windows.

**01/01 · [BE-08](I7A/BE-08.md)** · Đọc, xử lý và hủy đơn trên MySQL tạm. Đã qua T33–T41 trên Docker Windows. Dev43 vẫn HOLD.

**31/12 · [BE-05](I7A/BE-05.md)** đã qua Docker Windows cho 11 thao tác. [BE-06](I7A/BE-06.md) thiết kế D6. [BE-07](I7A/BE-07.md) đã qua T20–T32 trên MySQL tạm cả Linux và Docker Windows. [Kế hoạch](I7A/BACKEND-PLAN.md) · [Checklist](I7A/BACKEND-CHECKLIST.md) · [Postman](I7A/POSTMAN-PLAN.md). Dev43 vẫn HOLD. Các mốc dưới đây là lịch sử.

## 31/12 · Rà server và danh mục

- [x] Đưa lịch 04–22/01 lên Git, gồm 9 ngày triển khai và 3 thứ Sáu kiểm thử.
- [x] Làm trước BE-01 trên feature/api-01-shop-read. Đã chạy T01–T04 với kho dữ liệu giả, chưa tích hợp SQL hay Web.
- [x] Rà [PR #19](https://github.com/GearCalling-Team/GEAR_CAlling/pull/19) trên máy nhóm và ghi kết quả vào [checklist](I7A/BACKEND-CHECKLIST.md).

## 30/12 · Nhận bàn giao trên develop sau PR #17

- [x] Chủ dự án chốt thiết kế SQL + Docker. [Giao API đợt 1](I7A/SPRINT-01.md) cho thành viên Backend với repository giả. Giữ Dev43 chỉ đọc.
- [x] Backend · Mở PR danh mục API-CAT-007/008/009, kiểm thử T01–T04.
- [x] Backend · PR tài khoản và giỏ API-IAM-001, API-ORD-036, kiểm thử T05–T08.

- [x] Đối chiếu [Dev43 H.6](DB-3309.md), [I5C LAB](DB-I5C.md) và [I6I](API-I6I/README.md). Dev chỉ đọc, API HOLD.
- [x] [I7A](I7A/API-QA.md) · Đã chạy lại 14/14 ca mock và so 60 ID. 5 FIXTURE, 0/60 resolver có bằng chứng.
- [ ] API · Rà API-CAT-007. Ghi trường thiếu, nguồn SQL, quyền và ca âm trước khi thiết kế tiếp product, sku, me, myCart.
- [ ] FE · Rà ShopFirstPage cùng người làm API. Khi được giao, thử client mock theo [hướng dẫn FE](I7A/CLAUDE-FE.md).
- [ ] QA · Ghi ca theo lớp, SHA và bằng chứng. Chủ dự án hợp nhất [bảng tiến độ](I7A/API_PROGRESS.csv).
- [ ] DB · Rà chênh lệch Dev và LAB, quyền đọc còn thiếu, EER và phục hồi. Không mở ghi Dev.
- [ ] BA · Duyệt [VIP và Rush](../specs/VIP-RUSH-DRAFT.md) Q1–Q6 riêng sau MVP. Không chặn năm truy vấn đầu.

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
- [x] [FE-11](FE-11.md) và [QA-10](QA-10.md) · Đã ghi màn hình và kỳ vọng. Tại mốc này chưa chạy Web hay E2E. Kết quả mock mới ở mục 30/12.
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
| [DB-17](DB-3309.md) | Rà chênh lệch Git 37 bảng, EER theo phiên bản và Dev43. Kiểm tra khả năng dựng mới từ mã nguồn. | — / — | Chờ đối chiếu |

## Khi nhận và trả việc

- [ ] Ghi người làm, người duyệt, ngày, nhánh từ develop và SHA. Giữ nguyên tệp cục bộ chưa theo dõi.
- [ ] Dùng [12 nhóm điều kiện](DB-3309.md). Migration Dev cần 100%. Không lấy điểm trung bình, không tự chuyển Dev.
- [ ] Trả kết quả thật, phần chưa chạy, PR và một bước tiếp theo theo [mẫu](TEMPLATE.md).
