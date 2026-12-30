# Backend · BE-01

Đợt I7A có máy chủ GraphQL chạy cục bộ trên Node.js, Express 5 và Apollo Server 5. Mã JavaScript dùng ES Modules. Nguồn dữ liệu giả trong bộ nhớ phục vụ ba truy vấn công khai của Shop. Không cần Docker, tài khoản, tệp môi trường hay kết nối MySQL.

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

Dùng Node 24 như trong .nvmrc và npm. Chạy trên nhánh feature/api-01-shop-read hoặc develop sau khi PR được hợp nhất.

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

## Phạm vi hợp đồng

| API | Tài liệu thử | Hành vi |
|---|---|---|
| API-CAT-007 · products | [ShopFirstPage](../handoff/I7A/contracts/ShopFirstPage.graphql) | Chỉ GEAR có SKU LIVE và có giá. Lọc theo tên, danh mục, hãng, giá, còn hàng trước khi đếm sản phẩm. Phân trang riêng cho SKU. |
| API-CAT-008 · product | [ProductDetail](../handoff/I7A/contracts/ProductDetail.graphql) | Biến id là chuỗi "1". Không có SKU công khai hoặc ID lạ trả null. |
| API-CAT-009 · sku | [SkuDetail](../handoff/I7A/contracts/SkuDetail.graphql) | SKU "102" hết tồn trả available=false. ID ẩn hoặc lạ trả null. Thiếu ID bị từ chối trước khi gọi kho dữ liệu. |

Server đọc [SDL dùng chung](../docs/08-API/schema.graphql) khi khởi động và chỉ cho phép ba trường Query đã triển khai. Không sửa file schema. Chỉ POST JSON tới /graphql. CORS cục bộ hỗ trợ Vite ở localhost hoặc 127.0.0.1 cổng 5173. Không truyền cookie hoặc token. Chưa có mutation, phiên, me, myCart, dữ liệu bán thực hay tích hợp FE.

- [src/app.js](src/app.js) tạo ngữ cảnh theo yêu cầu, kiểm tra HTTP và đưa repo vào dịch vụ. /ready chỉ xác nhận server dùng bộ nhớ đã khởi động.
- [src/catalog/resolvers.js](src/catalog/resolvers.js) ánh xạ trường và lỗi. [service.js](src/catalog/service.js) áp dụng quy tắc công khai. [memory.js](src/catalog/memory.js) chứa dữ liệu tổng hợp. Khi nối SQL cần chuyển lọc, đếm và phân trang xuống nguồn đọc đã duyệt.
- Bản thử giới hạn 1–100 mục mỗi trang, giá VND dạng chuỗi số nguyên, sắp theo giá thấp nhất trong các SKU khớp. Thuộc tính mẫu công khai chỉ có color. Đây là lựa chọn cục bộ cần rà D1–D3 trước khi dùng dữ liệu thật.
- Khóa @graphql-tools/utils ở 12.0.2 để xử lý GHSA-c4qx-w738-7hr3 trong cây phụ thuộc. Bản này vượt khoảng phiên bản khai báo của Apollo Server 5.5.5. Chạy lại npm ci, npm test và npm audit khi nâng Apollo để xem xét gỡ override.

Xem [phiếu đợt 1](../handoff/I7A/SPRINT-01.md), [bằng chứng BE-01](../handoff/I7A/BE-01.md) và [đường tham chiếu SQL](../handoff/API-I6I/Routes.csv). Chưa cho phép kết nối Dev43.
