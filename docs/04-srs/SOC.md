# SOC — Chia sẻ và sao chép cấu hình

SRS 04 v0.2, dự thảo. BRS-011. UI-04, UI-14. P1 và P2 tùy nguồn lực.

Chủ sở hữu chọn một phiên bản đã lưu. Người nhận chỉ cần liên kết hợp lệ để xem các trường công khai, nhưng phải đăng nhập trước khi tạo bản sao độc lập.

Chia sẻ bản xem không chuyển quyền sở hữu. Việc thu hồi ngăn truy cập nguồn từ liên kết cũ. Kiểm tra lại hiệu lực sau khi đăng nhập và trước khi sao chép.

**Kiểm chứng** — Dùng ba tài khoản làm chủ, người đã sao chép và người mở sau khi thu hồi. So bản nguồn, bản sao và trường dữ liệu công khai.

Chỉ mở luồng cần thiết. [BP-11](../03-flows/BP-11.md).

## Ca sử dụng từ HLR

| Mã | Người dùng | Khi | Xử lý | Kết quả | Ngoại lệ |
| --- | --- | --- | --- | --- | --- |
| UC-SOC-001 | Chủ cấu hình | Chia sẻ | Bật liên kết và gửi bạn | Có bản chỉ đọc | Thu hồi thì dừng. |
| UC-SOC-002 | Người nhận | Muốn sửa | Đăng nhập và lưu bản sao | Bản nháp riêng | Hết hàng thì báo. |

## FR-SOC-001 — Cấp liên kết (P1)

Cho chủ cấu hình tạo và thu hồi liên kết xem một phiên bản đã lưu.

- **FR-SOC-001-A** — Bản lưu mặc định riêng tư. Chủ sở hữu chọn phiên bản và bật chia sẻ để có liên kết xem.
- **FR-SOC-001-B** — Sau khi thu hồi, mở lại liên kết bị từ chối. Người khác không thể tự bật chia sẻ cho bản gốc.

Nguồn gồm SOC-HL-001, BR-SOC-001 và BP-11.

## FR-SOC-002 — Chỉ đọc (P1)

Hiển thị trang chỉ đọc và từ chối chỉnh sửa bản gốc qua đường dẫn chia sẻ.

- **FR-SOC-002-A** — Guest mở liên kết hợp lệ xem được phiên bản đã chia sẻ ở chế độ chỉ đọc.
- **FR-SOC-002-B** — Người nhận không sửa được bản gốc hay vào phòng từ liên kết cấu hình.

Nguồn gồm SOC-HL-002, BR-SOC-002 và BP-11.

## FR-SOC-003 — Trường công khai (P1)

Giới hạn dữ liệu chia sẻ ở tên cấu hình, linh kiện, số lượng và giá tham khảo.

- **FR-SOC-003-A** — Đối chiếu dữ liệu trả về với danh sách cho phép gồm tên cấu hình, linh kiện, lượng và giá tham khảo.
- **FR-SOC-003-B** — Không lộ thành viên, địa chỉ, mã đơn, thanh toán hoặc thông tin đăng nhập trong phản hồi.

Nguồn gồm SOC-HL-003, BR-SOC-003 và BP-11.

## FR-SOC-004 — Bản sao (P1)

Tạo bản nháp riêng khi sao chép và đối chiếu giá, tồn, khả năng tương thích theo dữ liệu mới.

- **FR-SOC-004-A** — B đã đăng nhập sao chép bản của A thành nháp có mã mới. B đổi RAM không làm đổi bản A.
- **FR-SOC-004-B** — Khi mua, kiểm tra lại tương thích, giá và tồn. Liên kết nguồn bị thu hồi không xóa bản sao đã có.

Nguồn gồm SOC-HL-004, BR-SOC-004 và BP-11.

## FR-SOC-005 — Bài cộng đồng (P2)

Cho đăng một bản chia sẻ lên danh sách cộng đồng và gỡ bài. Ẩn nội dung khi thu hồi nguồn.

- **FR-SOC-005-A** — Chủ sở hữu đăng phiên bản chia sẻ đang hoạt động lên danh sách, sau đó có thể gỡ bài.
- **FR-SOC-005-B** — Khi nguồn bị thu hồi, nội dung liên quan bị ẩn và không mở được qua liên kết cũ.

Nguồn gồm SOC-HL-005, BR-SOC-004 và BP-11.

## Quy tắc gốc

- **BR-SOC-001** — Cấu hình mặc định riêng tư. Chỉ chủ sở hữu được bật hoặc tắt chia sẻ.
- **BR-SOC-002** — Đường dẫn chia sẻ không cho sửa bản gốc và không cấp quyền vào phòng.
- **BR-SOC-003** — Không sao chép thông tin thành viên, địa chỉ, mã đơn, kết quả thanh toán hoặc thông tin đăng nhập.
- **BR-SOC-004** — Bài đăng cộng đồng chỉ ở mức mở rộng. Mua hoặc sao chép phải lấy giá hiện hành và kiểm tra lại kho.

Xem [quyết định còn mở](../../DECISIONS.md) trước khi chốt chi tiết phụ thuộc. Chưa có kết quả chạy ứng dụng.
