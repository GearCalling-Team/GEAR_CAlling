# GEAR_CAlling · Kế hoạch tuần và ngày

**Tuần 51 · 14–20/12/2026** · Kế hoạch đề xuất cho nhóm 2 người. Chưa phân công.
**Hôm nay · 18/12/2026** · Tiếp tục [DB-17](DB-17.md) và [SHOP-03](SHOP-03.md). [Kết quả kiểm tra MySQL](../database/docs/DATABASE_STATUS.md) đã cập nhật đến 17.8.1.

## Đầu tuần

- [ ] Chốt mục tiêu tuần và người làm, người rà soát cho từng mã. Điền tên trước khi bắt đầu.
- [x] Xác nhận phiên bản tài liệu 06 trên nhánh làm việc. Ghi phụ thuộc còn thiếu vào bàn giao của mã liên quan.

**Mục tiêu tuần** · Chốt các mốc kiểm tra MySQL, chuẩn bị từ điển CAT-02 và ghi chênh lệch với Master v0.6.

| Mã | Kết quả cần bàn giao | Người làm / rà soát | Trạng thái |
| --- | --- | --- | --- |
| PCB-002 | SRS và trace.csv nêu đúng cả hai trường hợp lắp 3 thanh RAM | — / — | Đã merge PR #4 · 36491c0 |
| ROM-008 | Xác định quyền chuyển chủ, phê duyệt chủ phụ và giới hạn 2 chủ. Liệt kê ảnh hưởng đến ERD | — / — | Đã merge PR #5 · 5e21bdb |
| GAM-006 | Reaction Time, hạng theo ms, chat phòng và chỉ báo đang nhập | — / — | Đã merge PR #6 · d3b0edf |
| SYNC-01-09 | 7 thay đổi HLR, màn hình, GraphQL và ma trận truy vết | — / — | PR #7 đã merge · f318a4b, còn đối chiếu Master v0.6 |
| [DB-17](DB-17.md) | EER, CHECK và SP01 | — / — | Đạt 17.8.1 |
| [SHOP-03](SHOP-03.md) | Từ điển CAT-02 cho 12 nhóm | — / — | 17.8.2 · Chờ duyệt |
| [OPS-005](OPS-005.md) | Ma trận quyền nhập kho và chống trùng | — / — | 17.8.3 · Chờ quyết định phiên bản |

## Hôm nay · DB-17

- [x] Đối chiếu EER v0.7 có 7 sơ đồ, 42 bảng, 18 view và 1 thủ tục.
- [x] Kiểm kê 66 CHECK trên 31 bảng và đối chiếu SP01 bằng hai tài khoản trên cùng máy chủ.
- [ ] 17.8.2 · Lập bảng trường CPU, bo mạch và RAM. Mỗi trường có kiểu, đơn vị và cách xử lý khi thiếu.
- [ ] 17.8.3 · Xác định quyền nhập và quyền đọc kho riêng, xử lý gửi lại cùng dòng chứng từ.
- [ ] 17.9 · Rà tám đề xuất trigger theo [lộ trình SQL](../database/docs/SQL_ROADMAP.md).

## Theo dõi · SYNC-01-09

- [x] Ghi nhận PR #6, kiểm tra 69 mã HLR và 138 tiêu chí.
- [x] Cập nhật luật 5 lượt, lời mời trực tiếp, gói máy và phản hồi khi chọn món.
- [x] Lập bảng màn hình, GraphQL và RTM dự thảo. Tách 20 kỳ vọng khác Excel.
- [ ] Duyệt cách xếp hạng, quyền chủ phụ, chat và hợp đồng mời trực tiếp.
- [x] Đã tích hợp bản rà 01–09 qua PR #7 tại `f318a4b`.
- [ ] Sau khi duyệt, cập nhật bản phát hành và lên kế hoạch DDL riêng.

## Cuối tuần

- [ ] Đối chiếu từng kết quả với tiêu chí hoàn thành và bằng chứng. Phân biệt việc đã soạn, đã rà soát và đã merge.
- [ ] Chuyển việc dở sang tuần mới kèm lý do, người xử lý và bước tiếp theo. Bỏ việc đã xong khỏi bảng sau khi lưu lịch sử bằng Git.

## Dùng lại cho phiên sau

Ngày mới, đổi ngày và mã ở đầu tệp, thay phần “Hôm nay” theo việc đã chọn rồi bỏ dấu tích của phần này. Nếu hai người làm song song, mỗi người giữ một mục “Hôm nay” riêng theo mã. Tuần mới, đổi mục tiêu, bảng và đặt lại các ô tuần.

Với mã mới, sao chép `handoff/TEMPLATE.md` thành `handoff/<MÃ>.md` nếu chưa có. Mỗi mã dùng một bản bàn giao hiện hành. Ghi chi tiết ở đó để bảng tuần luôn ngắn.

**Lời nhắn cho AI** · Thay mã khi đổi việc.

> Tiếp tục DB-17, bước 17.8.2. Đọc AGENTS.md, HANDOFF.md, mục hôm nay trong handoff/CHECKLIST.md cùng handoff/DB-17.md và handoff/SHOP-03.md. Chỉ mở phần đặc tả và tệp liên quan đến bước tiếp theo. Giữ nguyên phần ngoài phạm vi. Cuối phiên cập nhật bàn giao và tóm tắt việc đã làm, kiểm tra thực tế, điểm còn vướng và một bước tiếp theo.
