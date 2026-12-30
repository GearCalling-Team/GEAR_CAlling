# BUD — Ngân sách và chia tiền

SRS 04 v0.2, dự thảo. BRS-006. UI-07, UI-08, UI-09. Q01, Q02, Q03, Q05.

Chỉ áp dụng hạn mức cho phòng. Tổng gồm hàng bán, gói mẫu, các phần ăn uống và đúng một phí giao, trừ ưu đãi đã duyệt nếu có. Mọi khoản tính bằng đồng nguyên.

Chia lấy phần nguyên rồi phát từng đồng dư theo `join_seq` tăng dần của các tài khoản còn trong phòng. Mỗi người chỉ tính một lần. Quyền chủ chính, chủ phụ hoặc Admin không làm thay đổi thứ tự. Khi một người rời, bỏ lựa chọn của họ, cập nhật tổng và chia lại trước khi khóa. Không đánh lại số thứ tự.

Trong phạm vi hạn mức, “chủ phòng” là chủ chính hiện tại. Chuyển chủ giữ nguyên hạn mức và bảng chia nếu chi phí không đổi. Khi người chốt mới xác nhận thông tin giao hàng của mình, tính lại phần chia nếu phí thay đổi. Không chuyển địa chỉ riêng của chủ cũ cho người nhận.

**Kiểm chứng** — Đối chiếu tổng các phần với tổng cuối cùng của đơn và phiên bản phòng. Kiểm tra riêng ba mốc dưới, bằng và vượt trần.

Chỉ mở luồng cần thiết. [BP-04](../03-flows/BP-04.md), [BP-06](../03-flows/BP-06.md), [BP-07](../03-flows/BP-07.md).

## Ca sử dụng từ HLR

| Mã | Người dùng | Khi | Xử lý | Kết quả | Ngoại lệ |
| --- | --- | --- | --- | --- | --- |
| UC-BUD-001 | Chủ phòng | Đổi ngân sách | Nhập mức bằng tổng và khóa | Được chốt | Vượt 1 đồng thì dừng. |
| UC-BUD-002 | Thành viên | Rời phòng | Xóa lựa chọn và tính lại | Bớt một người | Đã khóa thì từ chối. |

## FR-BUD-001 — Hạn mức (P0)

Chấp nhận hạn mức nguyên dương, chỉ chủ phòng được sửa khi phòng mở.

- **FR-BUD-001-A** — Chủ phòng đổi trần thành 1.000.000 đ khi đang mở. Tổng dư hoặc vượt được tính lại.
- **FR-BUD-001-B** — Chặn 0, số âm, số lẻ, người không phải chủ hoặc phòng đang khóa. Giữ mức trước đó.

Nguồn gồm BUD-HL-001, BR-BUD-001 và BP-06.

## FR-BUD-002 — Các khoản (P0)

Tách tiền thiết bị, gói mẫu, đồ ăn, phí giao và giảm giá. Cộng đúng từng khoản một lần.

- **FR-BUD-002-A** — Hàng 180.000 đ, gói 500.000 đ, món 250.000 đ và phí 30.000 đ cho tổng 960.000 đ.
- **FR-BUD-002-B** — P1 áp giảm 10.000 đ thì còn 950.000 đ. Không trừ hai lần, không để tổng âm.

Nguồn gồm BUD-HL-002, BR-BUD-002 và BP-06.

## FR-BUD-003 — So trần (P0)

Hiển thị mức dư hoặc vượt sau thay đổi. Chặn chốt nếu tổng cao hơn hạn mức.

- **FR-BUD-003-A** — Tổng cuối bằng 1.000.000 đ với trần 1.000.000 đ được qua kiểm tra ngân sách.
- **FR-BUD-003-B** — Nếu phí giao làm tổng lên 1.000.001 đ, báo vượt 1 đ và chặn gửi đơn. Giỏ cá nhân không chịu trần phòng.

Nguồn gồm BUD-HL-003, BR-BUD-002 và BP-06.

## FR-BUD-004 — Người được chia (P0)

Chia theo danh sách người đang tham gia, tính cả chủ phòng. Xử lý trường hợp không có người.

- **FR-BUD-004-A** — Chủ và 4 thành viên đã vào phòng tạo mẫu số 5. Người mới chỉ được mời không được tính.
- **FR-BUD-004-B** — Không có người hợp lệ thì dừng chia, chặn chốt và yêu cầu kiểm tra danh sách. Không trả số vô nghĩa.

Nguồn gồm BUD-HL-004, BR-BUD-003 và BP-04, BP-06.

## FR-BUD-005 — Đồng dư (P0)

Phân bổ phần dư theo thứ tự tham gia để tổng các phần bằng đúng giá trị đơn.

- **FR-BUD-005-A** — A, B, C vào theo thứ tự đó. Chia 100.001 đ lần lượt được 33.334, 33.334 và 33.333 đ. A chuyển chủ cho C vẫn giữ cả ba phần.
- **FR-BUD-005-B** — Nếu một người rời khi mở, tính lại từ danh sách còn lại. Tổng các phần luôn bằng tổng cuối.

Nguồn gồm BUD-HL-005, BR-BUD-003 và BP-06.

## FR-BUD-006 — Lưu bảng chia (P0)

Lưu bảng chia cùng phiên bản đã chốt. Không tạo giao dịch thu tiền từng người.

- **FR-BUD-006-A** — Lưu phần từng người và phiên bản phòng cùng đơn. Mở lại có đúng tổng đã xác nhận.
- **FR-BUD-006-B** — Không sinh yêu cầu thu riêng từng người. Thay đổi giá sau đó không làm đổi bảng đã lưu.

Nguồn gồm BUD-HL-006, BR-BUD-004 và BP-06, BP-07.

## Quy tắc gốc

- **BR-BUD-001** — Ngân sách phòng phải là số nguyên dương. Chỉ áp dụng hạn mức cho giỏ phòng.
- **BR-BUD-002** — Tổng không âm. Bằng hạn mức thì được chốt. Vượt dù 1 đồng thì chặn cho tới khi sửa.
- **BR-BUD-003** — Chia đều theo số người đã tham gia. Chia lấy phần nguyên, phân bổ từng đồng dư theo thứ tự tham gia, chủ phòng đầu tiên. *(BRS v0.1. Theo Q02, người tạo vào đầu tiên. Đổi chủ giữ nguyên thứ tự của người còn tham gia.)*
- **BR-BUD-004** — Bảng chia tiền chỉ để đối chiếu. Chủ phòng xác nhận toàn bộ đơn bằng thanh toán mô phỏng một lần.

Xem [quyết định còn mở](../../DECISIONS.md) trước khi chốt chi tiết phụ thuộc. Chưa có kết quả chạy ứng dụng.

Đối chiếu thêm [đặt đơn, thử lại và hoàn kho](ORDER_RULES.md).
