# API ↔ Web · Phiếu đối chiếu 28/12/2026

30/12 · [Đã giao API đợt 1](I7A/SPRINT-01.md) · Chốt thiết kế SQL + Docker làm mốc. Cho phép phát triển 5 Query và kiểm thử resolver với dữ liệu giả cục bộ. Kết nối Dev43 vẫn HOLD.

**Cập nhật 30/12** · Dùng [I6I](API-I6I/README.md) và [phiếu I7A](I7A/API-QA.md) cho đợt một. 60 thao tác có chứng cứ SQL một phần. Bảng 47/13, 6 ví dụ và các khoảng trống dưới đây thuộc lần đối chiếu 28/12. Giữ D1–D7 để rà nghiệp vụ. Không dùng bảng cũ để chọn đường gọi mới.

**Ghi chú lịch sử ngày 28/12**. Rà thiết kế trong lúc [kết nối Dev HOLD](DB-3309.md). Chưa có resolver hoặc địa chỉ dịch vụ được kiểm chứng. Ví dụ chỉ dùng để đối chiếu.

## Tra cứu theo ID

- [API-SQL.csv](API-SQL.csv) giữ thứ tự, ID, Q/M, tên, quyền và FR rút gọn của [60 thao tác Git](../docs/08-API/operations.csv). Lọc “Luồng đầu” theo 1–6. Dấu `-` nghĩa là chưa xác định đường phù hợp. Tên SQL là đầu mối đọc thiết kế, có thể chỉ xử lý một phần hoặc chỉ phục vụ kiểm tra LAB. Không tự cấp quyền gọi.
- [SDL Git](../docs/08-API/schema.graphql) là mốc viết ví dụ. [Mở rộng](../docs/08-API/review-extension.graphql) và đề xuất 18/12 gồm 37 Query, 53 Mutation, 12 sự kiện riêng cần duyệt độc lập. Tra FR và AC trong [bảng Master](FR-INDEX.csv).
- Dự kiến React/Vite → `POST /graphql` → resolver Node/Express → dịch vụ → MySQL. Backend quản lý phiên, kiểm quyền, bind tham số, xử lý nhiều tập kết quả và giao dịch. Thủ tục tự mở giao dịch cần kết nối sạch, autocommit bật. Trình duyệt chỉ gọi API.

## 13 thao tác chưa khớp trực tiếp trong bản rà

Trong 60 dòng, 47 dòng có ít nhất một đối tượng tham khảo, 13 dòng đánh dấu `-`. Đây là kết quả so tài liệu, chưa đo mức hoàn thiện API.

| Ưu tiên rà | Thao tác | Cần làm rõ |
| --- | --- | --- |
| Luồng đầu | `me`, `categories`, `myCart` | Đề xuất đường đọc đúng phạm vi, không phát sinh ghi hoặc trả thông tin nội bộ. |
| Đơn hàng | `deliveryQuote`, `checkoutPreview`, `checkoutStatus`, `advanceOrder` | Tách báo giá, truy vấn giao dịch đã gửi và bước xử lý đơn khỏi thao tác trừ kho. |
| Phòng và chia sẻ | `foodPolls`, `removeRoomLine`, `startGame`, `cloneSharedBuild` | Xác định quyền thành viên, thao tác của Host trên dòng người khác, cấp mã ván và chủ bản sao. |
| Quản trị | `setAccountRole`, `auditEvents` | Tách vai trò hệ thống khỏi quyền kho, quy định nội dung nhật ký được phép xem. |

## Sáu thao tác cần thống nhất trước

Mã yêu cầu trong bảng dùng tiền tố FR-. ID và Version truyền bằng chuỗi. Money là chuỗi số nguyên VND, tối đa 18 chữ số. Thời điểm dùng UTC.

| ID và mẫu | Đầu vào, quyền | Đầu ra và xử lý |
| --- | --- | --- |
| API-IAM-001 · [01-Me.graphql](examples/01-Me.graphql) | Không biến. IAM-003/004/005 | Guest không phiên nhận `data.me = null`. Phiên hợp lệ trả id, displayName và roles. Phiên lỗi trả UNAUTHENTICATED. Không suy quyền kho từ roles. |
| API-CAT-007 · [02-ShopProducts.graphql](examples/02-ShopProducts.graphql) | Public, filter và page. IAM-001, CAT-002–005 | Lọc LIVE trước đếm. Trả items và pageInfo, kiểm tra phân trang SKU lồng nhau. Trang 9 hoặc 12. Tham số sai trả INVALID_INPUT. |
| API-CAT-008 · [03-ProductDetail.graphql](examples/03-ProductDetail.graphql) | Public, id mẫu, page cho SKU. CAT-002/004/005 | Product và SKU LIVE. Tách productId khỏi skuId. Đề xuất cùng NOT_FOUND cho ẩn và không tồn tại, chờ chốt với phương án null. |
| API-ORD-037 · [04-EnsureMyCart.graphql](examples/04-EnsureMyCart.graphql) | Mutation sau xác thực, không gửi accountId. ORD-001, IAM-004 | Lấy hoặc tạo một giỏ riêng. Gửi lại không tạo giỏ thứ hai. `cart_open` trả đầu giỏ và dòng riêng. Cần bổ sung ID dòng và subtotal. Xử lý CONFLICT. |
| API-ORD-038 · [05-SetCartLine.graphql](examples/05-SetCartLine.graphql) | cartId, skuId, quantity dương, expectedCartVersion. Phòng thêm expectedRoomVersion. ORD-001, CAT-005/006 | Đặt số lượng đích. SQL trả CHANGED hoặc UNCHANGED kèm version. Đọc lại giỏ hợp lệ, trả CartPayload. Còn vướng D2–D4. |
| API-ORD-036 · [06-MyCart.graphql](examples/06-MyCart.graphql) | Query theo chủ phiên. ORD-001, IAM-004 | Đọc giỏ riêng, giá khi thêm và giá hiện tại. Chốt null hoặc NOT_FOUND khi chưa có giỏ. Không gọi `cart_open` vì có thể tạo giỏ. |

Giữa bước 3 và 4, nếu Guest muốn ghi giỏ, dùng API-IAM-003 `login` khi được duyệt, gọi lại `me`, trở về đúng sản phẩm và xác nhận SKU/giá. Chỉ giữ URL nội bộ hợp lệ. AuthPayload không có trường token. Chưa chốt cách lưu phiên.

## Ví dụ để so hai phía

Biến bước 2 và 3 lần lượt là `{"page":{"number":1,"size":9}}` và `{"id":"101","page":{"number":1,"size":12}}`. Các ID chỉ minh họa định dạng. Bước 5 theo SDL hiện tại, chưa giải quyết D2.

```json
{"input":{"cartId":"31","skuId":"501","quantity":2,"expectedCartVersion":"7"}}
```

Hai phản hồi giả định cho cùng yêu cầu, tùy version tại thời điểm xử lý.

```json
{"data":{"setCartLine":{"cart":{"id":"31","version":"8","subtotal":"150000","lines":[{"id":"41","skuId":"501","quantity":2,"seenPrice":"75000"}]},"errors":[]}}}
```

```json
{"data":{"setCartLine":{"cart":null,"errors":[{"code":"VERSION_CONFLICT","field":"expectedCartVersion","messageKey":"cart.changed","retryable":false}]}}}
```

## Quyết định cần ghi trước khi nối dịch vụ

| Mã | Người chuẩn bị | Điểm thiếu và kết quả cần duyệt |
| --- | --- | --- |
| D1 | API + FE | `/products/:slug` chưa có slug hay description trong Product. Đề xuất ánh xạ slug công khai → ID ổn định hoặc bổ sung lookup. Không suy từ tên hoặc trang đang mở. |
| D2 | API + DB | `cart_set_line` cần giá đã thấy khi số lượng dương, `room_item` cũng kiểm giá. CartLineInput thiếu giá. Đề xuất thêm `expectedUnitPrice: Money` bắt buộc khi ghi dương hoặc bằng chứng báo giá do server cấp. Không thay bằng giá mới. PRICE_CHANGED chưa có trong dòng 038. |
| D3 | API + FE | `available: Boolean!` thiếu trạng thái chưa biết, `unitPrice` có thể null. `cart_set_line` chưa kiểm tồn khi thêm, trong khi 038 dự kiến OUT_OF_STOCK. Chốt nơi kiểm và luôn kiểm lại khi checkout. |
| D4 | API + DB | Chốt truy vấn chỉ đọc theo chủ cho 036 và cách tạo đủ CartPayload sau ghi. `room_item` dùng version phòng, 038 còn yêu cầu version giỏ. Xác định kiểm tra nguyên tử. 039 nhận lineId, SQL cá nhân xóa theo SKU, lượng 0 và giá NULL. Không dùng 038 để xóa trên UI. |
| D5 | API + FE | Chốt URL môi trường, phiên, CORS, bảo vệ mutation nếu dùng cookie, lỗi query và mã dịch. Gửi ví dụ đã lược dữ liệu riêng cho QA. |
| D6 | API + DB + QA | 040–043 cần báo phí, báo giá, địa chỉ, số tiền duyệt, requestKey và đọc trạng thái theo chủ. `checkout_order` không tự bao phủ mọi trường CheckoutInput. Mất phản hồi phải tra trạng thái trước khi thử lại. |
| D7 | API + nghiệp vụ | VI/VND, EN/USD là yêu cầu hiển thị. Chờ nguồn tỷ giá, thời điểm và làm tròn. Giữ USD gốc tách khỏi giá LAB VND. Không đổi tiền đơn theo locale. |

## Quy ước lỗi đề xuất

- Tách mất mạng hoặc HTTP lỗi, `errors[]` cấp GraphQL kể cả khi HTTP 200 và `data.<mutation>.errors[]`. Có dữ liệu một phần thì chỉ hiển thị phần an toàn. Chưa biết kết quả ghi thì đọc lại trước khi thử tiếp.
- STALE_CART hoặc STALE_ROOM → VERSION_CONFLICT. Tải lại đúng giỏ hoặc phòng, không tự ghi đè. PRICE_CHANGED → hiển thị giá mới và yêu cầu xác nhận lại. UNAVAILABLE → khóa thao tác SKU, không suy ra số tồn.
- DENIED cần phân biệt phiên mất hiệu lực với thiếu quyền, tránh tiết lộ tài nguyên người khác. Không trả lỗi SQL thô. `messageKey` dùng cho VI/EN, `field` xác định nơi báo lỗi. Không tự lặp mutation theo `retryable`.

## Đối chiếu bổ sung từ E.4–E.8

[Bằng chứng SQL](../database/docs/reviews/17.12E_LAB.md) chỉ dùng cho rà thiết kế. Bốn thủ tục mới thuộc LAB. Chưa có mutation quản trị tương ứng được chốt trong 60 thao tác.

| Điểm liên quan | Việc cần ghi vào hợp đồng trước khi nối |
| --- | --- |
| CAT-007/008/009 · D3, D7 | `retailer_save` và `offer_save` quản lý nguồn tham khảo. Tách giá bán VND, báo giá có currency và thời điểm UTC. Không đổi Money chỉ vì định dạng audit thay đổi. |
| Quản lý danh mục · D3 | `source_map_save` xét quan hệ dữ liệu nguồn. Không tự xuất bản, sửa giá hoặc nhập kho khi MATCH. Không đưa dữ liệu chờ xác minh ra API công khai. |
| ORD-041/042/043 · D6 | `coupon_save` quản lý mã. Tách quyền Admin sửa mã theo revision khỏi quyền người mua áp mã. Kiểm lại hạn, tổng và giá tại server, không trừ hai lần khi gửi lại. |
| Tranh mua · D4, D6 | E.8 đạt ở cấp kịch bản. STOCK_RANGE là kỳ vọng cần kiểm tra riêng. Cần chốt cách quy về lỗi tồn ở API, trạng thái giữ giỏ, đọc lại và điều kiện thử lại. Không trả nguyên văn lỗi SQL cho UI. |
| OPS-049–052 · D5 | Chặn quyền ghi trực tiếp khác với quyền của Staff qua dịch vụ. Kiểm quyền theo thao tác và đối tượng ngay khi thực hiện, kể cả sau thu hồi. |

## Ngoài 60 thao tác

- U–X có xác minh email, đặt lại, OAuth giả lập và liên kết danh tính. P/Q có phiên và quyền kho. Y có lưu danh mục, thương hiệu và trạng thái combo. Rà quyền và giới hạn dữ liệu trước khi mở cho Web.
- Host trực tiếp bổ nhiệm hoặc thu hồi tối đa một Co-host. Nhánh duyệt Admin trong dự thảo cũ đã khác quyết định. `room_manage` chưa chứng minh chuyển Host. Chat và trạng thái đang nhập hoãn sau MVP.
- Ghi kết luận theo `D# | lựa chọn | ID API/FR | ví dụ | người duyệt | phiên bản SDL | PR`. Khi được phép triển khai, tách PR hợp đồng khỏi mã và kiểm thử. [FE nhận việc](FE-TASKS.md) · [QA đối chiếu](FE-ACCEPTANCE.md).
