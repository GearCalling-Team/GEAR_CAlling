# BE-22N — Hủy đơn, hoàn tồn và chuyển trạng thái

02/01/2027 · API-OPS-046 cancelOrder, API-OPS-048 advanceOrder · [FR-OPS-002/003/004/006](../../docs/04-srs/OPS.md), [FR-IAM-005](../../docs/04-srs/IAM.md). Tiếp nối [BE-22M](BE-22M.md).

## Phạm vi

Chạy `npm run check:backend` và `npm run check:dev43:cart` từ gốc dự án với Docker Desktop Linux. Nhập mật khẩu tại máy. Không gửi mật khẩu, cookie hay dữ liệu xuất SQL. Giữ nguyên điều kiện seed BE-22E. Dev43 gốc chỉ đọc.

[Bộ thử](../../backend/integration/be22n.js) dùng order_stock phục hồi trên bản sao. Kiểm tra cổng, UUID, chủ thủ tục, tên schema, thủ tục, tài khoản và trigger trước khi cài. Tạo gear_ops_lab, hai thủ tục tạm và chủ khóa đăng nhập. Hai tài khoản API riêng chỉ có quyền gọi thao tác tương ứng. Cả hai bị từ chối khi đọc trực tiếp orders, gọi order_stock hoặc gọi thao tác của nhau.

## Tiêu chí chấp nhận

| Đơn | Thử qua HTTP GraphQL | Đối chiếu |
|---|---|---|
| Cá nhân từ BE-22K | Chặn người khác, lý do trống và phiên bản cũ. Dùng trigger tạm để buộc ghi lịch sử thất bại, sau đó gỡ trigger và gửi hai yêu cầu hủy cùng lúc | Khi lỗi, đơn và tồn giữ nguyên. Sau khi thử lại có một CANCELLED và một ORDER_CLOSED. Hoàn đúng 2 đơn vị một lần |
| Phòng từ BE-22L | Chặn bỏ bước. Staff và Admin cùng chuyển PENDING sang PREPARING. Host không được hủy khi đang chuẩn bị. Staff hủy có lý do | Chỉ một lần chuyển thành công, lần còn lại VERSION_CONFLICT. Hoàn thêm 1 đơn vị. Hủy lại bị chặn |
| Cá nhân mới | Mua 1 đơn vị sau khi hoàn, thử chuyển lùi, hủy khi đang giao và chuyển tiếp sau hoàn tất | Lịch sử đúng bốn phiên bản, có thời gian hoàn thành, không phát sinh hoàn tồn thêm |

Đối chiếu số dư GC21-CPU-B, số dòng RETURN, tổng lượng đã trả theo dòng bán và số bản ghi LAB_RETURN. Gỡ schema, thủ tục và quyền thử. Đơn, lịch sử và tồn thử chỉ nằm trong container tạm, bị hủy cuối lượt.

## Điểm chưa chốt

Thử cùng SKU GEAR trên hai loại đơn. Chưa xác nhận hoàn từng thành phần combo hoặc tình huống đã hoàn một phần trên bản sao này. Báo cáo 10 chữ ký trên nguồn vẫn độc lập với kết quả thử trên bản sao. Không cài thủ tục vào Dev43 bằng tay.

## Cách đối chiếu kết quả

Với seed ban đầu 4 sản phẩm, BE-22K bán 2 và BE-22L bán 1 nên BE-22N bắt đầu ở 1. Hủy đơn cá nhân đưa tồn lên 3. Hủy đơn phòng đưa tồn về 4. Đơn mới bán 1, còn 3. Tổng hoàn lũy kế vẫn là 3 qua 2 lần hoàn. Lượt thử Linux đầu đã phát hiện phép kiểm tra nhầm biến động tồn ròng với lượng hoàn lũy kế. Đã sửa phép kiểm tra, giữ nguyên logic xuất và hoàn trong SQL.

Bước tiếp theo sau khi xác nhận Windows là kiểm tra lại quyền và điều kiện hoàn tác của 10 thủ tục bên dưới trước khi đề xuất thay đổi trên nguồn. Việc các thủ tục tạm chạy được trên bản sao chưa xác nhận khả năng triển khai trực tiếp.

## Đối chiếu 10 thủ tục với báo cáo nguồn BE-22M

Cả 10 tên đầy đủ dưới đây đều UNSEEN trong lần đọc nguồn Windows. Cột quyền là quyền EXECUTE thử trên bản sao. Tài khoản thử mang tiền tố be22f_ và sẽ bị gỡ. Bảng này không phải lệnh cấp quyền cho Dev43.

| Thủ tục tạm | Tài khoản thử | Chủ thủ tục | Điểm cần kiểm tra trước khi ghép |
|---|---|---|---|
| gear_delivery_lab.delivery_quote | be22f_delivery | i4m_owner | Thay chính sách vùng mẫu bằng phí đã duyệt |
| gear_delivery_lab.checkout_preview | be22f_preview | i4n_owner | Lưu báo giá, hạn và dọn báo giá hết hạn |
| gear_service.quoted_order | be22f_submit | checkout_owner | claim_quote, checkout_sale, trừ tồn một lần |
| gear_service.quoted_room | be22f_submit | party_owner | claim_quote, room_sale, khóa phòng và chia tiền |
| gear_status_lab.host_room | be22f_submit | party_owner | Chỉ trả phòng của Host hợp lệ |
| gear_status_lab.receipt | be22f_submit | i4d_owner | Giới hạn biên nhận theo người mua |
| gear_status_lab.checkout_status | be22f_status | i4d_owner | Khóa yêu cầu và chủ giao dịch |
| gear_status_lab.orders_page | be22f_orderRead | i4d_owner | Phân trang sau lọc quyền, ẩn giao hàng trong danh sách |
| gear_status_lab.cancel_order | be22f_cancel | order_owner | Chỉ gọi CANCEL qua order_stock, kiểm tra RETURN và nhật ký |
| gear_ops_lab.advance_order | be22f_advance | i4g_flow | order.process, phiên bản, trạng thái cuối |

Hai thủ tục nền checkout_order và checkout_room có chữ ký khác bản dùng báo giá. Không thay tên trực tiếp. Trước khi thay đổi nguồn cần chốt tên schema đích, kiểm kê quyền hiện tại, thử cài và hoàn tác trên bản sao mới, kiểm tra bản sao lưu có thể phục hồi và giữ nguyên lịch sử giao dịch. Các lệnh gỡ schema của bộ thử chỉ dành cho container tạm.

## Bằng chứng

Linux đạt 67/67 Node, 14/14 HTTP mock và khớp 60 mã. Hai MySQL 8.0.46 với Docker CLI mô phỏng, nguồn dựng từ SQL nền có order_stock và trigger kho, đã qua bốn dòng PASS BE-22N và dọn quyền. Windows đã đạt 67/67 Node, 14/14 HTTP mock, cả bốn bước BE-22N và dọn container. Nguồn vẫn báo 0/10. Tiếp tục [BE-22O](BE-22O.md).
