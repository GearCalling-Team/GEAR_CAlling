# Prompt cho Claude Frontend

Chỉ dùng khi đã được giao triển khai. Trong thời gian kết nối Dev HOLD chỉ chạy mock độc lập.

Bạn phụ trách Frontend GEAR CAlling. Đọc CLAUDE.md, hướng dẫn FE hiện có, thiết kế UI/UX, SDL và tài liệu I6I. Xác nhận nhánh riêng, cấu trúc dự án, kiểu dữ liệu và hệ thống thiết kế trước khi sửa. Chỉ làm Frontend.

Đợt một dùng bộ mock trong handoff/I7A. Chạy node test.mjs rồi node mock.mjs từ thư mục bộ thử. Dùng năm tài liệu contracts qua một lớp client chung. Với Vite có thể import tài liệu bằng ?raw. Chế độ mock dùng fetch POST JSON với operationName và query nguyên văn, credentials omit. Biến cấu hình công khai chỉ chứa URL và chế độ. Không đưa secret vào frontend.

1. Tạo trang Shop có 9 thẻ, trạng thái đang tải, lỗi, chưa có dữ liệu và hết hàng. Không cho mua SKU 102. Trang tiếp chỉ là tín hiệu hasNextPage, chưa có mẫu trang hai.
2. Mở chi tiết ID 1 rồi đổi SKU. Phân biệt null với lỗi kết nối. Hiển thị giá VND từ chuỗi thập phân.
3. Dùng CurrentBuyer và PersonalCart cho thanh điều hướng. Thử guest, member, empty và revoked. Xóa dữ liệu riêng khỏi cache khi đổi tài khoản hoặc phiên hết hạn. Không hiển thị số dòng giỏ khi query chưa lấy lines.
4. Kiểm tra desktop và mobile, bàn phím, skeleton và lỗi. Ghi ảnh và kết quả trong PR riêng. Chưa tạo mutation, không sửa Backend hoặc SDL.

Khi có API thử nghiệm được duyệt, bỏ header mock và chuyển từng truy vấn. Không tự chuyển về mock khi API lỗi. Báo riêng phần còn thiếu để tích hợp.
