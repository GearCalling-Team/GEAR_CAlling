# GAM · Sự kiện chat và kết nối lại

Thiết kế đề xuất cho FR-GAM-006 · Phạm vi theo roomId · WebSocket

GAM nhận tư cách thành viên từ ROM. Máy chủ kiểm tra phiên và thành viên khi kết nối, tham gia kênh, gửi tin, lấy tin bù và phát trạng thái nhập. Danh tính người gửi lấy từ phiên. Không dùng tên hay mã tài khoản tự khai của trình duyệt.

## Vòng đời sự kiện

| Sự kiện | Khi phát | Xử lý |
| --- | --- | --- |
| typing.start | Khi bắt đầu gõ nội dung có nghĩa | Chỉ gửi tín hiệu. Khi vẫn gõ, làm mới tối đa mỗi 2 giây. Máy chủ gắn người gửi. |
| typing.stop | Ngừng gõ 3 giây, gửi, xóa hết, rời ô soạn hoặc đóng chat | Gỡ chỉ báo của kết nối đó. Nếu thiết bị khác của cùng người vẫn gõ, giữ một chỉ báo. |
| message.send | Người dùng bấm Gửi | Gồm roomId, clientMessageId và văn bản. Kiểm tra quyền, nội dung, giới hạn và tin trùng. |
| message.created | Sau khi lưu thành công | Phát mã tin, thứ tự, người gửi, giờ máy chủ và nội dung tới người đủ quyền trong phòng. Xóa chỉ báo ở thiết bị gửi. |
| message.ack | Máy chủ xác nhận đã lưu | Thay tin tạm bằng tin đã nhận. Nếu sự kiện và xác nhận cùng tới, giao diện vẫn chỉ có một tin. |

## Mất tín hiệu và chống gửi trùng

Giữ trạng thái gõ tạm theo phòng, người và kết nối. Xóa khi ngắt kết nối hoặc rời phòng. Nếu mất sự kiện dừng, tự hết hiệu lực sau 5 giây từ lần làm mới cuối. Không ghi nội dung đang soạn vào máy chủ, nhật ký hoặc cơ sở dữ liệu.

Đề xuất khóa duy nhất gồm room_id, sender_id và client_message_id. Khi gửi lại cùng mã và cùng nội dung, trả mã tin cũ. Cùng mã nhưng khác nội dung thì từ chối. Sau khi nối lại, xác minh quyền và lấy bù tin theo thứ tự máy chủ sau mốc cuối đã nhận. Không phát lại sự kiện gõ cũ.

## Phạm vi và dữ liệu

Đề xuất chat khi phòng OPEN hoặc LOCKED. Khi rời phòng, mất quyền hoặc phòng đóng, hủy đăng ký kênh và gỡ trạng thái gõ. Lỗi chat không dừng ván và không làm thay đổi điểm, tồn kho, ngân sách hoặc giỏ. Thời hạn lưu tin và quyền xem lịch sử trước lúc tham gia cần chốt trước triển khai.
