# Quyền Admin trong SRS v0.2

Cùng một tài khoản Admin có thể sử dụng đầy đủ chức năng khách hàng và vận hành, không cần tài khoản phụ. Quyền Host phát sinh theo từng phòng. Thao tác quản trị phải ghi nhận đúng người thực hiện.

## Tình huống

| Mã | Thao tác | Hành vi hoặc đề xuất |
| --- | --- | --- |
| AD-01 | Lưu cấu hình, mua hàng | Admin lưu cấu hình, thêm vào giỏ và đặt đơn của mình. Sau khi tải lại, cấu hình và đơn gắn với đúng tài khoản Admin. |
| AD-02 | Chơi và quản lý phòng | Admin tạo phòng thì là Host. Vào phòng khác bằng lời mời hợp lệ thì được chơi khi bật P1. Không tự giành quyền chủ hay thay đổi điểm. |
| AD-03 | Vận hành cửa hàng | Admin mở hàng chờ, tra đơn của khách, xử lý bước hợp lệ, quản lý hàng, giá, kho và quyền nhân sự. Ghi rõ tài khoản thực hiện. |
| AD-04 | Sửa địa chỉ trước đặt | Member và Admin có thể sửa địa chỉ đơn mình trước khi xác nhận. Đề xuất áp dụng ngay khi hợp lệ. Nếu phí đổi, tính lại và yêu cầu duyệt tổng mới. |
| AD-05 | Đổi địa chỉ mặc định | Nếu bổ sung sổ địa chỉ, đề xuất lưu thay đổi của chủ tài khoản cho lần sau. Đơn đã đặt vẫn giữ nguyên địa chỉ và phí tại thời điểm chốt. |
| AD-06 | Sửa địa chỉ đơn đã đặt | Chưa có quy tắc duyệt tự động. Tạm giữ nguyên bản đã chốt. Nếu mở chức năng, cần thống nhất trạng thái cho sửa, người duyệt và cách lưu lịch sử. |
| AD-07 | Duyệt chính yêu cầu của mình | Chưa cấp quyền tự duyệt ngoại lệ. Đề xuất tách người yêu cầu và người duyệt nếu cho phép sửa đơn sau khi chốt. Quy tắc này chờ quyết định. |
| AD-08 | Xử lý đề cử chủ phụ | Duyệt đúng một thành viên khác chủ chính trong đúng phòng. Từ chối nếu vị trí đã có người hoặc đề cử hết hiệu lực. Ghi người xử lý và kết quả. |
| AD-09 | Thu hồi chủ phụ | Sau khi thu hồi, từ chối thao tác dựa trên quyền phụ cũ. Giữ tư cách thành viên, lựa chọn và phần chia. |

Xem [ma trận ROM-008](ACCESS.md). Quyền Admin không tự tạo vị trí thứ ba. Đề xuất cần một Admin khác duyệt nếu Admin là ứng viên hoặc người đề cử. Chính sách này còn mở, độc lập với R05.

Quyền cập nhật trường dữ liệu và quyền duyệt thay đổi là hai quyết định khác nhau. Đổi địa chỉ không tự xác nhận đơn, không đánh dấu thanh toán thành công và không cho phép bỏ bước giao hàng.

R05 đang chờ duyệt. Sổ địa chỉ và tự duyệt thay đổi trên đơn đã chốt chưa thuộc phạm vi đã duyệt.
