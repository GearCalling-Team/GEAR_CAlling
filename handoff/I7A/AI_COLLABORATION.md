# Hai người, một hợp đồng

Chủ dự án duyệt thay đổi hợp đồng, DB và kết quả QA. Thành viên Backend chịu trách nhiệm resolver và xác thực. Người làm Frontend chịu trách nhiệm màn hình, client và kiểm thử trình duyệt. AI thực hiện theo phạm vi mỗi PR. Git lưu quyết định dùng chung.

1. Trước mỗi phiên, xác nhận commit, nhánh và tệp đang sửa. Tạo nhánh riêng từ develop đã cập nhật. Đọc handoff/API-I6I/README.md và phân công trong handoff/CHECKLIST.md.
2. Bắt đầu với ShopFirstPage. Hai bên dùng cùng tài liệu contracts. Backend kiểm tra query qua GraphQL server dùng repository giả lập. FE thử giao diện qua mock. Gặp khác biệt, ghi rõ trường, kiểu, ví dụ và tác động. Chủ dự án duyệt thay đổi bằng PR hợp đồng trước khi sửa hai bên.
3. Kết thúc ngày, mỗi bên ghi ID, commit, trạng thái, lệnh đã chạy, kết quả thật và một điểm cần hỗ trợ. Chỉ một người hợp nhất API_PROGRESS.csv. Không đưa token, mật khẩu, .env hay backup lên Git hoặc vào prompt.
4. Chỉ ghi Integrated=YES khi FE gọi endpoint Backend được duyệt và không dùng mock I7. Test=PASS cần bằng chứng theo từng thao tác và môi trường. Ghi rõ Backend dùng fixture hay SQL. Không dùng 14 bài mock để tính resolver PASS.
5. Tám thao tác TEMP và foodMenu chưa có đường dịch vụ hoàn chỉnh. Để ngoài đợt một. Giữ VIP/Rush ở danh sách ý tưởng.
