# OPS — Xử lý đơn và điều chỉnh kho

SRS 04 v0.2, dự thảo. BRS-008. UI-10, UI-11, UI-12. Q04, R05.

Nhân viên xử lý đơn theo thứ tự, quản trị viên có thêm quyền nhập kho. Người đặt chỉ hủy đơn của mình khi đang chờ. Mọi cập nhật căn cứ vào phiên bản đang lưu.

Hủy căn cứ vào lượng đã trừ. Đánh dấu hủy thanh toán mô phỏng, giữ bằng chứng thay đổi và giữ nguyên liên kết giữa phòng đã đặt với đơn đã hủy.

**Kiểm chứng** — Kiểm tra lại từ phiên thứ hai. So nhật ký chuyển trạng thái với lịch sử SKU và số phần thực tế.

Chỉ mở luồng cần thiết. [BP-08](../03-flows/BP-08.md), [BP-09](../03-flows/BP-09.md).

## Ca sử dụng từ HLR

| Mã | Người dùng | Khi | Xử lý | Kết quả | Ngoại lệ |
| --- | --- | --- | --- | --- | --- |
| UC-OPS-001 | Nhân viên | Nhận đơn | Xác nhận, giao rồi hoàn tất | Lưu lịch sử | Sai bước thì chặn. |
| UC-OPS-002 | Người đặt | Hủy đơn chờ | Xác nhận yêu cầu hủy | Hoàn tồn một lần | Đang giao thì từ chối. |

## FR-OPS-001 — Hàng chờ (P0)

Cho nhân viên lọc đơn, xem chi tiết, địa chỉ và ghi nhận từng bước xử lý.

- **FR-OPS-001-A** — Staff và Admin lọc đơn theo trạng thái, mở đúng mã, xem dòng hàng và địa chỉ giao.
- **FR-OPS-001-B** — Khi chuyển bước thành công, tải lại bộ lọc cũ không còn hiển thị đơn ở trạng thái trước.

Nguồn gồm OPS-HL-001, BR-OPS-001 và BP-08.

## FR-OPS-002 — Tiến độ (P0)

Kiểm tra trạng thái và phiên bản khi cập nhật. Chặn chuyển ngược hoặc bỏ bước.

- **FR-OPS-002-A** — Chờ xử lý → Chuẩn bị → Đang giao → Hoàn tất. Nhận từng lần chuyển đúng phiên bản.
- **FR-OPS-002-B** — Chặn lùi bước, bỏ bước và cập nhật từ bản cũ. Hai yêu cầu cạnh tranh chỉ có một lần ghi hợp lệ.

Nguồn gồm OPS-HL-002, BR-OPS-001 và BP-08, BP-09.

## FR-OPS-003 — Hủy theo quyền (P0)

Chỉ hiện thao tác hủy hợp lệ theo vai trò và yêu cầu nhân viên nhập lý do.

- **FR-OPS-003-A** — Chủ đơn hủy khi chờ. Nhân viên hủy khi chờ hoặc chuẩn bị nếu có lý do.
- **FR-OPS-003-B** — Nhân viên thiếu lý do, khách hủy lúc chuẩn bị hoặc mọi yêu cầu từ lúc giao đều bị chặn.

Nguồn gồm OPS-HL-003, BR-OPS-002 và BP-09.

## FR-OPS-004 — Hoàn tồn (P0)

Khi hủy, hoàn tồn đúng SKU và số phần đã trừ một lần. Bỏ qua gói thuê mô phỏng.

- **FR-OPS-004-A** — Đặt 2 máy và 3 phần từ tồn 5 và 8, còn 3 và 5. Hủy hợp lệ đưa tồn về 5 và 8.
- **FR-OPS-004-B** — Hủy lặp vẫn là 5 và 8. Không cộng máy thuê mẫu, phí giao hoặc số phần đã hoàn.

Nguồn gồm OPS-HL-004, BR-OPS-003 và BP-09.

## FR-OPS-005 — Nhập hàng (P0)

Cho quản trị viên nhập bổ sung tồn có lý do và xem lịch sử thay đổi theo SKU.

- **FR-OPS-005-A** — Quản trị nhập thêm 4 cho SKU còn 3, tồn thành 7. Lịch sử có lý do và hai giá trị.
- **FR-OPS-005-B** — Thiếu lý do hoặc nhân viên không có quyền thì từ chối. Tồn SKU khác không thay đổi.

Nguồn gồm OPS-HL-005, BR-OPS-003 và BP-08.

## FR-OPS-006 — Nhật ký (P0)

Ghi người thao tác, thời điểm và giá trị trước, sau. Khách theo dõi được trạng thái mới.

- **FR-OPS-006-A** — Mỗi bước thành công có mã đối chiếu, người làm, thời gian và giá trị trước, sau.
- **FR-OPS-006-B** — Khi tải lại, khách thấy đúng trạng thái mới. Thao tác bị chặn không tạo bước thành công giả.

Nguồn gồm OPS-HL-006, BR-OPS-001 và BP-08, BP-09.

## FR-OPS-007 — Báo cáo (P1)

Tổng hợp số đơn hoàn tất và tổng giá trị mô phỏng theo khoảng ngày hoàn tất.

- **FR-OPS-007-A** — Lọc theo thời điểm hoàn tất. Hai đơn hoàn tất 100.000 và 200.000 đ trong kỳ cho 2 đơn, 300.000 đ.
- **FR-OPS-007-B** — Không cộng đơn đang giao, đã hủy hoặc hoàn tất ngoài kỳ dù được tạo trong kỳ.

Nguồn gồm OPS-HL-007, BR-OPS-004 và BP-08.

## Quy tắc gốc

- **BR-OPS-001** — Đơn đi tuần tự từ chờ xử lý đến chuẩn bị, đang giao và hoàn tất. Không lùi bước.
- **BR-OPS-002** — Người đặt được hủy khi đơn đang chờ. Nhân viên được hủy khi chờ hoặc chuẩn bị và phải ghi lý do.
- **BR-OPS-003** — Hủy chỉ hoàn tồn đã trừ một lần. Gói thuê mẫu không phát sinh biến động tồn.
- **BR-OPS-004** — Báo cáo doanh thu mô phỏng chỉ cộng đơn hoàn tất theo thời điểm hoàn tất. Không cộng đơn chưa giao hoặc đã hủy.

Xem [quyết định còn mở](../../DECISIONS.md) trước khi chốt chi tiết phụ thuộc. Chưa có kết quả chạy ứng dụng.

Đọc [quyền Admin và chính sách địa chỉ](ADMIN.md) khi xử lý quyền theo tài khoản.

Đối chiếu thêm [đặt đơn, thử lại và hoàn kho](ORDER_RULES.md).
