# Kiểm thử tự động Postman sau tích hợp

Trạng thái 31/12/2026 · Kế hoạch, chưa tạo hoặc chạy collection. Người phụ trách Backend và QA chỉ đưa luồng vào bộ tích hợp khi hợp đồng đã chốt và resolver đã chạy trên MySQL thử. Duy trì các bài kiểm thử Node trong lúc phát triển. Không dùng endpoint mock 4017 hay server memory để xác nhận tích hợp DB.

## Trước khi chạy

- Kiểm tra collection sẵn có trên máy nhóm, tách bản nháp khỏi bộ chạy. Dùng biến baseUrl cho môi trường thử giữ server mở. Xác nhận nguồn qua /ready và danh sách thao tác được phép. Dừng nếu trỏ nhầm môi trường.
- Chuẩn bị seed riêng theo runId, hai người mua A/B, Staff có quyền và bị thu hồi, Admin, Host, Co-host và thành viên ngoài phòng. Tách cookie jar theo người dùng, không chia sẻ giá trị cookie, mật khẩu hoặc token qua Git, console hoặc báo cáo.
- Lưu mã ca ổn định, liên kết FR, API ID, commit, phiên bản seed và môi trường. Dữ liệu tạo bằng API được đọc lại bằng yêu cầu độc lập. Đối soát DB bằng runner riêng chỉ đọc, Postman không nhận quyền MySQL.

## Thứ tự triển khai

| Nhóm | Luồng | Tiêu chí |
|---|---|---|
| PM-01 · Smoke | health → ready → products → product → sku | Nguồn đúng, phân trang không trùng, ID và giá khớp, SKU ẩn không lộ. |
| PM-02 · Phiên | register → xác minh thử → login → me → logout → me | Đúng chủ, không trả thông tin đăng nhập, phiên cũ bị thu hồi, B độc lập. |
| PM-03 · Giỏ | myCart → ensureMyCart hai lần → setCartLine → đọc lại → removeCartLine → đọc lại | Giỏ duy nhất, lưu cartId, lineId và version động. Đối chiếu tổng VND dạng chuỗi, đúng chủ, không đổi khi lỗi. |
| PM-04 · Ca âm | Thiếu giá, giá đổi, hết tồn, sai phiên bản, sai chủ, tài khoản khóa | Kiểm HTTP, errors[].extensions.code, payload.errors[].code và dữ liệu sau lỗi theo hợp đồng từng ca. |
| PM-05 · Nghiệp vụ mở rộng | Checkout, giao hàng, hủy, kho, phòng, chia tiền, Food, Builder và Game theo từng đợt | Chỉ thêm khi đường DB tương ứng đã sẵn sàng. Đối chiếu [R01–R12](ROLE-REVIEW.md), đặc biệt quyền Staff và Host. |
| PM-06 · Nâng cao | Chạy theo bộ dữ liệu, mất phản hồi rồi gửi lại, cạnh tranh cùng version, hồi quy CI | Tránh trùng đơn hoặc biến động kho. Dùng Node hỗ trợ đồng thời thật, không suy ra từ hai lần gọi tuần tự. |

## Điều kiện báo cáo

Mỗi ca dương cần mã HTTP đúng, đúng cấu trúc, không có lỗi ngoài dự kiến và trạng thái sau hành động đúng. Ca âm chỉ PASS khi nhận đúng lỗi và không phát sinh tác dụng phụ. Không dùng HTTP 200 làm tiêu chí duy nhất. Tổng hợp PASS, FAIL, BLOCKED, NOT_RUN và bằng chứng đã lọc. Chỉ đặt ngưỡng độ trễ sau khi có dữ liệu và tải quy ước. Chạy Postman CLI trong CI khi runner tiếp cận được môi trường thử, lưu báo cáo đã loại bỏ thông tin riêng. Không tự tải dữ liệu lên workspace chia sẻ.
