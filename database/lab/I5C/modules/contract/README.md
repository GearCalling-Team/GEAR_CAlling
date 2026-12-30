# Hợp đồng thử nghiệm I.4B

Đối chiếu Git ab39c9e, docs/08-API/schema.graphql, blob fba36d8793ab3458d729359f4459a81b6c6c015f và sáu tài liệu handoff/examples. operations.graphql gom các ví dụ nguyên bản. input.review.graphql là phần mở rộng đề xuất, chưa áp dụng vào repository. Chưa có resolver được chạy.

| Field | SQL thử nghiệm | Quy ước trả về |
|---|---|---|
| me | i4_self_api gọi gear_read_lab.me_read(?) | NULL chỉ dùng khi không có phiên. GUEST thành null. Token sai, rỗng, bị thu hồi, hết hạn hoặc tài khoản khóa thành UNAUTHENTICATED. Gom các hàng ME theo id, bỏ role_code NULL. Chỉ trả email của chính người gọi khi được yêu cầu. |
| categories | i4_shop_api đọc shop_live | Chỉ các danh mục có SKU Shop đủ điều kiện. Đề xuất riêng cho Shop, cần chốt phạm vi Food trước khi dùng cho categories toàn hệ thống. |
| products | i4_shop_api đọc shop_live | Chỉ GEAR, LIVE và có giá. Đếm sản phẩm khác nhau sau lọc. Chỉ hiện SKU khớp bộ lọc. available nghĩa là tồn hiện tại lớn hơn 0. Không giữ hàng. |
| product | i4_shop_api đọc shop_live theo product_id | ID trả Product, không dùng sku_id thay thế. Không có SKU công khai trả null. SDL hiện tại không yêu cầu slug hoặc description cho Product. Category.slug vẫn cần. |
| myCart | i4_self_api gọi gear_read_lab.my_cart_read(?) | NO_CART trả null. CART có line_id NULL trả lines rỗng. Không tạo giỏ. subtotal theo quantity × seen_price, chưa có phí hoặc giảm giá. Dùng line_id làm CartLine.id, added_by làm AccountSummary.id. |
| ensureMyCart | cart_api gọi gear_service.cart_open(?) | Mutation có thể tạo giỏ. Đọc hết hai tập dữ liệu khi thành công, sau đó dùng my_cart_read để lấy payload có lineId và subtotal. |
| setCartLine | cart_api gọi gear_service.cart_set_line(?, ?, ?, ?, ?, ?) | Thứ tự là session, cartId, expectedCartVersion, skuId, chuỗi quantity, chuỗi giá đã thấy. CHANGED hoặc UNCHANGED kèm version. Đọc lại giỏ như trên. |

## Giới hạn và xử lý lỗi

- Không lấy actor từ input. Giải mã phiên ở server thành 32 byte. Chỉ truyền NULL cho me nếu thực sự không có thông tin đăng nhập. Dùng tham số bind, kết nối autocommit sạch, không bọc CALL trong giao dịch của ứng dụng. Đọc hết result set trước khi trả kết nối. Query cá nhân có thể lấy khóa đọc ngắn khi xác minh quyền.
- Từ chối truy cập khi FORBIDDEN. Với DENIED, không suy ra lý do cụ thể nếu chưa xác minh phiên. INVALID_LINE báo giỏ không nhất quán. Không lộ dữ liệu chéo chủ. Nếu lần đọc lại có version mới hơn lần ghi, dùng trạng thái mới nhất và báo cho client. Không tự gửi lại mutation.
- Với quantity dương, bắt buộc expectedUnitPrice theo nghiệp vụ. Truyền số nguyên VND dạng chuỗi thập phân chuẩn, tối đa 18 chữ số. Không tự điền giá hiện tại. Khi quantity bằng 0 truyền NULL. Giới hạn quantity cá nhân theo GraphQL Int từ 0 tới 2147483647. Giữ ID, version và tiền ở độ chính xác gốc. Không ép BIGINT sang JS Number.
- Ví dụ biến SetCartLine sau khi chấp nhận đề xuất SDL, thay các giá trị bằng dữ liệu đã đọc từ LAB.

```json
{"input":{"cartId":"101","skuId":"202","quantity":5,"expectedCartVersion":"1","expectedUnitPrice":"3200000"}}
```

- PRICE_CHANGED yêu cầu xác nhận giá, STALE_CART yêu cầu tải lại giỏ. Hết hàng không đồng nghĩa SKU ẩn. SQL giỏ cá nhân chưa chặn vượt tồn khi thêm. Chốt lại tồn khi checkout. Nếu SKU ẩn hoặc chưa suy ra available cho COMBO, trả sku null theo SDL và giữ thông tin dòng giỏ.
- Đề xuất tách mutation phòng. gear_write.room_item cần roomId, expectedRoomVersion, skuId, qty và price sau session. Nó kiểm quyền tham gia, trạng thái phòng và tồn nhưng không so expectedCartVersion. Không chuyển cartId thành roomId. Nhánh phòng chờ hợp đồng, không tự động chuyển sang giỏ riêng. setFoodLine dùng chung CartLineInput, cần kiểm tra tương thích trước khi đổi.
- queries.sql chứa câu truy vấn tham số hóa. Kiểm tra page >= 1, size thuộc 9 hoặc 12, sort thuộc enum, minPrice <= maxPrice. NEWEST tạm dùng ID giảm dần vì products không có created_at. Giá sắp xếp là giá nhỏ nhất trong các SKU đã lọc. Khi nhận hàng total_count mà product_id NULL, items là mảng trống. Gom theo product_id rồi phân trang riêng danh sách SKU lồng nhau. Không dùng độ dài của một trang để tính totalCount.
- Hai phương thức đọc cá nhân và view chỉ nằm trong schema thử. Chưa cấp quyền mới trên Dev. Không dùng tài khoản gear_dev làm tài khoản ứng dụng.

## Quy ước cần duyệt khi có nhiều SKU

Bộ lọc inStock áp dụng cho từng SKU. true giữ SKU có tồn dương, false giữ SKU không có tồn dương, NULL bỏ qua điều kiện. Sản phẩm có cả hai loại SKU có thể xuất hiện trong cả hai lần tìm, mỗi lần chỉ kèm các SKU phù hợp. Đếm mỗi product_id một lần, phân trang sản phẩm trước khi trả các dòng SKU. Nếu giao diện muốn false nghĩa là mọi SKU của sản phẩm đều hết, cần đổi hợp đồng và truy vấn trước khi triển khai.
