# I7A · Hướng dẫn phối hợp Backend và Frontend

[Phiếu thiết kế và kiểm thử](API-QA.md) · Bảng năm truy vấn, phân công và mẫu trả kết quả.

**[Đã giao API đợt 1](SPRINT-01.md) · Kết nối Dev HOLD** · Mock HTTP dùng dữ liệu giả, chỉ lắng nghe trên máy cá nhân. Không cần cài thư viện, mật khẩu hoặc MySQL. Chưa tích hợp dịch vụ Dev.

## Chạy thử

Từ thư mục gốc repo, mở PowerShell và chạy với Node.js 22 hoặc 24. Đã thử với Node 24.

~~~powershell
Set-Location .\handoff\I7A
node test.mjs
node mock.mjs
~~~

Khi máy chủ chờ yêu cầu, giữ cửa sổ đó mở. Dùng cửa sổ PowerShell khác tại handoff/I7A để thử POST. Mở URL bằng trình duyệt sẽ gửi GET và nhận POST_GRAPHQL_ONLY.

1. Kiểm tra kết quả đối chiếu 60 thao tác và 14 yêu cầu HTTP trên cổng tạm.
2. Mock mở http://127.0.0.1:4017/graphql. Dừng bằng Ctrl+C.
3. FE dùng Vite trên localhost hoặc 127.0.0.1 cổng 5173. Gửi POST JSON với operationName, query lấy nguyên văn từ contracts và variables. Không gửi cookie, Authorization hoặc token. Dùng fetch với credentials đặt thành omit. Mock không nhận truy vấn được tự thêm __typename. Mỗi lần chỉ gửi một tài liệu.
4. Có thể kiểm tra từ cửa sổ PowerShell thứ hai trong cùng thư mục.

~~~powershell
$payload = @{
  operationName = 'ProductDetail'
  query = Get-Content -Raw -LiteralPath '.\contracts\ProductDetail.graphql'
  variables = @{id='1'}
} | ConvertTo-Json -Depth 5
Invoke-RestMethod -Method Post -Uri 'http://127.0.0.1:4017/graphql' -ContentType 'application/json' -TimeoutSec 10 -Body $payload | ConvertTo-Json -Depth 10
~~~

| Tên | Dữ liệu giả lập |
|---|---|
| ShopFirstPage | 9 trên 10 sản phẩm, có trang tiếp. Chưa hỗ trợ bấm sang trang 2 |
| ProductDetail | ID 1 đến 10. ID 999 trả null |
| SkuDetail | ID 101 đến 110. ID 102 hết hàng |
| CurrentBuyer | Khách trả null, thành viên trả id 21 |
| PersonalCart | Thành viên có giỏ 100000 VND, chưa tạo giỏ trả null |

X-Mock-Mode nhận guest (mặc định), member, empty (đã đăng nhập nhưng chưa có giỏ) hoặc revoked. Header chỉ có trong mock. Không dùng làm cơ chế xác thực thật. Các lỗi HTTP mock có tiền tố MOCK là lỗi bộ mô phỏng. Chưa thực thi trình phân tích GraphQL hoặc bất kỳ resolver nào.

## Cách phối hợp

- Cả hai đọc [AI_COLLABORATION.md](AI_COLLABORATION.md). Giao [CLAUDE-BE.md](CLAUDE-BE.md) cho AI Backend, [CLAUDE-FE.md](CLAUDE-FE.md) cho AI Frontend. Hai tệp là hướng dẫn bổ sung, không chép đè tệp cùng tên trong repo.
- Đối chiếu docs/08-API/schema.graphql, handoff/API-I6I/README.md và database/lab/I5C/modules/contract/README.md tại cùng commit. Báo khác biệt trước khi đề xuất sửa hợp đồng.
- [API_PROGRESS.csv](API_PROGRESS.csv) là bảng khởi đầu. FIXTURE ghi nhận có mẫu cho năm truy vấn, chưa xác nhận UI hoặc API. Theo dõi riêng Backend, Frontend, Integrated và Test. Gắn bằng chứng bằng commit và tên bài thử.
