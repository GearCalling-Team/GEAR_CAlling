# ORD — Giỏ hàng và xác nhận đơn

SRS 04 v0.2, dự thảo. BRS-007. UI-05, UI-09, UI-10. Q02, Q03, R02–R04.

Người đặt duyệt giỏ cá nhân hoặc phiên bản phòng khóa. Máy chủ xác nhận quyền, giá, tồn, phí, lượng và điều kiện phòng trước khi ghi một đơn.

Nếu chưa rõ kết quả, tra khóa gốc. Không giả định mất phản hồi là giao dịch thất bại. Xem bảng xử lý tại trang 15.

**Kiểm chứng** — Đối chiếu mã đơn, khóa đã che, lượng tồn và lịch sử trước và sau khi thử lại.

Chỉ mở luồng cần thiết. [BP-02](../03-flows/BP-02.md), [BP-05](../03-flows/BP-05.md), [BP-06](../03-flows/BP-06.md), [BP-07](../03-flows/BP-07.md), [BP-08](../03-flows/BP-08.md).

## Ca sử dụng từ HLR

| Mã | Người dùng | Khi | Xử lý | Kết quả | Ngoại lệ |
| --- | --- | --- | --- | --- | --- |
| UC-ORD-001 | Người mua | Giỏ hợp lệ | Duyệt tổng và xác nhận | Nhận mã đơn | Đổi giá thì duyệt lại. |
| UC-ORD-002 | Chủ phòng | Mất phản hồi | Tra cứu khóa, gửi lại nếu cần | Một mã đơn | Sai nội dung thì dừng. |

## FR-ORD-001 — Tách giỏ (P0)

Quản lý nhiều dòng hàng, món và gói mẫu trong giỏ. Tách giỏ cá nhân khỏi giỏ phòng.

- **FR-ORD-001-A** — Đổi lượng hoặc bỏ dòng trong giỏ cá nhân chỉ làm đổi tạm tính của giỏ đó.
- **FR-ORD-001-B** — Không gộp giỏ phòng vào giỏ cá nhân. Thêm vào giỏ chưa giữ hoặc trừ hàng.

Nguồn gồm ORD-HL-001, BR-ORD-001 và BP-02, BP-05, BP-07.

## FR-ORD-002 — Điều kiện đặt (P0)

Kiểm tra địa chỉ, người đặt, trạng thái khóa phòng và số lượng trước khi tiếp nhận.

- **FR-ORD-002-A** — Chủ giỏ có dòng hợp lệ và địa chỉ hợp lệ được gửi. Đơn nhóm cần đúng chủ, phòng khóa và đúng bản.
- **FR-ORD-002-B** — Chặn giỏ rỗng, lượng không nguyên dương, thiếu địa chỉ hoặc phòng chưa khóa. Không tạo đơn.

Nguồn gồm ORD-HL-002, BR-ORD-001 và BP-07.

## FR-ORD-003 — Duyệt lại (P0)

Báo mọi chênh lệch giá hoặc tồn theo dòng. Yêu cầu duyệt lại phiên bản mới trước khi gửi.

- **FR-ORD-003-A** — Tại xác nhận, hiển thị đầy đủ dòng đổi giá, thiếu tồn hoặc bị ẩn để người đặt xử lý.
- **FR-ORD-003-B** — Không dùng bản duyệt cũ sau thay đổi. Phải kiểm tra lại tổng, phí, trần và bảng chia trước khi gửi.

Nguồn gồm ORD-HL-003, BR-ORD-002 và BP-07.

## FR-ORD-004 — Gửi lặp (P0)

Dùng lại khóa cũ khi thử lại. Trả lại mã đơn cũ nếu đã thành công và từ chối nội dung khác.

- **FR-ORD-004-A** — Cùng người, khóa và nội dung đã thành công trả mã đơn cũ ngay cả khi phòng đã đặt.
- **FR-ORD-004-B** — Dùng lại khóa với số lượng khác bị từ chối. Không phát sinh thêm đơn hoặc biến động kho.

Nguồn gồm ORD-HL-004, BR-ORD-003 và BP-07.

## FR-ORD-005 — Mô phỏng (P0)

Cho kiểm thử hai kết quả thanh toán mô phỏng. Thất bại không tạo đơn hoặc trừ tồn.

- **FR-ORD-005-A** — Hiện rõ thanh toán mô phỏng. Kết quả thành công cho phép ghi đơn chờ xử lý.
- **FR-ORD-005-B** — Kết quả thất bại giữ giỏ, số đơn và tồn. Không gọi dịch vụ thu tiền thật.

Nguồn gồm ORD-HL-005, BR-ORD-004 và BP-07.

## FR-ORD-006 — Ghi đồng thời (P0)

Ghi đồng thời đơn, chi tiết theo giá đã duyệt và biến động tồn. Hoàn tác tất cả khi có lỗi.

- **FR-ORD-006-A** — Đơn, dòng giá đã duyệt, liên kết phòng nếu có và biến động kho được lưu cùng nhau.
- **FR-ORD-006-B** — Lỗi ở dòng cuối phải hoàn tác cả lần ghi. Không để lại đơn thiếu dòng hoặc trừ kho một phần.

Nguồn gồm ORD-HL-006, BR-ORD-002 và BP-07.

## FR-ORD-007 — Tra cứu đơn (P0)

Hiện mã đơn, tổng, trạng thái và lịch sử đúng chủ sở hữu. Giữ giá cũ sau khi giá bán thay đổi.

- **FR-ORD-007-A** — Chủ đơn xem mã, tổng, thời gian, trạng thái và lịch sử đúng lần đặt.
- **FR-ORD-007-B** — Sửa giá danh mục không đổi giá chốt. Tài khoản khác không đọc được chi tiết riêng.

Nguồn gồm ORD-HL-007, BR-ORD-004 và BP-07, BP-08.

## FR-ORD-008 — Giảm giá (P1)

Áp dụng tối đa một mã giảm giá hợp lệ và hiển thị khoản giảm trước khi chốt.

- **FR-ORD-008-A** — Một mã hợp lệ được hiển thị cùng số tiền giảm trước khi xác nhận.
- **FR-ORD-008-B** — Mã không hợp lệ không làm giảm tổng. Không áp hai mã cùng lúc hay cho tổng âm.

Nguồn gồm ORD-HL-008, BR-ORD-002 và BP-06, BP-07.

## Quy tắc gốc

- **BR-ORD-001** — Giỏ phải có ít nhất một dòng hợp lệ. Giỏ phòng phải khóa và chỉ chủ phòng được gửi.
- **BR-ORD-002** — Phải duyệt lại khi giá hoặc nội dung đổi. Tối đa một mã giảm giá hợp lệ. Lưu giá đã duyệt và không ghi đơn một phần.
- **BR-ORD-003** — Cùng khóa và cùng nội dung trả về đúng kết quả cũ. Khác nội dung với cùng khóa phải bị từ chối.
- **BR-ORD-004** — Chỉ tạo đơn chờ xử lý sau khi mô phỏng thành công. Thất bại giữ giỏ và không làm giảm tồn.

Xem [quyết định còn mở](../../DECISIONS.md) trước khi chốt chi tiết phụ thuộc. Chưa có kết quả chạy ứng dụng.

Đọc [quyền Admin và chính sách địa chỉ](ADMIN.md) khi xử lý quyền theo tài khoản.

Đối chiếu thêm [đặt đơn, thử lại và hoàn kho](ORDER_RULES.md).
