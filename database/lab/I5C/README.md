# GEAR Calling • I5C • SQL LAB

## Dựng lại từ ZIP độc lập

Dùng Windows PowerShell và Docker Desktop chạy Linux containers, có sẵn image mysql:8.0.46. Đối chiếu SHA256 của ZIP với người gửi trước khi giải nén. Giải nén vào thư mục mới, mở PowerShell tại thư mục chứa Run-Lab.txt rồi chạy

~~~powershell
& ([scriptblock]::Create((Get-Content -LiteralPath .\Run-Lab.txt -Raw)))
~~~

Chờ GEAR_DB_1712I5C_REPLAY_PASS. File kết quả và nhật ký nằm trong thư mục tạm của Windows. Không gửi nhật ký đầy đủ. Nếu lỗi hãy gửi tên bước và thông báo lỗi đã bỏ thông tin nhạy cảm.

## Tra cứu hợp đồng

- reference.tsv ghi thứ tự, tên, hướng và kiểu tham số của 81 procedure. Dòng vị trí 0 biểu thị procedure không có tham số. Không suy ra quyền gọi từ danh sách này.
- modules/contract/HandoffI5B.md giải thích các luồng đã thử và quyết định còn mở. API60_review.csv ghi trạng thái của 60 thao tác. AccessI5B.tsv ghi tài khoản LAB, đối tượng và quyền bổ sung.
- modules/contract/QuoteCheckout.md mô tả hai đường checkout mới. Không tự chuyển sang đường cũ nếu bị từ chối.
- base chứa nguồn I2H. modules/install chứa 12 phần bổ sung. Các README trong hai thư mục con là tài liệu của từng mốc cũ. Chỉ chạy từ thư mục gốc như trên.

Bộ kiểm thử dựng 43 bảng lõi, 5 bảng phụ gốc và 4 bảng phụ bổ sung. Các tài khoản và dữ liệu thử chỉ tồn tại trong LAB. Container dùng tmpfs, không kết nối mạng, không mở cổng, tự xóa sau khi chạy. Không thể dùng làm máy chủ cho resolver. Chưa kiểm thử GraphQL. Chưa chốt chính sách phí, xử lý thanh toán thất bại, phạm vi danh mục và RoleInput. Không import vào Dev. API HOLD.
