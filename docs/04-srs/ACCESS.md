# Phân quyền và luồng Guest

## Ma trận vai trò

| Thao tác | Guest | Member | Host | Staff | Admin |
| --- | --- | --- | --- | --- | --- |
| Xem hàng, tìm và lọc | Có | Có | Có | Có | Có |
| Lưu cấu hình, quản lý giỏ | Không | Của mình | Của mình | Không¹ | Của mình |
| Đặt và tra đơn cá nhân | Không | Của mình | Của mình | Không¹ | Của mình |
| Nhập, sửa địa chỉ trước chốt | Không | Đơn mình | Đơn mình | Không¹ | Đơn mình |
| Tạo hoặc vào phòng | Không | Có² | Có² | Không¹ | Có² |
| Chọn món, chơi và xem hạng | Không | Phòng đã vào | Phòng mình | Không¹ | Phòng đã vào |
| Gửi, đọc tin và xem ai đang nhập | Không | Phòng còn quyền | Phòng còn quyền | Không¹ | Phòng còn quyền |
| Sửa dòng khi phòng mở | Không | Dòng mình | Có thể loại dòng khác | Không¹ | Như Member hoặc Host |
| Đổi trần, khóa, chốt nhóm | Không | Không | Phòng mình | Không | Khi là Host |
| Xem địa chỉ của đơn nhóm | Không | Không³ | Đơn mình | Khi xử lý | Đơn mình hoặc xử lý |
| Tra và xử lý đơn cửa hàng | Không | Không | Không | Có | Có |
| Hủy đơn | Không | Đơn chờ của mình | Đơn chờ của mình | Theo bước | Theo vai trò và bước |
| Quản lý giá, danh mục, tồn | Không | Không | Không | Không | Có |
| Gán quyền nhân sự | Không | Không | Không | Không | Có |

¹ Admin có đầy đủ quyền Member, Staff và quản trị trên cùng tài khoản. Staff cần có thêm quyền khách hàng để dùng chức năng Member.

² Tham gia cần phòng mở và mã hợp lệ. Host là chủ chính hiện tại của đúng phòng, do tạo phòng hoặc nhận chuyển quyền. Chủ phụ có các quyền Member và phần bổ sung dưới đây.

³ Thành viên cùng phòng không đọc địa chỉ của chủ đơn. Kiểm tra cả phản hồi từ máy chủ, kể cả khi trang đã ẩn nút.

## Quyền Party Room · ROM-008

Ma trận dưới đây là đề xuất chi tiết cho [R01](../../DECISIONS.md). Mỗi lần ghi, máy chủ xác định quyền lại theo tài khoản, phòng và trạng thái. Guest không thao tác. Staff cần có quyền Member để tham gia.

| Thao tác | Thành viên | Chủ phụ đã duyệt | Chủ chính | Admin |
| --- | --- | --- | --- | --- |
| Mời bằng liên kết còn hiệu lực, điều phối bình chọn khi mở | Không | Có | Có | Theo vai trò phòng |
| Thu hồi liên kết, loại dòng khác, duyệt món thắng | Không | Không | Có | Theo vai trò phòng |
| Chuyển chủ chính, đề cử chủ phụ | Không | Không | Có | Theo vai trò phòng |
| Duyệt, từ chối, thu hồi quyền phụ | Không | Không | Không | Có, theo từng phòng |
| Đổi trần, khóa, mở lại, hủy phòng, chốt đơn | Không | Không | Có theo trạng thái | Theo vai trò phòng |
| Rời khi mở | Có | Có, gỡ quyền phụ | Chuyển chủ trước | Theo vai trò phòng |

Quyền Admin cộng với quyền thành viên trên cùng tài khoản. Duyệt một đề cử không đưa Admin vào phòng, không cấp quyền xem địa chỉ riêng và không trao quyền chốt đơn nhóm. Chủ phụ không tự nâng quyền. Trường hợp Admin là ứng viên hoặc người đề cử còn chờ quyết định về tự duyệt.

## Gaming và chat theo phòng

Đề xuất mở cho thành viên trong phòng OPEN hoặc LOCKED. Chủ chính, chủ phụ và Admin tham gia theo cùng quy tắc. Quyền quản trị không tự cấp quyền đọc tin riêng của phòng khác. Kiểm tra tại máy chủ khi đăng ký, gửi, lấy bù, đọc hạng hoặc ghi kết quả. Mất quyền thì ngừng nhận sự kiện. Xem [GAM-006](../../specs/GAM-006.md).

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
