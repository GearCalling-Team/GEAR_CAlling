# BE-22F · Đăng nhập và ghi giỏ cá nhân qua GraphQL trên bản sao

02/01/2027 · P0 · [FR-IAM-003/004/005](../../docs/04-srs/IAM.md), [FR-ORD-001](../../docs/04-srs/ORD.md), [FR-CAT-005/006](../../docs/04-srs/CAT.md). Kế thừa phạm vi nguồn, dữ liệu và phục hồi [BE-22E](BE-22E.md).

## Chạy trên Windows

Từ gốc dự án, mở Docker Desktop Linux với mysql:8.0.46 có sẵn. Chạy `npm run check:backend` và `npm run check:dev43:cart`. Lệnh sau chạy cả BE-22E, thêm BE-22F trước khi gỡ ứng viên. Nhập mật khẩu root Dev43 tại lời nhắc cục bộ để đọc metadata và xuất seed. Không gửi mật khẩu, cookie hoặc dump. Không chạy cùng seed hoặc bảo trì.

Nguồn 3309 vẫn khóa ghi. Trên bản sao, kiểm tra người định nghĩa của credential_snapshot, open_session, session_logout, cart_open và cart_set_line trước khi dựng lại quyền cho ba tài khoản sở hữu bị khóa đăng nhập. Năm tài khoản dịch vụ tạm tách đăng nhập, đăng xuất, đọc cá nhân, giỏ và đọc sản phẩm. Kiểm tra TLS, UUID, từ chối đọc trực tiếp accounts và từ chối gọi sai nhóm thủ tục. Quyền này do bộ thử tạo lại, chưa chứng minh quyền dịch vụ sẵn có trên nguồn.

## Tiêu chí

- AC-01 · Tạo riêng hai thành viên giả đã xác minh và có mật khẩu băm trong bản sao. Không gửi email. Sai mật khẩu và tạo giỏ khi chưa đăng nhập đều bị từ chối. Hai lần đăng nhập GraphQL thành công dùng cookie riêng. Đọc ban đầu không tạo giỏ, gọi ensureMyCart hai lần giữ cùng giỏ.
- AC-02 · Gọi setCartLine cho GC21-CPU-A. Từ chối ghi khác chủ, phiên bản cũ, giá yêu cầu cao hơn một đồng và số lượng vượt tồn một đơn vị. Sau mỗi lần, đối chiếu cả hai giỏ, số tiền, chủ dòng, phiên bản, số tồn và phiên bản kho với SQL.
- AC-03 · Đổi từ một lên hai sản phẩm. Đăng xuất A, từ chối cookie cũ, B vẫn đọc được. Đăng nhập lại A thấy nguyên giỏ. B không xóa được dòng của A. A xóa thành công, giỏ về 0, tồn không đổi.
- AC-04 · Gỡ tài khoản và kiểm tra quyền tạm đã mất. BE-22E gỡ thủ tục ứng viên và kiểm tra danh sách đối tượng. Container tạm chứa dữ liệu thử được xóa khi kết thúc.

## Giới hạn và xử lý

BLOCKED ở dependencies cần đối chiếu thủ tục, DEFINER và quyền được nêu, không cấp root cho ứng dụng. FAIL ở bước nghiệp vụ cần giữ tên bước và mã lỗi. Không nới khóa ghi Dev43.

Kiểm tra giá dùng giá gửi lên khác giá SQL. Kiểm tra tồn dùng tồn cố định trong suốt yêu cầu. [mysql-cart.js](../../backend/src/member/mysql-cart.js) gọi be22c_quantity trước cart_set_line. [Thủ tục tham chiếu](../../database/lab/I5C/base/routines/15_cart.inc) đọc lại giá nhưng chưa đọc lại inventory khi ghi. Cần kiểm tra thân thủ tục trên bản sao Dev43 và thử giảm tồn giữa hai lệnh. Nếu yêu cầu nghiệp vụ buộc từ chối tại thời điểm ghi, bổ sung kiểm tra tồn trong giao dịch ghi với thứ tự khóa thống nhất rồi thử lại. Giỏ không giữ chỗ, checkout vẫn phải kiểm tra lại tồn.

## Bằng chứng

Linux đạt 42/42 Node, 14/14 HTTP mock, khớp 60 mã. Hai MySQL Community 8.0.46 dùng seed BE-21B, các thủ tục tham chiếu, Docker CLI mô phỏng, mysqldump và GraphQL HTTP thật qua Express. Đạt AC-01 đến AC-03, gỡ quyền và hoàn tác SQL. Chưa xác nhận PowerShell, Docker Desktop, dọn container thật hoặc bộ thủ tục Windows. Chưa mở ghi trên Dev43.

## Xác nhận Windows 02/01/2027

Log chủ dự án đạt 42/42 Node, 14/14 HTTP mock, khớp 60 mã. BE-22E và BE-22F đạt trên Docker Desktop, gồm đăng nhập, giỏ riêng, giá, phiên bản, tồn cố định, đăng nhập lại, xóa dòng, gỡ quyền và hoàn tác. Container tạm đã xóa. Log không ghi SHA. Không ghi IAM hoặc giỏ lên nguồn. Xem [BE-22G](BE-22G.md) cho thay đổi tồn giữa hai lệnh.
