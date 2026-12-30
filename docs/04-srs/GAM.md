# GAM · Reaction Time và trò chuyện trong phòng

Bản rà soát 15/12/2026 · P1 · BRS-009 · UI-07, UI-13 · [BP-10](../03-flows/BP-10.md)

MVP web có một trò chơi. Thành viên chờ tín hiệu rồi phản ứng càng nhanh càng tốt. Trung bình của 5 lượt hợp lệ thấp hơn xếp trên. Thành viên có thể nhắn tin khi chờ. Không cần chơi để hoàn thành mua hàng.

## Phạm vi và quyết định

- **Định hướng** · Mỗi ván có 5 lượt hợp lệ tính bằng mili giây. Có nút về phòng ở mọi bước. Chỉ báo đang nhập chỉ hiện trong đúng phòng. Không gửi bản nháp.
- **Đề xuất để rà soát** · Cho chơi và chat khi OPEN hoặc LOCKED. Mỗi người được xếp hạng theo ván có trung bình thấp nhất tại phòng đó. Hai người bằng nhau cùng hạng, ví dụ 1, 1, 3. Chưa mở bảng xếp hạng chung.
- **Truy vết** · [Thay đổi HLR](../02-HLR/GAM-review.md) giải thích các mã có nội dung mới. GAM-006 là mã công việc mở rộng của FR-GAM-001 và FR-GAM-005. Chưa cấp mã FR mới.

## Ca sử dụng

| Mã | Hành động | Kết quả |
| --- | --- | --- |
| UC-GAM-001 | Chọn bắt đầu, chờ tín hiệu và phản ứng | Hiện tiến độ đến 5/5. Làm lại lượt lỗi giữ mã ván. Chơi ván khác dùng mã mới. |
| UC-GAM-002 | Xem hạng và quay về phòng | Hiện thành tích trong phòng. Nếu lỗi vẫn có thể tiếp tục đặt đơn. |

## FR-GAM-001 — Quyền vào phòng (P1)

Cho thành viên mở Reaction Time, xem hạng và dùng chat trong phòng của mình trên web.

- **FR-GAM-001-A** — Thành viên đang ở đúng phòng mở được trò chơi và chat trên trình duyệt máy tính hoặc điện thoại khi tính năng bật.
- **FR-GAM-001-B** — Guest, người ngoài hoặc người đã rời không thể chơi, xem hạng, đọc tin hay nhận trạng thái đang nhập của phòng.

Đối chiếu GAM-HL-001, BR-GAM-001 và BP-10.

## FR-GAM-002 — Tín hiệu và bấm sớm (P1)

Mỗi lượt chờ ngẫu nhiên độc lập 2–5 giây. Chỉ nhận phản ứng đầu tiên sau tín hiệu.

- **FR-GAM-002-A** — Màn đỏ chờ chuyển sang xanh với chữ CLICK NOW, không đếm ngược hoặc âm báo trước. Nhấp, chạm hoặc phím cách tại vùng chơi chỉ tính một lần. Phím giữ và sự kiện chat không tính.
- **FR-GAM-002-B** — Bấm sớm, mất tiêu điểm hoặc đổi tab ở lượt 3 giữ tiến độ 2/5. Làm lại lượt 3 với khoảng chờ mới trong cùng ván.

Đối chiếu GAM-HL-002, BR-GAM-002 và BP-10.

## FR-GAM-003 — Ghi kết quả (P1)

Đo trên trình duyệt, kiểm tra bất thường và ghi một kết quả cho mỗi ván đủ 5 lượt hợp lệ.

- **FR-GAM-003-A** — Hiện xanh tại 2.000 ms và bấm tại 2.215 ms cho 215 ms, loại thời gian chờ và mạng. Dãy 200, 210, 215, 220, 220 ms cho trung bình 213 ms.
- **FR-GAM-003-B** — Thiếu hoặc thừa lượt, số đo không dương hay sai chủ ván đều bị từ chối. Gửi lại cùng mã và 5 số đo trả kết quả cũ. Đổi dữ liệu sau khi chốt bị từ chối.

Đối chiếu GAM-HL-003, BR-GAM-002 và BP-10.

## FR-GAM-004 — Xếp hạng theo phòng (P1)

Xếp hạng trong từng phòng theo trung bình cộng 5 lượt hợp lệ, từ thấp đến cao.

- **FR-GAM-004-A** — Ván trung bình 213 ms xếp trên ván 247 ms dù ván sau có một lượt 180 ms. Phân biệt 213,0 và 213,2 ms khi xếp hạng.
- **FR-GAM-004-B** — Ván bỏ dở, ván chưa xác nhận và kết quả của phòng khác không tham gia xếp hạng phòng hiện tại.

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
