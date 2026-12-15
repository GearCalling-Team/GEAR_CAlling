# GEAR_CAlling · Kế hoạch tuần và ngày

**Tuần 51 · 14–20/12/2026** · Kế hoạch đề xuất cho nhóm 2 người. Chưa phân công.
**Hôm nay · 15/12/2026** · Việc ưu tiên là `PCB-002`. Bắt đầu từ `handoff/PCB-002.md`.

## Đầu tuần

- [ ] Chốt mục tiêu tuần và người làm, người rà soát cho từng mã. Điền tên trước khi bắt đầu.
- [x] Xác nhận phiên bản tài liệu 06 trên nhánh làm việc. Ghi phụ thuộc còn thiếu vào bàn giao của mã liên quan.

**Mục tiêu tuần** · Đối chiếu ba thay đổi của SDS/SDD v0.2.1 với SRS 04. Ghi riêng các điểm cần sửa ở ERD 05.

| Mã | Kết quả cần bàn giao | Người làm / rà soát | Trạng thái |
| --- | --- | --- | --- |
| PCB-002 | SRS và trace.csv nêu đúng cả hai trường hợp lắp 3 thanh RAM | — / — | Bản nháp chờ rà soát |
| ROM-008 | Xác định quyền chuyển chủ, phê duyệt chủ phụ và giới hạn 2 chủ. Liệt kê ảnh hưởng đến ERD | — / — | Chờ phân công |
| GAM-006 | Mô tả tin nhắn, chỉ báo đang nhập và quyền xem theo phòng. Ghi câu hỏi về lưu tin | — / — | Chờ phân công |

## Hôm nay · PCB-002

- [ ] **Nhận việc** · Ghi tên và nhánh thực tế. Kiểm tra `git status -sb` để tránh ghi đè phần người khác đang làm.
- [x] **Đọc đúng phần** · Mở mục `FR-PCB-002` trong `docs/04-srs/PCB.md` và các dòng cùng mã trong `docs/04-srs/trace.csv`.
- [x] **Thực hiện** · Bổ sung trường hợp bo 4 khe nhận 3 thanh đúng chuẩn, còn 1 khe. Giữ ca bo 2 khe thiếu 1 khe và ca sai chuẩn DDR.
- [x] **Đối chiếu** · Kiểm tra hai tệp thống nhất về mã và kết quả. Chạy `git diff --check` và `git diff --cached --check`. Ghi phần chưa thử.
- [x] **Bàn giao** · Cập nhật `handoff/PCB-002.md` với bằng chứng, vướng mắc và đúng một bước tiếp theo. Đổi trạng thái trong bảng nếu cần.

- [ ] **Rà soát** · Đối chiếu A2 và B1 với PCB-03 trước khi duyệt bản nháp.

## Cuối tuần

- [ ] Đối chiếu từng kết quả với tiêu chí hoàn thành và bằng chứng. Phân biệt việc đã soạn, đã rà soát và đã merge.
- [ ] Chuyển việc dở sang tuần mới kèm lý do, người xử lý và bước tiếp theo. Bỏ việc đã xong khỏi bảng sau khi lưu lịch sử bằng Git.

## Dùng lại cho phiên sau

Ngày mới, đổi ngày và mã ở đầu tệp, thay phần “Hôm nay” theo việc đã chọn rồi bỏ dấu tích của phần này. Nếu hai người làm song song, mỗi người giữ một mục “Hôm nay” riêng theo mã. Tuần mới, đổi mục tiêu, bảng và đặt lại các ô tuần.

Với mã mới, sao chép `handoff/TEMPLATE.md` thành `handoff/<MÃ>.md` nếu chưa có. Mỗi mã dùng một bản bàn giao hiện hành. Ghi chi tiết ở đó để bảng tuần luôn ngắn.

**Lời nhắn cho AI** · Thay mã khi đổi việc.

> Tiếp tục PCB-002. Đọc AGENTS.md, HANDOFF.md, mục hôm nay trong handoff/CHECKLIST.md và handoff/PCB-002.md. Chỉ mở phần đặc tả và tệp liên quan đến bước tiếp theo. Giữ nguyên phần ngoài phạm vi. Cuối phiên cập nhật bàn giao và tóm tắt việc đã làm, kiểm tra thực tế, điểm còn vướng và một bước tiếp theo.
