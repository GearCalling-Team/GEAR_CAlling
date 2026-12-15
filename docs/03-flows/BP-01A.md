# BP-01A — Kiểm tra quyền sau khi đăng nhập

Dự thảo v0.2. P0. BRS-001. AT-01, NFR-05.

Thành viên đã đăng nhập vẫn phải có quyền với từng giỏ, cấu hình, phòng hoặc đơn. Hệ thống kiểm tra lại khi mở trang và trước mỗi lần ghi.

**Bổ sung theo SRS v0.2** — Cùng một tài khoản Admin có cả quyền khách hàng và nhân viên, được quản trị hệ thống. Khi vào phòng vẫn xác định đúng vai trò theo từng phòng. Xem [quyền Admin](../04-srs/ADMIN.md).

## Đường đi

1. Người dùng mở trang riêng.
2. Phiên còn hiệu lực? Nếu không, ẩn dữ liệu riêng, quay lại BP-01 để đăng nhập.
3. Xác định vai trò và chủ sở hữu.
4. Được phép truy cập? Nếu không, từ chối và ẩn dữ liệu riêng.
5. Mở đúng trang đã yêu cầu.

## Quy tắc tại từng bước

- **Đúng tài khoản**. Đăng nhập bằng tài khoản khác chỉ cho phép xem dữ liệu của tài khoản mới. Không khôi phục giỏ hoặc đơn của người đăng nhập trước trên cùng máy.
- **Phiên hết hạn**. Khi phiên hết hạn, người dùng đăng xuất hoặc tài khoản bị khóa, dừng thao tác riêng. Trở về chế độ Guest khi xem trang công khai. Nút Quay lại không được làm lộ dữ liệu cũ.
- **Quyền theo đối tượng**. Kiểm tra cả màn hình và yêu cầu gửi đến máy chủ. Nhân viên được xử lý đơn theo nhiệm vụ. Chỉ quản trị viên quản lý vai trò, danh mục và giá.
- **Liên kết mời**. Sau khi đăng nhập, chuyển sang BP-04 để kiểm tra lại lời mời. Quyền chủ phòng chỉ có hiệu lực trong phòng do người đó tạo.

## Ví dụ kiểm tra

B mở đơn của A. Kết quả từ chối không chứa địa chỉ, số điện thoại hoặc chi tiết đơn. Nhân viên được phân quyền vẫn xem được đơn trong hàng chờ.

## Đầu ra

Người dùng đã được xác thực và có quyền với đúng đối tượng, hoặc yêu cầu dừng trước khi trả dữ liệu.

## Quy tắc trích từ BRS v0.1

- BR-IAM-001 — Khách chưa đăng nhập chỉ được đọc danh mục, thực đơn và nội dung được công khai.
- BR-IAM-002 — Thành viên chỉ sửa hồ sơ, cấu hình và đơn của mình trong các trạng thái được phép.
- BR-IAM-003 — Nhân viên xử lý đơn. Chỉ quản trị viên được quản lý vai trò, giá và danh mục.
- BR-IAM-004 — Quyền tham gia phòng không cấp quyền quản trị hoặc quyền xem địa chỉ giao của chủ phòng.

## Yêu cầu trích từ HLR v0.1

- IAM-HL-002 (P0) — Đăng ký bằng email duy nhất. Báo lỗi dữ liệu thiếu hoặc trùng trên biểu mẫu.
- IAM-HL-003 (P0) — Đăng nhập, đăng xuất và từ chối phiên hết hạn hoặc tài khoản đã khóa.
- IAM-HL-004 (P0) — Kiểm tra chủ sở hữu trước khi trả cấu hình, giỏ hoặc đơn cá nhân.
- IAM-HL-005 (P0) — Giới hạn nghiệp vụ nhân viên và quản trị viên ở cả màn hình lẫn API.
- IAM-HL-006 (P0) — Giữ trang đích sau đăng nhập và xác minh quyền tham gia phòng trước khi mở.
