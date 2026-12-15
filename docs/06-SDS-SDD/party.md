# Party Room, Food và Gaming

BP-04 đến BP-07, BP-10 · AT-03, AT-04 · NFR-02

Mỗi phòng có đúng một chủ chính và tối đa một chủ phụ khi Admin cho phép. Có thể chuyển quyền chủ chính cho thành viên khác. Máy chủ kiểm tra phiên bản, vai trò hiện tại và quyền trên từng dòng.

## Trình tự ghi

| Sự kiện | Quy tắc trong giao dịch | Kết quả quan sát |
| --- | --- | --- |
| Tạo phòng | Ghi rooms, room_members với chủ ở thứ tự 1 và carts cùng giao dịch. | Một chủ chính, chưa có chủ phụ và có một giỏ nhóm. |
| Quét lại QR | Khóa phòng, kiểm tra lời mời và thành viên. Nếu cặp đã tồn tại, trả tư cách cũ. Với người mới, lấy thứ tự lớn nhất cộng 1 trong phòng đang mở. | Hai thiết bị cùng tài khoản vẫn tính một người. Không đổi thứ tự khi quét lại. |
| Chọn món | Khóa phòng rồi giỏ. Từ chối phiên bản cũ. Kiểm tra món đang bán, người thêm và số phần. | Cập nhật đúng dòng, tăng phiên bản và tính lại tổng. Không giữ tồn. |
| Rời phòng | Khi còn mở, bỏ dòng của người rời rồi cập nhật thành viên và dự toán. Chủ chính chuyển quyền trước khi rời. Nếu không còn ai khác, đề xuất hủy phòng. | Không để lại phần chia của người đã rời. |
| Khóa | Chỉ chủ chính chuyển OPEN sang LOCKED. Dừng sửa lựa chọn và thành viên. | Ghi muộn từ thiết bị khác bị từ chối. Tải lại bản mới trước lần thao tác tiếp. |

## Ngân sách và cập nhật giao diện

Ví dụ 2 gói mẫu tổng 500.000 đ, bàn phím 180.000 đ, 5 món 200.000 đ, 5 ly 50.000 đ và phí 30.000 đ. Tổng 960.000 đ, dư 40.000 đ so với trần 1.000.000 đ. Với 5 người tính cả chủ, mỗi người chịu 192.000 đ.

Theo đề xuất Q02, chia nguyên rồi phát mỗi đồng dư theo thứ tự tham gia. Ví dụ 100.001 đ cho ba người cho ra 33.334, 33.334 và 33.333 đ. Đây là bảng chia tham khảo. Đề xuất chỉ chủ chính xác nhận đơn. Chuyển quyền không đổi thứ tự chia tiền.

Đề xuất tải phiên bản mỗi 2 giây khi đang xem phòng, tải lại khi quay về tab và bỏ phản hồi cũ. Kiểm tra mục tiêu 19/20 thay đổi hiển thị trên thiết bị thứ hai trong 5 giây. Cần đo thực tế.

## Gaming và trao đổi trong phòng

Kiểm tra thành viên khi mở game, đọc điểm và tham gia chat. Mỗi round_key có tối đa một kết quả. Chat hiển thị ai đang nhập. Khi chat hoặc bảng điểm lỗi, giữ nguyên giỏ và hạn mức. Chơi solo còn mở theo GAM-OPEN.
