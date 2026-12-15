# FOD — Thực đơn và lựa chọn món

SRS 04 v0.2, dự thảo. BRS-004. UI-05, UI-06, UI-07, UI-11. Q01 khi dùng phòng.

Khách xem thực đơn. Thành viên chọn giỏ cá nhân hoặc phòng đang mở. Quản trị viên xác định món được bán, đơn giá và lượng khả dụng theo phần.

Tính tổng nhu cầu cùng món từ mọi dòng trước khi so tồn. P0 xử lý món lẻ. Khi bật P1, tách combo thành các phần cấu thành và không trừ tồn hai lần.

**Kiểm chứng** — Đối chiếu tổng phần theo món trước và sau khi đặt hoặc hủy. Lưu riêng kết quả bình chọn và hành động duyệt của chủ phòng.

Chỉ mở luồng cần thiết. [BP-01](../03-flows/BP-01.md), [BP-02](../03-flows/BP-02.md), [BP-05](../03-flows/BP-05.md), [BP-07](../03-flows/BP-07.md).

## Ca sử dụng từ HLR

| Mã | Người dùng | Khi | Xử lý | Kết quả | Ngoại lệ |
| --- | --- | --- | --- | --- | --- |
| UC-FOD-001 | Thành viên | Chọn món | Chọn hai phần và thêm vào phòng | Tổng tiền đổi | Hết món thì báo. |
| UC-FOD-002 | Chủ phòng | Hết lượt bình chọn | Xem phiếu và chọn món | Giỏ có món đã duyệt | Hòa phiếu thì tự chọn. |

## FR-FOD-001 — Công bố món (P0)

Tạo, sửa, ẩn món theo nhóm, đặt đơn giá và số phần còn bán.

- **FR-FOD-001-A** — Quản trị viên đặt tên, nhóm, đơn vị, giá và số phần, mở bán rồi kiểm tra thực đơn.
- **FR-FOD-001-B** — Món chưa có giá hoặc đã ẩn không nhận đặt. Bài đăng công thức không tự trở thành món bán.

Nguồn gồm FOD-HL-001, BR-FOD-001 và BP-02.

## FR-FOD-002 — Thực đơn (P0)

Hiển thị tên, ảnh, mô tả, đơn vị và trạng thái của từng món trên điện thoại.

- **FR-FOD-002-A** — Ở màn hình điện thoại, mỗi món có tên, ảnh, mô tả, đơn vị, giá và trạng thái.
- **FR-FOD-002-B** — Món không còn phần phải báo hết và chặn thêm. Guest vẫn xem được thực đơn công khai.

Nguồn gồm FOD-HL-002, BR-FOD-001 và BP-01, BP-02.

## FR-FOD-003 — Sửa số phần (P0)

Thêm, đổi hoặc bỏ món theo quyền. Web cập nhật số phần và tổng tiền, mặc định tắt âm thanh.

- **FR-FOD-003-A** — Thêm 2 phần, đổi còn 1 rồi bỏ dòng. Số phần và tổng tiền đổi đúng giỏ, giỏ kia giữ nguyên. Web mặc định không phát âm thanh.
- **FR-FOD-003-B** — Số phần âm hoặc lẻ bị từ chối. Thành viên thường không sửa được dòng do người khác thêm.

Nguồn gồm FOD-HL-003, BR-FOD-002 và BP-05.

## FR-FOD-004 — Gộp nhu cầu (P0)

Đối chiếu lượng món khả dụng ngay trước khi đặt và báo từng dòng vượt tồn.

- **FR-FOD-004-A** — Tồn 3 phần và hai thành viên đặt 1 cộng 2 phần thì kiểm tra lượng đạt.
- **FR-FOD-004-B** — Hai dòng 2 cộng 2 phần vượt tồn 3. Báo món thiếu 1 phần, không ghi đơn hay trừ tồn khác.

Nguồn gồm FOD-HL-004, BR-FOD-003 và BP-05, BP-07.

## FR-FOD-005 — Combo (P1)

Tính số phần cần cho combo và món lẻ cùng lúc. Khóa combo khi thiếu thành phần.

- **FR-FOD-005-A** — Một combo gồm 2 phần và một món lẻ cùng loại dùng tổng cộng 3 phần. Khi chốt chỉ trừ 3 phần.
- **FR-FOD-005-B** — Tồn 3 mà cần 2 phần lẻ cộng combo 2 phần thì chặn. Không trừ riêng cả combo lẫn phần thành phần.

Nguồn gồm FOD-HL-005, BR-FOD-003 và BP-05.

## FR-FOD-006 — Bình chọn (P1)

Ghi một lựa chọn hiện hành của mỗi người cho mỗi lượt bình chọn. Chỉ thêm sau khi chủ phòng duyệt.

- **FR-FOD-006-A** — Cùng người đổi lựa chọn trong một lượt chỉ còn một phiếu hiện hành.
- **FR-FOD-006-B** — Kết thúc lượt hoặc hòa phiếu chưa thay giỏ. Chỉ thêm sau khi chủ phòng chọn và duyệt món còn bán.

Nguồn gồm FOD-HL-006, BR-FOD-004 và BP-05.

## Quy tắc gốc

- **BR-FOD-001** — Chỉ món được quản trị viên mở bán và có giá mới nhận đặt.
- **BR-FOD-002** — Số phần là số nguyên dương. Không tạo món bán trực tiếp từ bài viết hoặc công thức.
- **BR-FOD-003** — Món lẻ trừ tồn theo phần khi chốt. Nếu dùng combo, trừ theo số lượng món thành phần, không trừ hai lần.
- **BR-FOD-004** — Bình chọn chỉ là gợi ý. Chủ phòng xác nhận trước khi thêm món thắng cuộc vào giỏ.

Xem [quyết định còn mở](../../DECISIONS.md) trước khi chốt chi tiết phụ thuộc. Chưa có kết quả chạy ứng dụng.

Đối chiếu thêm [đặt đơn, thử lại và hoàn kho](ORDER_RULES.md).
