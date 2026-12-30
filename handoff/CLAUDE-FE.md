# Claude · Phiếu nhận việc frontend và tích hợp GraphQL

30/12 · [I7A](I7A/CLAUDE-FE.md) là nguồn mẫu khi được giao code. Bắt đầu ShopFirstPage, dùng 5 tài liệu đọc. Phiếu FE-B bên dưới phục vụ khảo sát. [VIP/Rush](../specs/VIP-RUSH-DRAFT.md) chỉ rà đặc tả.

28/12/2026 · **Nhiệm vụ đề xuất đầu tiên là FE-B, chỉ khảo sát.** Chưa chạy Claude Code, khởi tạo ứng dụng hoặc kết nối dịch vụ. [CLAUDE.md](../CLAUDE.md) giữ quy ước ổn định. Thay đổi nhiệm vụ ở đây và [CHECKLIST](CHECKLIST.md).

## Việc bị ảnh hưởng bởi SQL và Docker

[Dev43 · H.6](../database/docs/reviews/17.12H_DEV43.md) đã phục hồi độc lập. [API HOLD](DB-3309.md). Giữ phạm vi FE-B, không tự bật endpoint hoặc kết nối MySQL.

| Việc | Đối chiếu với người làm API | Kết quả mong đợi trên UI khi được giao triển khai |
| --- | --- | --- |
| FE-B/C · Shop | D1–D3, D7. Phân biệt SKU LIVE, DRAFT, nguồn MATCHED và báo giá tham khảo. | Có thể chọn đúng SKU công khai. Không lấy 49 SKU làm tổng kết quả, không dùng giá USD nguồn hoặc báo giá làm giá bán. |
| FE-D/E · Giỏ | D2–D4. Kiểm giá đã xem, số lượng đích và version. | Nếu thiếu hàng, giữ lựa chọn còn hợp lệ, cho sửa lượng và đọc lại. Không tự gửi lại yêu cầu ghi. |
| FE-F/N · Đơn | D6. Chốt mã hết hạn, số tiền giảm, xung đột tồn, tra requestKey và hủy. | Hiện tổng đã duyệt của server. Không báo đơn thành công khi mất phản hồi. Không tự cộng lại tồn hoặc suy ra chính sách trả hàng từ LAB. |
| FE-A/G/M · Quyền | D5. Chốt khác biệt giữa phiên bị thu hồi và Staff mất quyền nhập. | Khi mất quyền, ngừng ghi và bỏ dữ liệu không được đọc. Không đăng xuất toàn bộ chỉ vì một thao tác bị cấm. |

**Đầu ra phiên FE-B** · Một bảng ngắn gồm trường UI, trường SDL hiện có, nguồn giá, điều kiện hiển thị, dữ liệu thiếu và câu hỏi D1/D3/D7. Ví dụ cần làm rõ khi `unitPrice` trống hoặc không xác định được tồn. Không tạo mới trường SDL trong phiên khảo sát.

## Dùng ít tài liệu cho mỗi phiên

1. Từ gốc dự án, đọc điểm dừng trong [HANDOFF](../HANDOFF.md) và một dòng công việc. Lọc [FE-SCREENS.csv](FE-SCREENS.csv) theo mã FE hoặc SCR. FE-D là giỏ nhỏ dùng chung, xem FE-E và SCR-ORD-001.
2. Mở đúng dòng trong [FR-INDEX](FR-INDEX.csv), [API-SQL](API-SQL.csv) và đoạn SDL cần dùng. Với thao tác đầu, tra [D1–D7 và truy vấn mẫu](API-INTEGRATION.md). Chỉ mở đặc tả module khi cần làm rõ.
3. Mỗi phiên nhận một kết quả cụ thể. Xác định đang rà tài liệu, làm giao diện, dùng mock hay nối API thật. Khi kết thúc, ghi phần đã kiểm tra và đúng một bước tiếp theo.

## Đọc bảng 62 màn hình

Bảng lấy ID, tên, mức ưu tiên RTM, route và FR từ `screen_mapping.csv` trong gói Frontend Integration Handoff v0.12. Đã so với [52 dòng Git 07](../docs/07-UI-UX/screen-inventory.csv). Phân công FE và các mã API là đề xuất. Một dòng có thể là hộp thoại, bộ lọc hay trạng thái, không nhất thiết là một trang.

- **SAME · 50** cùng ID và chuỗi route. Vẫn phải duyệt hành vi và quyền.
- **V012_ONLY · 10** gồm IAM-005–009, ROM-007–009, OPS-005 và SYS-003 theo mã màn hình. Chưa tự thêm vào router.
- **DIFF · 2** gồm SCR-GAM-002 với `reaction` và `reaction-time`, SCR-ACC-002 với bộ lọc đơn món và đường dẫn riêng. Cần thống nhất liên kết chính và xử lý liên kết cũ.
- **Ngoài đối chiếu hai bảng** · FE-B từng đề xuất `/shop`. Git 07 và v0.12 đều dùng `/products`. Lấy `/products` làm mốc rà, chờ chốt trước khi viết router. D1 còn mở việc đổi slug sang ID.
- Dấu `-` ở cột API nghĩa là chưa ghép thao tác trong 60 dòng Git. FR trống thì tra nguồn UI và ghi câu hỏi cần chốt, không tự tạo FR. Hai mục HOLD là SCR-GAM-004 và SCR-SOC-003. 60 mục còn lại là NOT_RUN, gồm cả mục đang rà.

## Danh sách công việc

Dùng [FE-TASKS](FE-TASKS.md) cho chi tiết FE-A–F. Mã việc để tra cứu, không phải lệnh chạy liên tiếp. Khi được giao code, ưu tiên khung chung, Shop công khai, phiên rồi giỏ. Luồng phòng đi trước game phụ thuộc phòng.

| Mã | Kết quả cần trả | Phụ thuộc hoặc kiểm tra |
| --- | --- | --- |
| FE-00 | Khung điều hướng, trang chủ, trạng thái toàn cục, trợ giúp và lỗi quyền | Xác minh nguồn, scripts và thư viện trước. Responsive, phím Tab, focus, theme, VI/EN và giảm chuyển động xuyên suốt. |
| FE-B | Shop Guest · SCR-CAT-002, lọc và phân trang 9/12 | FR-IAM-001, FR-CAT-003, CAT-006/007. D3/D7, W02. |
| FE-C | Chi tiết và chọn SKU, trường thiếu giá hoặc ảnh | D1–D3, W03. Kiểm tra đường dẫn trực tiếp và SKU ẩn. |
| FE-A | Đăng ký, đăng nhập và khôi phục điều hướng | D5, W01/W04. Không giả định có token trong AuthPayload. |
| FE-D | Giỏ nhỏ trên khung chung, thao tác từ danh sách hoặc chi tiết | Cùng dữ liệu với FE-E. Không tạo giỏ chỉ vì mở giao diện. |
| FE-E | Giỏ cá nhân, thay lượng, xóa và xử lý xung đột | D2–D5, W05–W10. Không tự ghi lại khi chưa biết kết quả. |
| FE-F | Địa chỉ, phí, mã giảm, xem lại và thanh toán mô phỏng | D6/D7, W11. Khi mất phản hồi, tra requestKey cũ. |
| FE-N | Lịch sử, lọc đơn món, theo dõi và hủy đơn | Giới hạn dữ liệu theo chủ. Rà SCR-ACC-002 trước khi chốt đường dẫn. |
| FE-G | Hồ sơ, xác minh, khôi phục và liên kết tài khoản | Chờ hợp đồng phiên, OAuth và email. Tách xác thực tài khoản khỏi cấp quyền. |
| FE-H | PC Builder và cấu hình cá nhân | So version đã lưu với items chưa lưu, hiển thị cảnh báo RAM, kiểm tra W14. |
| FE-I | Tạo, thu hồi và mở liên kết chỉ đọc | Kiểm tra trường công khai và bản sao. Không mở danh sách cộng đồng. |
| FE-J | Menu, combo và đích giỏ | W12. Thành phần dùng chung không tạo thêm tồn, Food mặc định tắt âm thanh. |
| FE-K | Room, mời, thông báo, giỏ phòng, ngân sách, phiếu món và quyền | Kiểm tra từng phần riêng. W13. Host bổ nhiệm hoặc thu hồi một Co-host khi OPEN. |
| FE-L | Reaction Time và bảng điểm trong phòng, lịch sử cá nhân | Sau FE-K, kiểm tra 5 lượt, cùng hạng và quay về phòng. Không bật chat. |
| FE-M | Quản lý đơn, danh mục, thực đơn, tồn kho, quyền và báo cáo | Chia riêng từng màn hình. Kiểm quyền ở API, không suy quyền xem giá vốn từ quyền nhập. |

## Mẫu giao việc cho Claude

**Phiên đầu · Rà soát**

> Đọc CLAUDE.md và phiếu FE-B. Chỉ khảo sát SCR-CAT-002 cho Guest, FR-IAM-001 và FR-CAT-003. Kiểm tra frontend, scripts đang có, API-CAT-006/007 và 02-ShopProducts.graphql. Trả bảng theo đầu ra FE-B ở trên, kiểm tra MATCHED nhưng DRAFT và đề xuất một PR nhỏ. Đối chiếu /products với /shop. Không sửa tệp, cài gói, gọi Dev hoặc tạo PR.

**Sau khi giao code · Một màn hình**

> Làm FE-B ở chế độ MOCK trên nhánh nhiệm vụ từ develop. Dùng dữ liệu giả đã duyệt. Giữ README và preview cục bộ. Chỉ làm danh sách Shop, bộ lọc, 9/12, quay lại đúng bộ lọc, tải, rỗng, lỗi, offline và thử lại. Kiểm tra W02, bàn phím và các độ rộng đã thử. Ghi script thật, kết quả, phần chưa chạy. Không triển khai giỏ, sửa schema hoặc dùng MySQL.

**Khi có dịch vụ thử đã duyệt**

> Nối riêng FE-B với API-CAT-007 theo phiên bản hợp đồng được giao. Kiểm tra variables, pageInfo, SKU LIVE, lỗi HTTP và GraphQL. Không chuyển ngầm sang mock khi lỗi. Ghi bằng chứng đã che dữ liệu và điểm chưa khớp với D3/D7. Không tự merge.

## Mẫu trả việc

```text
Việc / SCR / FR / AC
Nhánh / SHA / PR / người duyệt
Chế độ REVIEW | UI | MOCK | API và phiên bản hợp đồng
Kết quả / tệp thay đổi
Lệnh và ca đã chạy / độ rộng / bằng chứng
Ca chưa chạy / nguyên nhân / quyết định cần API hoặc BA
Một việc tiếp theo
```

Chỉ báo API_CONNECTED khi đã xác minh phản hồi từ backend thử và đối chiếu trên giao diện. Một ca PASS không đại diện cho cả module. [Kỳ vọng W01–W14](FE-ACCEPTANCE.md) và [15 kiểm tra Web](WEB-Trace.csv) được ghi riêng.
