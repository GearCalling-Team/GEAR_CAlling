# DB → API • I.4C • Đề xuất cho phòng và bình chọn

Nguồn đối chiếu là docs/08-API/schema.graphql tại ab39c9e. I.4C chỉ bổ sung phương án SQL trong gear_room_lab. Không cấp tài khoản ứng dụng thật và chưa chạy GraphQL.

| Thao tác | Đường gọi thử nghiệm | Điểm cần giữ |
|---|---|---|
| foodPolls, API-FOD-021 | room_read với POLLS | Thành viên hiện tại. Phân trang theo id giảm dần, tổng tính trước phân trang. |
| room.cart | room_read với CART | Cần room.join và cart.own. Hai tập kết quả gồm phần đầu và các dòng. |
| setCartLine trong phòng | room_change với SET | Tìm phòng từ cartId trên server rồi kiểm tra lại sau khi khóa. Giỏ cá nhân vẫn dùng I.4B. |
| removeCartLine trong phòng | room_change với REMOVE_OWN | Chỉ xóa dòng của chính người gọi. |
| removeRoomLine, API-ROM-033 | room_change với REMOVE_HOST | Chỉ Host chính. Co-host và Admin ngoài phòng không có quyền này. |
| createFoodPoll, voteFood | gear_write.food_poll với OPEN và VOTE | Dùng cơ chế phiên hiện có. |
| closeFoodPoll | gear_write.food_poll với CLOSE | Đề xuất thêm mutation đóng trước khi duyệt. SDL gốc chưa có đường này. |
| approveFoodPoll | room_change với APPROVE | Host chính, bình chọn đã đóng, món FOOD LIVE do thành viên hiện tại bình chọn, số lượng và giá đúng. |

## Tham số và kết quả

Dùng pool riêng cho hai tài khoản LAB. Server chọn action cố định từ resolver và truyền token phiên bằng tham số bind. Không nhận role, actor, tên account SQL hoặc chuỗi action tùy ý từ client. Dùng kết nối sạch, autocommit bật. Đọc và giải phóng đủ các tập kết quả.

```sql
-- i4c_read_api
CALL gear_room_lab.room_read(?, ?, ?, ?, ?);
-- session, roomId, mode, page, size
-- i4c_edit_api
CALL gear_room_lab.room_change(?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?);
-- session, action, roomId, cartId, expectedRoomVersion, expectedCartVersion,
-- lineId, pollId, skuId, quantity, expectedUnitPrice
```

- POLLS dùng trang từ 1, cỡ 9 hoặc 12. Tập đầu trả POLLS, room_version, total_count. Tập hai trả id, closed_at, approved_sku, my_vote. Chỉ hiện SKU người gọi chọn. Không coi my_vote là toàn bộ votes của phòng. Trường votes hiện tại vẫn cần thống nhất chính sách hiển thị trước khi thực thi resolver. room.review.graphql đề xuất myVoteSkuId.
- CART truyền NULL cho page và size. Tập đầu trả CART, room_version, cart_id, cart_version, subtotal theo giá đã thấy. Tập sau trả id, sku_id, added_by, quantity, seen_price. Không có dữ liệu chi tiết SKU lồng nhau trong phép thử này.
- SET và REMOVE dùng cartId bắt buộc. Cho phép roomId NULL vì SQL tra cứu từ giỏ phòng. Cần cả hai phiên bản, kể cả khi SDL để expectedRoomVersion tùy chọn. Với REMOVE chỉ truyền thêm lineId, các tham số còn lại NULL. SET truyền skuId, lượng dương và giá VND dạng chuỗi số nguyên chuẩn. Không tự thay giá người mua đã thấy. COMBO chưa được hỗ trợ ở đường phòng.
- APPROVE dùng roomId và pollId, có thể truyền cartId NULL. Lấy expectedVersion làm phiên bản phòng và expectedCartVersion làm phiên bản giỏ. Giá đã thấy là phần mở rộng cần duyệt. Số lượng từ 1 tới 999999 là giới hạn thử. APPROVE cộng số phần, SET thay số phần. Duyệt không tự tạo đơn hoặc trừ kho.
- Khi thay đổi thành công, SQL trả CHANGED/roomVersion/cartVersion/roomId/cartId. SET giữ nguyên trả UNCHANGED với cùng định dạng. Dùng roomId trả về để đọc lại CART. Nếu có thay đổi tiếp theo, trả snapshot mới nhất và thông báo client. STALE_ROOM hoặc STALE_CART yêu cầu tải lại trước khi người dùng xác nhận. Không tự duyệt lại.
- DENIED không tiết lộ chủ tài nguyên. ROOM_CLOSED chặn thay đổi. SHORT, PRICE_CHANGED, NOT_VOTED, POLL_OPEN và ALREADY_APPROVED cần mã lỗi nghiệp vụ khác nhau. Chỉ hiện thông báo an toàn khi SQL gặp lỗi hệ thống.
- Cần quyết định ánh xạ trạng thái cuối. MySQL dùng ORDERED, GraphQL tại mốc này dùng PLACED. Không đổi enum trên Dev trong bước này.
- Khi tích hợp chính thức, không định tuyến trở lại room_item hoặc food_poll APPROVE cũ. Chúng chưa kiểm tra đủ hai phiên bản. Những đường cũ vẫn tồn tại trong LAB để giữ nguyên baseline. Cần rà và giới hạn quyền trước phát hành.
