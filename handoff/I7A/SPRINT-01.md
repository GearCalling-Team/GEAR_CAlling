# API đợt 1 · Phiếu giao việc cho thành viên Backend và QA

**30/12/2026 · Đã giao thiết kế, lập trình và kiểm thử cục bộ 5 Query.** Chủ dự án đã chốt thiết kế SQL + Docker làm mốc tham chiếu. Thành viên API nhận phần GraphQL và kiểm thử resolver. Chủ dự án cùng Claude đối chiếu FE qua mock và rà PR. Đã có [bằng chứng BE-01 cho 3 truy vấn danh mục](BE-01.md), đã gộp. [BE-02](BE-02.md) đạt T05–T08 trên kho giả, chờ rà PR. Kết nối ứng dụng vào Dev43 vẫn HOLD.

## Bắt đầu ngay

Từ bản clone của mình, chạy PowerShell ở gốc repo. Mốc tối thiểu là develop sau PR #17 (`7bf25a1`). Không cần đợi PR tài liệu để chạy bộ thử. Nếu có thay đổi đang làm, giữ chúng riêng trước khi chuyển nhánh.

~~~powershell
git status -sb
git switch develop
if ($LASTEXITCODE -ne 0) { throw "Switch failed" }
git pull --ff-only origin develop
if ($LASTEXITCODE -ne 0) { throw "Pull failed" }
git rev-parse HEAD
node --version
node .\handoff\I7A\test.mjs
if ($LASTEXITCODE -ne 0) { throw "I7A failed" }
~~~

Node 22 hoặc 24. Kỳ vọng 60 mã và tên trường khớp, 14 ca HTTP mock đạt. Lệnh này tự đóng cổng tạm. Khi bắt đầu PR đầu tiên, chạy một lần `git switch -c feature/api-01-shop-read` từ develop đã cập nhật. Nếu đã có nhánh đó thì chuyển về nhánh đang làm. Mở PR về develop, chỉ stage tệp của đầu việc.

## Đầu ra và thứ tự PR đề xuất

1. **API-CAT-007 trước.** Kiểm tra backend ở nhánh đang làm. Nếu chưa có server, tạo cấu trúc tối thiểu trong backend với lệnh cài, chạy và test, phiên bản Node và tệp khóa phụ thuộc. Dùng server GraphQL cục bộ, repository giả trong bộ nhớ và dữ liệu kiểm thử xác định. Tách resolver, xử lý nghiệp vụ và repository để thay nguồn sau này. Gửi ShopFirstPage qua POST /graphql của backend. Kiểm cả data và errors. Bổ sung product, sku cùng kiểm thử danh mục.
2. **API-IAM-001 và API-ORD-036.** Sau PR danh mục, tạo nhánh feature/api-01-self-read từ develop mới. Thêm context kiểm thử phía server cho Guest, A, B, hết hạn và thu hồi. Không lấy danh tính từ biến truy vấn hay X-Mock-Mode. Tách dữ liệu mỗi request. Không cần triển khai đăng nhập thật để kiểm tra resolver.
3. **QA và bàn giao FE.** Chạy lại cả năm tài liệu qua server vừa xây dựng. Cung cấp cách khởi động, URL local riêng với mock 4017, cách chọn phiên thử phía server, kết quả mong đợi và thực tế. Chủ dự án kiểm tra bằng chứng và quyết định khi nào ghép FE. Không tính mock vào số resolver đạt.

## Hợp đồng đầu vào và ca nghiệm thu

Giữ nguyên [SDL](../../docs/08-API/schema.graphql) và [tài liệu truy vấn](contracts/). Các kỳ vọng dưới đây dùng để thiết kế bộ test trên backend. Xem kết quả T01–T04 trong [BE-01](BE-01.md). Xem T05–T08 trong [BE-02](BE-02.md). Kiểm thử thêm trường ngoài tài liệu mẫu bằng truy vấn test riêng trên backend. Không sửa mẫu để làm test đạt.

| Ca / mã | Dữ liệu và thao tác | Kỳ vọng |
| --- | --- | --- |
| T01 · API-CAT-007 | [ShopFirstPage](contracts/ShopFirstPage.graphql), 10 sản phẩm GEAR hợp lệ, thêm SKU ẩn, nháp, thiếu giá và FOOD | Sau lọc còn 10 sản phẩm phân biệt, trang 1 có 9, còn trang sau. Không lộ giá vốn hay số tồn chính xác. |
| T02 · API-CAT-007 | Thêm một SKU hợp lệ vào cùng sản phẩm, đọc trang 2 cỡ 9 rồi trang 1 cỡ 12 | Trang 2 có 1, cỡ 12 có 10. Không đếm trùng hoặc lặp ID giữa hai trang cùng cỡ. |
| T03 · API-CAT-008 | [ProductDetail](contracts/ProductDetail.graphql) với id "1", "999" và sản phẩm chỉ còn SKU ẩn | Chi tiết khớp danh sách. Hai trường hợp không công khai trả null. Dùng ID sản phẩm, phân trang SKU riêng. |
| T04 · API-CAT-009 | [SkuDetail](contracts/SkuDetail.graphql) với id "102" hết tồn, SKU ẩn, ID lạ, thiếu biến bắt buộc | Hết tồn vẫn trả SKU với available=false. Ẩn hoặc lạ trả null. Thiếu ID bị GraphQL từ chối trước khi gọi repository. |
| T05 · API-IAM-001 | [CurrentBuyer](contracts/CurrentBuyer.graphql) không phiên, A và B, phiên A bị thu hồi | Guest null, A và B đúng chủ. A bị thu hồi nhận UNAUTHENTICATED, B không đổi. Không lộ email người khác. |
| T06 · API-ORD-036 | [PersonalCart](contracts/PersonalCart.graphql) Guest, phiên hết hạn, A chưa tạo giỏ đọc hai lần | Hai trường hợp không có quyền nhận UNAUTHENTICATED. A nhận null cả hai lần, số giỏ không tăng. |
| T07 · API-ORD-036 | Giỏ tồn tại chưa có dòng, rồi giỏ mẫu có hàng. Truy vấn thêm lines trên server | Giỏ rỗng có lines=[] và tổng "0". Giỏ mẫu có subtotal "100000". Dùng số lượng nhân giá lúc xem, Money và Version là chuỗi. |
| T08 · API-IAM-001 / API-ORD-036 | Gửi đồng thời phiên A và B. Thử gửi X-Mock-Mode khi không đăng nhập | Hai tài khoản chỉ thấy dữ liệu của mình. Header không cấp danh tính. Không ghi vào giỏ hoặc phiên. |

Đối chiếu [quy ước đọc](../../database/lab/I5C/modules/contract/README.md), [ghi chú SKU](../API-I6I/notes/Catalog.md), [68 đường tham chiếu](../API-I6I/Routes.csv) và [mã lỗi đề xuất](API_ERROR_CODES.md). Ghi khác biệt về quyền, null, lỗi hoặc kiểu dữ liệu trước khi đổi hợp đồng. Dùng kiểm thử cục bộ theo quy ước đề xuất, chờ chủ dự án duyệt khi có khác biệt.

## Điều kiện trả việc

- [ ] PR ghi ID, commit, cách chạy lại từ clone sạch, dữ liệu giả, tên ca, kết quả từng ca và giới hạn. Gửi bằng chứng đã bỏ bí mật theo [mẫu API/QA](API-QA.md).
- [ ] Phân biệt HTTP mock, resolver dùng repository giả, SQL LAB, kết nối SQL thật và kiểm thử FE. Không dùng mock I7A làm backend hoặc cho server chuyển tiếp yêu cầu tới mock.
- [ ] Báo các phần chưa thử và nguyên nhân. Chủ dự án cập nhật [tiến độ](API_PROGRESS.csv) theo [quy ước nhóm](AI_COLLABORATION.md). Chỉ tích hợp khi FE thực sự gọi backend đã duyệt.
- [ ] Không thay SDL, dữ liệu Dev, container, quyền hoặc migration. Chưa giao mutation, categories, foodMenu, đăng nhập thật, checkout, VIP hay Rush. Không dùng tài khoản LAB cho ứng dụng.

**Mốc dữ liệu** · [I5C](../DB-I5C.md) là LAB tham chiếu với 81 thủ tục và 20 view. [Dev43 H.6](../../database/docs/reviews/17.12H_DEV43.md) có 64 thủ tục và 18 view tại lần kiểm tra. Giữ 3309 chỉ đọc. Trước khi nối SQL thật, chủ dự án duyệt riêng môi trường, quyền tối thiểu, đường gọi và [điều kiện tích hợp](../DB-3309.md).
