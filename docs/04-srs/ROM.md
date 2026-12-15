# ROM — Tạo phòng, mời bạn và khóa lựa chọn

SRS 04 v0.2, dự thảo. BRS-005. UI-02, UI-07, UI-08. Q01, Q03, R01, R02.

Người tạo đặt tên, lịch chơi và ngân sách. Trong tài liệu này, “chủ phòng” là chủ chính hiện tại, có thể thay đổi sau khi tạo. Mọi lần ghi thành công làm thay đổi phiên bản phòng. QR dẫn đến lời mời, không thay cho bước kiểm tra tài khoản.

Thành viên chỉ sửa dòng của mình. Chủ được loại dòng và điều chỉnh trần lúc mở. Nếu hai người cùng sửa một phiên bản thì chỉ lần hợp lệ đầu tiên được ghi.

**Kiểm chứng** — Đọc lại từ hai thiết bị và đối chiếu danh sách, thứ tự, tổng và phiên bản. Không lưu mã mời thật vào báo cáo.

Chỉ mở luồng cần thiết. [BP-04](../03-flows/BP-04.md), [BP-05](../03-flows/BP-05.md), [BP-06](../03-flows/BP-06.md), [BP-07](../03-flows/BP-07.md), [BP-09](../03-flows/BP-09.md).

## Ca sử dụng từ HLR

| Mã | Người dùng | Khi | Xử lý | Kết quả | Ngoại lệ |
| --- | --- | --- | --- | --- | --- |
| UC-ROM-001 | Chủ phòng | Tạo buổi chơi | Đặt ngân sách, gửi QR | Phòng mở | Hủy lời mời cũ. |
| UC-ROM-002 | Bạn được mời | Quét mã | Đăng nhập và tham gia | Tăng một người | Quét lại không tăng. |

## FR-ROM-001 — Khởi tạo (P0)

Tạo phòng với tên, thời gian, chủ phòng, ngân sách và danh sách thành viên.

- **FR-ROM-001-A** — Tạo phòng có tên, thời điểm, ngân sách dương. Phòng mở, người tạo là chủ và được tính một lần.
- **FR-ROM-001-B** — Không tạo phòng nếu ngân sách không hợp lệ. Tạo phòng mới không cấp quyền chủ ở phòng khác.

Nguồn gồm ROM-HL-001, BR-ROM-001 và BP-04.

## FR-ROM-002 — Lời mời (P0)

Sinh QR hoặc đường dẫn và hỗ trợ lời mời trực tiếp. Chủ phòng có thể thu hồi lời mời.

- **FR-ROM-002-A** — QR và link dẫn đến cùng phòng mở, thu hồi vô hiệu cả hai. Lời mời trực tiếp cho đúng tài khoản hết hạn sau 5 phút từ khi tạo. Nhận lời hợp lệ chỉ thêm một thành viên.
- **FR-ROM-002-B** — Popup tự ẩn sau 15 giây hiển thị, mở lại được tại Notification Center. Từ chối, hết hạn và thu hồi có trạng thái riêng, không cho tham gia bằng lời mời đó.

Nguồn gồm ROM-HL-002, BR-ROM-003 và BP-04.

## FR-ROM-003 — Chống trùng (P0)

Không thêm trùng người, kể cả khi cùng tài khoản mở liên kết trên hai thiết bị.

- **FR-ROM-003-A** — Phòng 4 người, U tham gia rồi quét lại. Danh sách vẫn có 5 người và thứ tự U không đổi.
- **FR-ROM-003-B** — Hai thiết bị cùng gửi cho U khi phòng có 4 người. Sau tải lại cả hai thấy đúng 5 người và một U.

Nguồn gồm ROM-HL-003, BR-ROM-001 và BP-04.

## FR-ROM-004 — Sửa và rời (P0)

Chỉ cho sửa dòng có quyền khi phòng mở. Khi thành viên rời, bỏ các dòng của họ và tính lại.

- **FR-ROM-004-A** — Phòng mở cho sửa dòng của mình. Chuyển chủ cho thành viên khác giữ nguyên giỏ. Khi chủ cũ hoặc thành viên rời, bỏ lựa chọn của người rời và chia lại.
- **FR-ROM-004-B** — Từ chối bản cũ sau khi khóa hoặc đổi chủ. Khi duyệt chủ phụ đồng thời, chỉ một yêu cầu hợp lệ được ghi. Tải lại phòng, giữ nguyên giỏ và danh sách.

Nguồn gồm ROM-HL-004, BR-ROM-002 và BP-05.

## FR-ROM-005 — Vòng đời (P0)

Chủ phòng được khóa, mở lại trước khi đặt hoặc hủy. Phòng đã đặt giữ liên kết tới đúng một đơn.

- **FR-ROM-005-A** — Chỉ chủ chính hiện tại được khóa, mở lại trước đặt và duyệt lại. Chủ phụ cần Admin duyệt và không được chốt. Hủy trước đặt vô hiệu mã mời và không đổi tồn.
- **FR-ROM-005-B** — Sau khi đặt, không đổi chủ, mở lại hoặc nối đơn thứ hai vào phòng, kể cả khi đơn đầu đã hủy.

Nguồn gồm ROM-HL-005, BR-ROM-002 và BP-06, BP-07, BP-09.

## FR-ROM-006 — Gói mẫu (P0)

Dự toán gói máy theo buổi. Ghi nhãn mô phỏng ở phòng và khi chốt, không tính giờ thực.

- **FR-ROM-006-A** — Hai bộ giá 250.000 đ mỗi buổi cho một buổi cộng đúng 500.000 đ. Hiện nhãn mô phỏng tại phòng và xác nhận.
- **FR-ROM-006-B** — Khi đặt hay hủy, không giữ máy, thu cọc hoặc thay đổi số lượng máy bán lẻ.

Nguồn gồm ROM-HL-006, BR-ROM-004 và BP-05.

## FR-ROM-007 — Nhu cầu thuê (P1)

Ghi yêu cầu thuê dự kiến theo thời gian và số bộ để nhân viên xem riêng trên đơn.

- **FR-ROM-007-A** — Nhân viên thấy thời gian dự kiến và số bộ ở phần riêng trên đúng đơn.
- **FR-ROM-007-B** — Thay đổi dự kiến trước khi chốt không tạo giữ chỗ thật. Không tính khoản thuê lần hai trên đơn.

Nguồn gồm ROM-HL-007, BR-ROM-004 và BP-05.

## ROM-008 · Quyền theo phòng và chuyển chủ

**Đã chốt theo R01.** Mỗi phòng có một chủ chính, được chuyển quyền cho thành viên khác. Chỉ Admin có thể duyệt thêm một chủ phụ cụ thể. Hai vai trò thuộc hai tài khoản khác nhau. Không có vị trí thứ ba. Chuyển chủ chính không cần bật chế độ hai chủ.

**Đề xuất để rà soát.** Chỉ chuyển chủ và bổ nhiệm khi OPEN. Chủ cũ trở thành thành viên. Chủ phụ hỗ trợ mời người và điều phối bình chọn. Chỉ chủ chính duyệt món thắng, quản lý trần, khóa, mở lại, hủy phòng và chốt đơn. Admin có thể thu hồi quyền phụ trong phòng OPEN hoặc LOCKED. Phòng đã đặt hoặc hủy giữ lịch sử.

| Tình huống | Kết quả quan sát được | Tiêu chí liên quan |
| --- | --- | --- |
| A chuyển cho B, C đang là chủ phụ | B chính, C phụ. A không thể khóa hay chốt bằng phiên cũ. Không đổi giỏ. | FR-ROM-004-B, FR-ROM-005-A |
| B là chủ phụ và nhận quyền chính | B chỉ giữ quyền chính. Vị trí phụ trống. A muốn làm chủ phụ phải được duyệt riêng. | FR-ROM-004-A |
| Admin từ chối hoặc thu hồi | Người được đề cử không có quyền phụ. Không xóa họ hay món họ đã chọn. | FR-ROM-004-A/B |
| Hai yêu cầu duyệt cùng phiên bản | Tối đa một yêu cầu thành công. Tải lại trạng thái trước khi thao tác tiếp. | FR-ROM-004-B |
| A rời sau khi chuyển | Bỏ các dòng của A và chia lại đúng một lần. Không tự thay đổi thứ tự người còn lại. | FR-ROM-004-A, FR-BUD-005-B |

ROM-008 là mã đặc tả mở rộng các FR hiện có. Xem [quyền chi tiết](ACCESS.md), [xử lý đồng thời](../../specs/ROM-008.md) và [dữ liệu đề xuất](../05-erd/ROM-008.md).

## Quy tắc gốc

- **BR-ROM-001** — Chủ phòng được tính là một người chia tiền. Người chưa tham gia không nằm trong mẫu số.
- **BR-ROM-002** — Thành viên chỉ sửa lựa chọn của mình. Chủ phòng có thể loại dòng, đổi ngân sách, khóa và chốt.
- **BR-ROM-003** — Chỉ người có lời mời hợp lệ được vào phòng mở. Khi rời phòng, xóa lựa chọn chưa đặt của người rời.
- **BR-ROM-004** — Gói thuê mẫu tính phí theo buổi. Không đặt cọc, giữ máy vật lý hay ghi giảm tồn hàng bán.

Xem [quyết định còn mở](../../DECISIONS.md) trước khi chốt chi tiết phụ thuộc. Chưa có kết quả chạy ứng dụng.

Đọc [quyền Admin và chính sách địa chỉ](ADMIN.md) khi xử lý quyền theo tài khoản.

Đặc tả mẫu [ROM-001](../../specs/ROM-001.md) mô tả quét lại QR, tương ứng chính với FR-ROM-003.

Đối chiếu thêm [đặt đơn, thử lại và hoàn kho](ORDER_RULES.md).
