# BE-22I · Thử migration giỏ v2 và kiểm kê trước Checkout

02/01/2027 · [FR-CAT-005/006](../../docs/04-srs/CAT.md), [FR-ORD-001](../../docs/04-srs/ORD.md), [FR-IAM-005](../../docs/04-srs/IAM.md). Tiếp nối [BE-22H](BE-22H.md).

## Chạy trên Windows

Mở Docker Desktop Linux. Ở gốc dự án chạy `npm run check:backend` và `npm run check:dev43:cart`. Giữ điều kiện dữ liệu BE-22E. Mật khẩu root nhập tại lời nhắc trên máy. Không gửi mật khẩu, cookie hoặc dump. Không chạy thủ công SQL trên nguồn 3309. Chỉ tài khoản và dữ liệu trên bản sao được sửa.

## Cài và hoàn tác

- [up.sql](../../database/migrations/be22i/up.sql) tạo gear_service.cart_set_line_v2 song song với v1. Tài khoản gc_cart_v2_owner bị khóa đăng nhập, có quyền đọc lượng tồn, không có quyền ghi kho. Chỉ áp dụng cho giỏ GEAR cá nhân. FOOD giữ đường riêng.
- [Trình thử](../../backend/integration/be22i.js) dừng nếu tên tài khoản hoặc thủ tục đã tồn tại. Cài, cấp quyền v2 cho be22f_cart và thu hồi quyền v1 trên bản sao. Lần đầu thử hoàn tác ngay. Lần hai dùng cấu hình server cartV2 để chạy lại HTTP bằng hai người mua mới. Không chuyển hướng SQL qua bộ thử BE-22G ở lần này.
- Xác nhận bị từ chối gọi v1, đăng nhập, thêm, sửa, xóa giỏ, từ chối giá và tồn sai, cô lập hai chủ. Chờ khóa thật, thử cả COMMIT và ROLLBACK. Việc giỏ đã nhận hàng không đảm bảo giữ tồn khi thanh toán.
- Trả quyền v1, thu hồi quyền v2 trước [down.sql](../../database/migrations/be22i/down.sql). Kiểm tra định nghĩa và người sở hữu v1, quyền gọi, tài khoản v2 và kết quả từ chối phiên rỗng. DDL không nguyên tử. Nếu lỗi giữa chừng, hủy bản sao, xác định bước lỗi và thử lại trên bản sao mới.
- Dòng REPRO BE-22G vẫn phản ánh lỗi trên bản gốc phục hồi. PASS BE-22I chỉ xác nhận phương án thay đổi trên bản sao. Trước khi xin duyệt áp dụng thực cần xác minh tài khoản dịch vụ đích, đường đọc BE-22C, sao lưu và kế hoạch ngừng ghi khi chuyển quyền. Không mở lại v1 cho ghi bình thường nếu còn lỗi vượt tồn.

## Mười phụ thuộc Checkout và Order

[Đối chiếu](../../backend/integration/checkout-contract.js) truy vấn information_schema trong giao dịch chỉ đọc ngay tại nguồn trước khi xuất logic. So sánh với định nghĩa từ bộ khởi tạo LAB.

| Phạm vi | Thủ tục |
|---|---|
| Báo phí và xem trước | gear_delivery_lab.delivery_quote, checkout_preview |
| Tạo đơn | gear_service.quoted_order, quoted_room |
| Trạng thái và biên nhận | gear_status_lab.checkout_status, host_room, receipt |
| Quản lý đơn | gear_status_lab.orders_page, cancel_order và gear_ops_lab.advance_order |

MATCH chỉ xác nhận tên, thứ tự, hướng và kiểu tham số. UNSEEN là chưa thấy đúng schema và tên thủ tục. DELTA@N chỉ tham số đầu tiên lệch. Không dùng tên tương tự thay thế khi chưa kiểm chứng hành vi. REVIEW không làm mất kết quả giỏ. Chưa gọi các thủ tục này trên Dev43. Bước tiếp theo ưu tiên báo phí và xem trước đơn cá nhân, đối chiếu dữ liệu giá, tồn và thời hạn báo giá.

## Bằng chứng

Linux đạt 50/50 Node, 14/14 HTTP mock và khớp 60 mã. MySQL 8.0.46 LAB đầy đủ khớp 10/10 chữ ký. Môi trường phục hồi Linux có bộ thủ tục mẫu thu gọn, báo 10 UNSEEN đúng dự kiến. Hai MySQL thật với Docker CLI mô phỏng đạt hai chu kỳ cài và gỡ, ghi giỏ qua GraphQL và hai nhánh chờ khóa. Windows đạt 50/50 Node, 14/14 mock, hai lượt cài và gỡ v2, kiểm tra khóa và khôi phục quyền. Nguồn báo 0/10, tất cả UNSEEN. Xem [BE-22J](BE-22J.md).
