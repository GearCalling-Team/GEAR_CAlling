# GEAR CAlling · Bàn giao SQL cho GraphQL · I6I

**Bản rà soát ngày 30/12/2026 · API HOLD.** Có thể chuẩn bị resolver bằng mock, thống nhất đầu vào và viết ca kiểm thử. Chưa có bằng chứng chạy GraphQL, chưa cấp quyền triển khai hay kết nối ứng dụng với Dev.

## Bắt đầu với một thao tác

1. Mở [Operations60.csv](Operations60.csv), lọc theo Field. Cột SDL lấy từ docs/08-API/schema.graphql tại ab39c9e. Scope và ReviewGate là đề xuất rà soát. Đường dẫn trong cột Document tính từ thư mục này.
2. Tra ID trong [Routes.csv](Routes.csv). Một thao tác có thể cần nhiều dòng. Cột Login ghi tài khoản thử nghiệm, không chứa mật khẩu. Không tự cấp quyền rộng hơn để xử lý đường gọi còn thiếu.
3. Đối chiếu tham số trong database/lab/I5C/reference.tsv của bản Git review. Đọc kiểu trả về trong [schema.graphql](../../docs/08-API/schema.graphql). Với TEMP, xem định nghĩa trong lab-only. Không chạy các tệp đó trên Dev.
4. Kiểm tra quyền, dữ liệu trả về, lỗi, phiên và giao dịch ở cấp resolver. Lưu truy vấn, biến đã loại thông tin nhạy cảm, kết quả mong đợi, kết quả thực tế và commit kiểm thử trước khi đổi NOT_RUN.

## Mức bằng chứng

60 thao tác gồm 26 Query và 34 Mutation có ít nhất một phần luồng liên quan được thử bằng SQL. PARTIAL không đo mức hoàn thành API. Các dòng ghép nhiều hành vi có thể mới kiểm tra một nhánh. Ví dụ saveProduct được thử qua tạo sản phẩm kèm SKU đầu tiên. Đăng nhập chưa thử kiểm tra mật khẩu hoặc cookie.

| Nguồn | Số dòng ánh xạ | Ý nghĩa |
|---|---:|---|
| I5C | 58 | Có quyền trực tiếp trong danh sách LAB cho đối tượng được nêu. Một quyền có thể lặp ở nhiều thao tác. |
| TEMP | 8 | myBuilds, room, myRooms, roomBudget, myOrders, order, orderQueue và inventory dựa vào 3 thủ tục tạm. Chưa nằm trong 81 procedure I5C. |
| REFERENCE_ONLY | 2 | foodMenu đối chiếu hai view bằng gear_dev. Cần đường đọc công khai giới hạn trường và hỗ trợ phân trang. |

I5C có 81 procedure, 20 view. Mốc Dev43 H6 có 64 procedure, 18 view. Không mặc định chúng đồng bộ. 18 dòng [Decisions18.csv](../../database/lab/I5C/modules/contract/Decisions18.csv) giữ nguyên các đề xuất trước I6. Tài liệu trong notes ghi bối cảnh các LAB lịch sử, lệnh trong đó thuộc gói thử tương ứng. Các thủ tục trong lab-only chỉ dùng để đọc mã và rà soát. Tài khoản và dữ liệu thử của I6 được tạo riêng ngoài I5C.

## Thứ tự đề xuất cho thành viên API

| Đợt | Phạm vi | Điều kiện kiểm tra |
|---|---|---|
| 1 | me, products, product, sku, myCart | Guest, phiên hết hạn, SKU ẩn, trang 9/12 và đọc giỏ trống không tạo giỏ. Giới hạn sku ở GEAR cho bản thử. |
| 2 | register, login, logout, ensureMyCart, setCartLine, removeCartLine | Chốt email, cookie, phiên, nguồn giá đã xem, ánh xạ lineId và xử lý phiên bản cũ. |
| 3 | checkoutPreview, checkout, checkoutStatus | Chốt chính sách phí và quoteToken. Kiểm tra hết hạn, từ chối thanh toán và gửi lại cùng khóa. |
| 4 | Phòng, PC Builder, Food, game, vận hành | Chốt đường đọc tạm, quyền xử lý và thiếu trường trước khi tích hợp. |

## Quyết định cần DB và API cùng duyệt

- RoleInput thiếu phiên bản kỳ vọng. StockInput thiếu phiên bản kho, khóa chống lặp, tham chiếu và mã lý do. Chốt bên tạo từng giá trị và cách giữ nguyên khi gửi lại.
- ProductInput chưa đủ để tạo sản phẩm cùng SKU đầu tiên. Chốt tạo chung hoặc tách nghiệp vụ. Xem notes/Catalog.md.
- createInvite cần loại và người nhận. joinRoom cần bước tra lời mời. Chốt ORDERED và PLACED, quyền Host và các trường ngân sách.
- sharedBuild cần tên công khai, nhãn và mã hóa token. Chốt trường hợp không còn SKU LIVE. Không để lộ tài khoản chủ.
- Chốt phạm vi categories, giá giao hàng và cách xử lý báo giá sau thanh toán bị từ chối. Không coi chính sách giả lập là chính sách thật.

## Mẫu nghiệm thu đầu tiên

Dùng [smoke.graphql](smoke.graphql) với mock trước. Khi có resolver, chạy từng operation theo tên. ShopFirstPage phải loại SKU ẩn và giới hạn 9 sản phẩm. CurrentBuyer và PersonalCart dùng hai phiên khác nhau để kiểm tra không lẫn tài khoản, sau đó thử phiên bị thu hồi. Không lưu cookie hoặc token trong bằng chứng.
