# GAM · Đề xuất cập nhật BRS và HLR

15/12/2026 · Web trước, P1 · BRS-009 · [BP-10](../03-flows/BP-10.md)

Trong MVP, nhóm dự kiến cung cấp một trò chơi Reaction Time cho thành viên phòng. Người chơi phản ứng sau tín hiệu, so thời gian bằng mili giây và trò chuyện với nhau. Ván chơi không phát sinh giao dịch. Bán game hoặc key nằm ngoài phạm vi.

## Đối chiếu với bản phát hành trước

BRS và HLR v0.2 dạng Word vẫn dùng luật lật thẻ. Các PDF 01–02 và cột yêu cầu gốc của [coverage.csv](../03-flows/coverage.csv) giữ nguyên. Bảng này ghi nội dung đề xuất dùng ở lần cập nhật tiếp theo. Các mã cũ được giữ để đối chiếu thay đổi.

| Mã | Nội dung đề xuất | Nơi đối chiếu |
| --- | --- | --- |
| BR-GAM-001 | Thành viên chỉ xem hạng và tham gia chat trong phòng có quyền. | FR-GAM-001 |
| BR-GAM-002 | Mỗi ván hợp lệ có một kết quả. Bấm sớm hoặc bỏ ván không được xếp hạng. | FR-GAM-002, FR-GAM-003 |
| BR-GAM-003 | So thời gian phản ứng bằng ms theo thứ tự tăng dần. | FR-GAM-004 |
| BR-GAM-004 | Lỗi game và chat không được ảnh hưởng đơn hàng, chi phí hoặc khuyến mãi. | FR-GAM-005 |

## HLR cho bản web

- **GAM-HL-001** · Cho thành viên mở Reaction Time, xem hạng và dùng chat trong phòng của mình trên web.
- **GAM-HL-002** · Sau khoảng chờ ngẫu nhiên, hiển thị tín hiệu và đo lần phản ứng đầu tiên.
- **GAM-HL-003** · Ghi đúng một thời gian phản ứng hợp lệ tính bằng ms cho mỗi mã ván.
- **GAM-HL-004** · Xếp hạng theo thời gian phản ứng hợp lệ tăng dần trong từng phòng.
- **GAM-HL-005** · Cho phép trở về phòng khi ván kết thúc hoặc gặp lỗi. Tách game và chat khỏi đơn hàng.

**Phạm vi còn mở** · Chơi solo, quyền Guest ngoài phòng và lịch sử tài khoản chưa được chốt. GAM-006 là mã công việc về chat. Đề xuất tiếp tục dùng FR-GAM-001 và FR-GAM-005 cho phạm vi truy cập và phục hồi, chờ quyết định về mã FR riêng.
