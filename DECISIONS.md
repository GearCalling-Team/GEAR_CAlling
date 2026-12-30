# Quyết định của nhóm

## 28/12/2026 · Điều kiện bàn giao SQL và Docker

Áp dụng [12 nhóm điều kiện](handoff/DB-3309.md) thay tiêu chí chung trên 90% ca migration ngày 27/12. Sáu nhóm yêu cầu 100%, sáu nhóm yêu cầu trên 90%. Xét riêng từng nhóm, mọi mục bắt buộc phải đạt, lỗi nghiêm trọng còn mở chặn bàn giao. Ưu tiên hoàn thiện SQL và Docker trước khi chuyển sang API. Mỗi lần chuyển Dev phải được phê duyệt riêng.

## Quy tắc áp dụng khi đối chiếu ngày 27/12/2026

- **R01** · Theo lựa chọn của chủ dự án và [FR-ROM-008](handoff/ROM-008.md), khi phòng OPEN, Host trực tiếp chỉ định hoặc thu hồi tối đa một Co-host khác mình. Không cần Admin duyệt. Chuyển Host cho thành viên hợp lệ, giữ đúng một Host và thứ tự tham gia. Không tự kế nhiệm. Phần Admin duyệt ở mốc 15/12 đã được thay thế.
- **GAM** · Theo [GAM-001](handoff/GAM-001.md), lấy kết quả tốt nhất mỗi người trong phòng, cùng điểm cùng hạng. [Chat và typing](handoff/GAM-006.md), chơi solo và cộng đồng cấu hình đã hoãn. Không triển khai theo mô tả chat cũ.
- **Dev và FE** · [Dev 3309](handoff/DB-3309.md) là đích dự kiến sau khi duyệt. Mốc 17.11E R1 đã được tiếp nối trên LAB, xem [DB-17](handoff/DB-17.md). [Claude](CLAUDE.md) phụ trách frontend và ghép nối API trong phạm vi được giao. Ghi câu hỏi hợp đồng vào [API-08](handoff/API-08.md).

Các mốc bên dưới ghi lịch sử. Tài liệu chi tiết cũ còn chờ đồng bộ theo [SYNC-01-09](handoff/SYNC-01-09.md).

## Mốc ngày 15/12/2026

- Git · main là nhánh ổn định, develop tích hợp chung. Sáu nhánh feature ban đầu, docs/specification và test/automation đã được tạo. Hai người làm theo từng nhiệm vụ và rà soát thay đổi trước khi tích hợp.
- Phạm vi · BRS và HLR v0.1 giữ nguyên cho việc truy vết. Ước lượng một người trong BRS cũ cần được cập nhật khi lập kế hoạch cho hai người. Không tự nhân đôi công suất.
- Quyền · Áp dụng [ma trận SRS v0.2](docs/04-srs/ACCESS.md) và [phạm vi Admin](docs/04-srs/ADMIN.md) cho các khác biệt về Guest, Member và Admin giữa các tài liệu.
- GAM-OPEN · Đã có nhánh Gaming. SRS v0.2 và game_results hiện yêu cầu phòng. Giao diện v0.7 có khu Gaming riêng. Cần ghi nhận quyết định cụ thể về chơi solo, lưu lịch sử và quyền của Guest trước khi đổi khóa phòng. Đề xuất tách điểm phòng khỏi chơi thử cá nhân.

## Cập nhật theo SDS/SDD v0.2.1

- RAM · Đếm số thanh thực tế. Bo 4 khe nhận được 1 thanh hoặc 1 bộ 2 thanh kèm 1 thanh lẻ đúng chuẩn. Gợi ý hiệu suất dựa vào tổng GB, không chặn mua chỉ vì 8 GB. Ngưỡng mặc định 16 GB là phương án đề xuất.
- R01 · Đã chốt khả năng chuyển chủ. Phòng luôn có một chủ chính. Thêm tối đa một chủ phụ khi Admin cho phép. Quyền chi tiết và thời điểm chuyển theo [đề xuất ROM-008](specs/ROM-008.md).
- GAM · Chat văn bản theo thời gian thực và chỉ báo đang nhập theo phòng. Xem [GAM-006](specs/GAM-006.md). Điều này không thay đổi GAM-OPEN về chơi solo.

### GAM · Phạm vi rà soát ngày 15/12/2026

- **D-03 theo BRS và HLR v0.3** · Một trò Reaction Time, chờ độc lập 2–5 giây trước mỗi tín hiệu. Hủy riêng lượt bấm sớm hoặc mất tiêu điểm. Xếp theo trung bình 5 lượt hợp lệ tăng dần trong phòng. Lý do cập nhật PR #6 là để một lần bấm riêng lẻ không quyết định cả ván.
- **Truy vết** · [Đối chiếu BRS và HLR v0.3](docs/02-HLR/GAM-review.md) ghi thay đổi về luật chơi. Giữ FR-GAM-001 đến 005, phân bổ nội dung chat vào quyền truy cập và phục hồi. GAM-006 là mã công việc. Các tài liệu đã phát hành cần được duyệt lại.
- **Đề xuất chưa chốt** · Chọn ván có trung bình thấp nhất của mỗi người trong phòng, bằng nhau cùng hạng. Cần duyệt giới hạn gửi, quyền đọc và hạn lưu tin. Xem [bàn giao GAM-006](handoff/GAM-006.md).
- **NFR-02** · Đồng bộ ngưỡng của SRS Word v0.2.1. Với phòng 5 người, mạng ổn định, ít nhất 19/20 thao tác hợp lệ trong ≤ 3 giây từ nhấn gửi đến hiển thị đúng ở thiết bị nhận. Nếu sau 60 giây chưa đồng bộ thì báo quá hạn. Thời gian phản xạ, tuổi thọ tín hiệu gõ và độ trễ giữa hai thiết bị được đo riêng.

### R01 · Phạm vi rà soát ngày 15/12/2026

Theo Q02, dùng thứ tự tham gia để chia đồng dư vì chuyển quyền không thêm người hoặc thay đổi chi phí. Cách hiểu này giải quyết cụm “chủ phòng đầu tiên” trong BRS cũ. Người tạo và chủ chính hiện tại có thể khác nhau.

[ROM-008](specs/ROM-008.md) bổ sung chi tiết vào FR-ROM-004, FR-ROM-005 và FR-BUD-005 để giữ mã truy vết. Các quyền phụ và trình tự xử lý là dự thảo. Phần [ảnh hưởng dữ liệu](docs/05-erd/ROM-008.md) chưa phải migration.

## Quyết định từ SRS v0.2

R01 đã cập nhật một phần ở trên. Các mục khác vẫn chờ duyệt. Q là phương án từ BRS, R là câu hỏi phát hiện ở 03 kèm hướng đề xuất tại 04. UX-01 là đề xuất về trải nghiệm khách.

### Danh sách mở

| Mã | Nội dung | Ảnh hưởng |
| --- | --- | --- |
| Q01 | Đăng nhập trước khi vào phòng, tính cả chủ và không tính trùng. | IAM, ROM, BUD |
| Q02 | Bằng trần được chốt. Chia phần dư theo thứ tự tham gia. Người tạo vào đầu tiên. Chuyển chủ giữ nguyên thứ tự. | BUD, ORD |
| Q03 | Gói mẫu tính theo buổi, không giữ máy. Thanh toán chỉ mô phỏng. | ROM, ORD, OPS |
| Q04 | Người đặt hủy lúc chờ. Nhân viên được hủy đến hết bước chuẩn bị nếu ghi lý do. | OPS |
| Q05 | Phí cố định ở P0. Dự toán xăng dùng nội bộ. Cần chốt mức mẫu và môi trường đo. | DEL, NFR |
| R01 | Đã chốt chuyển chủ và giới hạn một chủ chính cùng tối đa một chủ phụ do Admin duyệt. Còn mở phạm vi quyền phụ, trạng thái cho phép, xử lý khi chủ ở một mình và trường hợp Admin có liên quan đến đề cử. | ROM, BUD, IAM |
| R02 | Giá đổi khi đã khóa. Đề xuất chủ mở lại, xem chênh lệch, khóa và duyệt phiên bản mới. | ROM, BUD, ORD |
| R03 | Cần chốt thời hạn giữ kết quả theo khóa. Khi đang xử lý, đề xuất cho tra lại và chặn lần ghi mới. | ORD |
| R04 | Mô phỏng thành công nhưng lỗi ghi. Đề xuất thông báo chưa tạo đơn, kiểm tra kết quả cũ trước khi cho thử mới. | ORD, OPS |
| UX-01 | Sau đăng nhập, đề xuất giữ biến thể, tải giá và tồn mới, chờ xác nhận trước khi thêm giỏ. | IAM, CAT |
| R05 | Địa chỉ cá nhân và địa chỉ đơn đã đặt. Chốt quy tắc áp dụng ngay, phạm vi sửa sau đặt và khả năng tự duyệt ở trang 23. | IAM, DEL, OPS |

Khi duyệt, ghi lựa chọn, lý do, người quyết định, ngày, phiên bản và FR cần cập nhật. Cần xác định thêm thời hạn phiên, hạn mời, chuẩn số điện thoại và làm tròn phí. Đăng nhập Google và Facebook chưa có HLR riêng.

## Đối chiếu tài liệu 01–09 · 15/12/2026

Theo [BRS và HLR v0.3](docs/01-BRS/versions.md), dùng âm thanh tắt mặc định cho Food, tách popup 15 giây khỏi hạn mời trực tiếp 5 phút và giữ gói máy mô phỏng theo buổi. Các bản nháp 07–09 dùng để rà soát. Gói MySQL BE v0.3 là phương án riêng, chưa thay DDL trong Git.

## Đối chiếu 22/12/2026 · Giá và môi trường

- **Giá nguồn** · PC_Picker lưu USD, gồm cả phần lẻ. Giữ nguyên bản gốc. Không chép số USD vào trường VND hoặc tự đặt tỷ giá.
- **Giá thử** · [17.9.4O](database/docs/reviews/17.9.4O_LAB.md) dùng giá VND nguyên dương do Admin duyệt. Đây là quy ước của LAB, chưa phê duyệt nhập danh mục thật.
- **Giao diện để sau SQL** · Yêu cầu hiển thị giá bán và giao dịch theo VI/VND, EN/USD. Chuyển ngôn ngữ không tự đổi số tiền ghi trên đơn. Nguồn tỷ giá, thời điểm, làm tròn và hỗ trợ thanh toán nhiều loại tiền còn mở.
- **Dev HOLD** · Chưa triển khai bản 43 bảng hoặc R55. Phải đối chiếu thao tác ghi của backend và kế hoạch phục hồi trước khi đề xuất thay đổi Dev. Kết quả LAB không thay thế kiểm thử ứng dụng.
