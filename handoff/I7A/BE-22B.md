# BE-22B · Những phần cần đối chiếu trước khi ghi

02/01/2027 · FR-IAM-005, FR-ORD-001. Giữ Dev43 chỉ đọc. Chạy npm run check:dependencies:dev43 ở gốc dự án với Docker Desktop. Nhập mật khẩu root tại lời nhắc của mysql. Lệnh chỉ đọc metadata trong giao dịch READ ONLY rồi rollback. Không gửi mật khẩu, dữ liệu người dùng hay mã thủ tục. Chỉ cần bảng area, routine_id, parameters_seen.

## Ba thủ tục lệch tham số

| Thủ tục | So sánh SQL nguồn và cách LAB đang gọi | Cần xác minh |
|---|---|---|
| gear_service.combo_draft | Nguồn catalog.sql có 7 tham số tạo thông tin sản phẩm. LAB nhận 4 tham số gồm phiên, SKU combo, phiên bản và thành phần. | Đối chiếu đúng ID SKU và quyền sửa nháp. Không tự thêm giá trị rỗng vào lệnh cũ. |
| gear_write.room_invite | LAB thêm p_rv ở vị trí 3, tăng phiên bản và trả hạn mời. | So tham số Dev và kiểm soát thay đổi đồng thời. |
| gear_write.invite_reply | LAB thêm p_rv ở vị trí 3 và tách xử lý người nhận với link. | Giữ kiểm tra đúng người nhận, hết hạn và phiên bản. |

Dev43 xác nhận lần lượt 7, 4, 5 tham số so với LAB 4, 5, 6. Cả hai thủ tục mời trên Dev43 đều thiếu p_rv.

## Sáu tên chưa thấy

| Thủ tục | Ảnh hưởng và bước xử lý |
|---|---|
| gear_service.check_quantity | P0. mysql-cart.js gọi trước khi thêm SKU Shop. Bản LAB chỉ trả đủ hoặc thiếu. Không bỏ kiểm tra tồn. |
| gear_service.quoted_order, quoted_room | P0. Rà cả báo giá, xác nhận, chống lặp và đối soát đơn. Không thay bằng thao tác bán kho trực tiếp. |
| gear_service.catalog_edit | Rà các lệnh quản trị sản phẩm và SKU. CAT-007–009 vẫn dùng đường đọc trực tiếp. |
| gear_service.food_set_line | SQL LAB có kiểm tra tổng nhu cầu món trong combo. Cần kiểm tra tương đương trước khi dùng lệnh giỏ chung. |
| gear_write.room_control | Kiểm tra quyền Host, phiên bản, ngân sách và xóa dòng. Không tự thay bằng room_manage. |

## Thứ tự tích hợp

1. IAM và giỏ. Kiểm tra request_link, redeem_link, party_actor, party_right, me_read và my_cart_read. Dù các thao tác mở phiên và tạo giỏ khớp tham số, từng luồng vẫn cần dữ liệu trả về đúng, tài khoản dịch vụ tối thiểu và kiểm thử từ chối sai chủ.
2. Đơn hàng. Rà delivery_quote, checkout_preview, checkout_status, host_room và receipt. Đối chiếu giao dịch và rollback trên bản sao trước khi đề xuất mở ghi.
3. CANDIDATE chỉ là tên gợi ý hoặc trùng tên ở schema khác. So hành vi trước khi đề xuất ánh xạ hoặc migration. Không cấp root cho ứng dụng.

Linux MySQL 8.0.46, Docker CLI giả lập, BE-22A giữ 23 kết quả khớp trên LAB. BE-22B trả 20 mục đích danh và 19 tên gợi ý trên LAB. request_link không có trong bootstrap LAB. Node 33/33 và HTTP mock 14/14. 

## Kết quả Dev43 ngày 02/01/2027

Trong 20 mục đích danh, thấy request_link, redeem_link, party_actor và party_right. Ba DELTA như trên. Sáu tên UNRESOLVED, hai SELF và năm CHECKOUT chưa thấy hoặc chưa hiển thị. Chỉ đối chiếu tham số, chưa xác minh thân thủ tục hay quyền chạy. Không cộng lại sáu tên đã kiểm ở BE-22A. Chưa có căn cứ dùng checkout_order hoặc checkout_room thay cho luồng có báo giá. Xem [BE-22C](BE-22C.md).
