# API-08 · Hợp đồng API Web

**31/12 · BE-01** · [Kế hoạch Backend 3 tuần](I7A/BACKEND-PLAN.md) · [Checklist từng ngày](I7A/BACKEND-CHECKLIST.md) · [PR #19](https://github.com/GearCalling-Team/GEAR_CAlling/pull/19) đã có 7/7 bài kiểm thử cho server và 3 truy vấn Shop trên nguồn giả. Chờ rà PR, giữ Dev43 chỉ đọc. Các ghi chú bên dưới là mốc trước BE-01.

30/12 · [Đã giao API đợt 1](I7A/SPRINT-01.md) · Chốt thiết kế SQL + Docker làm mốc. Cho phép phát triển 5 Query và kiểm thử resolver với dữ liệu giả cục bộ. Kết nối Dev43 vẫn HOLD.

30/12 · [Đợt một](I7A/API-QA.md) ưu tiên 5 truy vấn đọc theo I6I. Luồng 6 ví dụ bên dưới có cả thao tác ghi ở đợt sau. [VIP và Rush](../specs/VIP-RUSH-DRAFT.md) mới là đề xuất, giữ nguyên SDL.

> [I7A · Mock cho Backend và Frontend](I7A/README.md) · 5 truy vấn mẫu, 14 ca HTTP đạt, 60 tên thao tác khớp. Tích hợp Dev HOLD, 0/60 resolver đã kiểm thử.

[Đầu mối theo module](PROJECT.md) · [Claude cần đối chiếu](CLAUDE-FE.md) · [Ánh xạ màn hình và thao tác dự kiến](FE-SCREENS.csv). Với FE-B, rà danh mục và danh sách công khai trước.

28/12/2026 · **Đã lập bảng đối chiếu · chưa chạy resolver** · Nhánh đề xuất `docs/api-web-contract` từ `develop` sau khi cập nhật.
Người làm, người duyệt và PR theo [bảng tuần](CHECKLIST.md). Mốc Git đối chiếu `6eb46a6`.

**Đọc trước** · [SDL Git](../docs/08-API/schema.graphql) và [danh sách thao tác](../docs/08-API/operations.csv). Đọc mục tương ứng trong bản rà API 18/12.

## Điểm dừng

Git có 60 trường gốc. Dự thảo gồm 37 Query, 53 Mutation và 12 sự kiện WebSocket riêng. Schema tham chiếu v0.3 giữ 58 tên, đổi startGame/finishGame thành startReactionRound/finishReactionRound, thêm 25 tên khác. Shop đề nghị sửa 19 và thêm 5. Cần so kiểu và quyền kể cả khi tên giữ nguyên.

Kiến trúc đề xuất dùng Node.js/Express chia module, mysql2, React/Vite, POST `/graphql`, GET `/health` và `/ready`, OAuth qua HTTP và `/ws` sau commit. Không mở thêm kênh GraphQL Subscription trong dự thảo.

## Phần sẽ làm theo thứ tự

1. [ ] Duyệt dự thảo hợp đồng `me → products → product → ensureMyCart → setCartLine → myCart`. Guest xem được, ghi giỏ lấy chủ từ phiên. Định nghĩa ID, Version và VND nguyên dưới dạng chuỗi, giờ UTC, trường có thể null, lỗi GraphQL và lỗi nghiệp vụ.
2. [ ] Viết yêu cầu và phản hồi cho Guest, Member, phiên hết hạn, giỏ người khác, SKU ẩn, tồn thiếu, phiên bản cũ. Đối chiếu với [IAM](IAM-001.md) và [FE](FE-11.md).
3. [ ] Thêm luồng [thanh toán mô phỏng](ORD-001.md) và tra trạng thái khi mất phản hồi. Tách khóa checkout khỏi yêu cầu kho. Chốt [quyền kho](OPS-005.md) và duyệt giá phòng trước khi sửa SDL tương ứng.
4. [ ] Nối Builder và Food vào giỏ, sau đó Room, Budget, lời mời và Gaming P1. Mỗi sự kiện ghi đối tượng được nhận, eventId, phiên bản, query tải lại và hành vi khi mất quyền.
5. [ ] Kiểm tra SDL cùng tài liệu truy vấn mẫu và quyền từng trường trước khi sinh kiểu client. Tách PR hợp đồng và PR hiện thực. Chưa mở chat, solo hoặc đăng cộng đồng.

**Hoàn thành đợt đầu khi** · Sáu thao tác đầu có đầu vào, đầu ra, vai trò, lỗi, FR/AC, ví dụ hợp lệ và danh sách khác biệt với Git. Chỉ ghi đã tích hợp sau khi chạy với backend.

## WEB-001 · 19/12/2026

Product thiếu slug và description trong SDL. Sku.available chưa biểu diễn rõ tồn chưa xác minh. Đề xuất dùng danh sách sản phẩm công khai để ánh xạ slug → ID, gọi product(id). Rà trường hợp ẩn SKU và thiếu dữ liệu. Chưa sửa SDL.

[Card mạng](CAT-02-11.md) đã duyệt hướng kiểm tra với máy sẵn có. Nếu dùng cấu hình đã lưu, kiểm tra chủ sở hữu. Chưa thêm thao tác mới, chưa lưu máy nhập nhanh hoặc đặt quy tắc chặn mua lẻ.

## Hợp đồng SQL cần đối chiếu · 22/12

- [Nhập kho](OPS-005.md) · LAB bỏ phiên bản đầu vào riêng khi nhập cộng dồn. Hai mẫu phản hồi trong [dự thảo](../database/docs/reviews/17.8.3_OPS005.md) còn chờ duyệt. Không trả tồn hoặc giá vốn chỉ vì được phép nhập.
- [Danh mục O](../database/docs/reviews/17.9.4O_LAB.md) · `catalog_draft` cần danh mục đã tồn tại, JSON dạng đối tượng và SKU duy nhất. Trùng SKU hay xung đột slug cần đối chiếu trước khi thử lại. Thủ tục chưa có khóa yêu cầu riêng.
- `catalog_status` kiểm tra phiên bản và giá VND nguyên dương. Đọc lại sau `STALE_SKU`. Ẩn không xóa giá cũ. Khi mở lại phải duyệt giá. SQL ở O chưa hỗ trợ sửa nội dung sản phẩm hiện hữu.
- Rà phiên, quyền, lỗi và rollback trong backend trước khi đổi tài khoản. Chưa sửa SDL hoặc chạy resolver. Sáu thao tác Web và nguồn slug vẫn chờ đối chiếu với FE-11.

## Rà soát 27/12 · Chưa triển khai Web

[60 thao tác](API-SQL.csv) · [6 ví dụ và D1–D7](API-INTEGRATION.md). Chỉ dùng để rà thiết kế. Chờ đủ [12 nhóm, bao gồm 100% migration Dev](DB-3309.md). Rà [bốn thủ tục mới và các ca E.8 trên LAB](API-INTEGRATION.md) trước khi đề xuất thay đổi SDL.

**Bước tiếp theo** · Ghi lựa chọn D2–D4 cùng DB và FE, đặc biệt giá đã xem cho 038 và đường đọc thuần cho 036.
