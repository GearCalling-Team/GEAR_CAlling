# BE-21B · Dữ liệu Shop mô phỏng cho Dev43

02/01/2027 · FR-CAT-003–005, FR-IAM-005. Windows đã kết nối BE-21 và xác nhận danh sách trống. Workbench trả 0 cho cả categories, brands, products, skus, inventory. Hai truy vấn chi tiết đang BLOCKED vì thiếu dữ liệu. Một lần đăng nhập khác bị từ chối.

## Kiểm tra trước khi nhập

Hai lần thử trên Windows tại d56328e dừng trước backup. Chưa đủ bằng chứng kết luận sai mật khẩu. Chạy npm run check:seed:dev43 trên Windows với mật khẩu root MySQL hiện có do bạn quản lý. Lệnh chỉ kiểm tra kết nối và điều kiện nhập, không chạy backup, thay đổi cờ máy chủ hoặc ghi dữ liệu. Không gửi mật khẩu qua chat.

- ER_ACCESS_DENIED_ERROR (1045) ở bước root login cho biết MySQL từ chối đăng nhập. Dừng và kiểm tra tài khoản root trên đúng container. Không tự đổi mật khẩu.
- PASS root login kèm STOP preflight cho biết đăng nhập đã đạt. Kiểm tra tên điều kiện được in. Không xóa dữ liệu hoặc chỉnh cờ để qua bước này.
- PASS BE-21B preflight mới chuyển sang lệnh nhập riêng bên dưới.

Linux MySQL 8.0.46 với Docker CLI giả lập đã thử 1045, kiểm tra chỉ đọc, nhập thành công và từ chối nhập lại. Chờ Windows xác nhận trên Docker Desktop.

## Chạy một lần trên Windows

Chỉ dùng cho Dev43 cá nhân có danh mục trống. Đóng phiên quản trị có thể ghi khác. Kiểm tra đúng Docker Desktop và cổng 127.0.0.1:3309. Từ gốc dự án chạy npm run seed:dev43 và nhập mật khẩu root MySQL cục bộ tại lời nhắc ẩn. Sau PASS, chạy npm run check:dev43 với gear_dev. Không dùng root cho backend. Không chạy riêng shop.sql trong Workbench.

- Kiểm tra container, phiên bản, cờ chỉ đọc, scheduler, 6 schema, 43 bảng InnoDB, 7 trigger và danh mục trống. Nếu không khớp, dừng. Lần chạy thứ hai dừng trước khi ghi.
- Sao lưu logic 6 schema bằng mysqldump trong GEAR-private-backups dưới thư mục người dùng. Giữ riêng trên máy, không gửi lên Git. Không bao gồm tài khoản máy chủ, quyền hệ thống hay volume.
- Giữ read_only=1, tạm tắt super_read_only cho phiên nạp có quyền quản trị. Cờ này có phạm vi toàn máy chủ. Không cấp quyền mới cho gear_dev. Script phục hồi super_read_only và xác minh 1/1. Nếu bị ngắt bất thường, kiểm tra SELECT @@global.read_only, @@global.super_read_only và bật lại SET GLOBAL super_read_only=ON bằng phiên quản trị nếu cần.
- Chỉ chèn dữ liệu mới trong một giao dịch. Khi lỗi trước COMMIT, phiên batch đóng và rollback. Sau COMMIT không chạy DELETE trên sổ kho. Nếu cần quay lui, phục hồi bản sao vào máy cách ly, kiểm tra dữ liệu phát sinh sau nhập trước khi quyết định chuyển đích.
- Dữ liệu hoàn toàn hư cấu. Tài khoản đánh dấu nguồn bị khóa, không mật khẩu, không vai trò, không phải quản trị viên nghiệp vụ. Các giá LIVE là giá VND mô phỏng. Đây là nhập khởi tạo trực tiếp, chưa kiểm thử quy trình duyệt của Admin hoặc mutation nhập kho.

## Kết quả dự kiến

9 danh mục, 5 hãng, 15 sản phẩm, 18 SKU. 13 sản phẩm công khai cho 2 trang 9 và 4. 16 SKU LIVE gồm 2 hết hàng. 1 HIDDEN và 1 DRAFT không công khai. 103 đơn vị tồn với 14 phiếu nhập và 15 nhật ký. Mẫu AM5 và DDR5 có linh kiện đồng bộ, kèm bo AM4 và RAM DDR4 để thử sai tương thích.

Kiểm tra MySQL 8.0.46 Linux cách ly với 43 bảng và 7 trigger dùng definer của LAB. Đã thử rollback, lỗi ở chốt cuối, nhập hợp lệ, chặn nhập lại, đối chiếu 103 đơn vị, GraphQL ShopFirstPage/ProductDetail/SkuDetail, khôi phục bản sao trước nhập vào máy tạm khác được 43 bảng, 7 trigger và 0 sản phẩm. Dùng trình giả lập Docker CLI chuyển sang MySQL TCP cục bộ, mật khẩu thử và schema phụ rỗng. Chưa chạy PowerShell, Docker Desktop hoặc ghi Dev43 của chủ dự án.

## Xác nhận Windows ngày 02/01/2027

Theo log chủ dự án, seed:dev43 đã xác thực, lưu backup và nhập 15 sản phẩm, 18 SKU, 103 đơn vị và 14 phiếu nhập. Hai cờ chỉ đọc đều bằng 1. Một số lần check:dev43 bị từ chối ở bước đăng nhập. Lần cuối PASS qua gear_dev, đối chiếu tổng danh sách và một mẫu product, SKU, giá, còn hàng qua GraphQL với SQL. Phạm vi CAT-007–009. Không suy ra đã kiểm mọi SKU hoặc đã chạy mutation trên Dev. Không nhập mẫu lần nữa. Chưa có SHA máy chạy trong log.
