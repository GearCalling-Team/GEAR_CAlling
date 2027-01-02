# GEAR_CAlling · Hướng dẫn cho mỗi phiên làm việc

1. Đọc [HANDOFF.md](HANDOFF.md), kiểm tra nhánh hiện tại và những thay đổi đang có. Giữ nguyên thay đổi của người cùng làm. Xem [kế hoạch tuần và ngày](handoff/CHECKLIST.md) và bàn giao của đúng mã được giao. Ưu tiên yêu cầu mới nhất của người dùng nếu kế hoạch đã cũ.
2. Xác định đúng mã FR và mở một tệp trong [SRS](docs/04-srs/README.md). Đọc luồng BP, mục quyết định và phần dữ liệu liên quan khi cần. Chỉ mở bản PDF đầy đủ khi thiếu thông tin.
3. Dùng [mẫu đặc tả](specs/TEMPLATE.md) để ghi phạm vi, ngoại lệ và tiêu chí chấp nhận. Giữ mã FR trong yêu cầu, kiểm thử và pull request. Nếu cần thay đổi hành vi đã thống nhất, ghi quyết định cùng lý do.
4. Khi có mã, kiểm tra trường hợp thành công, thất bại và quyền truy cập liên quan. Ghi lệnh, kết quả thật và phần chưa chạy. Không suy ra tính năng đã hoạt động từ việc có tài liệu hoặc bảng SQL.
5. Cập nhật bàn giao theo việc trong [handoff](handoff/README.md). Ghi kết quả, phần chưa kiểm tra và một bước tiếp theo. Khi đổi trạng thái, cập nhật đúng dòng của mã việc trong kế hoạch. Chỉ sửa HANDOFF.md khi có thay đổi chung quan trọng.

## Git và dữ liệu

- Mật khẩu Dev43 do chủ dự án tự đặt và nhập tại máy. Không tự sinh, đặt lại, thay đổi hay lưu mật khẩu của root, gear_dev hoặc tài khoản dịch vụ Dev43. Không yêu cầu gửi mật khẩu qua chat.

- Nhánh công việc xuất phát từ develop. Tạo pull request về develop. Nhánh main dành cho bản ổn định. Đặt tên theo mẫu feature/fod-001-menu-management khi triển khai từng yêu cầu.
- Dữ liệu dùng cho kiểm thử phải là dữ liệu giả. Không đưa mật khẩu, token, tệp môi trường thật, ảnh cá nhân, dữ liệu xuất từ MySQL hoặc báo cáo chứa dữ liệu cá nhân vào repository.
- Không chạy DDL trên pc_picker. Chưa có quy trình triển khai được xác nhận. Khai báo mọi thay đổi schema và ảnh hưởng đến dữ liệu trong pull request.
- Khi gặp khác biệt giữa bản cũ và SRS, xem [DECISIONS.md](DECISIONS.md). Chủ phòng là quyền theo từng phòng. Admin sử dụng được các tính năng thành viên trên cùng tài khoản.
