# Reaction Time • Đề xuất cho người phụ trách API

Áp dụng cho API-GAM-054, 055 và 056 ở ab39c9e. Chỉ gọi trong LAB bằng i4i_api trên kết nối sạch bật autocommit. Bind token 32 byte lấy từ phiên đã xác thực và roomId. Mỗi resolver chọn cố định một thao tác. Đọc hết các tập kết quả CALL, không ghi token vào log.

```sql
CALL gear_game_lab.play(?, ?, 'START', NULL, NULL, NULL, NULL);
CALL gear_game_lab.play(?, ?, 'FINISH', ?, ?, NULL, NULL);
CALL gear_game_lab.play(?, ?, 'BOARD', NULL, NULL, ?, ?);
```

## startGame

Kiểm tra room.play và tư cách thành viên. Chỉ chơi trong phòng OPEN hoặc LOCKED. STARTED/gameId/5 cấp mã 32 ký tự hex viết hoa. Đề xuất thời hạn 5 phút và một ván đang hoạt động cho từng cặp phòng và người chơi. ACTIVE khi mở trùng. Cần quyết định cách khôi phục khi mất phản hồi START và dọn bản ghi hết hạn trước triển khai.

## finishGame

Bind gameId và mảng JSON gồm đúng 5 số nguyên dương theo thứ tự, tối đa 2147483647 mỗi lượt theo miền Int GraphQL. Sai người hoặc phòng trả DENIED. Ván hết hạn chưa hoàn thành trả EXPIRED. SAVED/id và REPLAY/id cùng trỏ đến một kết quả. Cùng mã nhưng đảo thứ tự số đo trả REQUEST_CONFLICT. Khi ghi audit lỗi, kết quả và lượt thử cùng rollback. Cần bổ sung đường đọc có quyền cho GameResultPayload đầy đủ.

SQL chỉ xác nhận dữ liệu đã gửi. Chưa chứng minh người chơi phản ứng thật hay bấm sớm. Cần kiểm thử client và API cho tín hiệu ngẫu nhiên 2–5 giây, xử lý bấm sớm, mất kết nối và chống gửi điểm giả. Thủ tục cũ gear_write.finish_round vẫn có trong baseline. Không dùng đường cũ để bỏ qua START. Rà soát quyền s_play_api trước khi phát hành.

## leaderboard

Người xem phải còn trong phòng. Tập đầu trả BOARD và số người có kết quả hợp lệ. Tập sau trả place_no, player_id, average_ms, id kết quả và finished_at. Lấy ván tốt nhất mỗi người, ưu tiên ván hoàn thành trước nếu bằng điểm, sau đó theo ID. Xếp RANK theo tổng thời gian tăng dần. Đồng điểm xếp 1, 1, 3. Dùng player_id để ổn định thứ tự hiển thị. Trang bắt đầu từ 1, cỡ 9 hoặc 12. Tính PageInfo từ tổng và tham số.

Theo thủ tục tham chiếu, bảng xét lịch sử của tất cả người từng chơi trong phòng. Cần thống nhất có ẩn người đã rời hay không. SDL GameResult chưa có trường thứ hạng, cần duyệt nếu muốn hiển thị hạng xuyên trang. Resolver còn phải ánh xạ AccountSummary, giới hạn dữ liệu cá nhân và thử phân trang khi có điểm mới.

Bảng rounds là phụ trợ tạm, chưa có migration, lịch dọn hoặc kiểm thử phục hồi. Không đưa thẳng lên Dev.
