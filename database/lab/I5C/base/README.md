# Dev43 • Kiểm chứng độc lập MySQL 8.0.46

Đây là bộ dựng LAB tạm thời cho nhóm phát triển. Giải nén vào thư mục mới, mở PowerShell tại thư mục chứa lab.sh và chạy với Docker Desktop Linux containers đã có image mysql:8.0.46.

```powershell
docker run --rm --init --pull=never --network none --tmpfs /var/lib/mysql:rw,size=1g --tmpfs /tmp:rw,mode=1777,size=256m --mount "type=bind,source=$($PWD.Path),target=/i2,readonly" --entrypoint /bin/bash mysql:8.0.46 /i2/lab.sh
```

Dòng cuối phải là GEAR_DB_1712I2H_STANDALONE_LAB_PASS và mã thoát bằng 0. Không cần H6, Git, kết nối Dev hoặc mật khẩu có sẵn. Bash khởi tạo tài khoản ngẫu nhiên trong container. Không mở cổng. Khi kết thúc, dữ liệu và tài khoản thử bị xóa.

## Trình tự

1. lab.sh kiểm tra manifest. run.sh khởi tạo MySQL, nạp core.sql và views.sql, owner, bảng permit, trigger, reader và function.
2. install.sh cài IAM cùng procedure. proc_checks.sh và iam_checks.sh kiểm tra quyền. baseline.sh đếm dữ liệu trước các fixture của tests.sh.
3. AccessMatrix.csv và Procedures64.csv dùng để tra cứu. DIRECT_EXECUTE chỉ biểu thị quyền MySQL. Dịch vụ còn phải thỏa điều kiện phiên và nghiệp vụ. Không dùng tài khoản owner hoặc root cho API.

Giữ nguyên byte và xuống dòng LF của mã nguồn. Không nạp thủ công vào máy có dữ liệu. API và cấu hình lưu trữ lâu dài chưa thuộc phạm vi này.
