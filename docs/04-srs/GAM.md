# GAM — Trò chơi và bảng xếp hạng

SRS 04 v0.2, dự thảo. BRS-009. UI-07, UI-13. P1 tùy nguồn lực.

Chỉ thành viên của phòng được chơi lật thẻ và xem kết quả tại phòng đó. Trò chơi chạy độc lập với thao tác mua hàng và có thể hoãn nếu P0 chưa ổn định.

Điểm bằng giá trị lớn hơn giữa 1 và 100 trừ số lượt. Xếp theo điểm giảm dần, sau đó thời gian tăng dần. Chưa quy định thứ tự khi cả hai chỉ số bằng nhau.

**Kiểm chứng** — Đối chiếu mã ván, phòng, tài khoản, lượt và thời lượng. So giỏ trước và sau lỗi ghi điểm để phát hiện tác động ngoài ý muốn.

Chỉ mở luồng cần thiết. [BP-10](../03-flows/BP-10.md).

## Ca sử dụng từ HLR

| Mã | Người dùng | Khi | Xử lý | Kết quả | Ngoại lệ |
| --- | --- | --- | --- | --- | --- |
| UC-GAM-001 | Thành viên | Bắt đầu ván | Ghép hết các cặp thẻ | Có kết quả | Bỏ dở không tính. |
| UC-GAM-002 | Thành viên | Xem thứ hạng | Đọc điểm trong phòng | Xếp đúng thứ tự | Lỗi điểm vẫn đặt được. |

## FR-GAM-001 — Quyền vào ván (P1)

Mở trò chơi từ phòng trên máy tính và điện thoại. Từ chối người ngoài phòng.

- **FR-GAM-001-A** — Thành viên mở trò chơi của phòng mình trên máy tính và điện thoại.
- **FR-GAM-001-B** — Người ngoài dùng liên kết trực tiếp không được vào hoặc đọc thứ hạng phòng.

Nguồn gồm GAM-HL-001, BR-GAM-001 và BP-10.

## FR-GAM-002 — Bộ thẻ (P1)

Tạo từng cặp thẻ từ hình và tên món. Có bộ thẻ thay thế khi thiếu ảnh.

- **FR-GAM-002-A** — Tạo các cặp từ tên và hình món. Mỗi thẻ trong bộ có một thẻ ghép tương ứng.
- **FR-GAM-002-B** — Ảnh lỗi có tên thay thế. Nếu thiếu ảnh tạo bộ, dùng bộ dự phòng để vẫn hoàn thành ván.

Nguồn gồm GAM-HL-002, BR-GAM-002 và BP-10.

## FR-GAM-003 — Kết quả (P1)

Ghi số lượt, thời lượng và điểm đúng một lần cho mỗi ván hoàn tất.

- **FR-GAM-003-A** — Ghép hết cặp sau 12 lượt ghi 88 điểm và thời lượng. Với 105 lượt chỉ ghi 1 điểm.
- **FR-GAM-003-B** — Ván dở không vào bảng. Gửi lại cùng mã ván đã hoàn tất không tăng số kết quả.

Nguồn gồm GAM-HL-003, BR-GAM-002 và BP-10.

## FR-GAM-004 — Xếp hạng (P1)

Hiển thị bảng điểm riêng theo phòng, xếp theo điểm giảm dần rồi thời gian tăng dần.

- **FR-GAM-004-A** — Người 90 điểm xếp trên người 88 điểm. Cùng 88 điểm thì 35 giây xếp trên 42 giây.
- **FR-GAM-004-B** — Hai phòng có người chơi trùng nhau vẫn không trộn kết quả giữa các phòng.

Nguồn gồm GAM-HL-004, BR-GAM-003 và BP-10.

## FR-GAM-005 — Quay lại phòng (P1)

Cho quay về phòng khi trò chơi lỗi. Giữ nguyên tổng tiền, hạn mức và lựa chọn của nhóm.

- **FR-GAM-005-A** — Hoàn thành hoặc rời ván đều có đường quay về phòng để tiếp tục đặt hàng.
- **FR-GAM-005-B** — Lỗi ghi điểm không đổi dòng giỏ, tổng, trần, không phát mã giảm giá và không chặn đặt đơn.

Nguồn gồm GAM-HL-005, BR-GAM-004 và BP-10.

## Quy tắc gốc

- **BR-GAM-001** — Chỉ thành viên phòng được xem bảng xếp hạng của phòng đó.
- **BR-GAM-002** — Mỗi ván hoàn thành chỉ có một kết quả. Ván bỏ dở không được xếp hạng.
- **BR-GAM-003** — Điểm bằng 100 trừ số lượt, tối thiểu 1. Điểm cao hơn xếp trước, nếu bằng thì ưu tiên thời gian ngắn hơn.
- **BR-GAM-004** — Lỗi tải ảnh hoặc ghi điểm không được chặn chốt đơn, thay đổi tiền hoặc tự phát voucher.

Xem [quyết định còn mở](../../DECISIONS.md) trước khi chốt chi tiết phụ thuộc. Chưa có kết quả chạy ứng dụng.

Đọc [quyền Admin và chính sách địa chỉ](ADMIN.md) khi xử lý quyền theo tài khoản.
