# IAM — Tài khoản và quyền truy cập

SRS 04 v0.2, dự thảo. BRS-001. UI-01, UI-02, UI-10, UI-12. Q01, UX-01, R05.

Khách chưa có phiên hợp lệ mở trang công khai ở chế độ Guest. Admin có sẵn mọi chức năng Member và Staff. Host là quyền theo phòng.

Tách quyền đăng nhập khỏi quyền trên từng tài nguyên. Đăng nhập không tự cấp quyền Host. Khách chỉ đọc đơn của mình. Staff và Admin được tra đơn khi xử lý.

**Kiểm chứng** — So sánh màn hình và dữ liệu trả về ở hai phiên độc lập. Kiểm tra lại sau đăng xuất trên máy dùng chung.

Chỉ mở luồng cần thiết. [BP-01](../03-flows/BP-01.md), [BP-01A](../03-flows/BP-01A.md), [BP-02](../03-flows/BP-02.md), [BP-04](../03-flows/BP-04.md).

## Ca sử dụng từ HLR

| Mã | Người dùng | Khi | Xử lý | Kết quả | Ngoại lệ |
| --- | --- | --- | --- | --- | --- |
| UC-IAM-001 | Khách | Mở lời mời | Đăng nhập rồi kiểm tra mã mời | Vào đúng phòng | Mã hết hạn thì từ chối. |
| UC-IAM-002 | Nhân viên | Mở danh sách đơn | Xác thực và kiểm tra quyền | Thấy đơn cần xử lý | Tài khoản bị khóa phải dừng. |

## FR-IAM-001 — Duyệt công khai (P0)

Cho phép khách xem hàng, tìm kiếm và xem món mà không cần đăng nhập.

- **FR-IAM-001-A** — Mở cửa sổ chưa đăng nhập, tìm điện thoại và xem thực đơn mà không gặp màn hình bắt buộc đăng nhập.
- **FR-IAM-001-B** — Chọn thêm hàng rồi hủy đăng nhập. Vẫn xem được sản phẩm và giỏ chưa đổi.

Nguồn gồm IAM-HL-001, BR-IAM-001 và BP-01, BP-02.

## FR-IAM-002 — Đăng ký (P0)

Đăng ký bằng email duy nhất. Báo lỗi dữ liệu thiếu hoặc trùng trên biểu mẫu.

- **FR-IAM-002-A** — Email mới và dữ liệu đủ tạo đúng một tài khoản khách hàng.
- **FR-IAM-002-B** — Gửi lại email đã đăng ký hoặc bỏ trống trường bắt buộc. Chỉ rõ trường cần sửa, không tạo thêm tài khoản.

Nguồn gồm IAM-HL-002, BR-IAM-001 và BP-01, BP-01A.

## FR-IAM-003 — Phiên khách hàng (P0)

Đăng nhập, đăng xuất và từ chối phiên hết hạn hoặc tài khoản đã khóa.

- **FR-IAM-003-A** — Đăng nhập hợp lệ chuyển Guest thành Thành viên. Tải lại khi phiên còn hiệu lực vẫn giữ đăng nhập.
- **FR-IAM-003-B** — Đăng xuất, hết phiên hoặc bị khóa thì lần mở dữ liệu riêng tiếp theo bị chặn. Quay lại trang cũ không lộ đơn.

Nguồn gồm IAM-HL-003, BR-IAM-002 và BP-01, BP-01A.

## FR-IAM-004 — Quyền sở hữu (P0)

Kiểm tra chủ sở hữu trước khi trả cấu hình, giỏ hoặc đơn cá nhân.

- **FR-IAM-004-A** — A đọc được giỏ, bản cấu hình và đơn của A.
- **FR-IAM-004-B** — B là khách khác, mở cùng mã của A bị từ chối. Phản hồi không chứa tên, địa chỉ hay dòng đơn của A.

Nguồn gồm IAM-HL-004, BR-IAM-002 và BP-01, BP-01A.

## FR-IAM-005 — Quyền vận hành (P0)

Giới hạn nghiệp vụ nhân viên và quản trị viên ở cả màn hình lẫn API.

- **FR-IAM-005-A** — Cùng tài khoản Admin lưu PC, đặt và tra đơn, tạo phòng, chơi khi bật P1, xử lý đơn và quản lý vai trò.
- **FR-IAM-005-B** — Thành viên gọi chức năng kho trực tiếp hoặc nhân viên tự cấp quyền quản trị đều bị từ chối, dữ liệu giữ nguyên.

Nguồn gồm IAM-HL-005, BR-IAM-003 và BP-01A.

## FR-IAM-006 — Quay về trang đích (P0)

Giữ trang đích sau đăng nhập và xác minh quyền tham gia phòng trước khi mở.

- **FR-IAM-006-A** — Từ trang chi tiết, đăng nhập thành công đưa người dùng về trang đã chọn sau khi kiểm tra quyền.
- **FR-IAM-006-B** — Mã mời bị thu hồi trong lúc đăng nhập thì từ chối vào phòng. Không để lộ nội dung hay tăng số người.

Nguồn gồm IAM-HL-006, BR-IAM-004 và BP-01, BP-01A, BP-04.

## Quy tắc gốc

- **BR-IAM-001** — Khách chưa đăng nhập chỉ được đọc danh mục, thực đơn và nội dung được công khai.
- **BR-IAM-002** — Thành viên chỉ sửa hồ sơ, cấu hình và đơn của mình trong các trạng thái được phép.
- **BR-IAM-003** — Nhân viên xử lý đơn. Chỉ quản trị viên được quản lý vai trò, giá và danh mục.
- **BR-IAM-004** — Quyền tham gia phòng không cấp quyền quản trị hoặc quyền xem địa chỉ giao của chủ phòng.

Xem [quyết định còn mở](../../DECISIONS.md) trước khi chốt chi tiết phụ thuộc. Chưa có kết quả chạy ứng dụng.

Đọc [quyền Admin và chính sách địa chỉ](ADMIN.md) khi xử lý quyền theo tài khoản.

Xem [ma trận quyền và 9 tình huống](ACCESS.md) hoặc [đặc tả mẫu IAM-001](../../specs/IAM-001.md).
