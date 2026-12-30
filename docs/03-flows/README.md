# Tra quy trình theo việc cần làm

Dự thảo 03 v0.2 ngày 14/12/2026. Mã BP không thay thế mã HLR. Chọn một dòng rồi mở đúng tệp.

| Luồng | Tên | Mức |
| --- | --- | --- |
| [BP-01](BP-01.md) | Từ khách truy cập đến thành viên | P0 |
| [BP-01A](BP-01A.md) | Kiểm tra quyền sau khi đăng nhập | P0 |
| [BP-02](BP-02.md) | Tìm hàng và chọn đúng biến thể | P0 |
| [BP-03](BP-03.md) | Kiểm tra cấu hình và chuyển cả bộ vào giỏ | P0 và P1 |
| [BP-04](BP-04.md) | Tạo phòng và tham gia bằng lời mời | P0 |
| [BP-05](BP-05.md) | Cập nhật giỏ phòng và xử lý rời nhóm | P0 và P1 |
| [BP-06](BP-06.md) | Duyệt phí giao, ngân sách và bảng chia | P0 và P1 |
| [BP-07](BP-07.md) | Xác nhận đơn và xử lý khi mất phản hồi | P0 và P1 |
| [BP-08](BP-08.md) | Xử lý đơn và đối chiếu tồn kho | P0 và P1 |
| [BP-09](BP-09.md) | Hủy đơn và hoàn tồn đúng một lần | P0 |
| [BP-10](BP-10.md) | Reaction Time, xếp hạng và chat theo phòng | P1 |
| [BP-11](BP-11.md) | Chia sẻ và sao chép cấu hình PC | P1 và P2 |

Tra mã cụ thể trong [coverage.csv](coverage.csv). Đọc [quyết định](../../DECISIONS.md) khi cần xác nhận phạm vi.

[Bảng HLR v0.3](coverage-v03.csv) giữ 69 mã và liên kết BP. So với [bản gốc](coverage.csv), 7 nội dung thay đổi ở FOD-003, ROM-002, ROM-006 và GAM-001 đến 004. Xem [phạm vi](../01-BRS/versions.md) và [luật Gaming](../02-HLR/GAM-review.md).
