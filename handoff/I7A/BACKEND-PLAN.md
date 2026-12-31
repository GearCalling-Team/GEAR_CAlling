# GEAR_CAlling | Kế hoạch Backend, API và kiểm thử

**31/12 · [BE-05](BE-05.md)** · Đã qua BE-04 trên Docker Windows và 11 thao tác với MySQL riêng trên Linux. Chờ chạy lại bằng Docker Windows và thống nhất chính sách phiên, đăng ký cho Web.

**31/12 · [BE-04](BE-04.md)** · MySQL riêng đã qua ba truy vấn Shop trên Linux. Tiếp theo xác nhận Docker và tích hợp tài khoản, giỏ. [Kế hoạch tự động hóa Postman](POSTMAN-PLAN.md) áp dụng sau khi ghép thành công, chưa tính kết quả.

**31/12 · [BE-03](BE-03.md)** · Chủ dự án đã duyệt A2, phiên HttpOnly, xác nhận giá và ghép MySQL thử riêng sau bước memory. 11/60 thao tác đã chạy trên bộ nhớ ở nhánh PR. Các dự báo và điều kiện bên dưới giữ theo thời điểm lập.

**Mốc 30/12/2026** · [develop 04dd641](https://github.com/GearCalling-Team/GEAR_CAlling/commit/04dd64155857864f1f0dfa1becd86d2ce66b24f4) · Nhóm 2 người · Web trước · Chỉ thanh toán mô phỏng

**Cập nhật 31/12/2026** · [PR #24](https://github.com/GearCalling-Team/GEAR_CAlling/pull/24) đã vào develop 07ed039. Máy nhóm đạt 13/13 trên bộ nhớ và 14/14 HTTP mock riêng. [Checklist theo ngày](BACKEND-CHECKLIST.md). Số liệu cũ ở mục 2 là mốc tham chiếu.

**Bảng theo dõi** · Tải [tệp HTML](API-QA-TRACKER.html) về máy rồi mở bằng trình duyệt. Bảng khởi đầu trống cho mỗi phiên, chỉ tính kết quả người dùng nhập. Xuất JSON trước khi đóng, giữ riêng tại máy. Không tự đồng bộ với CSV hoặc GitHub.

**Kiểm soát phạm vi** · [Rà luồng và ca theo vai trò](ROLE-REVIEW.md) · [Bảng 100 FR](FR-API-REVIEW.csv). Mỗi thứ Sáu rà các bước thiếu cùng lỗi, ưu tiên P0. Dự báo 60 thao tác giữ nguyên đến khi duyệt thay đổi.

## Dự báo sau BE-02 · 31/12/2026

Giữ lịch 3 ngày triển khai và 1 ngày QA mỗi tuần. Đã có 5/60 thao tác trên bộ nhớ. Chưa có bằng chứng backend gọi MySQL. Không quy đổi tỷ lệ số trường thành phần trăm công sức. Các ngày dưới đây thuộc năm 2027, chưa trừ kỳ nghỉ.

| Mốc | Điều kiện nghiệm thu |
|---|---|
| 04–08/01 | Rà hợp đồng và tái kiểm A1. Chọn đích MySQL thử, bộ seed và tài khoản tối thiểu. Chốt D1–D5 hoặc ghi rõ phần hoãn. |
| 11–15/01 | Nếu A2 được duyệt, ưu tiên phiên cục bộ và ghi giỏ có kiểm tra chủ, phiên bản, giá. Chưa tính đăng nhập thật khi chỉ có phiên giả. |
| 18–22/01 | Ưu tiên đọc Shop bằng mysql2 trên MySQL thử. Đối chiếu danh sách, chi tiết và SKU theo seed. Chỉ nối me/myCart khi xác thực và quyền đọc riêng sẵn sàng. Bàn giao tối đa 11 thao tác A1+A2 theo từng nguồn đã kiểm chứng. |
| 12/03–16/04 | Dự kiến đủ 60 thao tác gồm ghép MySQL và hồi quy trong từng đợt. Đánh giá lại ngày 08/01 và sau lần tích hợp SQL đầu tiên. |

Còn 55 thao tác. Cộng A2–B5 ở bảng ngày công được 25–38 ngày, thêm 2–3 ngày chuẩn bị tích hợp và CI thành 27–41 ngày, tương ứng 9–14 tuần làm tròn. Dự phòng thêm một tuần cho việc đối chiếu API với SQL và kiểm thử lại, giữ dự báo 10–15 tuần từ 04/01. Ước tính giả định công việc nối dữ liệu của từng nhóm nằm trong ngày công nhóm đó. Nếu phải bổ sung thủ tục hoặc môi trường chưa sẵn sàng, tính lại phần bị ảnh hưởng. Các luồng P0 ngoài 60, tích hợp toàn bộ FE và phát hành không nằm trong mốc này.

### Điều kiện trước khi nối

1. Đối chiếu bản schema, view và thủ tục với Routes.csv trên đích thử đã duyệt. Container chạy chỉ chứng minh tiến trình đang hoạt động. Không dùng tài khoản LAB, không tự nối Dev43.
2. Dùng dữ liệu tổng hợp có SKU ẩn, thiếu giá, hết hàng và hai người mua khác nhau. Đọc bằng quyền tối thiểu. Đối chiếu qua HTTP với kết quả SQL cùng bộ seed, kiểm tra đọc lặp không phát sinh ghi. Không áp số 9/10 của bộ nhớ cho seed khác.
3. Ghi lại SHA, môi trường, kết quả và quyền cho từng thao tác. Khi chọn nguồn SQL và DB lỗi, phải báo lỗi thay vì trả dữ liệu giả. Tách duyệt ghi giỏ khỏi duyệt đọc. Thử xung đột phiên bản và giá đổi trước khi chấp nhận ghi.

## 1. Kế hoạch từ 04/01 đến 22/01/2027

**Mục tiêu là chạy được 5 truy vấn GraphQL của Shop, tài khoản và giỏ cá nhân trên dữ liệu giả.** Nếu nhóm duyệt phần đăng nhập và ghi giỏ sau tuần 1, bản demo có thể mở rộng tới 11 thao tác. Mọi kết quả cần gắn với phiên bản mã và môi trường thực tế.

Mỗi tuần làm **4 ngày**. Thứ Hai, thứ Ba và thứ Năm dành cho thiết kế, lập trình và ghép nối. Thứ Sáu dành riêng cho kiểm thử, sửa lỗi và chạy lại. Tổng cộng 12 ngày, gồm 9 ngày triển khai và 3 ngày kiểm thử. Không xếp việc vào thứ Tư và cuối tuần. Giả định bắt đầu từ tuần trọn vẹn gần nhất sau ngày lập kế hoạch.

| Ngày kiểm thử | Đích của tuần | Điều chỉnh khi chưa đạt |
|---|---|---|
| 08/01 · A1 | 5 Query dùng dữ liệu giả trên server GraphQL, 8 ca T01–T08. | Ưu tiên lỗi phân quyền, dữ liệu và phân trang. Chỉ mở A2 sau khi chốt giao diện phiên, giá đã xem và quyền ghi. |
| 15/01 · A2 | Kiểm thử các thao tác đăng ký, đăng nhập, đăng xuất, tạo giỏ, chỉnh và xóa dòng đã được duyệt. Kiểm tra lại A1. | Nếu chưa được giao A2, dùng các ngày A2 để hoàn thiện A1, kiểm thử bổ sung, soạn ví dụ và thống nhất hợp đồng. |
| 22/01 · Hồi quy | Chạy lại từ bản sạch, báo cáo từng lớp và demo các luồng đã đạt. Bốn thao tác 040–043 chỉ ở mức thiết kế nếu còn thời gian. | Chưa có frontend thì demo bằng POST qua HTTP. Chưa có đích SQL thì ghi rõ dùng dữ liệu giả. Không xác nhận tích hợp khi chưa có bằng chứng. |

### Công nghệ và phạm vi tích hợp

- **Backend** dùng JavaScript ES Modules, Node.js và Express trong thư mục backend/ hiện có. Đề xuất dùng Apollo Server cho GraphQL, mysql2 cho MySQL. Kiểm thử backend bằng JavaScript với Vitest và Playwright. Giữ schema chung trong docs/08-API/schema.graphql.
- **Frontend** giữ React + Vite + TypeScript trong frontend/. SDD v0.7 ngày 19/12/2026 nhắc Astro và Next.js trong phần xem xét sau. MVP chọn SSG hoặc pre-render để dựng sẵn HTML công khai. Công cụ cụ thể chưa chốt.
- **SEO** ưu tiên thử Shop và trang sản phẩm LIVE. Kiểm tra HTML trước khi JavaScript chạy, tiêu đề, H1, canonical, JSON-LD, sitemap và xử lý 404 khi SKU cuối bị ẩn. Không đưa phiên, giỏ, đơn, phòng, dữ liệu quản trị hay URL chứa token vào HTML công khai. Nếu nguồn dữ liệu hỏng, dừng xuất bản để tránh thay trang hợp lệ bằng dữ liệu trống.
- **SQL và Docker** giữ nguyên database/ và docker/. Chỉ đổi nguồn dữ liệu bên trong backend khi có môi trường thử độc lập được duyệt. Không thay schema hay mở ghi Dev43 trong bước lập kế hoạch.

### Ước lượng dài hạn cho 11 nhóm nghiệp vụ

Giả định một người phụ trách backend và một người phối hợp frontend, dữ liệu, kiểm thử và rà soát. Nếu mỗi người tập trung 6 giờ/ngày thì mỗi người có 54 giờ triển khai và 18 giờ kiểm thử trong ba tuần. Bảng dưới là ước lượng ngày công backend, gồm kiểm thử tại chỗ trong quá trình lập trình. Đây là dự toán ban đầu, chưa có số đo tốc độ của nhóm.

| Đợt | Nhóm | Số thao tác | Ngày công | Điều kiện bàn giao |
| --- | --- | --- | --- | --- |
| A1 | Đọc Shop, tài khoản, giỏ | 5 | 3–4 | Server GraphQL, dữ liệu giả, T01–T08. Chỉ nhóm này đã được giao triển khai. |
| A2 | Xác thực và ghi giỏ | 6 | 4–6 | Phiên, đăng ký, đăng nhập, đăng xuất, giá đã xem, phiên bản và chủ dòng giỏ. |
| A3 | Giao hàng và chốt đơn | 4 | 3–5 | Phí, hạn báo giá, thanh toán mô phỏng, khóa chống ghi lặp và tra trạng thái. |
| B1 | Quản trị, đơn và kho | 15 | 5–8 | Duyệt SKU, chuyển trạng thái, hủy và hoàn một lần. Duyệt đường đọc đơn và tồn tạm thời. |
| B2 | PC Builder và chia sẻ | 9 | 3–5 | Kiểm tra socket, RAM và công suất. Chuyển cả bộ hoặc không chuyển. Chia sẻ theo phiên bản. |
| B3 | Phòng và ngân sách | 11 | 5–7 | Phiên bản phòng, mời, giỏ nhóm, khóa, chia tiền và đồng bộ. Tách bổ sung quyền Host ngoài 60. |
| B4 | Food và bình chọn | 7 | 3–4 | Menu công khai, combo cùng nguyên liệu, bình chọn và phê duyệt. Cần thống nhất cách đóng phiếu. |
| B5 | Reaction Time | 3 | 2–3 | P1. Kiểm tra thành viên, 5 lần hợp lệ, lưu một lần, xếp theo ván tốt nhất và đồng hạng. |

- 60 thao tác cần khoảng 28–42 ngày triển khai, cộng 2–3 ngày chuẩn bị môi trường tích hợp và CI. Với 3 ngày triển khai mỗi tuần, 30–45 ngày tương ứng khoảng **10–15 tuần**. Các thứ Sáu được dành cho kiểm thử và điều chỉnh trong từng tuần.
- Nếu bổ sung 5–10 ngày triển khai cho các luồng P0 chưa có liên kết trực tiếp, tổng 35–55 ngày triển khai tương ứng **12–19 tuần**, làm tròn lên. Ước lượng này giả định đủ thời gian hồi quy vào các thứ Sáu, FE theo kịp và không phải chờ môi trường hoặc phê duyệt. Phạm vi 90 thao tác trong dự thảo cần ước lượng riêng nếu được duyệt.
- Sau ngày 08/01, đo riêng thời gian xây khung, làm truy vấn, chờ và sửa lỗi. Dùng kết quả thật để điều chỉnh ước lượng A2. Không lấy số ca mock để suy ra tốc độ phát triển resolver.

## 2. Mốc ban đầu trên develop 04dd641 trước PR #19

**Đã chạy trong phiên rà soát** trên các tệp Git tại cùng commit, đối chiếu mã blob trước khi sử dụng. Bộ thử Node 24.24.0 dùng cổng tạm trên máy thử.

~~~text
60 operation IDs and root names MATCH | SDL + I6I + progress
14 HTTP mock checks PASS | GraphQL resolvers NOT RUN | Dev untouched
~~~

| Nguồn | Kết quả | Ý nghĩa với Backend |
|---|---|---|
| [Thư mục backend](https://github.com/GearCalling-Team/GEAR_CAlling/tree/04dd64155857864f1f0dfa1becd86d2ce66b24f4/backend) và frontend | Mỗi bên mới có README trên develop. Ba nhánh feature/backend, feature/frontend và test/automation đều sau develop 37 commit, không có commit riêng mới hơn tại thời điểm kiểm tra. | Bắt đầu từ develop mới. Cần dựng server, kịch bản test, CI và ứng dụng web. Không suy đoán về thay đổi chưa đẩy từ máy thành viên. |
| [Schema GraphQL](https://github.com/GearCalling-Team/GEAR_CAlling/blob/04dd64155857864f1f0dfa1becd86d2ce66b24f4/docs/08-API/schema.graphql) và [tiến độ](https://github.com/GearCalling-Team/GEAR_CAlling/blob/04dd64155857864f1f0dfa1becd86d2ce66b24f4/handoff/I7A/API_PROGRESS.csv) | 26 Query, 34 Mutation. Có 5 truy vấn mẫu. 60 Backend TODO, 60 Test NOT_RUN, 0 Integrated. | Đây là 60 trường gốc dùng chung một đường dẫn GraphQL. Kiểm tra tên chưa xác thực kiểu, quyền hay logic. |
| [I6I](https://github.com/GearCalling-Team/GEAR_CAlling/blob/04dd64155857864f1f0dfa1becd86d2ce66b24f4/handoff/API-I6I/Routes.csv) | 68 ánh xạ cho 60 thao tác. 58 dòng I5C phủ 51 thao tác, 8 dòng tạm và 2 dòng tham khảo của foodMenu. | Cả 60 đều có bằng chứng SQL một phần. Tên thủ tục EXECUTE của I5C có trong danh sách chữ ký. Vẫn cần kiểm tham số, quyền, kết quả và giao dịch. |
| [Yêu cầu](https://github.com/GearCalling-Team/GEAR_CAlling/blob/04dd64155857864f1f0dfa1becd86d2ce66b24f4/handoff/FR-INDEX.csv) | 100 yêu cầu chức năng (FR), 181 tiêu chí chấp nhận (AC). 55 P0, 20 P1, 1 P2, 22 chưa chốt, 2 theo nhóm. | Cột SRS FR shorthand trong [operations.csv](https://github.com/GearCalling-Team/GEAR_CAlling/blob/04dd64155857864f1f0dfa1becd86d2ce66b24f4/docs/08-API/operations.csv) chỉ trỏ trực tiếp đến 68 FR khác nhau. 32 FR chưa có liên kết ở cột đó. Một FR có thể do giao diện, HTTP hoặc thao tác khác đáp ứng. |
| [Phạm vi API](https://github.com/GearCalling-Team/GEAR_CAlling/blob/04dd64155857864f1f0dfa1becd86d2ce66b24f4/handoff/API-08.md) | Bản rà 18/12 đề xuất 37 Query, 53 Mutation và 12 sự kiện WebSocket. 58 tên chung với Git, 32 tên chỉ có trong dự thảo, trong đó có 2 tên thay cho startGame và finishGame. | Giữ 60 làm mốc. So kiểu, quyền và hành vi trước khi thay hợp đồng. VIP, Rush, chat, typing, chơi đơn, đăng cộng đồng và Android nằm ngoài đợt này. |

### Năm yêu cầu P0 cần bổ sung liên kết hoặc hợp đồng

| Mã | Hành vi cần xác nhận | Phương án dự thảo, chưa đổi schema |
|---|---|---|
| FR-IAM-007 | Xác minh Gmail một lần, chặn mã hết hạn hoặc đã dùng | verifyEmail, resendVerification |
| FR-IAM-008 | Khôi phục mật khẩu, thu hồi phiên cũ | forgotPassword, resetPassword, changePassword |
| FR-IAM-009 | Đăng nhập Google với Gmail đã xác minh | HTTP /auth/google/start và /auth/google/callback |
| FR-IAM-011 | Quản lý liên kết sau khi xác thực lại | linkedAccounts, unlinkIdentity |
| FR-ROM-008 | Host bổ nhiệm, thu hồi Co-host hoặc chuyển Host khi OPEN | assignCoHost, revokeCoHost, transferHost. Giữ một Host và tối đa một Co-host. |

Cần rà thêm cả những FR đã có liên kết. Ví dụ FR-OPS-005 có liên kết với thao tác kho nhưng nhập hàng theo chứng từ cần phân biệt với điều chỉnh và hoàn hàng. Admin hoặc Staff có quyền inventory.receive còn hiệu lực mới được nhập. Quyền đọc giá vốn được kiểm riêng.

## 3. Database mẫu và cách dùng

| Nguồn | Dữ liệu tìm thấy | Có thể dùng đến đâu |
|---|---|---|
| [I7A mock](https://github.com/GearCalling-Team/GEAR_CAlling/blob/04dd64155857864f1f0dfa1becd86d2ce66b24f4/handoff/I7A/mock.mjs) | 10 sản phẩm GEAR, 10 SKU 101–110, SKU 102 hết hàng, giỏ mẫu 100.000 đồng. Có Guest, Member, chưa có giỏ và phiên thu hồi. | Dùng ngay để thử 5 mẫu HTTP. Mock so văn bản truy vấn, chỉ trả trang đầu và không có hai phiên thật. |
| [Bộ seed I5C](https://github.com/GearCalling-Team/GEAR_CAlling/blob/04dd64155857864f1f0dfa1becd86d2ce66b24f4/database/lab/I5C/modules/seed.sh) | Đối chiếu 38 dòng ở [seed/verify.sql](https://github.com/GearCalling-Team/GEAR_CAlling/blob/04dd64155857864f1f0dfa1becd86d2ce66b24f4/database/lab/I5C/modules/seed/verify.sql) và 11 linh kiện ở [crud/items.sh](https://github.com/GearCalling-Team/GEAR_CAlling/blob/04dd64155857864f1f0dfa1becd86d2ce66b24f4/database/lab/I5C/modules/crud/items.sh). Kỳ vọng sau seed là 49 SKU, 22 DRAFT và 27 LIVE thử, gồm 11 linh kiện, 8 Shop, 6 món và 2 combo LIVE. Tổng tồn 423, 43 biến động tại mốc seed. | Chạy hồi quy SQL trong container tạm. Bộ này tự xóa, không mở cổng mạng. Không nối resolver trực tiếp. 15 dòng nguồn chờ xác minh là hồ sơ ánh xạ riêng, không cộng vào 49 SKU. |
| [I5C LAB](https://github.com/GearCalling-Team/GEAR_CAlling/blob/04dd64155857864f1f0dfa1becd86d2ce66b24f4/handoff/DB-I5C.md) | 43 bảng lõi, 9 bảng phụ, 20 view, 81 thủ tục, 9 hàm, 7 trigger. Đã đếm 81 thủ tục từ 378 dòng chữ ký. | Căn cứ xây lớp truy cập dữ liệu. Không tự chuyển 17 thủ tục và 2 view chênh lệch sang Dev. |
| [Dev43 H.6 ngày 28/12](https://github.com/GearCalling-Team/GEAR_CAlling/blob/04dd64155857864f1f0dfa1becd86d2ce66b24f4/database/docs/reviews/17.12H_DEV43.md) | MySQL 8.0.46, 127.0.0.1:3309. Lần kiểm kê ghi 43 bảng lõi, 40 bảng nghiệp vụ trống, 3 vai trò, 14 quyền, 23 liên kết, 64 thủ tục và 18 view. | Đây là số liệu từ báo cáo H.6. Chưa kiểm tra trực tiếp máy của nhóm. Dev chỉ đọc, tích hợp ứng dụng HOLD. DDL 37 bảng và mô hình EER 42 bảng là các mốc cũ. |

**Môi trường cần bổ sung.** Đề xuất một MySQL thử nghiệm riêng có thể kết nối từ backend, dùng schema đúng phiên bản, tài khoản tối thiểu, dữ liệu giả đã duyệt, volume tách biệt và quy trình khởi tạo lại. Xác nhận không trỏ tới Dev hoặc PC_PICKER trước khi chạy. Không dùng tài khoản của bộ LAB. Không khởi động v2 cùng Dev43. Giữ nguyên [12 nhóm điều kiện Dev](https://github.com/GearCalling-Team/GEAR_CAlling/blob/04dd64155857864f1f0dfa1becd86d2ce66b24f4/handoff/DB-3309.md). Mở kết nối và mở ghi là hai quyết định riêng.

**Dữ liệu đề nghị cho QA** gồm A/B, Staff có và đã bị thu hồi quyền, Admin, 5 thành viên phòng, giỏ chưa tạo/rỗng/có dòng, SKU LIVE/HIDDEN/DRAFT/thiếu giá, món và combo dùng chung nguyên liệu, một SKU cuối cùng và hai phiên dùng cùng version. Chuẩn bị riêng 200 SKU giả cho kiểm thử tải. Bộ 49 SKU không đủ cho NFR-01. Chưa nhập dữ liệu vào MySQL trong lần rà này.

## 4. Backend xử lý một yêu cầu như thế nào

API là thỏa thuận giữa ứng dụng Web và máy chủ về dữ liệu gửi đi, kết quả được nhận và lỗi phải xử lý. Backend thực thi các quy tắc để tạo kết quả đó. Ví dụ khi mở giỏ, Web gửi yêu cầu sau tới POST /graphql với Content-Type application/json.

~~~json
{"operationName":"PersonalCart","query":"query PersonalCart { myCart { id version subtotal } }","variables":{}}
~~~

1. Express nhận yêu cầu, kiểm tra định dạng và tạo ngữ cảnh riêng của phiên. Backend xác định người gọi từ phiên đã kiểm tra. Đợt A1 dùng phiên thử tạo ở phía server.
2. GraphQL kiểm tra tài liệu theo schema. Hàm xử lý trường, gọi là resolver, lấy tham số hợp lệ và gọi dịch vụ giỏ.
3. Dịch vụ kiểm tra quyền của chính người gọi. Lớp truy cập dữ liệu đọc giỏ từ bộ nhớ ở A1 hoặc đường đọc my_cart_read trên đích đã duyệt về sau.
4. Nếu chưa đăng nhập, trả lỗi UNAUTHENTICATED. Nếu đã đăng nhập nhưng chưa từng tạo giỏ, trả myCart bằng null mà không ghi. Nếu giỏ đã tồn tại và không có dòng, tổng bằng chuỗi "0" và lines là danh sách rỗng khi truy vấn trường này.
5. Web kiểm tra trạng thái HTTP, errors của GraphQL và lỗi nghiệp vụ trong payload khi ghi. HTTP 200 vẫn có thể đi kèm lỗi. Không hiển thị thành công khi còn lỗi liên quan.

Ví dụ phản hồi của **mock** ở chế độ member, không phải dữ liệu khách hàng.

~~~json
{"data":{"myCart":{"id":"31","version":"1","subtotal":"100000"}}}
~~~

### Công nghệ đề xuất và việc cần chuẩn bị

| Phần | Lựa chọn | Việc cụ thể |
|---|---|---|
| Mã nguồn | JavaScript ES Modules, Node.js 24, Express 5, Apollo Server | Một dịch vụ với 11 module. Giữ schema chung. Tách cấu hình, lớp HTTP, ngữ cảnh phiên, resolver, nghiệp vụ, nguồn dữ liệu và kiểm thử. Ghi phiên bản Node, tệp khóa phụ thuộc, biến môi trường mẫu và lệnh chạy. |
| Điểm vào | POST /graphql, GET /health, GET /ready | Đề xuất dùng cổng 4018 cho server thật chạy local, tách khỏi mock 4017. Health kiểm tiến trình. Ready cho biết nguồn dữ liệu đã chọn sẵn sàng hay chưa. Không lộ chuỗi kết nối. |
| Dữ liệu | mysql2/promise sau khi đã duyệt | Truy vấn có tham số, đọc đủ tập kết quả trước khi trả kết nối. Với thủ tục tự quản giao dịch, dùng kết nối sạch có autocommit và không mở giao dịch lồng. Giữ ID, Version, tiền VND nguyên dưới dạng chuỗi thập phân. Giờ UTC. |
| Phiên và quyền | Phiên do server quản lý, cookie có bảo vệ phù hợp cho Web | Tách Guest, Member, Staff, Admin và vai trò theo phòng. Kiểm quyền tài nguyên và trường lồng ở tầng nghiệp vụ. Không nhận chủ tài khoản từ biến truy vấn hoặc X-Mock-Mode. Hạn chế nguồn gọi, bảo vệ thao tác ghi, giới hạn kích thước, độ sâu và tần suất yêu cầu. |
| Sự kiện | /ws theo thiết kế đề xuất | Chỉ phát sau commit, lọc đúng thành viên, loại lặp bằng eventId, tải lại theo version khi nối lại. Không đưa token và địa chỉ vào sự kiện. Tách thông báo đã nhận khỏi việc chấp nhận lời mời. |
| Vận hành | Log đã lọc, mã đối chiếu yêu cầu và GitHub Actions | Không lưu token, cookie, mật khẩu, địa chỉ hoặc lỗi SQL thô. CI dự kiến kiểm kiểu, hợp đồng, unit test, API test và tích hợp khi đích sẵn sàng. Ghi bằng chứng theo SHA. |

### Quyết định cần chốt trước khi viết phần liên quan

| Mốc | Lựa chọn đề xuất | Ca kiểm bắt buộc |
|---|---|---|
| D1 · đường dẫn | Cung cấp ánh xạ slug công khai ổn định tới ID. Product hiện thiếu slug và description. Giữ nguyên schema ở A1. | Sản phẩm bị ẩn không xuất hiện trong HTML hoặc sitemap. Không đoán slug từ tên. |
| D2 · giá đã xem | Với số lượng dương, đề xuất thêm expectedUnitPrice hoặc chứng cứ báo giá do server cấp. CartLineInput hiện thiếu trường giá. | Giá đổi sau khi xem phải yêu cầu xác nhận, không tự thay bằng giá mới. |
| D3 · tồn và giá | Tách giá null khỏi 0. Chốt cách biểu diễn tồn chưa xác minh do available hiện là Boolean bắt buộc. | SKU 102 hết tồn vẫn đọc được. Không hứa có hàng khi chưa biết tồn. Kiểm lại ở checkout. |
| D4 · giỏ | Giữ myCart thuần đọc. Chỉ ensureMyCart mới có thể tạo. Ánh xạ lineId đúng giỏ và chủ. Kiểm version giỏ và phòng. | Hai tab cùng sửa, một bên phải tải lại. Không dùng ID dòng của người khác. |
| D5 · xác thực | Chốt URL, thời hạn phiên, đăng xuất, bảo vệ cookie, CORS, CSRF và mã lỗi dịch được. | Thu hồi A không làm mất B. Không lộ email, mật khẩu hay dữ liệu giỏ chéo chủ. |
| D6 · giao hàng và thanh toán | Ràng buộc báo giá với người đặt, giỏ, version, địa chỉ, phí và tổng đã duyệt. Áp dụng tối đa một mã giảm. Chốt thời hạn và xử lý sau thanh toán lỗi. | Xem trước không giữ tồn. Khi mất phản hồi tra checkoutStatus bằng khóa cũ. Gửi lặp đúng nội dung chỉ có một đơn. Đổi nội dung cùng khóa bị từ chối. |
| D7 · tiền tệ | Giữ VND nguyên khi ghi đơn. EN/USD là hiển thị sau khi duyệt nguồn tỷ giá, thời điểm và làm tròn. | Đổi ngôn ngữ không đổi giá hoặc tổng trên đơn đã chốt. |

**9 thao tác cần đường truy cập ổn định.** myBuilds, room, myRooms, roomBudget, myOrders, order, orderQueue và inventory dựa trên ba thủ tục tạm. foodMenu chỉ có hai view tham khảo, cần xác nhận đầu ra giới hạn trường và phân trang. Tách PR thay đổi hợp đồng khỏi PR triển khai.

**Các quy tắc cần giữ khi mở rộng.** Chỉ Host chốt ngân sách và đơn phòng. Nếu giá đổi sau khi khóa, Host phải mở lại, xác nhận và khóa lại. Lời mời trực tiếp có hạn 5 phút, popup 15 giây, QR/link 24 giờ. Thành viên vào lại không bị đếm hai lần. Khách hủy đơn của mình khi PENDING. Staff hoặc Admin được phép hủy khi PENDING hoặc PREPARING kèm lý do. Gửi hủy lặp không hoàn kho lần hai. Cấu hình sai socket hoặc vượt khe RAM không được mua cả bộ. Combo phải tính tổng nguyên liệu dùng chung. Reaction Time tính trung bình 5 lượt hợp lệ, lấy ván tốt nhất mỗi người, bằng điểm thì cùng hạng.

## 5. Lịch làm việc trong 3 tuần

Lịch theo giờ Việt Nam. Kiểm thử nhỏ đi cùng mỗi thay đổi. Thứ Sáu chạy bộ ca của tuần, sửa lỗi và chạy lại. Giữ nguyên kết quả lần đầu và ghi thêm bằng chứng sau sửa.

### Tuần 1 · 04–08/01/2027

| Ngày | Mục tiêu | Backend | Chủ dự án, FE và QA | Đầu ra |
| --- | --- | --- | --- | --- |
| 04/01 | Thứ Hai · Khởi tạo backend | Dùng backend/ có sẵn. Khởi tạo JavaScript ES Modules, Node.js 24, Express 5 và Apollo Server. Đọc schema chung, tách dữ liệu giả khỏi mã nghiệp vụ. | Chạy lại mock I7A, đối chiếu 5 tài liệu GraphQL. Rà trạng thái đang tải, rỗng và lỗi của Shop. | Có hướng dẫn cài và chạy server cục bộ ở cổng riêng. Chưa nối MySQL. |
| 05/01 | Thứ Ba · Danh mục Shop | Làm products trước, sau đó product và sku. Chỉ đếm GEAR công khai đã có giá. Viết test phân trang và SKU ẩn. | So ShopFirstPage, ProductDetail và SkuDetail với giao diện dự kiến. Rà 9/12 sản phẩm trên một trang và SKU 102 hết hàng. | PR danh mục có T01–T04. Không lộ giá vốn hoặc số tồn chi tiết. |
| 07/01 | Thứ Năm · Tài khoản và giỏ | Làm me và myCart. Tạo phiên thử A/B ở server, phiên hết hạn, thu hồi, giỏ chưa tạo và giỏ rỗng. | Rà CurrentBuyer và PersonalCart. Xác nhận Guest và Member nhận dữ liệu khác nhau, đọc lại không tạo giỏ. | PR tài khoản và giỏ có T05–T08. Giữ Money và Version dạng chuỗi. |
| 08/01 | Thứ Sáu · Kiểm thử và điều chỉnh 1 | Chạy T01–T08 qua POST /graphql trên server thật với nguồn giả. Sửa lỗi, chạy lại ca lỗi và các ca cùng nhóm. | Đối chiếu kết quả với 14 ca mock riêng. Rà D1–D5, nhất là phiên, giá đã xem và quyền ghi giỏ. | Mục tiêu 8/8 ca có bằng chứng. Chốt hoặc hoãn A2. Nếu chưa đạt, tuần 2 sửa A1 trước. |

### Tuần 2 · 11–15/01/2027

| Ngày | Mục tiêu | Backend | Chủ dự án, FE và QA | Đầu ra |
| --- | --- | --- | --- | --- |
| 11/01 | Thứ Hai · Phiên đăng nhập | Nếu A2 được duyệt, triển khai register, login và logout với tài khoản thử cục bộ. Tách dịch vụ email và Google. | Chuẩn bị ca đăng ký trùng, đăng nhập sai, đổi A sang B và đăng xuất. Duyệt cách bảo vệ phiên. | Không lộ tài khoản khác. Ghi riêng phần xác minh email và OAuth chưa tích hợp. |
| 12/01 | Thứ Ba · Tạo và cập nhật giỏ | Làm ensureMyCart, setCartLine theo D2–D4 đã duyệt. Đọc lại giỏ sau ghi, kiểm chủ và version. | Thử mở hai lần cùng một giỏ. So số lượng 2, đơn giá 75.000 đồng, tổng 150.000 đồng và giá đổi sau khi xem. | Không tạo trùng. Khi giá đổi, yêu cầu người mua duyệt lại. Nếu thiếu hợp đồng giá, ghi BLOCKED. |
| 14/01 | Thứ Năm · Xóa dòng và xung đột | Làm removeCartLine. Kiểm lineId và chủ giỏ, xử lý hai tab cùng gửi phiên bản cũ. | Chuẩn bị W05–W10. Kiểm tra khả năng có DB thử riêng, dữ liệu giả và giao diện đã gọi API. | Dòng khác chủ bị từ chối. Tab dùng phiên bản cũ phải tải lại. Ghi rõ môi trường sẵn sàng. |
| 15/01 | Thứ Sáu · Kiểm thử và điều chỉnh 2 | Chạy lại T01–T08 và các ca phiên, ghi giỏ, sai chủ, giá đổi và xung đột. Sửa rồi kiểm lại trên cùng bản mã. | Chạy W01, W04–W10 nếu có Web nối API. Ghi kết quả riêng cho từng lớp. Đối chiếu số lỗi còn mở. | Khóa danh sách thao tác có thể demo. Nếu chưa có Web, chỉ xác nhận kết quả API qua HTTP. |

### Tuần 3 · 18–22/01/2027

| Ngày | Mục tiêu | Backend | Chủ dự án, FE và QA | Đầu ra |
| --- | --- | --- | --- | --- |
| 18/01 | Thứ Hai · Hoàn tất tích hợp | Hoàn tất A2 nếu còn thiếu. Nếu có đích thử được duyệt, thay nguồn giả bằng mysql2 cho luồng đã sẵn sàng. Giữ Dev43 chỉ đọc. | Đối chiếu dữ liệu trước và sau. Nếu thiếu DB thử, kiểm tra lại luồng trên nguồn giả và báo phần bị chặn. | Phân biệt rõ kết quả chạy với nguồn giả và kết quả API nối MySQL. Không dùng lại tài khoản LAB. |
| 19/01 | Thứ Ba · Website và SEO | Rà D1, D3, D7. Xác định cách tra slug, giới hạn trường công khai và điều kiện làm mới khi ẩn SKU hoặc đổi giá. | Dùng React + Vite + TypeScript. Thử HTML dựng trước của Shop nếu có bản Web. Ưu tiên KT-WEB-02, 04, 06, 07 và 10. | Có checklist HTML, metadata, sitemap và dữ liệu riêng. Nếu chưa chọn công cụ dựng trước, giữ kiểm thử phụ thuộc ở BLOCKED. |
| 21/01 | Thứ Năm · Chuẩn bị bản demo | Chốt phiên bản, cách khởi động và hợp đồng còn thiếu. Nếu A1–A2 ổn định, phác thảo D6 cho giao hàng và checkout mô phỏng. | Chạy thử kịch bản Guest → Shop → đăng nhập → giỏ → đăng xuất. Tách bằng chứng mock, API, MySQL và Web. | Có SHA, lệnh chạy lại, kết quả mong đợi và giới hạn. Không tính thiết kế 040–043 vào số API đã chạy. |
| 22/01 | Thứ Sáu · Tổng kiểm thử và bàn giao | Chạy hồi quy từ bản sạch, xử lý lỗi quyền và sai tiền trước. Chạy lại sau sửa, ghi phiên bản cuối. | Xác nhận kết quả từng lớp, CI nếu có, báo cáo lỗi và quyết định phạm vi demo. Kiểm tra tài liệu cài đặt. | Bàn giao 5 truy vấn đã giao và các thao tác A2 đạt điều kiện. Nếu còn lỗi nghiêm trọng, ghi rõ luồng chưa thể demo. |

## 6. Hướng dẫn kiểm thử cho người mới

Dùng **JavaScript** cho backend và các bài kiểm thử backend. Frontend tiếp tục dùng TypeScript. GraphQL mô tả yêu cầu dữ liệu. SQL giúp kiểm tra kết quả trong cơ sở dữ liệu. Có thể dùng Postman để thử tay trước khi tự động hóa.

| Thứ tự | Dùng gì | Làm thế nào để biết đạt |
|---|---|---|
| 1. Kiểm thử hàm | Node test runner cho BE-01, Vitest với JavaScript nếu cần về sau | Đưa số lượng 2 và đơn giá 75.000 vào hàm tính tiền. Kết quả phải là 150.000, không cần khởi động server. |
| 2. Kiểm thử API | fetch với Node cho BE-01, Playwright APIRequestContext khi ghép phiên | Gửi POST qua GraphQL server. Đọc cả dữ liệu và lỗi theo tình huống. Tạo hai phiên tách biệt cho A và B. |
| 3. Tích hợp DB | Playwright gọi API, mysql2 đọc đối soát trên DB thử | Ghi lại trạng thái trước và sau. Gửi cùng yêu cầu chốt hai lần, chỉ có một đơn và một lần trừ kho. |
| 4. Kiểm thử Web | Playwright trình duyệt | Chọn SKU, đăng nhập, về đúng trang, thêm giỏ và tải lại. Kiểm cả 360 px và 1366 px. Chỉ ghi tích hợp khi Web gọi đúng server. |
| 5. Hiệu năng | k6 bằng JavaScript, chỉ trên môi trường thử được duyệt | Dùng chỉ số tỷ lệ lượt vừa trả đúng vừa trong 2 giây. Phản hồi nhanh có lỗi không tính là đạt. |

### Chạy ngay bộ thử hiện có

Chạy PowerShell ở gốc bản Git đúng phiên bản, Node 22 hoặc 24. Các lệnh chỉ đọc phiên bản và chạy bộ HTTP mock. Không cần Docker.

~~~powershell
git status -sb
git rev-parse HEAD
node --version
node .\handoff\I7A\test.mjs
~~~

Để thử tay, chạy riêng `node .\handoff\I7A\mock.mjs` rồi mở Postman. Chọn POST tới `http://127.0.0.1:4017/graphql`, Body → raw → JSON. Dùng JSON PersonalCart ở mục 4. Thử lần đầu không gửi thông tin phiên, kỳ vọng UNAUTHENTICATED. Lần hai thêm header `X-Mock-Mode` với giá trị `member`, kỳ vọng tổng "100000". Không gửi cookie hoặc Authorization đến mock. Dừng bằng Ctrl+C. Header này chỉ chọn dữ liệu mô phỏng.

### Tám ca nghiệm thu đầu tiên trên server GraphQL

| Ca | API | Chuẩn bị và thao tác | Kỳ vọng |
| --- | --- | --- | --- |
| T01 | API-CAT-007 | ShopFirstPage, 10 sản phẩm GEAR hợp lệ, thêm SKU ẩn, nháp, thiếu giá và FOOD | Sau lọc còn 10 sản phẩm phân biệt, trang 1 có 9, còn trang sau. Không lộ giá vốn hay số tồn chính xác. |
| T02 | API-CAT-007 | Thêm một SKU hợp lệ vào cùng sản phẩm, đọc trang 2 cỡ 9 rồi trang 1 cỡ 12 | Trang 2 có 1, cỡ 12 có 10. Không đếm trùng hoặc lặp ID giữa hai trang cùng cỡ. |
| T03 | API-CAT-008 | ProductDetail với id "1", "999" và sản phẩm chỉ còn SKU ẩn | Chi tiết khớp danh sách. Hai trường hợp không công khai trả null. Dùng ID sản phẩm, phân trang SKU riêng. |
| T04 | API-CAT-009 | SkuDetail với id "102" hết tồn, SKU ẩn, ID lạ, thiếu biến bắt buộc | Hết tồn vẫn trả SKU với available=false. Ẩn hoặc lạ trả null. Thiếu ID bị GraphQL từ chối trước khi gọi repository. |
| T05 | API-IAM-001 | CurrentBuyer không phiên, A và B, phiên A bị thu hồi | Guest null, A và B đúng chủ. A bị thu hồi nhận UNAUTHENTICATED, B không đổi. Không lộ email người khác. |
| T06 | API-ORD-036 | PersonalCart Guest, phiên hết hạn, A chưa tạo giỏ đọc hai lần | Hai trường hợp không có quyền nhận UNAUTHENTICATED. A nhận null cả hai lần, số giỏ không tăng. |
| T07 | API-ORD-036 | Giỏ tồn tại chưa có dòng, rồi giỏ mẫu có hàng. Truy vấn thêm lines trên server | Giỏ rỗng có lines=[] và tổng "0". Giỏ mẫu có subtotal "100000". Dùng số lượng nhân giá lúc xem, Money và Version là chuỗi. |
| T08 | API-IAM-001 / API-ORD-036 | Gửi đồng thời phiên A và B. Thử gửi X-Mock-Mode khi không đăng nhập | Hai tài khoản chỉ thấy dữ liệu của mình. Header không cấp danh tính. Không ghi vào giỏ hoặc phiên. |

### Quy tắc ghi kết quả và phát hành

- **NOT_RUN** khi chưa chạy. **BLOCKED** khi thiếu điều kiện như tài khoản, dữ liệu, màn hình hoặc đích SQL. **FAIL** khi điều kiện đã đúng nhưng kết quả sai. **PASS** khi có bằng chứng đúng kỳ vọng. Không kết luận lỗi sản phẩm từ việc thiếu quyền hoặc chưa có dữ liệu.
- Mỗi ca ghi mã, lớp, SHA, môi trường, lệnh hoặc bước tái hiện, mong đợi, thực tế, trạng thái, đường dẫn bằng chứng đã lọc và người rà. Ghi riêng mock HTTP, resolver dùng bộ nhớ, SQL LAB, API nối SQL và UI. Giữ bảng API_PROGRESS.csv do một người hợp nhất.
- Bảng theo dõi đi kèm có 8 ca T, 14 ca W, 15 ca KT-WEB, 7 AT, 7 NFR và 8 ngoại lệ EC. Chúng có thể kiểm cùng một yêu cầu ở nhiều lớp. Không gộp thành 59 AC hoặc cộng vào 181 AC. 14 ca mock đã chạy hoàn toàn riêng với W01–W14.
- Theo [yêu cầu chất lượng](https://github.com/GearCalling-Team/GEAR_CAlling/blob/04dd64155857864f1f0dfa1becd86d2ce66b24f4/docs/04-srs/QUALITY.md), kiểm danh mục với 200 SKU, 10 người đồng thời trong 5 phút, ít nhất 95% lượt đọc đúng trong 2 giây. Phòng 5 người cần ít nhất 19/20 thao tác hiển thị đúng trong 3 giây, quá 60 giây thì đối chiếu trạng thái. Chạy 10 vòng hai người tranh SKU cuối, mỗi vòng một đơn, tồn 0.
- Chỉ đề nghị phát hành toàn dự án khi đủ P0, 7/7 AT, ít nhất 90% bộ ca đã chốt đạt, không còn Critical hoặc High, CI bắt buộc đạt, có URL demo, hồ sơ và bằng chứng phục hồi. Tỷ lệ bằng PASS chia tổng ca đã chốt, bao gồm cả ca bị chặn và chưa chạy. Khi chưa duyệt mẫu số, ghi N/A.
- Nhóm DB chấm riêng 12 nhóm, 6 nhóm phải đạt 100% và 6 nhóm trên 90%. Không lấy trung bình. Không suy ra đã đủ điều kiện mở Dev từ việc đạt tỷ lệ kiểm thử ứng dụng.

**Bước tiếp theo** · Rà PR #19 và đối chiếu T01–T04. Sau khi danh mục được hợp nhất, tạo nhánh feature/api-01-self-read từ develop mới cho me và myCart.

## 7. Nguồn để đối chiếu

- [Handoff chính](https://github.com/GearCalling-Team/GEAR_CAlling/blob/04dd64155857864f1f0dfa1becd86d2ce66b24f4/HANDOFF.md) · [Phiếu Sprint 01](https://github.com/GearCalling-Team/GEAR_CAlling/blob/04dd64155857864f1f0dfa1becd86d2ce66b24f4/handoff/I7A/SPRINT-01.md) · [API và QA](https://github.com/GearCalling-Team/GEAR_CAlling/blob/04dd64155857864f1f0dfa1becd86d2ce66b24f4/handoff/I7A/API-QA.md) · [Quyết định](https://github.com/GearCalling-Team/GEAR_CAlling/blob/04dd64155857864f1f0dfa1becd86d2ce66b24f4/DECISIONS.md) · [D1–D7](https://github.com/GearCalling-Team/GEAR_CAlling/blob/04dd64155857864f1f0dfa1becd86d2ce66b24f4/handoff/API-INTEGRATION.md)
- [60 thao tác](https://github.com/GearCalling-Team/GEAR_CAlling/blob/04dd64155857864f1f0dfa1becd86d2ce66b24f4/handoff/API-I6I/Operations60.csv) · [Quy tắc đọc](https://github.com/GearCalling-Team/GEAR_CAlling/blob/04dd64155857864f1f0dfa1becd86d2ce66b24f4/database/lab/I5C/modules/contract/README.md) · [Báo giá và ghi đơn](https://github.com/GearCalling-Team/GEAR_CAlling/blob/04dd64155857864f1f0dfa1becd86d2ce66b24f4/database/lab/I5C/modules/contract/QuoteCheckout.md) · [Dev và LAB](https://github.com/GearCalling-Team/GEAR_CAlling/blob/04dd64155857864f1f0dfa1becd86d2ce66b24f4/handoff/DB-3309.md) · [Mốc dữ liệu LAB](https://github.com/GearCalling-Team/GEAR_CAlling/blob/04dd64155857864f1f0dfa1becd86d2ce66b24f4/database/docs/reviews/17.12E_LAB.md)
- [QA-10](https://github.com/GearCalling-Team/GEAR_CAlling/blob/04dd64155857864f1f0dfa1becd86d2ce66b24f4/handoff/QA-10.md) · [Kiểm thử liên lớp](https://github.com/GearCalling-Team/GEAR_CAlling/blob/04dd64155857864f1f0dfa1becd86d2ce66b24f4/handoff/FE-ACCEPTANCE.md) · [Kiểm thử Web](https://github.com/GearCalling-Team/GEAR_CAlling/blob/04dd64155857864f1f0dfa1becd86d2ce66b24f4/handoff/WEB-Trace.csv) · [Phạm vi Web](https://github.com/GearCalling-Team/GEAR_CAlling/blob/04dd64155857864f1f0dfa1becd86d2ce66b24f4/handoff/FE-11.md). Đối chiếu thêm bản rà API ngày 18/12 và đặc tả Web v0.7 ngày 19/12 của nhóm. Ưu tiên quyết định mới khi tài liệu khác nhau.
- [HTTP trên MDN](https://developer.mozilla.org/en-US/docs/Web/HTTP/Guides/Overview) · [GraphQL qua HTTP](https://graphql.org/learn/serving-over-http/) · [Resolver](https://graphql.org/learn/execution/) · [Phản hồi và lỗi](https://graphql.org/learn/response/) · [Phân quyền](https://graphql.org/learn/authorization/) · [OWASP API Security](https://api-security.owasp.org/editions/2023/en/0x11-t10/)
- [Apollo và Express](https://www.apollographql.com/docs/apollo-server/api/express-middleware) · [mysql2](https://sidorares.github.io/node-mysql2/docs) · [Vitest](https://vitest.dev/guide/features) · [Playwright API](https://playwright.dev/docs/api-testing) · [Ngưỡng kiểm thử k6](https://grafana.com/docs/k6/latest/using-k6/thresholds/)
