# DEL — Thông tin giao hàng và dự toán phí

SRS 04 v0.2, dự thảo. BRS-010. UI-05, UI-08, UI-09, UI-12. Q05, R05.

Người đặt nhập tên người nhận, số liên hệ và địa chỉ. P0 dùng mức phí cố định. P1 có thể thay bằng phí theo quãng đường mẫu và tính riêng chi phí nhiên liệu.

Số lít dự kiến bằng số km nhân định mức lít trên 100 km rồi chia 100. Chi phí nội bộ bằng số lít nhân giá nhiên liệu. Định dạng số điện thoại và quy tắc làm tròn phí theo km còn cần thống nhất.

**Kiểm chứng** — So sánh khoản khách thấy với số tiền đã lưu trên đơn. Kiểm tra dữ liệu giao hàng chỉ xuất hiện trong phiên có quyền.

Chỉ mở luồng cần thiết. [BP-06](../03-flows/BP-06.md), [BP-07](../03-flows/BP-07.md), [BP-08](../03-flows/BP-08.md).

## Ca sử dụng từ HLR

| Mã | Người dùng | Khi | Xử lý | Kết quả | Ngoại lệ |
| --- | --- | --- | --- | --- | --- |
| UC-DEL-001 | Người đặt | Mở thanh toán | Nhập địa chỉ, duyệt phí | Lưu phí đã chọn | Thiếu địa chỉ thì dừng. |
| UC-DEL-002 | Nhân viên | Lập dự toán | Nhập km và định mức | Thấy chi phí | Thiếu số liệu thì báo. |

## FR-DEL-001 — Người nhận (P0)

Yêu cầu tên, số liên hệ và địa chỉ còn nội dung sau khi bỏ khoảng trắng. Kiểm tra định dạng số liên hệ.

- **FR-DEL-001-A** — Tên, số liên hệ và địa chỉ đủ nội dung sau khi bỏ khoảng trắng được kiểm tra trước khi chốt.
- **FR-DEL-001-B** — Tên chỉ có khoảng trắng hoặc số chứa toàn chữ bị chặn. Hiển thị trường cần sửa và giữ giỏ.

Nguồn gồm DEL-HL-001, BR-DEL-001 và BP-06.

## FR-DEL-002 — Phí cố định (P0)

Hiện phí cố định trước khi chốt. Lưu địa chỉ và phí đã xác nhận vào đơn.

- **FR-DEL-002-A** — Khi cấu hình phí 30.000 đ, hiển thị một lần trước khi chốt và lưu cùng địa chỉ đã duyệt.
- **FR-DEL-002-B** — Sửa phí hoặc địa chỉ mặc định sau khi đặt không làm đổi bản đã lưu trên đơn.

Nguồn gồm DEL-HL-002, BR-DEL-002 và BP-06, BP-07.

## FR-DEL-003 — Địa chỉ riêng (P0)

Chỉ chủ đơn và người xử lý có quyền được đọc thông tin giao hàng.

- **FR-DEL-003-A** — Chủ đơn và người xử lý, kể cả Admin, được xem địa chỉ. Sửa sau chốt theo R05, chưa tự duyệt.
- **FR-DEL-003-B** — Thành viên cùng phòng nhưng không phải chủ đơn chỉ xem phần chia. Phản hồi cho họ không chứa địa chỉ hoặc số liên hệ.

Nguồn gồm DEL-HL-003, BR-DEL-001 và BP-06, BP-07, BP-08.

## FR-DEL-004 — Phí theo km (P1)

Dùng quãng đường mẫu và bảng giá để báo phí. Không cộng chồng với mức cố định.

- **FR-DEL-004-A** — Ví dụ phí nền 10.000 đ cộng 10 km nhân 2.000 đ/km thành 30.000 đ.
- **FR-DEL-004-B** — Nếu đã dùng phí theo km, không cộng thêm phí cố định. Không tự đổi phí trên đơn đã chốt.

Nguồn gồm DEL-HL-004, BR-DEL-002 và BP-06.

## FR-DEL-005 — Nhiên liệu (P1)

Tính số lít dự kiến và chi phí nhiên liệu nội bộ, tách khỏi tổng tiền khách.

- **FR-DEL-005-A** — Với 10 km, 2,5 lít/100 km và 24.000 đ/lít, hiển thị nội bộ 0,25 lít và 6.000 đ.
- **FR-DEL-005-B** — Phí khách duyệt 30.000 đ vẫn là 30.000 đ. Không cộng chi phí xăng lần nữa.

Nguồn gồm DEL-HL-005, BR-DEL-003 và BP-06.

## FR-DEL-006 — Phí dự phòng (P1)

Khi dữ liệu quãng đường lỗi, thông báo và yêu cầu duyệt mức phí dự phòng trước khi đặt.

- **FR-DEL-006-A** — Khi số km không hợp lệ, báo lỗi và hiển thị phí cố định để người đặt xem lại.
- **FR-DEL-006-B** — Chưa duyệt phí thay thế thì không đặt. Khi duyệt, tính lại tổng và kiểm tra hạn mức phòng.

Nguồn gồm DEL-HL-006, BR-DEL-004 và BP-06.

## Quy tắc gốc

- **BR-DEL-001** — Địa chỉ và thông tin liên hệ phải hợp lệ trước khi chốt. Thành viên khác không thấy địa chỉ của chủ phòng.
- **BR-DEL-002** — P0 dùng phí cố định. P1 có thể thay bằng phí cơ bản cộng quãng đường nhân đơn giá mỗi km. Chỉ dùng một cách tính.
- **BR-DEL-003** — Nhiên liệu ước tính bằng số km nhân mức lít trên 100 km rồi chia 100. Chi phí nội bộ không cộng lần nữa vào hóa đơn.
- **BR-DEL-004** — Khi không có quãng đường hợp lệ, hiển thị mức cố định để người đặt duyệt lại. Không tự đổi giá sau khi chốt.

Xem [quyết định còn mở](../../DECISIONS.md) trước khi chốt chi tiết phụ thuộc. Chưa có kết quả chạy ứng dụng.

Đọc [quyền Admin và chính sách địa chỉ](ADMIN.md) khi xử lý quyền theo tài khoản.

Đối chiếu thêm [đặt đơn, thử lại và hoàn kho](ORDER_RULES.md).
