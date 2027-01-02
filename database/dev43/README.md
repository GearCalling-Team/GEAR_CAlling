# Dev43 · Khôi phục root cục bộ theo yêu cầu của chủ máy

Chỉ chủ máy chạy thủ công khi mất mật khẩu MySQL root@localhost và đã sao lưu volume lúc máy chủ dừng. Đây là thao tác bảo trì có gián đoạn. Không chạy cùng seed, Compose, v2 hay tiến trình khác dùng chung volume. Không có hook tự chạy. Không tạo mật khẩu, không thay tài khoản gear_dev và không mở root qua TCP.

Giữ bản sao lưu gốc. Từ PowerShell tại thư mục dự án, thay tên backup bằng volume đã sao lưu và chạy lệnh sau.

~~~powershell
.\database\dev43\reset-local.ps1 -Backup gear_dev43_backup_YYYYMMDD_HHMMSS
~~~

Nhập hai lần cùng mật khẩu mới do bạn chọn, tối thiểu 12 ký tự, tối đa 72 byte UTF-8, không có ký tự điều khiển. Không ghi mật khẩu vào câu lệnh, file dự án hay chat. Giữ cửa sổ mở đến khi kết thúc. Docker Desktop cần đủ dung lượng cho một bản sao tạm.

Script kiểm tra Docker cục bộ, cổng 3309, volume, image và auto.cnf. Backup gắn chỉ đọc. Thử trên volume tạm riêng trước khi dừng máy chủ gốc. Theo [hướng dẫn MySQL](https://dev.mysql.com/doc/refman/8.0/en/resetting-permissions.html), init-file trong tmpfs thực hiện ALTER USER cho root@localhost. Máy chủ tạm không mở mạng, giữ kiểm tra đăng nhập. Script xác minh 43 bảng và dừng sạch trước khi mở lại container gốc. Sau khi khởi động lại, kiểm tra phiên root, hai cờ chỉ đọc và event scheduler. Chỉ volume diễn tập bị xóa. Không sửa cấu hình hay bản sao lưu.

Nếu STOP trước bước dừng gốc, không chạy seed. Nếu STOP sau khi dừng hoặc bị gián đoạn, kiểm tra docker ps -a, không khởi động hai container trên cùng volume. Mật khẩu có thể đã đổi nếu dừng ở bước kiểm tra sau khởi động. Chỉ gửi dòng trạng thái đã lọc. Sau PASS, chạy npm run check:seed:dev43 với mật khẩu mới trước khi nhập.

Kiểm tra trên Linux với bản sao MySQL 8.0.46 LAB, TCP loopback thay socket và đường dẫn tạm. Đã xác minh init-file, đăng nhập và 43 bảng. Dùng CLI Docker giả lập kiểm tra các nhánh lỗi và thành công. Chưa chạy trực tiếp Docker Desktop, PowerShell hoặc Dev43 của chủ máy.
