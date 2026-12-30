# Yêu cầu chất lượng, tích hợp và nghiệm thu

Chưa chạy các kiểm tra. Mọi bằng chứng phải gắn với phiên bản đã chạy và được lọc dữ liệu riêng.

## Chất lượng

| Mã | Nhóm | Ngưỡng | Bằng chứng |
| --- | --- | --- | --- |
| NFR-01 | Phản hồi danh mục | Với 200 SKU mẫu và 10 người dùng đồng thời trong 5 phút, ít nhất 95% lượt đọc API danh mục hoàn thành trong 2 giây. | Lưu tổng lượt đọc, số lượt trong ngưỡng và cấu hình môi trường. Báo lỗi riêng, không tính lượt lỗi là đạt. |
| NFR-02 | Đồng bộ phòng | Phòng 5 thành viên, mạng ổn định. Ít nhất 19/20 thao tác hợp lệ hiển thị đúng trên thiết bị nhận trong ≤ 3 giây. Sau 60 giây chưa đồng bộ, báo quá hạn và tra cứu trạng thái trước khi thử lại. | Đo từ lúc bấm gửi tới khi máy nhận hiển thị đúng phiên bản. Lưu 20 cặp mốc có đồng bộ thời gian. Kiểm tra riêng quá hạn và thử lại không ghi trùng. |
| NFR-03 | Toàn vẹn | Thực hiện 10 lần thử cạnh tranh đơn vị cuối với dữ liệu khởi tạo lại. Mỗi lần đúng một đơn, tồn bằng 0. | Chạy hai yêu cầu cạnh tranh ở mỗi vòng. Đối chiếu 10 cặp kết quả, đơn và biến động kho từng vòng. |
| NFR-04 | Khả năng sử dụng | Hoàn thành luồng mời, chọn món, chia tiền và xem đơn ở chiều rộng 360 px và 1366 px, không cuộn ngang toàn trang. | Lưu ảnh hai kích thước cùng kết quả thao tác. Kiểm tra cuộn ngang toàn trang ở từng bước. |
| NFR-05 | Quyền riêng tư | Mọi ca từ chối trong ma trận quyền không trả dữ liệu riêng. Nhật ký và báo cáo không chứa mật khẩu hoặc token. | So dữ liệu phản hồi của tài khoản A và B, ảnh và nhật ký đã lọc. Kiểm tra cả yêu cầu trực tiếp. |
| NFR-06 | Phục hồi | Phục hồi bản sao vào dữ liệu thử riêng. Đối chiếu số đơn, tổng tiền và tồn theo từng SKU với thời điểm sao lưu. | Ghi mốc bản sao. So số đơn, tổng giá trị và tồn theo mã trên môi trường phục hồi tách biệt. |
| NFR-07 | Truy vết | Mỗi lần đổi trạng thái đơn hoặc điều chỉnh kho có người thực hiện, mốc giờ, giá trị cũ, mới và mã đối chiếu. | Lấy một đơn đi đủ vòng đời, một đơn hủy và một lần nhập tồn. So từng sự kiện với dữ liệu trước và sau. |

## Nghiệm thu

| Mã | Luồng | Kết quả | Bằng chứng |
| --- | --- | --- | --- |
| AT-01 | Đăng nhập và quyền sở hữu | B không đọc được đơn của A. Nhân viên có quyền xử lý đơn. | Hai khách, Staff, Guest và Admin. Kiểm tra Admin mua riêng và xử lý đơn cửa hàng trên cùng tài khoản. |
| AT-02 | PC Builder sang giỏ | Sai chuẩn bị chặn. Cấu hình hợp lệ sang đủ SKU, số lượng và giá. | Giỏ trước và sau khi thử sai socket, thiếu SKU và khi tất cả đạt. |
| AT-03 | Năm người lập phòng và chia tiền | Quét lại không đếm trùng. Tổng 960.000 đồng cho ra 192.000 đồng mỗi người. | Danh sách ẩn danh, hai phiên của cùng tài khoản và bảng chia cuối. |
| AT-04 | Khóa phòng và giới hạn chi | Bằng trần được chốt. Vượt 1 đồng bị chặn. Thay đổi từ phiên cũ bị từ chối. | Hai phiên bản phòng, trường hợp bằng trần và vượt đúng một đồng. |
| AT-05 | Đặt đơn và thử lại | Thanh toán mẫu lỗi giữ nguyên giỏ. Sau thành công, thử lại chỉ trả một mã đơn. | Mô phỏng thất bại và mất phản hồi sau thành công. So số đơn và kho theo khóa đã che. |
| AT-06 | Cạnh tranh và hủy đơn | Không bán quá số lượng. Hủy lặp chỉ hoàn tồn một lần. | Hai phiên cùng tranh đơn vị cuối và hai lần gửi hủy. So nhật ký từng SKU. |
| AT-07 | Xử lý và phục hồi | Đơn hoàn tất không được hủy. Dữ liệu phục hồi khớp bản đã sao lưu. | Lịch sử đơn hoàn tất và bảng đối chiếu sau phục hồi trong vùng thử riêng. |

## Ngoại lệ

| Mã | Tình huống | Kết quả |
| --- | --- | --- |
| EC-01 | Hai thiết bị gửi cùng một mã mời. | Tài khoản chỉ xuất hiện một lần. Số người chia không đổi ở lần hai. |
| EC-02 | Thành viên lưu món sau khi chủ phòng khóa. | Báo phòng đã khóa, trả phiên bản mới và giữ nguyên tổng. |
| EC-03 | Phí giao làm tổng vượt trần 1 đồng. | Chặn chốt, nêu số tiền vượt và cho chủ phòng sửa. |
| EC-04 | Cấu hình có một linh kiện bị ẩn. | Không chuyển bộ linh kiện dở dang vào giỏ. |
| EC-05 | Hai yêu cầu hợp lệ tranh món cuối. | Một yêu cầu thành công. Yêu cầu còn lại không làm giảm tồn thiết bị. |
| EC-06 | Mất kết nối sau khi ghi đơn. | Truy vấn lại theo khóa gửi ban đầu, hiển thị đơn đã ghi. |
| EC-07 | Hai nhân viên cùng xử lý hủy và chuyển giao. | Chấp nhận một lần cập nhật hợp lệ. Lần sau phải đọc lại trạng thái. |
| EC-08 | Không lưu được thời gian phản ứng. | Cho phép quay lại và tiếp tục đặt đơn. Không sửa giỏ hoặc giảm giá. |

## Tích hợp

| Mã | Điểm nối | Hành vi |
| --- | --- | --- |
| INT-01 | Cấu hình và kho | Ánh xạ mã nguồn sang SKU đã duyệt. Không xác định được thì giữ nháp. |
| INT-02 | Phòng và đơn | Gửi mã phòng, phiên bản và khóa xác nhận. Phát hiện bản cũ thì yêu cầu tải lại. |
| INT-03 | Đơn và thanh toán mẫu | Lưu kết quả mô phỏng theo khóa. Không phát sinh giao dịch bên ngoài. |
| INT-04 | Phí giao và game | Chỉ dùng phí dự phòng đã được duyệt. Lỗi xếp hạng hoặc chat không ảnh hưởng đơn. |

## Màn hình

| Mã | Trang | Nghiệp vụ |
| --- | --- | --- |
| UI-01 | Trang chủ và danh mục | Khách tìm PC, linh kiện, điện thoại hoặc món. Có trạng thái đang tải, rỗng và thử lại. |
| UI-02 | Đăng nhập và đăng ký | Khách đăng nhập rồi trở về trang đã chọn. Liên kết mời được kiểm tra lại. |
| UI-03 | Chi tiết sản phẩm | Chọn biến thể, xem giá, lượng còn và lý do không thể thêm. |
| UI-04 | Tạo cấu hình PC | Thành viên chọn từng nhóm linh kiện, xem lỗi theo dòng và lưu nháp. |
| UI-05 | Giỏ cá nhân | Đổi số lượng, bỏ dòng, xem tạm tính và xác nhận địa chỉ. |
| UI-06 | Thực đơn | Chọn món và giỏ. Hiện số phần và tiền, âm thanh mặc định tắt. |
| UI-07 | Phòng nhóm | Chủ phòng quản lý thành viên và khóa. Popup mời trực tiếp 15 giây, mở lại tại Notification Center. Hiển thị trạng thái đồng bộ và quá hạn. |
| UI-08 | Ngân sách và chia tiền | Hiện các khoản, phần chia, tiền dư hoặc vượt. Khi chặn phải có lý do. |
| UI-09 | Xác nhận đơn | Người đặt duyệt tổng, nhận mã hoặc tra cứu lần gửi chưa rõ kết quả. |
| UI-10 | Lịch sử đơn | Xem ngày, giá chốt và tiến độ. Cho hủy khi trạng thái còn cho phép. |
| UI-11 | Quản lý hàng và món | Quản trị viên cập nhật giá, nhập tồn, ẩn mặt hàng và tra nhật ký. |
| UI-12 | Hàng chờ xử lý | Nhân viên lọc đơn, xem thông tin giao và chọn hành động hợp lệ tiếp theo. |
| UI-13 | Reaction Time và bảng xếp hạng | Chờ đỏ, xanh CLICK NOW, tiến độ 0/5 đến 5/5, trung bình ms và hạng. Chat độc lập. Luôn có nút về phòng. |
| UI-14 | Cấu hình chia sẻ | Người nhận xem bản chỉ đọc, sao chép nếu đã đăng nhập và kiểm tra giá mới. |

Điều kiện phát hành gồm P0 đầy đủ, đạt 7/7 AT, ít nhất 90% tổng số ca đã chốt đạt, không có lỗi Critical hoặc High mở, CI bắt buộc thành công, có URL demo, hồ sơ và bằng chứng phục hồi. Ca chờ, bị chặn hoặc chưa chạy vẫn nằm trong mẫu số.
