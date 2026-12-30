# BRS-009 · Reaction Time trong phòng

BRS và HLR Word v0.3, D-03 · P1 · [BP-10](../03-flows/BP-10.md) · [SRS](../04-srs/GAM.md)

| HLR | Quy tắc | Kết quả cần kiểm tra |
| --- | --- | --- |
| GAM-HL-001 | BR-GAM-001 | Chỉ thành viên phòng được mở trò chơi và xem hạng của phòng đó. |
| GAM-HL-002 | BR-GAM-002 | Mỗi lượt chờ độc lập 2–5 giây. Bấm sớm, mất tiêu điểm hoặc đổi tab chỉ hủy lượt hiện tại. |
| GAM-HL-003 | BR-GAM-002 | Trình duyệt đo 5 phản ứng từ lúc hiện xanh. Máy chủ kiểm tra và lưu tối đa một kết quả cho mỗi ván. |
| GAM-HL-004 | BR-GAM-003 | Xếp theo trung bình 5 lượt tăng dần trong phòng. Ván dở không có hạng. |
| GAM-HL-005 | BR-GAM-004 | Luôn có đường về phòng. Lỗi điểm không đổi tiền, giỏ, hạn mức hay ưu đãi. |

UC-GAM-001 kết thúc khi đủ 5 lượt hợp lệ. UC-GAM-002 hiển thị hạng đã xác nhận. Bản v0.3 thay luật thẻ cũ và cách ghi một lần bấm thành một ván ở PR #6.

[Chat và trạng thái đang nhập](../../specs/GAM-006.md) là yêu cầu bổ sung của dự án gắn với FR-GAM-001 và 005. Chưa cấp FR riêng. Chơi solo, lịch sử cá nhân và cách xử lý hòa chờ duyệt.
