# 17.12I.5B • Cài đặt tích hợp trước khi thử nghiệp vụ

Giải nén vào D:\GEAR-Tools. Giữ ZIP I2H và các báo cáo ngắn đến I5A ở vị trí cũ. Dùng Docker Desktop Linux containers với mysql:8.0.46 đã có trên máy. Chạy nội dung PowerShell.txt và chỉ gửi short.txt.

Bộ này phụ thuộc vào ZIP I2H. Script dựng MySQL tạm trên tmpfs, không mạng, chỉ gắn hai thư mục nguồn thử ở chế độ đọc. Không nhập SQL trực tiếp vào Dev. Script không đưa tài khoản hoặc dữ liệu khách hàng thật vào LAB.

## Thứ tự cài đặt

1. workflow.sh dựng nền I2H, kiểm tra 43 bảng lõi, 18 view, 64 procedure, 9 function và 7 trigger theo các bước gốc.
2. install/all.sh nạp 12 file SQL trước khi có dữ liệu nghiệp vụ. Chín schema LAB bổ sung gồm bốn bảng phụ. role_guard có một dòng để khóa giao dịch, còn rounds, demo_policy và quote_cache phải trống. zones.sql chỉ nạp vùng giao giả lập ở I4M.
3. inspect.sh đối chiếu quyền trực tiếp và ghi nhận định nghĩa trước thử nghiệm. Bộ thử chạy lại I2I, I4B đến I5A, sau đó so sánh lại. Kiểm tra quyền mới giới hạn ở đối tượng, quyền cấp schema và cột, không phải đánh giá toàn bộ quyền hiệu lực.
4. Khi thành công, file I5B_*.signatures.tsv nằm cạnh báo cáo. Mỗi dòng ghi schema, procedure, thứ tự, hướng, tên và kiểu tham số. Vị trí 0 đánh dấu procedure không tham số. Không chứa giá trị gọi thực tế.

## Bàn giao API

Đọc contract/HandoffI5B.md trước. Đây là bản LAB, chưa phải migration hoặc bản cài Dev. API HOLD.
