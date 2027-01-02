# BE-22K — Đặt đơn cá nhân và tra cứu theo khóa

02/01/2027 · API-ORD-042, API-ORD-043 · [FR-ORD-002/003/004](../../docs/04-srs/ORD.md), [FR-IAM-004/005](../../docs/04-srs/IAM.md). Tiếp nối [BE-22J](BE-22J.md).

## Phạm vi

Chạy `npm run check:backend` và `npm run check:dev43:cart` từ gốc repo với Docker Desktop Linux. Nhập mật khẩu ở máy. Không gửi mật khẩu, cookie, token báo giá hoặc tệp xuất SQL.

- Trên nguồn Dev43 chỉ đọc. Dòng INFO BE-22K đối chiếu tên, thứ tự, hướng và kiểu tham số của checkout_order và checkout_room với SQL nền. MATCH chưa chứng minh hành vi. DELTA@N là vị trí lệch đầu tiên. UNSEEN là chưa thấy đúng tên.
- Báo cáo 10 thủ tục tích hợp giữ nguyên. Hợp đồng nền có 7 và 13 tham số. Hai thủ tục có kiểm tra báo giá quoted_order và quoted_room cần 12 và 14 tham số. Không tự chuyển lời gọi qua thủ tục cũ.
- Chỉ trên bản sao đã kiểm tra cổng và UUID, [bộ thử](../../backend/integration/be22k.js) kiểm tra checkout_sale, post_move và hai trigger INSERT của stock_moves trước khi cài. Tạo chủ khóa đăng nhập, claim_quote, quoted_order, checkout_status và receipt tạm. Tài khoản gửi đơn và tra cứu tách quyền. Không thay thế thủ tục gốc.

## Tiêu chí chấp nhận

1. Thử trên GC21-CPU-B. Giữ GC21-CPU-A cho kiểm tra sau hoàn tác. Chặn sai chủ và sai phí, chưa tạo đơn hoặc trừ tồn.
2. Người mua gửi một yêu cầu thanh toán mô phỏng. Máy khách bỏ nội dung phản hồi và dùng khóa ban đầu để xác nhận COMMITTED. Tài khoản khác không thấy kết quả.
3. Gửi lại cùng khóa và dữ liệu phải trả cùng mã đơn PENDING, đúng địa chỉ, dòng hàng, giá và phí. Đổi tổng với cùng khóa phải nhận REQUEST_CONFLICT. Kiểm tra đúng một lần thử, một đơn, một lịch sử, một bản giao hàng, một lần xuất và tồn giảm hai đơn vị. Giỏ người mua trống, giỏ thứ hai không đổi.
4. Gỡ thủ tục và quyền tạm. Đơn thử và lịch sử kho tồn tại trong bản sao đến khi hủy container. Khi có lỗi, xem bước FAIL hoặc BLOCKED và kiểm tra thông báo dọn container. Không chạy thủ công SQL trên nguồn.

## Điểm chưa chốt

Chỉ mô phỏng mất nội dung phản hồi sau HTTP 200. Chưa ngắt kết nối mạng thực, chưa gửi đơn phòng hay kiểm tra phí khác 0 trong bản sao này. Bước sau ưu tiên đơn phòng đã khóa và đối chiếu phí với tổng tiền và bảng chia.

## Triển khai và kiểm chứng

Linux đạt 58/58 Node, 14/14 mock, 60 mã khớp. Hai máy chủ MySQL 8.0.46, Docker CLI mô phỏng, nguồn Linux dựng từ SQL nền và seed mẫu. Hai chữ ký nền khớp 7 và 13 tham số. Lượt đầu gặp lỗi nội bộ khi gọi thủ tục. Sau khi bổ sung quyền EXECUTE cho chủ quoted_order và receipt, quy trình đã qua kiểm tra HTTP, đối chiếu SQL và gỡ đối tượng tạm. Windows đạt 58/58 Node, 14/14 mock và toàn bộ luồng đơn cá nhân trên bản sao. Nguồn khớp checkout_order(7) và checkout_room(13), 10 thủ tục tích hợp vẫn UNSEEN. Tiếp tục [BE-22L](BE-22L.md).
