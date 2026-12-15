# Chốt đơn và bảo toàn dữ liệu

Xác thực quyền trước khi tra khóa theo người đặt. Không tạo lần gửi độc lập khi kết quả lần trước chưa rõ. R02, R03 và R04 đang chờ duyệt.

## Xử lý yêu cầu đặt

| Tình huống | Phản hồi | Tác động |
| --- | --- | --- |
| Lần đầu, dữ liệu hợp lệ | Kiểm tra quyền và bản duyệt, mô phỏng rồi ghi toàn bộ. Khi thành công trả mã đơn chờ xử lý. | Một đơn và đúng một lần trừ tồn. |
| Mất phản hồi, chưa rõ kết quả | Tra theo khóa cũ và đúng người đặt. Chỉ thử lại với cùng khóa và cùng nội dung. | Không tạo lần đặt độc lập. |
| Khóa đã thành công, cùng nội dung | Trả lại đúng kết quả cũ, kể cả khi tồn đã hết hoặc phòng chuyển sang đã đặt. | Không trừ lại tồn. |
| Cùng khóa, nội dung khác | Từ chối. Chỉ dùng khóa mới sau khi xác định kết quả cũ và người đặt duyệt lại bản đã đổi nếu còn được đặt. | Đơn cũ không đổi. |
| Lần đầu còn xử lý | Không khởi động thêm lần ghi. Đề xuất hiển thị đang xử lý và cho tra lại theo R03. | Tối đa một kết quả cuối. |
| Mô phỏng đã báo thất bại | Lưu kết quả thất bại theo khóa. Gửi lại cùng khóa trả kết quả cũ. Người dùng có thể chủ động thử lần mới với khóa mới. | Không có đơn, giữ giỏ và tồn. |
| Giá, phí hoặc tồn đổi | Chỉ rõ mọi dòng ảnh hưởng. Chặn đến khi sửa, tính lại và duyệt lại. Đường sửa phòng đã khóa còn chờ R02. | Không ghi một phần. |
| Mô phỏng thành công, ghi lỗi | Hoàn tác toàn bộ dữ liệu đơn và kho. Không hiển thị mã đơn thành công. Việc khôi phục kết quả theo khóa còn chờ R04. | Giữ giỏ. Không để đơn dở dang. |
| Hai khóa cùng một phòng | Khi đã có đơn, không tạo thêm đơn cho phòng. Phiên cạnh tranh phải đọc lại trạng thái sau lần ghi trước. | Tối đa một liên kết phòng và đơn. |

## Trạng thái

| Đối tượng | Chuyển bước | Điều kiện |
| --- | --- | --- |
| Phòng | Mở → Đã khóa | Chủ xác nhận danh sách và lựa chọn ở phiên bản hiện tại. Dừng sửa dòng và thay đổi thành viên. |
| Phòng | Đã khóa → Mở | Chủ mở lại khi chưa đặt. Duyệt lại bảng chia, tổng và phí sau khi sửa. |
| Phòng | Mở hoặc Đã khóa → Đã hủy | Chủ hủy trước khi đặt. Thu hồi quyền vào bằng lời mời. Không phát sinh hoàn tồn. |
| Phòng | Đã khóa → Đã đặt | Ghi đơn nhóm thành công. Không mở lại kể cả khi đơn liên kết bị hủy. |
| Đơn | Chờ xử lý → Chuẩn bị → Đang giao → Hoàn tất | Nhân viên hoặc quản trị viên xử lý đúng từng bước. Không lùi, bỏ bước hoặc đổi trạng thái cuối. |
| Đơn | Chờ xử lý → Đã hủy | Người đặt được hủy đơn của mình. Nhân viên xử lý phải ghi lý do khi hủy. |
| Đơn | Chuẩn bị → Đã hủy | Chỉ người có quyền vận hành, bắt buộc có lý do. Từ đang giao trở đi không cho hủy. |
| Thanh toán mẫu | Chờ → Thành công hoặc Thất bại | Chỉ ghi đơn nếu mô phỏng thành công. Khi hủy đơn, ghi nhận hủy mô phỏng, không chuyển tiền thật. |

## Tồn kho

| Loại | Đặt | Hủy |
| --- | --- | --- |
| Thiết bị bán | Trừ lượng từng SKU. PC tự chọn tách từng linh kiện. | Hoàn theo đúng mã và lượng đã trừ. |
| Đồ ăn, đồ uống | Trừ tổng số phần. Combo được tính theo thành phần. | Hoàn đúng phần đã trừ, không cộng thêm dòng combo. |
| Gói thuê mẫu | Ghi số bộ, thời gian nếu có và phí. | Không hoàn thiết bị vào kho bán. |
| Phí giao và ưu đãi | Ghi khoản tiền đã duyệt. | Không có biến động tồn. |

## Đơn mẫu

| Dòng | Tính tiền | Giá trị | Kho hoặc dư |
| --- | --- | --- | --- |
| Gói PC mẫu | 2 bộ × 250.000 đ cho 1 buổi | 500.000 đ | Không trừ máy |
| Bàn phím | 1 chiếc × 180.000 đ | 180.000 đ | Trừ 1 chiếc |
| Đồ ăn | 5 phần × 40.000 đ | 200.000 đ | Trừ 5 phần |
| Đồ uống | 5 ly × 10.000 đ | 50.000 đ | Trừ 5 ly |
| Phí giao | 1 lần, không có mã giảm | 30.000 đ | Không đổi |
| Tổng | 5 người, trần 1.000.000 đ | 960.000 đ | Dư 40.000 đ |

960.000 đ chia 5 người bằng 192.000 đ mỗi người. Khi hai người đồng thời hủy và giao cùng đơn, chỉ cho một thay đổi được ghi. Không cho hoàn tồn nếu đơn đã chuyển sang giao.
