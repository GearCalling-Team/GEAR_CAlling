# BE-22E · Phục hồi dữ liệu mẫu và đọc tài khoản, giỏ qua HTTP

02/01/2027 · P0 · [FR-IAM-004/005](../../docs/04-srs/IAM.md) và [FR-ORD-001](../../docs/04-srs/ORD.md). Tiếp theo [BE-22D](BE-22D.md).

## Windows

Từ thư mục gốc chạy `npm run check:backend`, sau đó `npm run check:dev43:restore`. Cần Docker Desktop Linux, mysql:8.0.46 sẵn trên máy và Dev43 ở 127.0.0.1:3309. Không chạy đồng thời với seed hoặc bảo trì. Nhập mật khẩu MySQL root trực tiếp tại lời nhắc PowerShell. Chỉ gửi các dòng kết quả, không gửi mật khẩu hoặc bản sao.

## Phạm vi

- Nguồn phải là gear-calling-mysql-dev43 với read_only và super_read_only bật, bộ lập lịch tắt. Đối chiếu số dòng 43 bảng với mốc BE-21B, gồm một tài khoản seed khóa đăng nhập, 15 sản phẩm và 18 SKU. Dừng nếu có thêm tài khoản, phiên, token, giỏ hoặc số lượng khác mốc.
- Xuất logic bằng mysqldump trong bộ nhớ. Lấy định nghĩa bảng, view, thủ tục, hàm và trigger trong 6 schema ứng dụng. Chỉ lấy dữ liệu của 11 bảng có dòng theo BE-21B và IAM. Không lấy dòng trong schema phụ, tài khoản máy chủ, mật khẩu MySQL, event hay binlog. Không ghi dump xuống tệp. Đây là phục hồi theo phạm vi seed, chưa thay thế diễn tập sao lưu toàn máy.
- Dựng MySQL mới với tmpfs, cổng loopback ngẫu nhiên khác 3309, kiểm tra ID container và UUID máy chủ khác nguồn. Khôi phục định nghĩa trước, tiếp theo dữ liệu, cuối cùng trigger. Kiểm tra số dòng, danh sách đối tượng, SKU mẫu, hai thủ tục party và quyền đọc theo cột đã rà ở BE-22D. Tài khoản sở hữu party_owner được tạo khóa tại bản sao với quyền cần cho hai thủ tục. Chưa kiểm chứng mọi tài khoản DEFINER khác.
- Chỉ cài BE-22C trên bản sao. Tài khoản API tạm qua TLS chỉ có EXECUTE cho be22c_me và be22c_cart. Máy chủ Express và Apollo mở trên loopback trong thời gian kiểm tra. Hai phiên giả và giỏ A do SQL tạo. Phạm vi HTTP chỉ gồm đọc me, myCart và readiness. Chưa thử đăng nhập hoặc ghi giỏ qua GraphQL trên bản sao.

## Tiêu chí

| Mã | Điều kiện đạt |
|---|---|
| AC-01 | Từ chối đọc trực tiếp accounts và gọi be22c_quantity bằng tài khoản API đọc. Hai chủ đọc đúng tài khoản. Đọc giỏ trống không tạo dòng. |
| AC-02 | Truy vấn đồng thời trả đúng chủ, SKU, giá, tổng và phiên bản giỏ A. B vẫn không có giỏ. |
| AC-03 | Thu hồi phiên A trả UNAUTHENTICATED cho cả hai trường. B còn đọc được. Đóng pool trả 503 và GraphQL không trả dữ liệu mẫu. |
| AC-04 | Gỡ tài khoản đọc và ứng viên BE-22C. Kiểm tra quyền, thủ tục, danh sách đối tượng, giá và tồn mẫu. Dữ liệu thử còn lại bị hủy cùng container. |

## Khi bị chặn

Nếu BLOCKED ở nguồn, kiểm tra đăng nhập root, tình trạng khóa ghi và số dòng seed. Không xóa dữ liệu để ép đạt. Nếu lỗi phục hồi, kiểm tra tên schema, phiên bản, định nghĩa và quyền. Nếu FAIL ở HTTP, giữ nguyên quyền nguồn và rà kết quả của thủ tục với resolver. Nếu cleanup lỗi, đối chiếu ID đã in và nhãn gear.task=be22e trước khi dọn. Không thao tác trên volume Dev43.

## Bằng chứng

Linux đạt 39/39 Node, 14/14 HTTP mock, khớp 60 mã. Thử qua Docker CLI mô phỏng điều phối hai MySQL Community 8.0.46 thật trên TCP, dùng mysqldump, seed BE-21B, IAM và tập đối tượng mẫu gồm hai thủ tục party và một trigger. HTTP GraphQL, TLS, hai chủ, thu hồi, đóng pool và hoàn tác đạt. Chưa chạy PowerShell, Docker Desktop và bộ đối tượng Dev43 đầy đủ trên Windows. Bước tiếp theo là đối chiếu log Windows trước khi đề xuất triển khai. Dev43 vẫn chỉ đọc.
