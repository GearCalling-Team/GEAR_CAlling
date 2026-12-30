# PC Builder • Đề xuất ánh xạ cho ab39c9e

Hai thủ tục thử tách đọc và sao chép. Dùng autocommit trên kết nối sạch, tham số bind và token phiên 32 byte lấy từ ngữ cảnh xác thực. Đọc hết các tập kết quả. Không ghi token phiên hay mã chia sẻ vào log.

## API-PCB-014 • build

Dùng i4h_read_api. Truyền phiên, buildId, versionId hoặc NULL để lấy phiên bản mới nhất.

```sql
CALL gear_pc_lab.inspect_build(?, ?, ?, NULL);
```

Tập đầu trả id cấu hình, tên hiện tại, id phiên bản, version_no và saved_at. Tập sau trả sku_id, quantity và ref_price. Khi không có quyền hoặc ghép nhầm phiên bản, trả DENIED. Đây là truy vấn một phiên bản. Còn thiếu phân trang versions và dữ liệu owner, sku lồng nhau.

Khi lưu mới, build_save nhận buildId NULL và p_prev bằng 0. Khi cập nhật, tra đúng baseVersionId cùng buildId và chủ, chuyển version_no sang p_prev. Không dùng trực tiếp ID phiên bản làm số thứ tự. Nếu STALE_BUILD, tải lại trước khi xác nhận. Lệnh lưu trả versionId. Tên thuộc cấu hình nên việc đổi tên cũng đổi tên hiển thị khi đọc bản cũ.

## API-PCB-015 • checkBuild

```sql
CALL gear_pc_lab.inspect_build(?, NULL, NULL, ?);
```

Chuyển items thành mảng JSON từ 1 đến 64 phần tử, ví dụ [{"sku":123,"qty":2}]. Cả hai trường phải là số nguyên dương. Giữ chính xác ID lớn, tránh đi qua Number của JS nếu vượt miền an toàn. Từ chối SKU trùng, ẩn hoặc ngoài GEAR. Câu truy vấn dùng logic của sp_validate_build_data trên JSON_TABLE. Đối chiếu lại mỗi khi quy tắc SQL thay đổi.

Đọc verdict và system_check cùng nhau. Thiếu linh kiện hoặc thông số thì hiển thị UNKNOWN, chặn mua trọn bộ. Lỗi RAM_SLOTS là INCOMPATIBLE. Với 6 thanh trên 4 khe, SQL trả free_slots âm 2. Giao diện có thể hiện 0 khe trống và thiếu 2 khe. Đừng dùng riêng CORE_OK làm quyền mua. Còn phải kiểm tra hệ thống, thông số chưa biết, giá, tồn và quyền ở bước thêm giỏ. Chưa kiểm chứng đầy đủ ánh xạ issues, missingFields và canAddToCart.

## API-SOC-060 • cloneSharedBuild

Dùng i4h_clone_api. Truyền phiên người nhận, token chia sẻ giải mã thành 32 byte và khóa thao tác ổn định 1–96 byte. SDL hiện chỉ có token. Cần thống nhất cách chuyển khóa chống lặp qua ngữ cảnh yêu cầu trước khi tích hợp.

```sql
CALL gear_pc_lab.clone_draft(?, ?, ?);
```

Đề xuất tạo bản nháp riêng với tên mặc định và giá tham khảo hiện hành. Kiểm tra liên kết chưa bị thu hồi và tất cả SKU còn LIVE thuộc GEAR. Không sao chép liên kết hay danh tính chủ. CREATED và REPLAY trả id phiên bản đích. Kiểm tra tương thích lại trên các dòng của bản sao trước khi mua. Bước sao chép không xác nhận đủ điều kiện mua. Thu hồi chặn sao chép mới, giữ nguyên bản đã tách. Chưa thử thu hồi đồng thời, hết hạn liên kết hoặc SKU chuyển trạng thái giữa hai yêu cầu.

Các tài khoản và procedure gear_pc_lab chỉ có trong LAB. Chưa triển khai GraphQL, chưa thử addBuildToCart và chưa bật API.
