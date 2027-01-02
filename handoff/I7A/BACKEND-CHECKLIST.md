# Checklist Backend và API · 31/12/2026 – 22/01/2027

[Kế hoạch 3 tuần](BACKEND-PLAN.md) · [Phiếu A1](SPRINT-01.md) · [D1–D7](../API-INTEGRATION.md) · [Bảng chung](API_PROGRESS.csv) · [Theo dõi QA ngoại tuyến](API-QA-TRACKER.html)

**31/12 · [Rà luồng theo vai trò](ROLE-REVIEW.md)** · [100 FR](FR-API-REVIEW.csv) · Rà các đề xuất trước khi cấp ID. PR #25 đã qua 16/16 trên máy nhóm.

**31/12 · [BE-02](BE-02.md)** · Đã làm trước T05–T08. PR #24 đã gộp. Máy nhóm đạt 13/13 backend và 14/14 mock. Xem dự báo mới trong kế hoạch. Không cần Docker.

Người làm backend chịu trách nhiệm mã và bằng chứng API. Người làm FE/QA rà màn hình, hành vi và dữ liệu. Chủ dự án quyết định thay đổi hợp đồng, phạm vi tích hợp, cập nhật bảng chung và duyệt PR. Dấu kiểm ở đây xác nhận việc ghi trên dòng đó, không xác nhận đã merge.

## 31/12 · BE-01 · Làm trước ngày khởi động

- [x] Đối chiếu schema, 60 mã và 68 dòng tham chiếu. Chạy lại 14/14 ca mock I7A.
- [x] Dựng Express 5, Apollo Server và JavaScript ES Modules trong backend/ trên nhánh feature/api-01-shop-read từ 04dd641. Không sửa SDL.
- [x] API-CAT-007/008/009 · [BE-01](BE-01.md) đạt T01–T04. Chưa nối SQL hoặc UI.
- [x] Máy nhóm đã qua npm run check:backend trên BE-01. Server 4018 trả 9/10 sản phẩm và tự dừng. Đạt 8/8 bài và 14/14 mock.
- [x] Tạo feature/api-01-self-read từ develop f7f2bf8 sau khi gộp BE-01. Đạt T05–T08 trên Linux.

## Tuần 1 · Chốt 5 truy vấn đọc

- [ ] **04/01 · Backend và QA** · Xác nhận cài sạch, chạy lại lệnh cổng 4018 theo README. Xử lý góp ý BE-01. Tách kết quả 4017 khỏi kết quả resolver.
- [x] **05/01 · CAT** (rà trước 31/12) · Rà FR-CAT-002–005. Giá, phân trang 9/12, SKU ẩn, tên trùng, phản hồi rỗng và trường công khai. D1 dùng ID khi trùng tên, chưa có slug. D3 giá 0 khác null, tồn chưa biết trả available=false trong bộ nhớ. Chờ duyệt cho nguồn SQL.
- [x] **07/01 · IAM và ORD** (làm trước 31/12) · API-IAM-001, API-ORD-036. FR-IAM-001/003/004, FR-ORD-001. Phiên A/B do server cấp, kiểm tra Guest, thu hồi, không tạo giỏ khi đọc và tiền dạng chuỗi.
- [ ] **08/01 · QA 1** · Chạy T01–T08 qua GraphQL, sửa, chạy lại. Lưu kết quả trước và sau. Chốt D1–D5 và phạm vi A2. Không tự mở ghi Dev.

## Tuần 2 · [BE-03](BE-03.md) · A2 đã duyệt ngày 31/12

- [x] Làm trước trên bộ nhớ · **11/01 · IAM** · API-IAM-002/003/004. Đăng ký, đăng nhập, đăng xuất với tài khoản thử. Kiểm tra sai phiên và đổi người dùng. Tách trạng thái OAuth và email khỏi đăng nhập cục bộ.
- [x] Làm trước trên bộ nhớ · **12/01 · ORD** · API-ORD-037/038. Hai lần mở trả cùng giỏ. Hai món giá 75.000 đồng có tổng 150.000 đồng. Thay đổi giá phải duyệt lại.
- [x] Làm trước trên bộ nhớ · **14/01 · ORD** · API-ORD-039. Từ chối xóa chéo chủ và ghi theo phiên bản cũ. Ghi rõ cách tải lại khi xung đột.
- [ ] **15/01 · QA 2** · Hồi quy A1, kiểm A2, sửa và chạy lại. Chạy W01, W04–W10 nếu có giao diện thực sự gọi API. Chốt các luồng demo.

Giữ ngày QA, xác nhận Windows và rà điều kiện tích hợp riêng.

## Tuần 3 · Ghép nối và bàn giao

- [x] [BE-04](BE-04.md) · Ba Query Shop trên MySQL riêng, tài khoản chỉ đọc view, không trả dữ liệu giả khi DB lỗi.
- [x] Máy nhóm đã xác nhận BE-04 qua Docker Desktop, container tạm tự xóa.
- [x] [BE-05](BE-05.md) · Tám thao tác IAM và giỏ đã chạy qua SQL Linux cùng ba Query Shop.
- [x] Windows đã qua check:db mở rộng trên Docker Desktop và tự xóa container.
- [x] [BE-06](BE-06.md) · Rà D6, kiểm tĩnh 4 tài liệu GraphQL, thiết kế T20–T32.
- [x] D6 LAB được duyệt. [BE-07](BE-07.md) · 040–043 và T20–T32 đã qua trên MySQL Linux tạm.
- [x] BE-07 trên Docker Windows · log nhóm sau PR #31 đạt 29/29, mock 14/14, T20–T32 và tự xóa container.
- [x] [BE-08](BE-08.md) · 044–048 và T33–T41 trên MySQL tạm Linux.
- [x] BE-08 Docker Windows qua T33–T41 và tự xóa container theo log nhóm.
- [x] [BE-09](BE-09.md) · OPS-049–053 đạt T42–T49 trên Linux với StockInput thử nghiệm.
- [x] BE-09 đạt T42–T49 và hồi quy trên Docker Windows theo log nhóm.
- [x] [BE-10](BE-10.md) · T50–T57 đạt trên Linux cho IAM-005 và hai đề xuất accountRoles, receiveStock.
- [x] BE-10 đạt T50–T57 và hồi quy trên Docker Windows theo log nhóm.
- [x] [BE-11](BE-11.md) · CAT-006 và CAT-010–012 đạt T58–T65 trên MySQL Linux tạm.
- [x] BE-11 qua Docker Windows, T20–T65 và hồi quy đạt, container tạm đã xóa.
- [ ] Rà phạm vi danh mục, slug và phiên bản sản phẩm.
- [x] [BE-12](BE-12.md) · PCB-013–017 qua MySQL Linux tạm, T66–T75.
- [x] BE-12 qua Docker Windows, T20–T75 và hồi quy đạt sau khi Docker sẵn sàng.
- [ ] Rà bộ lọc socket và giá bản nháp với FE.
- [x] [BE-13](BE-13.md) · FOD-018, FOD-019 cá nhân và FOD-020 sửa công thức nháp. T76–T84 đạt trên MySQL Linux tạm.
- [x] BE-13 qua Docker Windows, T20–T84 và hồi quy đạt. Container tạm đã xóa.
- [ ] Rà tạo mới và duyệt combo.
- [x] [BE-14](BE-14.md) · FOD-021–024 qua MySQL Linux tạm, T85–T94.
- [x] BE-14 qua Docker Windows, T20–T94 và hồi quy đạt. Container tạm đã xóa.
- [x] [BE-15](BE-15.md) · ROM-025–031 qua MySQL Linux tạm, T95–T104.
- [x] BE-15 qua Docker Windows, T20–T104 và hồi quy đạt. Container tạm đã xóa.
- [x] [BE-16](BE-16.md) · ROM-032–033, BUD-034–035 qua MySQL Linux tạm, T105–T114.
- [x] BE-16 trên Docker Windows qua T114, 31/31 Node và 14/14 HTTP mock.
- [ ] Rà couponCode, phiên bản và chính sách phí khi giỏ rỗng.
- [x] [BE-17](BE-17.md) · GAM-054–056 qua MySQL Linux tạm, T115–T123.
- [x] Xác nhận BE-17 trên Docker Windows ngày 02/01, T115–T123 đạt và container tạm đã xóa.
- [x] [BE-18](BE-18.md) · SOC-057–060 qua MySQL Linux tạm, T124–T132.
- [x] BE-18 trên Docker Windows đạt đến T132, đã xóa container tạm.
- [x] BE-21 · Đối chiếu quyền 5 bảng Shop, thử có và thiếu dữ liệu trên MySQL Linux.
- [x] [BE-21](BE-21.md) · Windows kết nối đạt, danh mục trống. Product và SKU bị chặn do thiếu dữ liệu.
- [x] [BE-21B](BE-21B.md) · Windows nhập mẫu, đối chiếu danh sách và một sản phẩm, SKU, giá và tình trạng còn hàng đạt.
- [x] [BE-22A](BE-22A.md) · Dev43 kiểm tra 23 thủ tục. 14 khớp, 3 lệch, 6 chưa thấy.
- [x] [BE-22B](BE-22B.md) · Dev43 có 4 phụ thuộc IAM/SESSION, 3 chữ ký lệch và 13 tên chưa thấy.
- [x] [BE-22C](BE-22C.md) · Thử đọc tài khoản, giỏ, tồn và hoàn tác trên MySQL 8.0.46 Linux cách ly.
- [x] Docker Windows đạt `npm run check:migration:lab` đến T132 và hoàn tác hai lần. Shop đọc lại Dev43 thành công.
- [x] [BE-22D](BE-22D.md) · Đã thử công cụ trên hai MySQL Linux cách ly với dữ liệu giả và Docker CLI mô phỏng.
- [x] Windows đạt `npm run check:dev43:lab` với một SKU mẫu, hai chủ giỏ giả, thu hồi phiên và hoàn tác. Đã xóa container tạm.
- [x] [BE-22E](BE-22E.md) · Phục hồi theo seed và kiểm tra HTTP GraphQL me, myCart trên hai MySQL Linux với Docker CLI mô phỏng.
- [x] Windows đạt `npm run check:dev43:restore` theo phạm vi seed Dev43. Kiểm tra HTTP trên bản sao, đã hoàn tác và xóa container.
- [x] [BE-22F](BE-22F.md) · Đăng nhập, sửa giỏ, từ chối sai chủ, giá và tồn, đăng nhập lại, gỡ quyền trên MySQL Linux với Docker CLI mô phỏng.
- [x] BE-22F Windows qua đăng nhập, giỏ, giới hạn tồn cố định, thu hồi, gỡ quyền và hoàn tác.
- [x] [BE-22G](BE-22G.md) · Tái hiện chênh tồn trên thủ tục tham chiếu Linux và thử khóa dòng tồn kho.
- [x] BE-22G Windows tái hiện lỗi trên bản sao và ứng viên đạt. Đã hoàn tác.
- [x] [BE-22H](BE-22H.md) · LAB mặc định trả SHORT khi vượt tồn. MySQL Linux xác nhận chờ khóa, commit và rollback.
- [x] BE-22H Windows qua check:db và check:dev43:cart, xác nhận chờ khóa, COMMIT và ROLLBACK.
- [x] [BE-22I](BE-22I.md) · Thử hai lượt cài và gỡ v2 trên MySQL Linux, kiểm thử HTTP khi không có quyền gọi v1.
- [x] BE-22I Windows đạt v2, 10 thủ tục Checkout, Order đều UNSEEN. Chưa triển khai v2 lên Dev43.
- [x] [BE-22J](BE-22J.md) · Thử API-DEL-040 và API-ORD-041 trên bản sao Linux với chính sách mẫu.
- [x] BE-22J · Tái hiện MYSQL_1449 với trigger SKU và đối chiếu checkout_order với quoted_order trong mã SQL.
- [x] BE-22J Windows đạt trigger SKU, báo phí, xem trước và dọn quyền.
- [x] [BE-22K](BE-22K.md) · Linux đạt gửi đơn cá nhân, tra cứu và gửi lại một lần xuất kho.
- [x] BE-22K Windows đạt chữ ký nền 7 và 13 tham số, đặt đơn cá nhân và gửi lại.
- [x] [BE-22L](BE-22L.md) · Linux đạt đơn phòng, phí cố định, trần, phần dư và hoàn tác quyền.
- [x] BE-22L Windows đạt 61/61 Node, 14/14 mock, đơn phòng, chia tiền và dọn quyền.
- [x] [BE-22M](BE-22M.md) · Linux đạt tra cứu đơn, phân quyền, giá chốt và dọn quyền.
- [x] BE-22M Windows đạt 64/64 Node, 14/14 mock, tra cứu đơn và dọn quyền.
- [ ] Rà cách xem riêng phần tiền đã chốt cho thành viên.
- [x] BE-22N Linux đạt 67/67 Node, 14/14 mock và bốn bước SQL trên bản sao mẫu.
- [x] [BE-22N](BE-22N.md) · Windows đạt 67/67 Node, 14/14 mock, hủy đơn, hoàn kho, chuyển trạng thái và gỡ quyền.
- [x] BE-22O Linux đạt 70/70 Node, 14/14 mock và hai bước đối chiếu trên MySQL mẫu.
- [ ] [BE-22O](BE-22O.md) · Xác nhận Windows cho 10 chữ ký, chủ thủ tục, quyền của 7 tài khoản và hoàn tác trên bản sao.
- [ ] Rà Idempotency-Key với FE.
- [ ] [BE-20B](BE-20B-dev43.sql) · Đối chiếu 18 thủ tục và danh mục Dev43 với phiên đủ quyền xem metadata.
- [ ] [BE-19 và BE-20](BE-19-20.md) · Đã rà 5 P0 và thử script metadata trên LAB. Còn đối chiếu Dev43 và các FR khác.
- [ ] Rà rank với FE, tín hiệu 2–5 giây và giới hạn dữ liệu do trình duyệt gửi.
- [ ] Rà requestKey, recipientId, declineInvite, hiển thị lịch chơi và vai trò.
- [ ] Rà closeFoodPoll, unvoteFood, giá khi duyệt, hiển thị phiếu và phiên bản trước khi chốt SDL.
- [ ] Duyệt RoleInput, StockInput và hợp đồng đề xuất. Rà quyền kho riêng và hoàn theo dòng.
- [ ] Rà lỗi từng dòng preview, hạn phiên và chính sách đăng ký trước tích hợp chung.
- [ ] Sau khi ghép thành công, triển khai [tự động hóa Postman](POSTMAN-PLAN.md).

- [ ] **18/01 · Backend và DB** · Đối soát trên đích thử độc lập đã duyệt nếu có. Kiểm tra phiên bản SQL, quyền tối thiểu và dữ liệu trước, sau. Thiếu đích thì ghi BLOCKED cho phần SQL.
- [ ] **19/01 · FE và API** · Rà D1, D3, D7. Kiểm tra HTML công khai, slug, SKU bị ẩn, đổi giá và loại dữ liệu riêng. Đối chiếu KT-WEB-02/04/06/07/10 trên bản Web khi có.
- [ ] **21/01 · Nhóm** · Khóa bản thử, chạy kịch bản Guest → Shop → đăng nhập → giỏ → đăng xuất trong phạm vi đã làm. Thêm checkout trên SQL tạm theo BE-07.
- [ ] **22/01 · QA 3** · Hồi quy trên bản sạch, xử lý lỗi quyền và tiền trước, chạy lại, báo cáo phần chưa thử, PR, hướng dẫn demo và rủi ro.

## Cách ghi nhận từng lần chạy

| Ngày | API hoặc FR và ca | Lớp, môi trường, SHA | Bước và kỳ vọng | Thực tế | Kết quả | Bằng chứng và người rà |
|---|---|---|---|---|---|---|
| 30/12 | CAT-007–009 · T01–T04 | GraphQL + bộ nhớ · 4d8c43f | npm --prefix backend test · đúng dữ liệu công khai | 4 ca chính và 3 bổ sung đạt | PASS | [PR #19](https://github.com/GearCalling-Team/GEAR_CAlling/pull/19) · chờ rà |
| 31/12 | BE-01 | Windows · chưa ghi SHA máy nhóm | Chạy từ gốc | 9/10 sản phẩm, tự dừng, 8/8 và 14/14 mock | PASS | Log chủ dự án |
| 31/12 | BE-02 · T05–T08 | Windows · PR #24, chưa ghi SHA máy nhóm | Kiểm phiên và giỏ | 13/13 backend, 0 bỏ qua, mock riêng 14/14 | PASS | Log chủ dự án |
| 31/12 | A1 · FR-CAT-002–005 | Linux Node 24.24.0 · [97b5f84](https://github.com/GearCalling-Team/GEAR_CAlling/commit/97b5f84a80870c93000d39bf5c71e122577a9e41) | npm run check:backend | 3 ca mới đạt, 16/16 backend, mock riêng 14/14 | PASS | Máy nhóm xác nhận 16/16 và mock 14/14, SHA cục bộ chưa ghi |
| 31/12 | R01–R02 · IAM | Linux · b5996bb | npm run check:backend | 18/18, mock 14/14 | PASS | [Rà quyền](ROLE-REVIEW.md), Windows xác nhận 18/18 |
| 31/12 | A2 · T09–T19 | Linux · ecf37a3 | npm run check:backend | 29/29, mock 14/14 | PASS | [BE-03](BE-03.md) · Windows 29/29 |
| 31/12 | CAT-007–009 | MySQL 8.0.46 Linux · 39c5791 | HTTP → view | Ba Query, quyền và mất kết nối đúng kỳ vọng | PASS | [BE-04](BE-04.md), Docker Windows đã qua BE-04 |
| 31/12 | IAM-001–004 và ORD-036–039 | MySQL 8.0.46 Linux · 88749eb | HTTP → thủ tục | Đạt sau sửa quyền và cờ tồn | PASS | [BE-05](BE-05.md), Windows đã qua |
| 31/12 | BE-05 · 11 thao tác | Windows, Docker MySQL 8.0.46 · PR #29, không có SHA máy nhóm | check:backend và check:db | 29/29, mock 14/14, 6 nhóm SQL, tự dọn | PASS | Log chủ dự án |

### Đề xuất để rà ngày 08/01

- D1 và D3 giữ kết quả thử trên bộ nhớ như trên. Không suy ra slug từ tên. Tồn chưa biết cần chốt cách hiển thị với FE.
- D2 đã thêm expectedUnitPrice, yêu cầu xác nhận lại khi đổi giá.
- D4 chỉ ensureMyCart tạo giỏ. Kiểm quyền chủ trước khi ghi, yêu cầu đúng phiên bản, từ chối cập nhật từ tab cũ.
- D5 dùng Session + HttpOnly Cookie. Rà thời hạn và cách FE xử lý UNAUTHENTICATED. Không dùng cờ phiên demo khi chuyển sang SQL.
- Đã duyệt A2 trên bộ nhớ. Chưa ghi SQL. Giữ ngày QA 08/01 để rà toàn bộ và ghi quyết định.

Ghi PASS, FAIL, BLOCKED hoặc NOT_RUN cho từng lớp. Không cộng mock vào resolver hoặc SQL. Chỉ đánh dấu Integrated khi có bằng chứng FE gọi backend được duyệt. Không đưa token, cookie, dữ liệu cá nhân, JSON kết quả chưa lọc hoặc bản sao DB lên Git.
