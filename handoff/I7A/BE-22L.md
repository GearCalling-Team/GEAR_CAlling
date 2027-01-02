# BE-22L — Checkout phòng và lưu bảng chia

02/01/2027 · API-DEL-040, API-ORD-041/042/043 · [FR-DEL-002](../../docs/04-srs/DEL.md), [FR-ORD-002/004](../../docs/04-srs/ORD.md), [FR-BUD-003/004/005/006](../../docs/04-srs/BUD.md), [FR-IAM-005](../../docs/04-srs/IAM.md).

## Phạm vi và cách chạy

Chạy `npm run check:backend` rồi `npm run check:dev43:cart` từ gốc repo với Docker Desktop Linux. Nhập mật khẩu trên máy. Giữ điều kiện seed [BE-22K](BE-22K.md). Không chạy SQL thủ công trên nguồn.

[Bộ thử](../../backend/integration/be22l.js) chạy trên bản sao ngay sau đơn cá nhân. Đối chiếu cổng, UUID và chủ của room_sale. Dừng nếu quoted_room hoặc host_room đã tồn tại. Cài hai thủ tục tạm bằng mã dự án, cấp quyền thực thi cho tài khoản gửi đơn. Không đổi checkout_room trên Dev43. Cuối lượt gỡ hai thủ tục, so quyền của chủ và tài khoản gửi đơn với trước khi cài. Nếu lỗi, bộ thử hủy container tạm.

## Tiêu chí chấp nhận

- Tạo phòng hai người bằng SQL thử nghiệm. Host có ID lớn hơn và tham gia trước. Thành viên thêm dòng hàng. Thành viên không thể báo phí, xem trước, đặt thay Host hay tra cứu đơn của Host bằng khóa gửi.
- Chặn phòng mở, phiên bản phòng cũ, vượt trần 1 đ và duyệt sai phí. Đúng trần thì được đặt. Phí cố định 30.000 đ tính một lần. Đối chiếu báo giá, bảng chia, biên nhận và dữ liệu SQL.
- Với seed GC21-CPU-B giá 5.190.000 đ và mã giảm 1 đ, tổng là 5.219.999 đ. Hai phần theo thứ tự tham gia là 2.610.000 đ và 2.609.999 đ. Chọn mức giảm 2 đ nếu giá mẫu lẻ để luôn có phần dư.
- Phòng thành ORDERED, đơn PENDING, giỏ phòng trống. Gửi lại trả cùng đơn, cùng bảng chia. SKU có hai lượt SALE gồm một lượt cá nhân trước đó và một lượt phòng. Tồn giảm đúng một đơn vị từ sau BE-22K.

## Triển khai và kiểm chứng

Linux đạt 61/61 Node, 14/14 mock và 60 mã khớp. Hai MySQL 8.0.46 với Docker CLI mô phỏng và nguồn mẫu có room_sale đạt kiểm thử HTTP, đối chiếu SQL, khôi phục quyền và hoàn tác. Đơn và lịch sử tồn trên bản sao mất khi hủy container. Windows đạt 61/61 Node, 14/14 mock và cả hai dòng PASS BE-22L. Đã xác nhận dọn quyền và hủy container. Tiếp tục [BE-22M](BE-22M.md).

## Điểm chưa chốt

Bước tạo, khóa và chỉnh trần phòng dùng dữ liệu dựng bằng SQL. Chưa kiểm thử trọn luồng tạo phòng qua API trên bản sao. 10 thủ tục chưa thấy trên nguồn vẫn theo dõi riêng. Bước sau ưu tiên quyền xem chi tiết đơn và lịch sử sau checkout.
