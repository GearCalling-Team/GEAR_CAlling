# Phân quyền và luồng Guest

## Ma trận vai trò

| Thao tác | Guest | Member | Host | Staff | Admin |
| --- | --- | --- | --- | --- | --- |
| Xem hàng, tìm và lọc | Có | Có | Có | Có | Có |
| Lưu cấu hình, quản lý giỏ | Không | Của mình | Của mình | Không¹ | Của mình |
| Đặt và tra đơn cá nhân | Không | Của mình | Của mình | Không¹ | Của mình |
| Nhập, sửa địa chỉ trước chốt | Không | Đơn mình | Đơn mình | Không¹ | Đơn mình |
| Tạo hoặc vào phòng | Không | Có² | Có² | Không¹ | Có² |
| Chọn món, chơi và xem điểm | Không | Phòng đã vào | Phòng mình | Không¹ | Phòng đã vào |
| Sửa dòng khi phòng mở | Không | Dòng mình | Có thể loại dòng khác | Không¹ | Như Member hoặc Host |
| Đổi trần, khóa, chốt nhóm | Không | Không | Phòng mình | Không | Khi là Host |
| Xem địa chỉ của đơn nhóm | Không | Không³ | Đơn mình | Khi xử lý | Đơn mình hoặc xử lý |
| Tra và xử lý đơn cửa hàng | Không | Không | Không | Có | Có |
| Hủy đơn | Không | Đơn chờ của mình | Đơn chờ của mình | Theo bước | Theo vai trò và bước |
| Quản lý giá, danh mục, tồn | Không | Không | Không | Không | Có |
| Gán quyền nhân sự | Không | Không | Không | Không | Có |

¹ Admin có đầy đủ quyền Member, Staff và quản trị trên cùng tài khoản. Staff cần có thêm quyền khách hàng để dùng chức năng Member.

² Tham gia cần phòng mở và mã hợp lệ. Host chỉ là quyền trong phòng mình tạo.

³ Thành viên cùng phòng không đọc địa chỉ của chủ đơn. Kiểm tra cả phản hồi từ máy chủ, kể cả khi trang đã ẩn nút.

## Chín tình huống IAM-001

| Ca | Khi | Kỳ vọng | Hậu tố FR-IAM |
| --- | --- | --- | --- |
| G01 | Mở trang chủ khi chưa đăng nhập | Hiện ngay hàng hóa và thực đơn. Không buộc đăng nhập để tìm kiếm, lọc hoặc xem chi tiết. | 001 |
| G02 | Bấm đăng nhập hoặc thêm sản phẩm từ trang chi tiết | Giữ đích đến, cho đăng nhập hoặc đăng ký. Chưa ghi giỏ khi chưa có phiên được phép. | 006 |
| G03 | Đăng ký bằng email trùng | Báo lỗi tại trường liên quan, cho đăng nhập. Không tự cấp quyền từ dữ liệu đăng ký chưa xác thực. | 002 |
| G04 | Hủy hoặc đăng nhập sai | Tiếp tục ở chế độ Guest. Không ghi giỏ, tạo đơn hay thêm thành viên phòng. | 003 |
| G05 | Đăng nhập thành công | Trở về trang đích đã kiểm tra quyền. Nếu trang bị giới hạn, không trả dữ liệu riêng. | 006 |
| G06 | Mở đường dẫn đơn của tài khoản khác | Yêu cầu đăng nhập nếu cần. Sau đăng nhập, từ chối nếu không có quyền với đơn. | 004 |
| G07 | Lời mời bị thu hồi trong lúc xác thực | Kiểm tra lại liên kết và trạng thái phòng. Không tiết lộ nội dung, không cộng thêm người. | 006 |
| G08 | Đăng xuất, hết phiên hoặc bị khóa | Chặn truy cập riêng kể cả khi dùng nút quay lại. Mở trang công khai với tư cách Guest. | 003 |
| G09 | Trở lại khi phiên vẫn hợp lệ | Giữ trạng thái Thành viên. Kiểm tra quyền trên đối tượng mà không bắt đăng nhập lại vô cớ. | 003 |

Đề xuất giữ biến thể sau đăng nhập còn chờ UX-01. Xem [IAM-001](../../specs/IAM-001.md).
