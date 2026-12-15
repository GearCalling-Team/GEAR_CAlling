# GEAR_CAlling · Kế hoạch tuần và ngày

**Tuần 51 · 14–20/12/2026** · Kế hoạch đề xuất cho nhóm 2 người. Chưa phân công.
**Hôm nay · 15/12/2026** · Việc ưu tiên là `GAM-006`. Bắt đầu từ [bàn giao Gaming](GAM-006.md).

## Đầu tuần

- [ ] Chốt mục tiêu tuần và người làm, người rà soát cho từng mã. Điền tên trước khi bắt đầu.
- [x] Xác nhận phiên bản tài liệu 06 trên nhánh làm việc. Ghi phụ thuộc còn thiếu vào bàn giao của mã liên quan.

**Mục tiêu tuần** · Đối chiếu ba thay đổi của SDS/SDD v0.2.1 với SRS 04. Ghi riêng các điểm cần sửa ở ERD 05.

| Mã | Kết quả cần bàn giao | Người làm / rà soát | Trạng thái |
| --- | --- | --- | --- |
| PCB-002 | SRS và trace.csv nêu đúng cả hai trường hợp lắp 3 thanh RAM | — / — | Đã merge PR #4 · 36491c0 |
| ROM-008 | Xác định quyền chuyển chủ, phê duyệt chủ phụ và giới hạn 2 chủ. Liệt kê ảnh hưởng đến ERD | — / — | Đã merge PR #5 · 5e21bdb |
| GAM-006 | Reaction Time, hạng theo ms, chat phòng và chỉ báo đang nhập | — / — | Bản nháp chờ rà soát |

## Hôm nay · GAM-006

- [x] Đối chiếu luật cũ với yêu cầu một trò Reaction Time, ms thấp xếp trên.
- [x] Soạn BP-10, cập nhật SRS, quyền chat, NFR-02 và các dòng GAM trong bảng truy vết.
- [x] Ghi [ảnh hưởng ERD](../docs/05-erd/GAM-006.md) và [điểm cần đồng bộ 07–09](GAM-006.md).
- [x] Kiểm tra patch trên bản sao, liên kết và đối chiếu kỳ vọng CSV. Chưa chạy ứng dụng.
- [ ] Rà soát cách tính hạng, mất tiêu điểm, quyền đọc và thời hạn lưu tin. Phân công người rà soát.
- [ ] Sau khi thống nhất, cập nhật nguồn phát hành liên quan. Giữ tài liệu 10 cho giai đoạn sau.

## Cuối tuần

- [ ] Đối chiếu từng kết quả với tiêu chí hoàn thành và bằng chứng. Phân biệt việc đã soạn, đã rà soát và đã merge.
- [ ] Chuyển việc dở sang tuần mới kèm lý do, người xử lý và bước tiếp theo. Bỏ việc đã xong khỏi bảng sau khi lưu lịch sử bằng Git.

## Dùng lại cho phiên sau

Ngày mới, đổi ngày và mã ở đầu tệp, thay phần “Hôm nay” theo việc đã chọn rồi bỏ dấu tích của phần này. Nếu hai người làm song song, mỗi người giữ một mục “Hôm nay” riêng theo mã. Tuần mới, đổi mục tiêu, bảng và đặt lại các ô tuần.

Với mã mới, sao chép `handoff/TEMPLATE.md` thành `handoff/<MÃ>.md` nếu chưa có. Mỗi mã dùng một bản bàn giao hiện hành. Ghi chi tiết ở đó để bảng tuần luôn ngắn.

**Lời nhắn cho AI** · Thay mã khi đổi việc.

> Tiếp tục GAM-006. Đọc AGENTS.md, HANDOFF.md, mục hôm nay trong handoff/CHECKLIST.md và handoff/GAM-006.md. Chỉ mở phần đặc tả và tệp liên quan đến bước tiếp theo. Giữ nguyên phần ngoài phạm vi. Cuối phiên cập nhật bàn giao và tóm tắt việc đã làm, kiểm tra thực tế, điểm còn vướng và một bước tiếp theo.
