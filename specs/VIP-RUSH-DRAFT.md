# VIP và Rush · Đặc tả đề xuất v0.1

**30/12/2026 · DRAFT · Sau MVP · Chờ chủ dự án duyệt.** Người rà đề xuất gồm BA, DB, thành viên API, FE và QA. Mã VR chỉ dùng trong bản nháp. Không thay 100 FR, 60 thao tác GraphQL, tiến độ I7A hoặc điều kiện mở Dev. Chưa viết mã, chạy test hay áp dụng migration.

## 1. Hai lựa chọn độc lập

- **VIP · Membership & Loyalty.** Thành viên xem hạng, ngày hiệu lực, quyền lợi còn dùng được và khoản tiết kiệm trên đơn. Hạng cơ sở Member cùng các hạng Silver, Gold, Platinum, VIP là phương án khảo sát. Quyền lợi có thể gồm voucher, giảm phí giao, ưu đãi riêng và huy hiệu. Hạng độc lập với quyền MEMBER, STAFF, ADMIN và Host, Co-host.
- **Rush · Delivery & Checkout.** Người đặt chọn xử lý và giao ưu tiên khi khu vực, loại hàng và năng lực phục vụ cho phép. Xem xét Standard (thường), Express (nhanh), Rush (ưu tiên) và Scheduled (hẹn giờ). Cần phân biệt thời gian chuẩn bị với thời gian vận chuyển. Chưa cam kết SLA.
- **Đề xuất thử nhỏ.** Tách hai cờ tính năng mặc định tắt. Thử hạng cơ sở và VIP có hạn, chỉ giảm phí nền. Thử Standard và Rush cho giỏ Shop cá nhân trước. Người thường có thể mua Rush. VIP không tự bật Rush. Hoãn đổi điểm, mua hạng, gia hạn tự động, Express, Scheduled, phòng, Food và giỏ hỗn hợp đến khi có quy tắc riêng. Thanh toán vẫn mô phỏng.

Tham chiếu BRS-010, DEL-HL-001–006, [BP-06](../docs/03-flows/BP-06.md), [BP-07](../docs/03-flows/BP-07.md), [FR-DEL-001–006](../docs/04-srs/DEL.md), [FR-ORD-002–008](../docs/04-srs/ORD.md), [FR-BUD-002–006](../docs/04-srs/BUD.md) và [quy tắc đơn](../docs/04-srs/ORDER_RULES.md). Các mục này mô tả hành vi nền.

## 2. Luồng đề xuất

1. Admin cấu hình chính sách có phiên bản, khoảng hiệu lực và hạn mức. Mỗi thay đổi hạng cần lý do và lịch sử người thực hiện. Một tài khoản có tối đa một hạng hiệu lực tại một thời điểm. Dùng thời gian máy chủ UTC, gồm thời điểm bắt đầu và loại trừ thời điểm hết hạn. Staff chỉ xem thông tin cần cho xử lý đơn.
2. Guest xem mô tả công khai. Khi đăng nhập, thành viên xem quyền lợi của mình. Sau khi chọn địa chỉ hợp lệ, hệ thống trả các dịch vụ khả dụng, phụ phí, khoảng giao dự kiến, hạn báo giá và lý do không khả dụng. Mặc định Standard. Không tự chọn dịch vụ có phí.
3. Khi chọn Rush, hiển thị phí trước và sau ưu đãi. Chỉ báo giá ở bước xem trước. Lúc đặt, máy chủ xác minh lại chủ giỏ, phiên bản giỏ, địa chỉ, chính sách, hạng, mã giảm, tồn và suất. Khi thay đổi, yêu cầu người mua duyệt lại. Không tự chuyển dịch vụ hay chốt giá mới.
4. Ghi đơn, ảnh chụp giá và dịch vụ, dùng ưu đãi, trừ tồn và giữ suất trong cùng giao dịch. Tranh suất cuối chỉ một giao dịch thành công. Lỗi ghi phải hoàn tác toàn bộ. Khi mất phản hồi, tra trạng thái theo chủ và requestKey trước khi gửi lại cùng nội dung. Giữ nguyên đơn đã chốt khi chính sách thay đổi.
5. Hàng đợi dành cho nhân viên hiển thị dịch vụ và hạn xử lý. Ưu tiên theo hạn, cùng hạn theo thứ tự nhận. Cần ngưỡng bảo vệ đơn thường khỏi chờ quá lâu. Không bỏ qua bước chuẩn bị, tình trạng kho hay quyền hủy. Hủy hợp lệ trước xử lý chỉ giải phóng suất một lần. Sau khi bắt đầu xử lý, chính sách hoàn phí và quyền lợi cần duyệt riêng.

**Nếu mở cho Party Room sau này** · Chỉ Host chính duyệt. Đề xuất chỉ xét hạng của Host đặt đơn. Đổi Host, địa chỉ, thành viên hoặc dịch vụ làm báo giá cũ mất hiệu lực. Tính lại trần ngân sách và phần chia theo thứ tự tham gia, đối chiếu tổng và xin duyệt lại. Không lộ địa chỉ hoặc hạng cá nhân cho người khác. Co-host và Admin ngoài phòng không tự có quyền chốt.

## 3. Phí và số tiền kiểm tra

Dùng một phí nền theo BR-DEL-002. Phân biệt cách tính phí (cố định hoặc theo km) với tốc độ giao. Không cộng chi phí nhiên liệu nội bộ. Khi mất dữ liệu quãng đường, yêu cầu duyệt phí dự phòng. Ẩn Rush nếu không xác minh được khả năng giao.

- Giảm VIP = giá trị nhỏ hơn giữa phí nền và quyền lợi hợp lệ. Phụ phí Rush tính riêng.
- Phí giao cuối = phí nền − giảm VIP + phụ phí dịch vụ. Tổng = tiền hàng − coupon hàng hóa + phí giao cuối. Coupon không vượt tiền hàng. Đề xuất chưa cộng dồn hai ưu đãi cùng giảm phí giao.
- Ví dụ giả định để rà công thức, đơn vị VND nguyên. Tiền hàng 500.000, coupon hàng hóa 20.000, phí nền 30.000, ưu đãi VIP 10.000, phụ phí Rush 25.000.

| Hạng / dịch vụ | Phí giao cuối | Tổng duyệt |
| --- | ---: | ---: |
| Cơ sở / Standard | 30.000 | 510.000 |
| VIP / Standard | 20.000 | 500.000 |
| Cơ sở / Rush | 55.000 | 535.000 |
| VIP / Rush | 45.000 | 525.000 |

Đây là số giả để kiểm thử, chưa phải bảng giá. Các phí 0 và 30.000 VND trong LAB chưa xác lập chính sách. [delivery_quote](../database/lab/I5C/modules/contract/DeliveryQuote.md) mô tả đường cá nhân cũ thiếu snapshot. [quoted_order](../database/lab/I5C/modules/contract/QuoteCheckout.md) đã thử lưu địa chỉ. Cần kiểm tra đường thực dùng trước khi triển khai.

## 4. Việc cần giao sau khi duyệt

| Phụ trách | Đầu ra | Điều kiện để bàn giao |
| --- | --- | --- |
| BA và tài liệu 01–04 | Bổ sung mục tiêu, chủ thể, trạng thái hạng, luồng chọn dịch vụ, lỗi, hủy và ma trận quyền. Vẽ nhánh riêng trong BP-06/07. | Chủ dự án ký quyết định Q1–Q6 bên dưới trước khi cấp FR và AC chính thức. |
| DB, Docker và thiết kế 05–06 | ERD và từ điển cho lịch sử hạng, chính sách phiên bản, sổ sử dụng, năng lực theo vùng/khung giờ và snapshot đơn. Xác định khóa chống trùng, ràng buộc không âm, thời hạn lưu và quyền dịch vụ. | Trên LAB tách biệt, thử nâng cấp, phục hồi, restart, recreate, tranh chấp và đơn cũ khi tắt cờ. Rà thay đổi chữ ký và quyền. Không chạy trên 3309. |
| Backend | Tách kiểm tra quyền lợi, báo phí và phân bổ suất. Giữ giá trị tin cậy phía server. Ràng buộc quoteToken với người đặt, giỏ, phiên bản chính sách, dịch vụ, địa chỉ, hạn và tổng. Xử lý replay, hết hạn và hủy đúng một lần. | Có test giao dịch, sai quyền, dữ liệu cũ và lỗi giữa chừng. Chốt cách xử lý PAYMENT_FAILED trước khi cho thử lại. |
| API 08 | Viết đề xuất thay đổi SDL, kiểu dữ liệu, ví dụ thành công và lỗi, quyền từng trường, truy vấn mẫu và ca hồi quy client cũ. | Hai phía duyệt hợp đồng riêng, giữ nguyên năm tài liệu I7A. Cập nhật ánh xạ SQL và bảng tiến độ sau khi được duyệt. |
| FE 07 và Claude | Account Center có hạng, quyền lợi và hạn. Checkout có lựa chọn dịch vụ, phí chi tiết, ETA, lý do bị khóa, báo giá thay đổi và nút duyệt lại. Chi tiết đơn và hàng đợi dùng dữ liệu đã chốt. Admin có màn hình quản lý riêng. | Wireframe desktop/mobile, VI/EN, bàn phím và trạng thái tải, rỗng, lỗi, hết hạn. Không dựa riêng vào màu. Không tự tính tiền hoặc gửi lại đơn. |
| QA 09–10 | RTM nối FR → AC → màn hình → thao tác → dữ liệu → ca kiểm thử. Phân biệt mock, resolver, SQL LAB, UI và E2E. | Ghi commit, môi trường, dữ liệu giả, kỳ vọng, thực tế và bằng chứng đã lọc. |

### Hợp đồng GraphQL cần thảo luận

Đối chiếu [SDL hiện tại](../docs/08-API/schema.graphql). Tên dưới đây là đề xuất. Không gửi chúng đến I7A.

| Thao tác | Thay đổi đề xuất |
| --- | --- |
| me · API-IAM-001 | Xem xét trường membership tùy chọn chỉ cho chủ tài khoản, gồm tier, validUntil và benefits. Cân nhắc truy vấn riêng nếu cần lịch sử. Không thêm VIP vào roles. |
| deliveryQuote · API-DEL-040 | Giữ fee, mode, requiresApproval. Bổ sung danh sách lựa chọn có serviceLevel, available, reason, surcharge, etaFrom và etaTo. Không dùng mode thay cho serviceLevel. |
| checkoutPreview · API-ORD-041 | Thêm lựa chọn dịch vụ tùy chọn, mặc định Standard cho client cũ. Trả baseFee, membershipSaving, surcharge, deliveryFee cuối, tổng và expiresAt. Không trừ membershipSaving hai lần vào discount. |
| checkout · API-ORD-042 | Đối chiếu dịch vụ với quoteToken, approvedTotal, approvedDeliveryFee và requestKey. Không nhận hạng hoặc tỷ lệ giảm do client tự khai. Cùng khóa đổi dịch vụ phải báo xung đột. |
| checkoutStatus · API-ORD-043 và order · API-ORD-045 | Chỉ trả kết quả theo quyền. Chi tiết đơn dùng snapshot. Đơn cũ thiếu thông tin hiển thị dữ liệu cũ, không tính lại theo chính sách mới. |

Giữ Money và Version dạng chuỗi chính xác, ngày giờ UTC. Đề xuất mã RUSH_UNAVAILABLE, BENEFIT_EXPIRED và QUOTE_CHANGED. Chốt ánh xạ lỗi nghiệp vụ trong payload, lỗi phiên trong extensions.code. Không trả lỗi SQL thô. Tách thao tác Admin đổi hạng, chính sách và hạn mức khỏi đầu vào checkout.

## 5. Tiêu chí nghiệm thu nháp · Tất cả NOT_RUN

| Mã | Điều kiện và hành động | Kết quả cần quan sát | Bất biến |
| --- | --- | --- | --- |
| VR01 | Guest, Member hay Staff thử tự cấp VIP | Từ chối. Admin đúng quyền có thể cập nhật kèm lý do. | Không đổi quyền hệ thống hoặc vai trò phòng. |
| VR02 | Đúng lúc hết hạn VIP sau khi xem trước | Tính lại và yêu cầu duyệt. | Chưa tạo đơn hoặc dùng lượt. |
| VR03 | Chạy đủ bốn tổ hợp trong bảng phí, rồi thử giảm cao hơn phí nền | Đúng bốn tổng. Phí nền sau giảm thấp nhất bằng 0. | Không giảm phụ phí hay trừ ưu đãi hai lần. |
| VR04 | Địa chỉ ngoài vùng, hết suất hoặc không xác minh được ETA | Rush không khả dụng, chỉ rõ lý do. | Giữ giỏ. Không tự chuyển sang Standard. |
| VR05 | Hai người cùng đặt suất cuối | Một đơn được nhận, người còn lại cần chọn lại. | Không âm suất, không trừ tồn bên thua. |
| VR06 | Mất phản hồi, gửi lại rồi sửa dịch vụ cùng khóa | Trả cùng đơn khi giống, báo xung đột khi khác. | Một lần trừ tồn, giữ suất và dùng ưu đãi. |
| VR07 | Giả lập lỗi sau khi trừ tồn, trước khi lưu snapshot | Hoàn tác giao dịch. | Không còn đơn dở, suất hoặc lượt bị mất. |
| VR08 | Hủy hợp lệ hai lần, sau đó cập nhật bảng phí | Chỉ hoàn một lần theo chính sách. Lịch sử giữ phí đã duyệt. | Không sửa giá quá khứ hoặc tăng tồn hai lần. |
| VR09 | Tắt cờ, gửi tài liệu cũ và xem đơn cũ | Hành vi cũ còn dùng được. | Không tự thêm phí hoặc yêu cầu trường mới. |
| VR10 | Phòng chưa hỗ trợ, Co-host thử chọn Rush | Từ chối yêu cầu ngoài phạm vi kể cả khi gọi thẳng API. | Giữ ngân sách, bảng chia và quyền riêng tư. |

## 6. Phiếu quyết định của chủ dự án · Chưa chốt

| Mã | Cần quyết định | Phương án thử đề xuất |
| --- | --- | --- |
| Q1 | Bao nhiêu hạng, cấp theo chi tiêu hay thủ công, hết hạn khi nào? | Admin cấp VIP có thời hạn, chưa tính điểm hay bán gói. |
| Q2 | Quyền lợi nào, trần bao nhiêu và có cộng voucher? | Giảm riêng phí nền có trần. Cho kết hợp coupon hàng hóa. Chờ duyệt mức cụ thể. |
| Q3 | Ai đặt Rush, loại hàng nào, có áp dụng Party Room? | Thành viên đặt Shop cá nhân. Chưa mở cho phòng hoặc giỏ hỗn hợp. |
| Q4 | Vùng, giờ, số suất, phụ phí, ETA, giới hạn ưu tiên? | Admin cấu hình theo vùng và khung giờ. Thiếu dữ liệu thì không mở Rush. |
| Q5 | Khi hủy, giao trễ hoặc thanh toán lỗi, hoàn phí, lượt và suất thế nào? | Chỉ giải phóng một lần. Chờ chốt từng trạng thái và trách nhiệm xử lý trễ trước khi mở. |
| Q6 | Khi nào đặt chỗ, báo giá sống bao lâu, có bắt buộc dùng hết token khi thanh toán thất bại? | Không giữ suất ở preview. Kiểm lại khi chốt. Cần thống nhất hạn và cách thử lại với D6. |

Bước tiếp theo là chủ dự án ghi lựa chọn Q1–Q6 và người duyệt. Sau đó tách hai đặc tả độc lập, duyệt thay đổi hợp đồng rồi mới lập kế hoạch triển khai.
