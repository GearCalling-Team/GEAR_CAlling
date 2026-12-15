# GAM · Reaction Time và trò chuyện trong phòng

Bản rà soát 15/12/2026 · P1 · BRS-009 · UI-07, UI-13 · [BP-10](../03-flows/BP-10.md)

MVP web có một trò chơi. Thành viên chờ tín hiệu rồi phản ứng càng nhanh càng tốt. Thời gian hợp lệ thấp hơn xếp trên. Thành viên có thể nhắn tin khi chờ. Không cần chơi để hoàn thành mua hàng.

## Phạm vi và quyết định

- **Định hướng** · Thời gian tính bằng mili giây. Chỉ báo đang nhập chỉ hiện trong đúng phòng. Không gửi bản nháp.
- **Đề xuất để rà soát** · Cho chơi và chat khi OPEN hoặc LOCKED. Mỗi người được xếp hạng theo lần tốt nhất tại phòng đó. Hai người bằng nhau cùng hạng, ví dụ 1, 1, 3. Chưa mở bảng xếp hạng chung.
- **Truy vết** · [Thay đổi HLR](../02-HLR/GAM-review.md) giải thích các mã có nội dung mới. GAM-006 là mã công việc mở rộng của FR-GAM-001 và FR-GAM-005. Chưa cấp mã FR mới.

## Ca sử dụng

| Mã | Hành động | Kết quả |
| --- | --- | --- |
| UC-GAM-001 | Chọn bắt đầu, chờ tín hiệu và phản ứng | Hiện thời gian hoặc thông báo bấm sớm. Chơi lại dùng mã ván mới. |
| UC-GAM-002 | Xem hạng và quay về phòng | Hiện thành tích trong phòng. Nếu lỗi vẫn có thể tiếp tục đặt đơn. |

## FR-GAM-001 — Quyền vào phòng (P1)

Cho thành viên mở Reaction Time, xem hạng và dùng chat trong phòng của mình trên web.

- **FR-GAM-001-A** — Thành viên đang ở đúng phòng mở được trò chơi và chat trên trình duyệt máy tính hoặc điện thoại khi tính năng bật.
- **FR-GAM-001-B** — Guest, người ngoài hoặc người đã rời không thể chơi, xem hạng, đọc tin hay nhận trạng thái đang nhập của phòng.

Đối chiếu GAM-HL-001, BR-GAM-001 và BP-10.

## FR-GAM-002 — Tín hiệu và bấm sớm (P1)

Sau khoảng chờ ngẫu nhiên, hiển thị tín hiệu và đo lần phản ứng đầu tiên.

- **FR-GAM-002-A** — Khi hiện “Bấm ngay”, nhận một lần nhấp, chạm hoặc nhấn phím cách ở vùng chơi. Phím giữ lặp và lần chạm sau không tạo kết quả thứ hai.
- **FR-GAM-002-B** — Bấm vùng chơi trước tín hiệu hiện “Quá sớm”. Ván kết thúc, không ghi kết quả và phải bắt đầu ván mới.

Đối chiếu GAM-HL-002, BR-GAM-002 và BP-10.

## FR-GAM-003 — Ghi kết quả (P1)

Ghi đúng một thời gian phản ứng hợp lệ tính bằng ms cho mỗi mã ván.

- **FR-GAM-003-A** — Tín hiệu hiện tại mốc 2.000 ms và người chơi bấm tại mốc 2.215 ms trên cùng đồng hồ. Kết quả là 215 ms, bỏ qua thời gian chờ và truyền mạng.
- **FR-GAM-003-B** — Ván dở không vào bảng. Gửi lại cùng mã và kết quả trả bản đã lưu. Đổi giá trị trên mã đã chốt bị từ chối, không ghi đè.

Đối chiếu GAM-HL-003, BR-GAM-002 và BP-10.

## FR-GAM-004 — Xếp hạng theo phòng (P1)

Xếp hạng theo thời gian phản ứng hợp lệ tăng dần trong từng phòng.

- **FR-GAM-004-A** — Trong cùng phòng, 185 ms đứng trên 215 ms. Theo đề xuất, mỗi người có một dòng với thời gian tốt nhất và kết quả bằng nhau đồng hạng.
- **FR-GAM-004-B** — Cùng tài khoản đạt 170 ms ở phòng khác không thay đổi kết quả 185 ms tại phòng hiện tại. Không trộn kết quả giữa hai phòng.

Đối chiếu GAM-HL-004, BR-GAM-003 và BP-10.

## FR-GAM-005 — Phục hồi và quay về phòng (P1)

Cho phép trở về phòng khi ván kết thúc hoặc gặp lỗi. Tách game và chat khỏi đơn hàng.

- **FR-GAM-005-A** — Rời ván hoặc lỗi lưu vẫn quay lại phòng được. Khi chat nối lại, chỉ lấy bù tin đủ quyền, không gửi bản nháp hoặc hiện trùng tin đã lưu.
- **FR-GAM-005-B** — Lỗi chơi, xếp hạng hoặc chat không đổi giỏ, hạn mức, phí hay tồn kho, không cấp ưu đãi và không chặn đặt đơn.

Đối chiếu GAM-HL-005, BR-GAM-004 và BP-10.

## GAM-006 · Chat và chỉ báo đang nhập

| Tình huống | Kết quả cần quan sát | Liên kết |
| --- | --- | --- |
| Hai người đang gõ, một người gửi | Người xem thấy tên người đang gõ. Người gửi biến mất khỏi chỉ báo ngay. Người còn lại tắt sau 3 giây ngừng gõ. | FR-GAM-001-A |
| Thiết bị mất kết nối | Nếu thiếu tín hiệu dừng, chỉ báo hết hạn trong 5 giây từ lần làm mới cuối. Nối lại không phát lại trạng thái cũ. | FR-GAM-005-A |
| Phản hồi xác nhận bị mất | Thử gửi lại cùng mã chỉ hiện một tin. Không tự phát bản nháp. | FR-GAM-005-A |
| Thành viên rời phòng hoặc phiên hết hạn | Ngừng nhận tin và chỉ báo, từ chối gửi và lấy bù. Đổi chủ không làm mất quyền của người vẫn là thành viên. | FR-GAM-001-B |
| Người chơi bấm Gửi hoặc Enter trong chat | Gửi tin theo luật chat. Không kích hoạt vùng chơi hoặc tạo kết quả. | FR-GAM-002-A |

Xem [quy tắc đo và tính hạng](../../specs/GAM-001.md), [chat](../../specs/GAM-006.md), [sự kiện](../06-SDS-SDD/chat-events.md) và [dữ liệu dự kiến](../05-erd/GAM-006.md). Các kỳ vọng trên chưa được chạy trên ứng dụng.
