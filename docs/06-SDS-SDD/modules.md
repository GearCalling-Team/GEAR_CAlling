# Ranh giới 11 module

Mỗi module quản lý phần ghi của mình. Khi cần thay đổi nhiều nhóm dữ liệu, dịch vụ điều phối gọi các hàm của từng module trong cùng giao dịch. Hai giao diện không được tự tạo hai bộ quy tắc quyền riêng.

| Module | Dữ liệu quản lý | Hợp đồng với phần còn lại |
| --- | --- | --- |
| IAM | accounts, sessions, roles, permissions và các bảng gán quyền | Xác nhận phiên, trạng thái tài khoản và quyền hành động. Module đích kiểm tra chủ sở hữu. |
| CAT | categories, brands, products, skus, source_map, retailers, offers | Trả đúng biến thể, thông số chuẩn hóa, giá và trạng thái. Tách giá tham khảo khỏi giá bán. |
| PCB | pc_builds, build_versions, build_items | Đánh giá cả bộ. Tách lỗi tương thích khỏi gợi ý nâng RAM. |
| SOC | build_shares | Chia sẻ một phiên bản chỉ đọc. Bản sao chuyển qua PCB và thuộc người nhận. |
| ROM | rooms, room_members, room_invites | Quản lý lời mời, thành viên, khóa phòng, chuyển chủ và chủ phụ được Admin cho phép. |
| FOD | combo_parts, food_polls, food_votes | CAT quản lý SKU món. FOD kiểm tra phần ăn và quy đổi combo. ORD ghi dòng giỏ được phép. |
| BUD | Hàm tính dự toán và phần chia | Nhận giá, phí và danh sách thành viên theo thứ tự. ORD lưu order_shares khi đặt. |
| ORD | carts, cart_lines, coupons, checkout_attempts, orders, order_lines, order_shares, order_history | Điều phối đặt và hủy. Xác định người đặt, kiểm tra phiên bản và lưu kết quả duy nhất. |
| DEL | delivery_snapshots | Tính phí và lưu địa chỉ tại thời điểm đặt. Hạn chế thông tin người nhận trong phản hồi. |
| OPS | inventory, stock_moves, audit_events | Xử lý nhập, xuất, hoàn và nhật ký. Thao tác trạng thái đơn đi qua ORD. |
| GAM | game_results và tin nhắn phòng dự kiến | Xác minh thành viên qua ROM. Tách trò chơi và chat khỏi giỏ, kho và thanh toán. |

## Quyền trong từng tình huống

Guest xem hàng và thực đơn. Khi đăng nhập, tải lại trạng thái trước khi ghi. Admin có quyền Member và Staff trên cùng tài khoản. Đề xuất chỉ chủ chính chốt đơn nhóm. Admin phê duyệt quyền chủ phụ theo phòng. Quyền quản trị không tự tạo tư cách thành viên hoặc quyền đọc chat.

Tham chiếu [ma trận quyền](../04-srs/ACCESS.md), [SRS theo module](../04-srs/README.md) và [37 bảng dự kiến](../../database/design/01_schema.sql).
