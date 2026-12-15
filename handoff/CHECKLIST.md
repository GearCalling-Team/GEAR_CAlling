# GEAR_CAlling · Kế hoạch tuần và ngày

**Tuần 51 · 14–20/12/2026** · Kế hoạch đề xuất cho nhóm 2 người. Chưa phân công.
**Hôm nay · 15/12/2026** · Việc ưu tiên là `SYNC-01-09`. Bắt đầu từ [bàn giao đồng bộ](SYNC-01-09.md).

## Đầu tuần

- [ ] Chốt mục tiêu tuần và người làm, người rà soát cho từng mã. Điền tên trước khi bắt đầu.
- [x] Xác nhận phiên bản tài liệu 06 trên nhánh làm việc. Ghi phụ thuộc còn thiếu vào bàn giao của mã liên quan.

**Mục tiêu tuần** · Đối chiếu BRS và HLR v0.3 với tài liệu 03–09, giữ riêng các quyết định chờ duyệt.

| Mã | Kết quả cần bàn giao | Người làm / rà soát | Trạng thái |
| --- | --- | --- | --- |
| PCB-002 | SRS và trace.csv nêu đúng cả hai trường hợp lắp 3 thanh RAM | — / — | Đã merge PR #4 · 36491c0 |
| ROM-008 | Xác định quyền chuyển chủ, phê duyệt chủ phụ và giới hạn 2 chủ. Liệt kê ảnh hưởng đến ERD | — / — | Đã merge PR #5 · 5e21bdb |
| GAM-006 | Reaction Time, hạng theo ms, chat phòng và chỉ báo đang nhập | — / — | Đã merge PR #6 · d3b0edf |
| SYNC-01-09 | 7 thay đổi HLR, màn hình, GraphQL và ma trận truy vết | — / — | Bản nháp chờ rà soát |

## Hôm nay · SYNC-01-09

- [x] Ghi nhận PR #6, kiểm tra 69 mã HLR và 138 tiêu chí.
- [x] Cập nhật luật 5 lượt, lời mời trực tiếp, gói máy và phản hồi khi chọn món.
- [x] Lập bảng màn hình, GraphQL và RTM dự thảo. Tách 20 kỳ vọng khác Excel.
- [ ] Duyệt cách xếp hạng, quyền chủ phụ, chat và hợp đồng mời trực tiếp.
- [ ] Rà soát thay đổi, mở PR về develop. Chỉ ghi đã merge sau khi kiểm tra SHA.
- [ ] Sau khi duyệt, cập nhật bản phát hành và lên kế hoạch DDL riêng.

## Cuối tuần

- [ ] Đối chiếu từng kết quả với tiêu chí hoàn thành và bằng chứng. Phân biệt việc đã soạn, đã rà soát và đã merge.
- [ ] Chuyển việc dở sang tuần mới kèm lý do, người xử lý và bước tiếp theo. Bỏ việc đã xong khỏi bảng sau khi lưu lịch sử bằng Git.

## Dùng lại cho phiên sau

Ngày mới, đổi ngày và mã ở đầu tệp, thay phần “Hôm nay” theo việc đã chọn rồi bỏ dấu tích của phần này. Nếu hai người làm song song, mỗi người giữ một mục “Hôm nay” riêng theo mã. Tuần mới, đổi mục tiêu, bảng và đặt lại các ô tuần.

Với mã mới, sao chép `handoff/TEMPLATE.md` thành `handoff/<MÃ>.md` nếu chưa có. Mỗi mã dùng một bản bàn giao hiện hành. Ghi chi tiết ở đó để bảng tuần luôn ngắn.

**Lời nhắn cho AI** · Thay mã khi đổi việc.

> Tiếp tục SYNC-01-09. Đọc AGENTS.md, HANDOFF.md, mục hôm nay trong handoff/CHECKLIST.md và handoff/SYNC-01-09.md. Chỉ mở phần đặc tả và tệp liên quan đến bước tiếp theo. Giữ nguyên phần ngoài phạm vi. Cuối phiên cập nhật bàn giao và tóm tắt việc đã làm, kiểm tra thực tế, điểm còn vướng và một bước tiếp theo.
