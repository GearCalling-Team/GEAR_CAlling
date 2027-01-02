# BE-22M — Lịch sử đơn, chi tiết và hàng đợi xử lý

02/01/2027 · API-ORD-044 myOrders, API-ORD-045 order, API-OPS-047 orderQueue · [FR-ORD-007](../../docs/04-srs/ORD.md), [FR-DEL-003](../../docs/04-srs/DEL.md), [FR-IAM-004/005](../../docs/04-srs/IAM.md).

## Phạm vi

Từ gốc repo với Docker Desktop Linux chạy `npm run check:backend` rồi `npm run check:dev43:cart`. Chỉ nhập mật khẩu tại máy. Giữ điều kiện seed của [BE-22L](BE-22L.md). Không chạy SQL thủ công trên nguồn Dev43.

[Bộ thử](../../backend/integration/be22m.js) lấy hai đơn PENDING đã tạo ở BE-22K và BE-22L. Chỉ trên bản sao khác cổng và UUID, cài tạm orders_page từ orders.sql. Tài khoản đọc chỉ nhận EXECUTE cho thủ tục đó. Kiểm tra từ chối SELECT bảng orders và gọi receipt. Không mở cancelOrder hoặc advanceOrder trong bước này. Gỡ thủ tục và quyền sau thử, hủy container theo BE-22E.

## Tiêu chí chấp nhận

| Phiên | Kết quả cần kiểm tra |
|---|---|
| Guest | Cả ba truy vấn trả UNAUTHENTICATED |
| A mua cá nhân, tham gia phòng | Chỉ thấy đơn cá nhân, không đọc được chi tiết đơn phòng |
| B là Host và chủ đơn phòng | Chỉ thấy đơn phòng, không đọc được chi tiết đơn A |
| A và B | Không truy cập hàng đợi. Danh sách ẩn địa chỉ và điện thoại. Chi tiết đúng người nhận, phí và lịch sử. Kiểm tra mốc từ ngày có tính, đến ngày không tính và lọc FOOD |
| MEMBER có thêm STAFF hoặc ADMIN | Đơn cá nhân tách khỏi hàng đợi. Hàng đợi hai trang theo ID giảm dần, không có thông tin giao hàng. Chi tiết khớp với chủ đơn. Trang thứ ba rỗng, trang 0 bị từ chối. Sau đăng xuất không đọc lại được hàng đợi |

Tăng giá SKU đã bán thêm 1 đ trên bản sao, đọc lại cả hai đơn và so toàn bộ trường đã chọn. Trả lại giá ban đầu. Phiên bản SKU tăng theo trigger trước khi container bị hủy.

## Điểm chưa chốt

Truy vấn order trả null cho thành viên không sở hữu đơn phòng. Cần đối chiếu riêng cách thành viên xem phần tiền của chính mình theo FR-DEL-003-B. Không mở quyền xem toàn bộ đơn để giải quyết yêu cầu này. Lịch sử thử có một trạng thái PENDING. Bước sau kiểm tra chuyển trạng thái, hủy đơn và hoàn tồn.

Đề xuất cần duyệt nếu chưa có đường tra cứu sau checkout là `myRoomOrderShare(roomId: ID!)`. Dùng phiên đăng nhập để tìm phần tiền đã lưu của đúng người trong order_shares. Không nhận accountId từ máy khách. Chỉ trả số tiền và trạng thái đơn. Không trả danh sách người khác hoặc địa chỉ. Kiểm tra người ngoài, thành viên không có phần, đơn bị hủy và thay đổi thành viên sau đặt. Chưa thêm API này vào SDL.

## Triển khai và kiểm chứng

Linux đạt 64/64 Node, 14/14 mock, 60 mã khớp. Hai máy chủ MySQL 8.0.46 với Docker CLI mô phỏng và dữ liệu mẫu đạt cả bốn dòng PASS BE-22M, gồm gỡ thủ tục và quyền. Windows đạt 64/64 Node, 14/14 mock, cả bốn dòng PASS BE-22M và dọn container. Tiếp tục [BE-22N](BE-22N.md). Dev43 gốc vẫn chỉ đọc.
