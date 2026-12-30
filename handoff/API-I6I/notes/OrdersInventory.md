# I6G · Đơn hàng và tồn kho


## Bàn giao cho người làm GraphQL

| Thao tác | Bằng chứng cần kiểm tra trong LAB | Phần còn mở |
|---|---|---|
| myOrders | MINE lọc theo người mua và trạng thái trước khi đếm, sắp ID giảm dần | Các bộ lọc khác và định dạng OrderPage |
| order | DETAIL trả ID, trạng thái, tổng tiền, phiên bản cho chủ đơn hoặc người có quyền xử lý | Dòng hàng, địa chỉ và chính sách ẩn dữ liệu |
| orderQueue | QUEUE yêu cầu order.process thuộc Staff hoặc Admin | Dữ liệu nhiều trang và bộ lọc đầy đủ |
| cancelOrder | order_stock nhận phiên, CANCEL, ID, phiên bản và lý do. Hai lệnh hủy PENDING cùng lúc chỉ hoàn một lần | Chưa thêm ca Staff hủy PREPARING thành công ở I6G |
| inventory | STOCK giới hạn Admin, xem SKU có bản ghi kho theo ID tăng dần, trang 9 hoặc 12 | Cần chốt cách hiển thị SKU chưa nhập và trường bổ sung |
| adjustStock | stock_change với ADJUST, phiên bản kho, khóa yêu cầu, tham chiếu, mã lý do và ghi chú | Chốt ánh xạ StockInput. RETURN và nhập hàng có quy trình riêng |

ops_read chỉ là mô hình đọc thử, nằm ngoài 81 procedure gốc. Chuỗi phân cách bằng dấu / dùng cho test. Không đưa tài khoản LAB hoặc chuỗi này vào API. Người phụ trách API cần đối chiếu quyền trước khi chọn đường đọc chính thức. Không dùng kết quả SQL để đánh dấu resolver PASS.

## Đối chiếu sau khi chạy

I6F có 409 đơn vị, 56 dòng biến động và 4 đơn. Hủy đơn phòng I5A trả 3 phần cơm, sau đó kiểm kê +2 rồi -2. Kỳ vọng 412 đơn vị, 59 biến động, 4 đơn và 21 phần cơm. Nếu lỗi khi ghi lịch sử thì giao dịch phải hoàn tác. Chạy lại từ đầu bằng thư mục LAB mới, không chạy script trên Dev.
