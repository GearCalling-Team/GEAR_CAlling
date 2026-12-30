# PC Builder và dữ liệu nguồn

FR-PCB-001 đến 007 · BP-03 · AT-02 · INT-01

Trong bản xuất 38.968 sản phẩm, 1.340 CPU thiếu socket. Cả 4.249 bo mạch và 11.323 RAM đều thiếu ram_type. Giá nguồn bằng 0 ở 28.592 dòng. Phép kiểm tra chỉ chạy trên dữ liệu đã chuẩn hóa và cần phân biệt ba kết quả.

| Kết quả | Ví dụ | Hiển thị và tác động |
| --- | --- | --- |
| COMPATIBLE | CPU và bo đều có socket A đã xác minh | Đạt riêng quy tắc socket. Tiếp tục đánh giá các quy tắc khác. |
| INCOMPATIBLE | CPU socket A, bo socket B | Nêu hai linh kiện xung đột, cho đổi lựa chọn và chặn chuyển cả bộ. |
| UNKNOWN | CPU thiếu socket hoặc bộ RAM thiếu số thanh | Liệt kê mã SKU và trường thiếu. Cho lưu nháp khi có SKU, chặn chuyển cả bộ. |

## Hợp đồng kiểm tra đề xuất

Trình duyệt gửi các cặp skuId và quantity theo đơn vị bán, phiên bản cấu hình nếu đã lưu và phiên bản giỏ khi chuyển. Máy chủ đọc lại loại, thông số, trạng thái, giá và lượng khả dụng. Kết quả gồm status, issues, warnings, canSaveDraft và canAddToCart. Gợi ý nâng RAM thuộc warnings. Riêng gợi ý này không đổi status hoặc chặn giỏ.

Nếu có xung đột đã biết, trả INCOMPATIBLE trước UNKNOWN và vẫn liệt kê các trường thiếu. Không có xung đột nhưng còn thiếu thông tin thì trả UNKNOWN. Kiểm tra thương mại độc lập với trạng thái kỹ thuật. Một bộ đạt kỹ thuật vẫn có thể hết hàng.

## Lưu và chuyển cả bộ

1. Kiểm tra CPU, bo, RAM, nguồn, vỏ và lưu trữ. Kiểm tra iGPU và GPU rời khi cần. Quy tắc demo nguồn yêu cầu tổng TDP đã biết cộng 100 W. Đây là quy ước minh họa.
2. Với cấu hình đã có SKU, xác minh chủ thể rồi ghi phiên bản và các dòng trong một giao dịch. Nếu mã nguồn chưa có SKU, giữ lựa chọn tạm trên giao diện và thông báo chưa lưu được dòng đó. Cột build_items.sku_id đang bắt buộc. Lưu bền dòng chưa ánh xạ cần quyết định dữ liệu riêng.
3. Khi thêm vào giỏ, khóa giỏ và kiểm tra quyền, phiên bản, giá và tổng lượng theo SKU kể cả dòng đã có. Nếu có lỗi chặn, giữ nguyên giỏ. Nếu đạt, ghi đủ dòng, tăng phiên bản và trả tổng mới. Chỉ trừ tồn lúc đặt.

Nguồn và rủi ro nằm trong [đối chiếu PC_PICKER](../05-erd/PC_PICKER.md). Quy tắc mẫu ở [PCB-001](../../specs/PCB-001.md) và [PCB-002](../../specs/PCB-002.md).
