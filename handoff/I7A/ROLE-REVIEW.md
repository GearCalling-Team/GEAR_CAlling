# Rà luồng theo quyền · 31/12/2026

Mục tiêu là tìm bước người dùng chưa thể hoàn tất. Giữ nguyên 60 trường gốc của [SDL](../../docs/08-API/schema.graphql) tại develop bfb7f4f. Đề xuất dưới đây chưa cấp quyền, chưa thay schema, chưa giao triển khai và chưa tính thêm API đạt.

## Cách đọc kết quả

[Bảng 100 FR và 181 AC](FR-API-REVIEW.csv) ghi số AC, màn hình và ánh xạ theo từng FR. Cột Git direct IDs mở rộng mã viết tắt trong [operations.csv](../../docs/08-API/operations.csv). Các cột tiếp theo lấy từ 04-SRS/FR_Matrix.csv và 08-API/FR_API.csv của Master 01–09 v0.7, nối theo FR. Tách danh sách theo dấu phẩy, loại tên trống và đếm tên phân biệt. Cùng tên chưa đảm bảo cùng kiểu, quyền hoặc hành vi.

- 68/100 FR có mã trực tiếp trong Git. Trong 32 FR còn lại có 5 P0 cần rà trước gồm IAM-007 xác minh Gmail, IAM-008 khôi phục mật khẩu, IAM-009 Google, IAM-011 liên kết tài khoản và ROM-008 quản lý chủ phòng. Các FR đã liên kết vẫn có thể thiếu bước. SOC-005 (P2) chưa có trường trong cả ánh xạ Master.
- 58 tên chung, 2 cặp cần so ngữ nghĩa startGame/finishGame với startReactionRound/finishReactionRound và 30 tên khác trong Master. Xác định một lần gọi tính theo ván hay lượt trước khi đổi tên. Không cộng cả hai cặp vào 60.
- Bốn đường HTTP đăng nhập Google và Facebook (start, callback) nằm riêng, Google P0 và Facebook P1. Không cộng sự kiện WebSocket vào số trường GraphQL. Không cộng dồn [bản mở rộng cũ](../../docs/08-API/review-extension.graphql) vì có đề xuất trùng chức năng.

## 30 tên cần xét theo luồng

| Vai trò và FR | Tên dự kiến trong Master | Xử lý đề xuất |
|---|---|---|
| Guest → Member · IAM-002/007/008 | verifyEmail, resendVerification, forgotPassword, resetPassword, changePassword | Tách thay đổi khi đã đăng nhập và khôi phục khi mất quyền truy cập. Kiểm liên kết dùng lại, hết hạn và sai chủ. |
| Member · IAM-003/011/012 | linkedAccounts, unlinkIdentity, logoutAllSessions | Yêu cầu xác thực lại khi gỡ liên kết. Tách thoát phiên hiện tại và toàn bộ thiết bị. Rà P1 cho thoát tất cả. |
| Member · ORD-007 | orderHistory | Ưu tiên thử order.history đã phân trang trước khi thêm API trùng. |
| Host và Co-host · ROM-008 | assignCoHost, revokeCoHost, transferHost | [Quy tắc mới](../ROM-008.md) cho Host bổ nhiệm trực tiếp khi OPEN. Loại bước Admin duyệt trong bản cũ. Bổ sung cách đọc Co-host trong Room. |
| Người mời và người nhận · ROM-002/003 | sendDirectInvite, roomInvites, pendingInvitations, acceptInvite, declineInvite | Tách lời mời đích danh khỏi QR/link. Chọn một hợp đồng trả lời, tránh triển khai song song answerDirectInvite và cặp accept/decline. |
| Người nhận · ROM-002/003 | myNotifications, unreadNotificationCount, markNotificationRead, markAllNotificationsRead | Cân nhắc trả số chưa đọc trong trang thông báo. Đọc thông báo không đồng nghĩa nhận lời. |
| Người trong phòng · ROM-006/007 | rentalPackages, setRentalLine | Gói dự toán theo buổi, không trừ kho bán lẻ. Rà thêm scheduledAt ở đầu ra Room. |
| Admin và Staff · IAM-005/031–036, OPS-005/032/034/037 | inventoryAccess, setInventoryGrant, receiveStock, returnStock, stockRequestStatus | [Quyền kho](../OPS-005.md) tách từng thao tác. setAccountRole không cấp quyền kho chi tiết. adjustStock chỉ có SKU, delta, lý do, không đủ thay phiếu nhập hoặc hoàn theo dòng bán. |
| Người chơi · GAM-003/004 | myGameHistory, myBestReaction | Rà khả năng dùng leaderboard cho điểm tốt nhất trong phòng. Lịch sử nhiều ván cần phân trang và đúng chủ. |

## Ca nghiệm thu theo vai trò

PASS chỉ áp dụng cho hai ca đã chạy với kho giả. Các ca còn lại là thiết kế để chạy khi có resolver và dữ liệu phù hợp. Luôn kiểm cả phản hồi và trạng thái sau yêu cầu bị từ chối.

| Mã | Bối cảnh và hành động | Kỳ vọng | Kết quả |
|---|---|---|---|
| R01 | Guest đọc product, me và myCart có bí danh trong cùng POST | Sản phẩm vẫn trả, me null, chỉ giỏ báo UNAUTHENTICATED đúng đường dẫn | PASS |
| R02 | Guest và Member B tự khai Admin, Staff, Host hoặc Co-host và gửi ID giỏ A | Guest bị chặn, B vẫn chỉ thấy vai trò Member và giỏ B | PASS |
| R03 | Member A xem giá rồi giá thay đổi trước setCartLine | Không ghi giá mới âm thầm. Rà D2 vì CartLineInput thiếu giá đã xem | NOT_RUN |
| R04 | A và B xem cùng mã đơn A trước và sau hủy | Chỉ A thấy giao hàng và lịch sử. A hủy khi PENDING, hoàn đúng một lần | NOT_RUN |
| R05 | Staff xử lý đơn PREPARING rồi thử hủy thiếu lý do và có lý do | Chặn thiếu lý do, lần hợp lệ ghi lịch sử. Member không được hủy ở trạng thái này | NOT_RUN |
| R06 | Admin cấp riêng inventory.receive cho Staff rồi thu hồi giữa phiên | Nhập được khi còn quyền, không tự cấp quyền hoặc xem giá vốn. Sau thu hồi không tạo phiếu | NOT_RUN |
| R07 | Admin ngoài phòng thử sửa ngân sách, khóa và checkout nhóm | Không có quyền Host ở cả ba bước, trạng thái phòng giữ nguyên | NOT_RUN |
| R08 | Host chuyển quyền cho Co-host, hai yêu cầu cùng phiên bản | Chỉ một lần thành công, bỏ vai trò phụ của chủ mới, chủ cũ mất quyền chốt, giữ giỏ và join_seq | NOT_RUN |
| R09 | Co-host mời trực tiếp rồi thử chốt thay Host | Mời được khi đủ điều kiện, không được chốt hoặc đổi ngân sách | NOT_RUN |
| R10 | Người nhận đóng popup sau 15 giây, mở lại trước và sau 5 phút | Trước hạn vẫn trả lời được, sau hạn bị chặn. QR/link 24 giờ kiểm riêng | NOT_RUN |
| R11 | Member sửa dòng người khác hoặc rời phòng OPEN | Không ghi chéo. Rời hợp lệ cập nhật dòng thuộc người rời và tính lại phần chia | NOT_RUN |
| R12 | Admin tạo món và Staff thử tự xuất bản SKU | Rà saveProduct/saveSku về loại FOOD, đơn vị, mô tả và giá. Staff không tự nhận quyền quản trị | NOT_RUN |

## Khi test phát hiện thiếu

Ghi FR/AC, vai trò hệ thống và vai trò trong đúng phòng, bước tái hiện, kết quả mong đợi và thực tế. Kiểm tra theo thứ tự sau.

1. Đã có hợp đồng đúng nhưng hành vi sai thì ghi lỗi và thêm kiểm thử hồi quy. Có hợp đồng chưa có resolver thì giữ ID và bổ sung triển khai.
2. Thiếu trường hoặc quy tắc quyền thì đề xuất thay đổi trên thao tác hiện có, ghi ảnh hưởng FE, SQL và tương thích.
3. Nếu thiếu nghiệp vụ độc lập, ghi tên đề xuất, ai được gọi, điều kiện trạng thái, phiên bản, lỗi, tác động dữ liệu, chống gửi lặp và ca từ chối. Chốt kênh GraphQL, HTTP hoặc sự kiện.
4. Sau duyệt mới cấp ID, cập nhật SDL, bảng ánh xạ và bộ kiểm tra cùng phiên bản. Giữ riêng bằng chứng mock, resolver, MySQL và FE. Ước lượng lại sau khi chốt phạm vi.

Chạy từ gốc bằng `npm run check:backend`. [Mã R01/R02](https://github.com/GearCalling-Team/GEAR_CAlling/commit/b5996bb2bd54ed50346e8e30101fa15453c8879d) đạt 18/18 backend trên Node 24 Linux, mock riêng 14/14. Chưa kiểm thử với phiên Staff, Admin, Host hoặc Co-host thật. Chưa kết nối MySQL.
