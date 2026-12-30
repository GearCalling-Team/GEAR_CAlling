# I6F · Party Room và ngân sách

Bằng chứng từ MySQL 8.0.46 trong LAB tạm. SQL ứng dụng và dữ liệu Dev chưa thay đổi.

## Phạm vi 10 thao tác

| Thao tác | Đường SQL trong LAB | Điểm cần chốt |
|---|---|---|
| room | i6f_api gọi gear_room_lab.party_read với ROOM | Trả thông tin cơ bản và vai trò thành viên. Bổ sung cách biểu diễn Co-host ngoài isHost. Chưa dựng AccountSummary đầy đủ. |
| myRooms | MINE lọc bằng phiên, thứ tự id giảm dần, trang 9 hoặc 12 | Chưa trả tổng số và PageInfo. |
| createRoom | s_social_api gọi gear_write.room_create | Cần khóa chống lặp ổn định, dùng lại cả thời gian đã gửi khi retry. |
| createInvite | room_invite, DIRECT 5 phút hoặc LINK 24 giờ | RoomVersionInput thiếu loại và người nhận. SQL hiện không nhận expectedVersion. Kiểm tra notification trong DB, chưa thử popup hoặc gửi thời gian thực. |
| revokeInvite | invite_reply với REVOKE | Procedure kiểm tra Host và trạng thái, chưa nhận expectedVersion như RevokeInviteInput. |
| joinRoom | invite_reply với JOIN | SDL chỉ có token. SQL cần roomId và inviteId. DIRECT kiểm tra người nhận theo phiên, LINK kiểm tra token. Cần thống nhất bước tìm lời mời trước khi gọi. LINK có thể dùng lại khi còn hiệu lực. |
| leaveRoom | room_manage với LEAVE | Kiểm tra xóa dòng của người rời, quyền Co-host, tư cách thành viên và phiên bản giỏ. Chưa thử dọn phiếu bầu tại I6F. |
| setRoomState | party_api gọi gear_service.room_lock với LOCKED hoặc OPEN. Hủy dùng room_manage với CANCEL. | SQL dùng ORDERED sau checkout, GraphQL dùng PLACED. Không để client tự đánh dấu đã đặt. |
| roomBudget | BUDGET trong party_read | Chỉ trả hạn mức, tổng tiền dòng theo giá đã xem và cờ vượt hạn mức. Giới hạn ở OPEN hoặc LOCKED. Phí, giảm giá, tổng xác nhận và phần chia cần hợp đồng riêng. |
| setRoomBudget | room_manage với BUDGET | Chỉ Host chính khi OPEN. Trong LAB cho hạ hạn mức thấp hơn tổng giỏ để kiểm tra cờ vượt hạn mức. |

## Ranh giới triển khai

party.sql bổ sung tạm thời một procedure và hai tài khoản trong LAB sau bước kiểm tra 81 chữ ký I5C. Procedure này chưa có trong Git, ZIP I5C hoặc Dev. SQL minh họa cách lọc theo phiên, chưa phải hợp đồng GraphQL được phê duyệt. Không cấp quyền đọc bảng cho ứng dụng. Luồng DECLINE và kiểm thử resolver còn mở. API HOLD.
