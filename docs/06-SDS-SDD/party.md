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

Tải lại phòng khi quay về tab và bỏ phiên bản cũ. Với 5 người và mạng ổn định, mục tiêu NFR-02 là ít nhất 19/20 thao tác từ bấm gửi đến hiển thị đúng ở thiết bị nhận trong ≤ 3 giây. Sau 60 giây chưa đồng bộ, báo quá hạn và đọc lại trạng thái trước khi thử lại. Chưa có số đo.

## Gaming và trao đổi trong phòng

Kiểm tra thành viên khi mở [Reaction Time](../../specs/GAM-001.md), gửi kết quả, đọc hạng hoặc dùng [chat](chat-events.md). Mỗi lượt chờ độc lập 2–5 giây. Mất tiêu điểm hoặc bấm sớm chỉ hủy lượt hiện tại. Mỗi mã ván có tối đa một kết quả với 5 số đo. Xếp trung bình ms tăng dần trong phòng. Lỗi chat hoặc bảng xếp hạng giữ nguyên giỏ và hạn mức. Chơi solo còn mở theo GAM-OPEN.

## Mời trực tiếp

Tách hạn trên máy chủ (5 phút từ khi tạo) khỏi thời gian popup trên thiết bị (15 giây từ khi hiển thị). Tải lại tại Notification Center theo đúng người nhận. Kiểm tra trạng thái cuối cùng trước khi ghi nhận phản hồi, kể cả khi người gửi vừa thu hồi. QR và link theo chính sách riêng. Xem [ví dụ hai mốc thời gian](../03-flows/BP-04.md).
