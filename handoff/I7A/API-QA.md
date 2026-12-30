# Bàn giao cho người thiết kế và kiểm thử API · 30/12/2026

**Bắt đầu với ShopFirstPage.** Nhánh gốc develop tại `7bf25a1` sau PR #17. [Đã giao API đợt 1](SPRINT-01.md) cho thành viên Backend. Có thể lập trình và thử resolver với kho giả cục bộ. Dev43 chỉ đọc, tích hợp API với Dev vẫn HOLD.

## Xác định đúng bằng chứng

| Nguồn | Đã có | Còn thiếu |
| --- | --- | --- |
| [Dev43 H.6](../../database/docs/reviews/17.12H_DEV43.md) | MySQL 8.0.46 ở 3309. 43 bảng lõi, 267 cột, 73 FK, 18 view, 64 thủ tục, 9 hàm và 7 trigger. Phục hồi độc lập đạt. | Đối chiếu thay đổi LAB, quyền và [12 nhóm](../DB-3309.md) trên đích được duyệt. Không dùng Dev cho mock. |
| [I5C](../DB-I5C.md) · PR #16 | LAB tạm, 43 bảng lõi, 9 bảng phụ, 20 view, 81 thủ tục, 9 hàm và 7 trigger. 81 chữ ký đã đối chiếu I5B. | Không tự chuyển chênh lệch 17 thủ tục và 2 view sang Dev. I6H có dữ liệu thử riêng. |
| [I6I](../API-I6I/README.md) | 26 Query và 34 Mutation đều có tham chiếu SQL một phần. 68 dòng ánh xạ gồm 58 I5C, 8 TEMP và 2 REFERENCE_ONLY. | 8 thao tác dựa vào thủ tục tạm và foodMenu qua hai view tham khảo. Giữ ngoài đợt một. PARTIAL chưa xác nhận resolver. |
| [I7A](README.md) · PR #17 | 5 mẫu đọc. Đã chạy lại Node 24.24.0 trên bản Git nêu trên. 60 ID và tên trường gốc khớp, 14/14 yêu cầu HTTP mock đạt. | 0/60 resolver có kết quả chạy. Chưa kiểm chứng phân tích GraphQL, xác thực, MySQL qua backend, FE hoặc E2E. |

## Công việc trong một phiên

Từ thư mục gốc, trên PowerShell với Node 22 hoặc 24. Lệnh test tự mở cổng tạm và đóng sau khi chạy.

~~~powershell
git branch --show-current
git rev-parse HEAD
node --version
node .\handoff\I7A\test.mjs
~~~

Để kiểm tra thủ công, mở [hướng dẫn POST](README.md). Chỉ dùng tài liệu trong [contracts](contracts/) với mock 4017. Không gửi nguyên tệp nhiều truy vấn smoke.graphql. Mẫu mô phỏng so văn bản truy vấn và tên thao tác. Đừng để client tự thêm __typename. X-Mock-Mode chỉ chọn tình huống mẫu.

**Thành viên API** đối chiếu [SDL](../../docs/08-API/schema.graphql) → [Operations60](../API-I6I/Operations60.csv) → [Routes](../API-I6I/Routes.csv). Trả bảng trường, kiểu, null, nguồn dữ liệu, nguồn xác thực, lỗi và điểm thiếu. Dùng [hướng dẫn backend](CLAUDE-BE.md) để chạy tài liệu qua server GraphQL với kho dữ liệu giả. Kiểm tra cả lỗi GraphQL trong HTTP 200.

| ID và tài liệu I7A | Nguồn LAB | Quan sát ở mock | Ca bổ sung qua resolver · NOT_RUN |
| --- | --- | --- | --- |
| API-CAT-007 [ShopFirstPage](contracts/ShopFirstPage.graphql) | shop_live | 9/10 sản phẩm, SKU LIVE | Trộn DRAFT, HIDDEN, FOOD vào đầu vào. Lọc GEAR LIVE trước khi đếm. Thử cỡ 9 và 12, trang hai, không lặp và không lộ giá vốn. |
| API-CAT-008 [ProductDetail](contracts/ProductDetail.graphql) | shop_live | ID 1 khớp danh sách, 999 trả null | Không lộ sản phẩm ẩn qua ID. Kiểm phân trang SKU riêng, chốt xử lý sản phẩm không còn SKU LIVE. |
| API-CAT-009 [SkuDetail](contracts/SkuDetail.graphql) | shop_live | 102 hết hàng, 999 trả null | Phân biệt ẩn, hết tồn và giá null. Không biến giá null thành 0. Thử thiếu ID bằng GraphQL thật. |
| API-IAM-001 [CurrentBuyer](contracts/CurrentBuyer.graphql) | me_read | Guest null, Member 21, thu hồi báo lỗi | Dùng hai phiên A/B độc lập rồi thu hồi A. Phiên B giữ đúng chủ. Bỏ qua header giả mạo. |
| API-ORD-036 [PersonalCart](contracts/PersonalCart.graphql) | my_cart_read | Guest và revoked bị từ chối, empty null, member có subtotal "100000" | Đọc hai lần không tạo giỏ. Phân biệt giỏ chưa tạo với giỏ có 0 dòng. Kiểm chủ, version và tiền dạng chuỗi. |

**QA** đối chiếu [lỗi đề xuất](API_ERROR_CODES.md), tách lỗi tài liệu mock với lỗi nghiệp vụ. Nếu chạy sai môi trường hoặc thiếu phiên thử thì ghi BLOCKED kèm bước tái hiện. **FE** chạy cùng tài liệu theo [phiếu FE](CLAUDE-FE.md) khi được giao. Không gọi mutation từ màn hình chỉ đọc. Chưa suy ra đạt W01–W14 từ 14 yêu cầu HTTP.

## Trả kết quả

Mỗi người gửi một dòng cho mỗi ca. Ví dụ sau là mẫu chưa chạy.

| ID / ca | Lớp / nguồn | Commit / lệnh | Mong đợi | Thực tế / kết quả | Bằng chứng / người rà |
| --- | --- | --- | --- | --- | --- |
| API-ORD-036 / đọc lặp | Resolver / kho giả | Chờ commit | null cả hai lần, số giỏ không đổi | Chưa chạy / NOT_RUN | Chờ PR |

Đính kèm tên tài liệu, biến giả, mã lỗi và phản hồi rút gọn. Loại bỏ thông tin cá nhân, token và cookie. Một người cập nhật [API_PROGRESS](API_PROGRESS.csv) theo [quy ước nhóm](AI_COLLABORATION.md). Giữ FIXTURE, Backend, Frontend, Integrated và Test riêng. Chỉ ghi Integrated=YES khi FE gọi backend được duyệt và đã kiểm UI. Test=PASS cần kết quả cho đúng thao tác và lớp thử.

Đợt sau lần lượt xử lý phiên và ghi giỏ, báo giá và đặt đơn, rồi các module còn lại theo I6I. Gửi thay đổi hợp đồng qua PR trước khi đổi hai phía. [VIP/Rush](../../specs/VIP-RUSH-DRAFT.md) là ý tưởng sau MVP, chưa đưa vào bảng 60.
