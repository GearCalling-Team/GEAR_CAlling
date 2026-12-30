# DB-17 · Bàn giao kỹ thuật SQL I5C

**29/12/2026 · API HOLD**. Nhóm API có thể đọc hợp đồng và tái hiện kiểm thử SQL trong LAB độc lập. Chưa kết nối ứng dụng vào Dev, chưa duyệt migration hoặc công bố API đã chạy.

| Mốc | Phạm vi có bằng chứng | Giới hạn |
|---|---|---|
| Git develop ab39c9e | I2 so sánh DDL gốc gồm 37 bảng | Đường cài cũ vẫn giữ nguyên. Không trộn với bộ LAB. |
| Dev43 H6 | 43 bảng lõi, 267 cột, 73 FK, 18 view, 64 procedure, 9 function và 7 trigger | Mốc đã kiểm tra phục hồi, chưa áp dụng các bổ sung I4–I5 vào Dev. |
| I5C LAB | 43 bảng lõi, 5 bảng phụ gốc và 4 bảng phụ mới, 20 view, 81 procedure, 9 function, 7 trigger | 12 module bổ sung, 15 owner khóa và 16 tài khoản dịch vụ mới chỉ phục vụ LAB. |

## Chạy lại từ Git

Dùng Windows PowerShell và Docker Desktop chạy Linux containers đã có image mysql:8.0.46. Từ thư mục gốc của bản checkout sạch, chạy

~~~powershell
$root = (Resolve-Path -LiteralPath 'database/lab/I5C').Path
$run = Get-Content -LiteralPath (Join-Path $root 'Run-Lab.txt') -Raw
& ([scriptblock]::Create($run)) -Root $root
~~~

Kết quả cần có là `GEAR_DB_1712I5C_REPLAY_PASS`. Container không mở cổng, dùng tmpfs và tự xóa. Không lưu thêm file trong thư mục I5C vì bộ kiểm tra đối chiếu đủ 143 file. Không nhập các script vào Workbench. Không gửi thông tin đăng nhập hoặc nhật ký đầy đủ.

## Tra cứu cho người viết resolver

Bắt đầu với [bàn giao I6I](API-I6I/README.md), [60 thao tác](API-I6I/Operations60.csv) và [68 ánh xạ](API-I6I/Routes.csv). I6H ghi nhận 4 đơn, tồn 412 và 59 biến động sau ca hủy và điều chỉnh. 8 thao tác dùng thủ tục tạm ngoài I5C. Chưa kiểm thử resolver. Các liên kết dưới đây mô tả mốc I5C.

1. Mở [bảng 60 thao tác](../database/lab/I5C/modules/contract/API60_review.csv) và [18 mục cần rà soát](../database/lab/I5C/modules/contract/Decisions18.csv). Cột tham chiếu I4A là dữ liệu lịch sử. Đọc [ghi chú tích hợp](../database/lab/I5C/modules/contract/HandoffI5B.md) trước khi chọn thủ tục.
2. Đối chiếu [quyền bổ sung](../database/lab/I5C/modules/contract/AccessI5B.tsv) với [quyền nền](../database/lab/I5C/base/AccessMatrix.csv). Tra [378 dòng chữ ký](../database/lab/I5C/reference.tsv) theo schema và tên procedure. Vị trí 0 biểu thị không có tham số. Chữ ký không xác định quyền gọi hoặc kiểu kết quả.
3. Với [checkout](../database/lab/I5C/modules/contract/QuoteCheckout.md), dùng checkout_preview rồi quoted_order hoặc quoted_room. Khi mất phản hồi, giữ nguyên requestKey và payload. Không gọi claim_quote trực tiếp hoặc chuyển sang checkout cũ để bỏ qua token.
4. Ghi nhận riêng kiểm thử resolver, HTTP, xác thực, ánh xạ lỗi và dữ liệu trả về. Các bài thử SQL chưa kiểm tra các tầng này.

## Bằng chứng và quyết định còn mở

Báo cáo I5C của chủ dự án ghi nhận 81/81 chữ ký khớp I5B, FK 73/73 và SP43 41/41. Sau thử nghiệm có 4 đơn, 409 đơn vị tồn và 56 biến động. Đây là dữ liệu giả lập. SHA-256 của ZIP I5C gốc là `107F768ED323A7352E3D62B5BD018FE1BC1220529ED54AB227F6D72CF77BB4E6`. ZIP xuất lại từ Git được kiểm tra theo nội dung từng file.

- Nhóm nghiệp vụ cần chốt phạm vi categories, phí giao và vùng giao. Mức 0 và 30.000 VND chỉ là mẫu.
- Nhóm DB và API cần chốt RoleInput, thời hạn lưu báo giá, việc dùng hết token sau thanh toán thất bại và cách thay đường checkout cũ.
- Trước khi mở tích hợp, đánh giá [điều kiện DB-17](DB-3309.md), quyền dịch vụ, phương án nâng cấp và phục hồi. Chưa kiểm thử client Reaction Time hoặc duyệt VIP/Rush.
