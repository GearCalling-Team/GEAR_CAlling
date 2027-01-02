# BE-22C · Thử thủ tục đọc tài khoản, giỏ cá nhân và tồn kho

02/01/2027 · FR-IAM-004/005, FR-ORD-001 · Đề xuất để chủ dự án rà. Chỉ dùng dữ liệu giả trong MySQL 8.0.46 mới. [BE-22B](BE-22B.md) chỉ xác nhận tham số trên Dev43.

Thành viên đọc tài khoản và giỏ của mình. Ba thủ tục mới trong gear_service dùng party_actor để xác định phiên. Giỏ và kiểm tra tồn yêu cầu thêm cart.own qua party_right. be22c_quantity nhận cả phiên và chỉ trả cờ đủ hàng cho SKU GEAR đang bán có giá. Khi ghi, cart_set_line vẫn phải kiểm lại tồn. Không sửa SDL, bảng, thủ tục cũ, gear_dev hoặc mật khẩu Dev43.

## Tiêu chí chấp nhận

| Mã | Hành động | Kết quả | Phần giữ nguyên |
|---|---|---|---|
| AC-01 | Hai người đăng nhập, đọc me và myCart trước khi tạo giỏ | Đúng chủ, giỏ null. Đăng nhập lại thấy giỏ đã lưu | Đọc không tạo giỏ |
| AC-02 | Dùng phiên đã đăng xuất, truy cập bảng gốc hoặc gọi thủ tục cũ bằng tài khoản LAB đã chuyển quyền | Từ chối, không lộ dữ liệu | Giỏ người khác |
| AC-03 | Yêu cầu 4 rồi 5 khi tồn 4, thử 0, hết hàng, FOOD, ẩn và nháp | Chỉ trường hợp đầu trả đủ | Tồn kho |
| AC-04 | Cài, gỡ, cài lại, chạy hồi quy rồi gỡ | Không còn ba thủ tục và tài khoản sở hữu, khôi phục ba quyền EXECUTE cũ | Thủ tục cũ |

## Triển khai và kiểm chứng

Chạy `npm run check:migration:lab` từ gốc với Docker Desktop Linux containers và image mysql:8.0.46 có sẵn. Lệnh dùng máy chủ tạm, cổng loopback ngẫu nhiên và tmpfs. Không cần mật khẩu Dev43. Chỉ lệnh này bật ba đường đọc mới. `npm run check:db` giữ luồng cũ.

[Trình thử](../../backend/integration/be22c.js) kiểm tra tên trước khi [cài](../../database/migrations/be22c/up.sql), chuyển quyền của be05_self và be05_cart trong LAB, rồi [gỡ](../../database/migrations/be22c/down.sql) sau khi cài đủ. Tài khoản sở hữu gc_be22c_owner bị khóa đăng nhập. DDL gồm nhiều lệnh riêng, có thể dừng giữa chừng. Nếu lỗi, hủy môi trường tạm và chạy lại từ đầu. Không chạy hai tệp SQL trực tiếp trên Dev43.

AC-01 đến AC-03 đạt trong backend/integration/member.js, AC-04 đạt hai lần trên MySQL Linux cách ly qua CLI trực tiếp. Đã chạy Shop và luồng SQL đến T132. Backend 33/33, mock HTTP 14/14. Chưa chạy Docker Desktop của nhóm. LAB dùng định nghĩa từ kho mã, chưa kiểm tra cùng dữ liệu và quyền của bản sao Dev43 sau seed.

## Điểm chưa chốt

Bước tiếp theo là thử trên bản sao cách ly sau seed, kiểm tra quyền tối thiểu, hành vi party_actor, party_right và dữ liệu trả về trước khi xin duyệt triển khai. Checkout, Food, quản trị catalog và phòng vẫn cần đối chiếu riêng. Không mở ghi Dev43.
