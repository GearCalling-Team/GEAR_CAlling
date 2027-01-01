# Backend · BE-01 đến BE-17

Đợt I7A có máy chủ GraphQL chạy cục bộ trên Node.js, Express 5 và Apollo Server 5. Mã JavaScript dùng ES Modules. Nguồn dữ liệu giả trong bộ nhớ phục vụ năm truy vấn và sáu thao tác ghi A2. Không cần Docker, tài khoản, tệp môi trường hay kết nối MySQL.

## BE-17 · Reaction Time trong phòng

Chạy `npm run check:backend` rồi `npm run check:db` với Docker Desktop. [T115–T123](../handoff/I7A/BE-17.md) gọi startGame, finishGame và leaderboard trong MySQL tạm. Mỗi ván nhận đúng 5 số nguyên dương theo thứ tự, tính bằng ms. Bảng hạng lấy ván tốt nhất của mỗi người. Trường rank chỉ có giá trị trên bảng hạng LAB. Chế độ memory chưa bật game.

## BE-16 · Quản lý phòng và ngân sách

Chạy `npm run check:backend` rồi `npm run check:db` từ thư mục gốc với Docker Desktop sẵn sàng. [T105–T114](../handoff/I7A/BE-16.md) kiểm tra quyền Host, hai phiên bản khi xóa dòng, ngân sách và phân bổ tiền. Đối chiếu với checkout trước khi đặt. Giỏ phòng trống có phí dự kiến bằng 0 trong LAB.

## BE-15 · Party Room và lời mời

Tại thư mục gốc, chạy `npm run check:backend` rồi `npm run check:db` với Docker Desktop sẵn sàng. [T95–T104](../handoff/I7A/BE-15.md) thử tạo phòng, link, lời mời trực tiếp, quyền xem và rời phòng trên MySQL tạm. Không cần tạo dữ liệu thủ công. Không đưa token mời vào log hoặc Git.

## BE-14 · Bình chọn món trong phòng

Chạy `npm run check:backend` và `npm run check:db` tại thư mục gốc khi Docker Desktop đã sẵn sàng. [T85–T94](../handoff/I7A/BE-14.md) tự tạo phòng kiểm thử. Chỉ Host chính được mở, đóng và duyệt món. Thành viên có thể đổi hoặc rút phiếu. Chưa bật trên server bộ nhớ.

## BE-13 · Thực đơn và giỏ cá nhân

Chạy `npm run check:backend` tại thư mục gốc. Khi Docker Desktop sẵn sàng ở chế độ Linux, chạy `npm run check:db`. Nếu dừng tại `FAIL Docker Desktop DOCKER_COMMAND_FAILED`, kiểm tra `docker info --format '{{.OSType}}'`. Khi kết quả là `linux`, chỉ cần chạy lại lệnh kiểm thử DB.

[T76–T84](../handoff/I7A/BE-13.md) dùng thực đơn mẫu trên MySQL tạm, sửa số phần, sửa công thức combo nháp, đặt và hủy đơn. Không cần mở server riêng.

## BE-12 · PC Builder cá nhân

Từ thư mục gốc chạy `npm run check:backend`, sau đó mở Docker và chạy `npm run check:db`. Bộ [T66–T75](../handoff/I7A/BE-12.md) tự tạo linh kiện, thử lưu phiên bản và thêm cả cấu hình vào giỏ cá nhân trên MySQL tạm. Server bộ nhớ không bật PC Builder.

## BE-11 · Danh mục và SKU

Lệnh `npm run check:db` chạy thêm [T58–T65](../handoff/I7A/BE-11.md) trên server SQL tạm. Thử danh mục công khai, quyền quản trị GEAR, bản nháp, duyệt bán, nhập kho lần đầu và ẩn biến thể cuối. Không cần tạo tài khoản hoặc nhập mẫu thủ công.

## BE-10 · Vai trò và nhập hàng

Lệnh `npm run check:db` chạy thêm [T50–T57](../handoff/I7A/BE-10.md). Server SQL tạm thử IAM-005 có phiên bản tài khoản cùng hai thao tác đề xuất ngoài danh sách 60. Bộ thử tự tạo dữ liệu và cấu hình quyền nhập Staff. Không cần cấp quyền trên Dev.

## BE-09 · Kho và báo cáo

Lệnh `npm run check:db` chạy thêm [T42–T49](../handoff/I7A/BE-09.md) sau xử lý đơn. Server MySQL tạm thử 25 thao tác, trong đó adjustStock dùng StockInput mở rộng riêng. API này chỉ điều chỉnh kiểm kê. Phiếu nhập và hoàn theo dòng là các luồng riêng.

## BE-08 · Thử 20 thao tác với MySQL

Lệnh `npm run check:db` chạy thêm [T33–T41](../handoff/I7A/BE-08.md) sau checkout. Thử danh sách và chi tiết của người mua, hàng chờ Staff/Admin, hủy và chuyển trạng thái. Hai tài khoản nhân sự và dữ liệu thử chỉ có trong MySQL tạm.

## BE-07 · Thử 15 thao tác với MySQL

Từ thư mục gốc chạy `npm run check:backend` rồi `npm run check:db`. Lệnh thứ hai chạy thêm [T20–T32](../handoff/I7A/BE-07.md) qua HTTP với MySQL tạm, gồm báo phí, xem trước, đặt đơn cá nhân và phòng, tra cứu kết quả. Dùng dữ liệu LAB, thanh toán mô phỏng. Chỉ cài các thủ tục và trigger kiểm thử trong container mới. Không chạy tệp SQL kiểm thử trên dữ liệu dùng chung.

## Thiết lập Docker và 11 thao tác ban đầu

Dùng Node 24.7+ trong nhánh 24. Lệnh check:db chạy cả Shop và [tài khoản, phiên, giỏ cá nhân](../handoff/I7A/BE-05.md). Xác minh bằng hộp thư giả nội bộ. Lệnh tự dừng, chưa cung cấp URL ổn định cho Postman.

Mở Docker Desktop Linux containers, chuẩn bị image mysql:8.0.46. Tại gốc chạy `npm --prefix backend ci --ignore-scripts` sau khi cập nhật lockfile, sau đó `npm run check:db` hoặc GEAR - check:db. Lệnh sử dụng container tạm, tự đóng. Không trỏ vào Dev43. [Chi tiết và kết quả](../handoff/I7A/BE-04.md). Các lệnh khác vẫn chạy trên RAM.

## Một cửa sổ VS Code cho toàn dự án

Mở thư mục gốc chứa cả backend và frontend. Với máy mới, chạy `npm --prefix backend ci --ignore-scripts` một lần. Các script ở gốc chỉ gọi lại npm trong backend, không cần cài gói ở gốc.

- Mở **Terminal → Run Task… → GEAR - check:backend** để chạy local, test và test:mock lần lượt. Dừng ngay ở bước lỗi. Terminal giữ kết quả. Có thể gọi từng bước bằng các tác vụ GEAR riêng.
- Nếu có bảng NPM SCRIPTS, bấm ▶ tại `check:backend` trong package.json ở gốc. Từ terminal dùng `npm run check:backend`. Chỉ muốn xem sản phẩm thì chọn `local`.
- Các tác vụ chỉ chạy khi được chọn và tự kết thúc. Server riêng đã mở vẫn được giữ nguyên.

## Chạy nhanh trên Windows

Cài Node.js 24 kèm npm. Nhấp đúp **Run-Local.cmd** trong thư mục backend. Nếu thiếu Express, tệp này chạy npm ci --ignore-scripts với package-lock.json. Lần đầu cần mạng để tải các gói. Nếu đã cài gói, có thể dùng `npm --prefix backend run local` từ gốc dự án.

Lệnh mở server trên 127.0.0.1 cổng 4018, kiểm tra /health, /ready và gửi ShopFirstPage bằng POST. Cửa sổ hiển thị 9 sản phẩm mẫu và PASS. Lệnh tự đóng server vừa mở khi kiểm tra xong, kể cả khi lỗi. Không cần Ctrl+C. Nếu đã có server chạy, lệnh chỉ kiểm tra rồi thoát và giữ server cũ. Nếu ứng dụng khác chiếm cổng, hãy đổi PORT. Mở /graphql bằng thanh địa chỉ gửi GET nên sẽ thấy 405.

Trong VS Code, mở backend/package.json rồi bấm Run tại script `local` hoặc bấm ▶ cạnh `local` trong NPM SCRIPTS. Terminal giữ kết quả sau khi lệnh kết thúc. Nếu nhấp đúp Run-Local.cmd, cửa sổ chờ 8 giây để đọc kết quả rồi tự đóng. Muốn chạy liên tục mới dùng `start` hoặc `dev`.

## Chạy liên tục từ thư mục gốc

Dùng Node 24 như trong .nvmrc và npm trên nhánh có BE-03.

~~~powershell
git status -sb
git rev-parse HEAD
node --version
npm --prefix backend ci --ignore-scripts
if ($LASTEXITCODE -ne 0) { throw "Install failed" }
npm --prefix backend test
if ($LASTEXITCODE -ne 0) { throw "Backend tests failed" }
npm --prefix backend start
~~~

Giữ terminal đầu mở. Mở PowerShell thứ hai tại gốc repo.

~~~powershell
$base = 'http://127.0.0.1:4018'
Invoke-RestMethod -Uri "$base/health"
Invoke-RestMethod -Uri "$base/ready"
$body = @{
    operationName = 'ShopFirstPage'
    query = [IO.File]::ReadAllText((Resolve-Path '.\handoff\I7A\contracts\ShopFirstPage.graphql').Path)
    variables = @{}
} | ConvertTo-Json -Depth 5
$result = Invoke-RestMethod -Uri "$base/graphql" -Method Post -ContentType 'application/json' -Body ([Text.Encoding]::UTF8.GetBytes($body)) -TimeoutSec 10
if ($result.errors -or $result.data.products.items.Count -ne 9 -or $result.data.products.pageInfo.totalCount -ne 10) {
    throw 'ShopFirstPage failed'
}
$result.data.products.pageInfo
~~~

Dừng bằng Ctrl+C. Có thể đổi PORT khi cổng 4018 bận. Cổng 4017 dành riêng cho HTTP mock. Lệnh `npm --prefix backend run test:mock` kiểm tra mock I7A độc lập. Lệnh `npm --prefix backend test` dùng trình chạy test của Node và mở server Express thật trên cổng tạm, không gọi mock.

## BE-03

Chọn **GEAR - check:backend** hoặc chạy `npm run check:backend` ở thư mục gốc. Bộ test tự tạo người dùng thử và kiểm tra cả 6 mutation rồi dừng. Chỉ chạy `local` sẽ kiểm tra Shop.

Để thử tay, chạy `npm --prefix backend start` không kèm --session. Dùng POST JSON tới http://127.0.0.1:4018/graphql và giữ cookie giữa các yêu cầu. Trên trình duyệt, dùng http://127.0.0.1:5173 và fetch với `credentials: 'include'`. Trong Postman bật cookie jar. Dùng Gmail giả và mật khẩu thử riêng. Tắt server sẽ xóa dữ liệu.

1. Gọi register rồi login cùng email và mật khẩu thử. Cookie do server cấp khi login.
2. Gọi ensureMyCart để lấy id, version. Đọc sku với ID "101" để lấy unitPrice.
3. Gửi [SetCartLine](../handoff/examples/05-SetCartLine.graphql) với input gồm cartId, skuId, quantity, expectedCartVersion và expectedUnitPrice vừa hiển thị. Nếu PRICE_CHANGED, đợi xác nhận lại. Nếu VERSION_CONFLICT, tải lại myCart.
4. Gọi removeCartLine với cartId, lineId và expectedCartVersion mới nhất. Gọi logout để thu hồi phiên.

Xem [quy ước và bằng chứng T09–T19](../handoff/I7A/BE-03.md). Chưa nối MySQL hoặc xác minh Gmail.

## BE-02

Để kiểm tra một lần, chọn **GEAR - check:backend** ở gốc dự án. T05–T08 nằm trong bước test. Để gửi yêu cầu thủ công, chạy riêng `npm --prefix backend start -- --session=A` rồi gửi POST JSON tới http://127.0.0.1:4018/graphql. Ví dụ trong PowerShell thứ hai tại gốc dự án

~~~powershell
$body = @{query='{ me { id displayName roles } myCart { id version subtotal lines { skuId quantity seenPrice } } }'} | ConvertTo-Json
Invoke-RestMethod -Uri 'http://127.0.0.1:4018/graphql' -Method Post -ContentType 'application/json' -Body $body -TimeoutSec 10 | ConvertTo-Json -Depth 10
~~~

Khi truyền --session, server chỉ cho đọc và dùng một phiên giả cố định cho mọi request. Nhấn Ctrl+C và khởi động lại để đổi phiên. Cờ này chỉ dùng cho dữ liệu giả trên loopback. Header X-Mock-Mode, cookie, token hoặc biến accountId không chọn được tài khoản. Không dùng cách này khi nối dữ liệu thật.

| --session | me | myCart |
|---|---|---|
| guest | null | UNAUTHENTICATED |
| A | 21 | 31, version "1", subtotal "100000" |
| B | 22 | 32, lines rỗng, subtotal "0" |
| no-cart | 21 | null dù đọc nhiều lần |
| expired, revoked, invalid, locked | UNAUTHENTICATED | UNAUTHENTICATED |

Với lỗi quyền, đọc errors[].extensions.code và errors[].path trong phản hồi HTTP 200. Trường lỗi nhận null. [Bằng chứng BE-02](../handoff/I7A/BE-02.md).

## Phạm vi hợp đồng

| API | Tài liệu thử | Hành vi |
|---|---|---|
| API-CAT-007 · products | [ShopFirstPage](../handoff/I7A/contracts/ShopFirstPage.graphql) | Chỉ GEAR có SKU LIVE và có giá. Lọc theo tên, danh mục, hãng, giá, còn hàng trước khi đếm sản phẩm. Phân trang riêng cho SKU. |
| API-CAT-008 · product | [ProductDetail](../handoff/I7A/contracts/ProductDetail.graphql) | Biến id là chuỗi "1". Không có SKU công khai hoặc ID lạ trả null. |
| API-CAT-009 · sku | [SkuDetail](../handoff/I7A/contracts/SkuDetail.graphql) | SKU "102" hết tồn trả available=false. ID ẩn hoặc lạ trả null. Thiếu ID bị từ chối trước khi gọi kho dữ liệu. |
| API-IAM-001 · me | [CurrentBuyer](../handoff/I7A/contracts/CurrentBuyer.graphql) | Chỉ tài khoản hiện tại. |
| API-ORD-036 · myCart | [PersonalCart](../handoff/I7A/contracts/PersonalCart.graphql) | Chỉ giỏ cá nhân. Tính tổng theo seenPrice, không tạo giỏ. |

Server đọc [SDL dùng chung](../docs/08-API/schema.graphql) và chỉ mở 5 Query, 6 Mutation đã triển khai. POST JSON tới /graphql. Vite ở localhost hoặc 127.0.0.1 cổng 5173. Chưa tích hợp FE.

- [src/app.js](src/app.js) tạo ngữ cảnh theo yêu cầu, kiểm tra HTTP và đưa repo vào dịch vụ. /ready chỉ xác nhận server dùng bộ nhớ đã khởi động.
- [src/catalog/resolvers.js](src/catalog/resolvers.js) ánh xạ trường và lỗi. [service.js](src/catalog/service.js) áp dụng quy tắc công khai. [memory.js](src/catalog/memory.js) chứa dữ liệu tổng hợp. Khi nối SQL cần chuyển lọc, đếm và phân trang xuống nguồn đọc đã duyệt.
- Bản thử giới hạn 1–100 mục mỗi trang, giá VND dạng chuỗi số nguyên, sắp theo giá thấp nhất trong các SKU khớp. Thuộc tính mẫu công khai chỉ có color. Đây là lựa chọn cục bộ cần rà D1–D3 trước khi dùng dữ liệu thật.
- Khóa @graphql-tools/utils ở 12.0.2 để xử lý GHSA-c4qx-w738-7hr3 trong cây phụ thuộc. Bản này vượt khoảng phiên bản khai báo của Apollo Server 5.5.5. Chạy lại npm ci, npm test và npm audit khi nâng Apollo để xem xét gỡ override.

Xem [phiếu đợt 1](../handoff/I7A/SPRINT-01.md), [bằng chứng BE-01](../handoff/I7A/BE-01.md) và [đường tham chiếu SQL](../handoff/API-I6I/Routes.csv). Chưa cho phép kết nối Dev43.
