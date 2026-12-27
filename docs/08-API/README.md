# 08 · GraphQL và sự kiện phòng

**Rà soát 27/12/2026** · [Bảng 60 thao tác và đối chiếu SQL](../../handoff/API-SQL.csv) · [Sáu ví dụ, khoảng trống và quyết định cần duyệt](../../handoff/API-INTEGRATION.md). Host trực tiếp bổ nhiệm và thu hồi Co-host theo [quyết định mới](../../handoff/ROM-008.md). Phần mở rộng cũ chưa đồng bộ. SDL giữ nguyên.

Dự thảo từ GraphQL Handoff v0.1. [Schema chính](schema.graphql) có [60 thao tác](operations.csv). [Phần mở rộng](review-extension.graphql) chỉ để rà soát, không tính vào 60 thao tác. Tất cả đều chưa triển khai. Đổi các trường trò chơi là thay đổi không tương thích với máy khách lật thẻ cũ.

## Reaction Time

| API | Đầu vào | Đầu ra và điều kiện |
| --- | --- | --- |
| API-GAM-055 startGame | roomId | Kiểm tra thành viên và cờ bật P1. Cấp gameId gắn người chơi và phòng, requiredAttempts bằng 5. Không trả bộ thẻ, seed hoặc thời điểm xanh. |
| API-GAM-056 finishGame | roomId, gameId, attemptsMs | Đúng 5 số nguyên dương theo thứ tự. Máy chủ kiểm tra quyền, vòng đời và bất thường, tính averageMs, ghi một lần. |
| API-GAM-054 leaderboard | roomId, page | Chỉ người còn trong phòng. Trả ván FINISHED theo averageMs tăng dần, không lộ dãy số đo của người khác. |

```graphql
mutation RecordReaction($input: FinishGameInput!) {
  finishGame(input: $input) {
    result { id averageMs finishedAt }
    errors { code messageKey }
  }
}
```

Ví dụ biến giả với mã phòng và ván do máy chủ cấp

```json
{"input":{"roomId":"room-example","gameId":"round-example","attemptsMs":[200,210,215,220,220]}}
```

Kết quả dự kiến 213 ms. Tên `gameId` đại diện cho mã ván duy nhất `round_key`. Trả `INVALID_INPUT` nếu số lượng hoặc giá trị sai. Khi mất phản hồi, gửi lại cùng mã và cùng dãy để nhận kết quả đã lưu. Dãy khác sau khi chốt trả `CONFLICT`. Không cho phép ghi kết quả của người khác. Kiểu Float dùng cho truyền giá trị trung bình. Tính và sắp xếp dựa trên tổng chính xác của 5 lượt.

Cần duyệt cách lấy ván tốt nhất, đồng hạng, số thứ hạng khi phân trang, hạn ván và cách kết thúc ván bỏ dở. Chưa có thao tác bỏ ván riêng. [GAM-001](../../specs/GAM-001.md) ghi quy tắc đo và giới hạn xác minh từ trình duyệt.

## Ranh giới cần duyệt

- **Lời mời** · API-ROM-028 đến 030 dùng QR/link. Đề xuất sendDirectInvite do chủ chính gửi, myDirectInvites chỉ trả cho người nhận, answerDirectInvite kiểm tra lại đúng người và phòng mở. Khi nhận lời, ghi thành viên và phản hồi trong cùng giao dịch. Kiểm tra hết hạn hoặc thu hồi trước khi ghi. Phản hồi lặp không thêm thành viên lần hai. Cần duyệt việc dùng chung revokeInvite. [BP-04](../03-flows/BP-04.md) quy định hai mốc 15 giây và 5 phút.
- **Vai trò** · transferHost, nominateCoHost và decideCoHost cần kiểm tra phiên bản phòng, tư cách thành viên và quyền [ROM-008](../../specs/ROM-008.md). Chỉ Admin duyệt thêm tối đa một chủ phụ. Không đổi thứ tự chia.
- **Chat** · [WebSocket](../06-SDS-SDD/chat-events.md) riêng, kiểm tra thành viên khi nối lại và lấy bù. Quyền đọc lịch sử, hạn lưu và tần suất còn mở. Không truyền bản nháp.
- **RAM và Food** · checkBuild kiểm tra số thanh và chuẩn DDR. setFoodLine trả trạng thái giỏ. Mặc định âm thanh tắt là hành vi web.
