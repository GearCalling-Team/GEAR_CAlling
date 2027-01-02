# BE-22D · Đối chiếu Dev43 sau seed và thử dữ liệu mẫu trong LAB

02/01/2027 · P0 · [FR-IAM-004/005](../../docs/04-srs/IAM.md), [FR-ORD-001](../../docs/04-srs/ORD.md) · [BE-22C](BE-22C.md)

## Cách chạy

Từ thư mục gốc trên Windows, mở Docker Desktop ở chế độ Linux với mysql:8.0.46 đã có sẵn. Chạy `npm run check:dev43:lab`. Nhập mật khẩu MySQL root của Dev43 tại lời nhắc cục bộ. Công cụ cần đọc thông tin thủ tục và mysql.columns_priv. Đầu vào đi qua stdin, không cần lưu mật khẩu trong dự án. Không dùng root cho ứng dụng. Chỉ gửi các dòng PASS, FAIL hoặc BLOCKED.

## Giới hạn và tiêu chí

1. Chỉ đọc nguồn gear-calling-mysql-dev43 tại 127.0.0.1:3309 qua socket trong container. Kiểm tra MySQL 8.0.46, hai cờ khóa ghi, 43 bảng, quyền MEMBER cart.own, giá và tồn dương của GC21-CPU-A. Không đọc bản ghi tài khoản, phiên hoặc giỏ.
2. Dựng lại phạm vi cần thử từ SQL đã kiểm soát trong Git. MySQL tạm không xuất cổng, không nối mạng, dùng tmpfs. So kiểu, thứ tự và thuộc tính cột của 12 bảng, dấu băm thân thủ tục, người định nghĩa, chế độ bảo mật và tham số party_actor, party_right cùng quyền SELECT trực tiếp theo cột của party_owner trên 7 bảng. Nếu lệch, dừng trước khi cài BE-22C.
3. Dùng giá và tồn đã đọc với hai tài khoản giả và một SKU mẫu trong LAB. Kiểm tra me, giỏ rỗng không phát sinh bản ghi, giỏ riêng A và B, lượng bằng tồn, vượt một và bằng 0. Tài khoản đọc mới chỉ nhận EXECUTE ba thủ tục và phải bị từ chối đọc bảng accounts. Thu hồi phiên A, kiểm cả ba thủ tục và xác nhận B vẫn đọc được giỏ, tồn giữ nguyên.
4. Gỡ tài khoản đọc, chạy down.sql, so lại thủ tục, tài khoản, quyền và metadata đã kiểm tra. Xóa container tạm cả khi bước SQL lỗi. Nếu cleanup lỗi, kiểm tra container có nhãn gear.task=be22d và đúng ID trước khi dọn.

Đây là mô phỏng giới hạn với dữ liệu chiếu từ nguồn. Chưa sao chép đầy đủ dữ liệu, trigger, quyền hiệu lực, tài khoản dịch vụ thật hoặc kiểm chứng khôi phục từ backup. Cần thử trên bản sao sau seed đầy đủ trước khi đề xuất triển khai. Giữ kiểm thử GraphQL trong `npm run check:migration:lab` riêng. Chưa chạy IAM và giỏ qua GraphQL trên Dev43.

## Khi bị chặn

| Mã | Kiểm tra tiếp |
|---|---|
| SERVER_GUARD | Kiểm tra máy chủ, số bảng và trạng thái chỉ đọc. Giữ khóa ghi. |
| MYSQL_1045 | Kiểm tra đăng nhập root cục bộ, không gửi mật khẩu. |
| SEED_MISSING | Kiểm tra giá, trạng thái LIVE và tồn của GC21-CPU-A bằng báo cáo BE-21B trước khi đề xuất sửa seed. |
| MEMBER_GRANT_MISSING | Kiểm tra ánh xạ MEMBER với cart.own. |
| COLUMN_DRIFT, ROUTINE_DRIFT, GRANTS_DRIFT | Rà lại đối tượng được nêu, gồm khác biệt định dạng thân thủ tục hoặc cách cấp quyền. Đối chiếu từng chênh lệch trước khi đề xuất migration. |

## Bằng chứng


Linux Node 24.24.0 đạt 36/36 Node, 14/14 mock, khớp 60 mã. Đã thử với hai MySQL Community 8.0.46 dùng dữ liệu giả trên loopback. Trình điều phối Node chạy qua Docker CLI mô phỏng, thực thi SQL thật qua TCP. Đạt đối chiếu, tách chủ, từ chối đọc trực tiếp, thu hồi phiên và hoàn tác. Chưa thử PowerShell, Docker Desktop, socket trong container hoặc Dev43 thật. Đã nhận kết quả Windows bên dưới.

### Windows · 02/01/2027

Chủ dự án chạy 36/36 Node, không bỏ qua ca nào. Khớp 60 mã và tên trường, 14/14 HTTP mock đạt. Log không ghi SHA máy chạy.

- Trên Dev43, `npm run check:dev43:lab` xác nhận nguồn chỉ đọc, 43 bảng, SKU mẫu và quyền MEMBER. Đối chiếu contract đạt theo phạm vi mục 2.
- Trong MySQL tạm, ownership, revocation và rollback đều đạt. Đã xóa container. Hai tài khoản và phiên là dữ liệu giả.
- Lần chạy này chưa kiểm tra toàn bộ quyền của tài khoản dịch vụ, trigger và dữ liệu sau khôi phục. Chưa gọi GraphQL me và myCart trên Dev43.

### BE-22E · Đề xuất kiểm tra bản sao sau seed

Xác nhận bản sao phục hồi độc lập, khác ID máy chủ và volume nguồn, không trỏ 3309. Đối chiếu số bảng, trigger, thủ tục và quyền với nguồn trước khi cài thử. Nếu thiếu dữ liệu hoặc quyền thì ghi BLOCKED kèm tên đối tượng, giữ nguyên quyền trên nguồn.

Kiểm tra bằng HTTP POST GraphQL với hai phiên giả riêng. So me và myCart với SQL trước và sau khi tạo giỏ A. Giỏ B vẫn rỗng, đọc không tạo giỏ. Sau khi thu hồi phiên A, từ chối đọc dữ liệu riêng của A và giữ phiên B hoạt động. Xác nhận backend dùng MySQL, không chuyển sang bộ nhớ khi mất kết nối. Hoàn tác trên bản sao, so lại quyền và thủ tục. Không ghi dữ liệu đăng nhập hoặc bản sao vào Git.
