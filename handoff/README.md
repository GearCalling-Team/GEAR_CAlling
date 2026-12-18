# Bàn giao từng nhiệm vụ

Bắt đầu ở [kế hoạch tuần và ngày](CHECKLIST.md). Mỗi người chọn một mã riêng, ghi tên và thống nhất người rà soát. Kế hoạch mẫu có thể đổi theo ưu tiên của nhóm.

Việc mới dùng [mẫu bàn giao](TEMPLATE.md), ví dụ [PCB-002](PCB-002.md). Đặt tên theo mã, chẳng hạn `FOD-001.md`. Nếu đã có tệp theo mã, tiếp tục trong tệp đó. Mẫu đặc tả ở [specs](../specs/TEMPLATE.md) mô tả hành vi cần đạt.

Cuối phiên, thay phần điểm dừng cũ bằng thông tin mới. Lịch sử đã lưu trong Git. Khi bàn giao cho AI, gửi mã và đường dẫn nếu AI có quyền đọc nhánh. Nếu chưa có quyền, gửi mục hôm nay, điểm dừng và đoạn đặc tả cần dùng. Loại bỏ token, mật khẩu và dữ liệu cá nhân.

## Bàn giao về dữ liệu

- [DB-17](DB-17.md) · Trạng thái MySQL 17.8.1, EER, CHECK và SP01.
- [SHOP-03](SHOP-03.md) · Từ điển CAT-02 cho PC Builder, bước 17.8.2.
- [OPS-005](OPS-005.md) · Quyền và chứng từ nhập kho, bước 17.8.3.

## Nội dung mỗi bàn giao

- Mã FR, phạm vi và nhánh
- Tệp đã sửa và quyết định liên quan
- Lệnh đã chạy, kết quả và bằng chứng đã lọc dữ liệu riêng tư
- Điều còn thiếu hoặc phụ thuộc
- Một việc tiếp theo và tiêu chí xác nhận hoàn thành
