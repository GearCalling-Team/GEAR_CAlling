# 07 · Màn hình cần rà soát

[Bảng so Git 07 với frontend v0.12](../../handoff/FE-SCREENS.csv) · [Các điểm chờ chốt](../../handoff/CLAUDE-FE.md). Giữ bản Git 07 bên dưới làm mốc truy vết.

[Danh mục 52 màn hình](screen-inventory.csv) kế thừa Screen Inventory v0.1. Đường dẫn là đề xuất. Screen Specification v0.1 và Design Kit v0.7.1 còn hình ảnh hoặc mô tả của trò lật thẻ. Dùng bản này để chỉnh wireframe trước khi lập trình.

## SCR-GAM-002 · Trình tự hiển thị

| Màn hình | Nội dung chính | Tương tác |
| --- | --- | --- |
| Trước ván | Reaction Time · 5 lượt hợp lệ | Bắt đầu, Về phòng |
| Đang chờ | Đỏ · Chờ · Đã đạt 2/5 | Không đếm ngược hay phát tín hiệu âm thanh |
| Có tín hiệu | Xanh · CLICK NOW | Nhấp, chạm hoặc phím cách ở vùng chơi |
| Lượt lỗi | Quá sớm hoặc Bạn vừa rời vùng chơi · Vẫn giữ 2/5 | Thử lại lượt 3, khoảng chờ mới |
| Đã đo | 215 ms · Đã đạt 3/5 | Sang lượt kế tiếp |
| Đủ lượt | Trung bình 213 ms · Đang xác nhận | Lỗi thì thử lưu lại hoặc về phòng |
| Đã lưu | Trung bình 213 ms · Xem hạng phòng | Chơi ván mới hoặc về phòng |

Giữ nút Về phòng trong mọi trạng thái. Dùng chữ cùng màu để phân biệt chờ và bấm. Ở 360 px, kiểm tra bảng chat thu gọn và nút quay về. Ở 1366 px, kiểm tra chat bên cạnh không che vùng chơi. Tin mới đến không lấy tiêu điểm. Khi người dùng vào ô soạn, giữ các lượt đã đạt. Enter chỉ gửi tin.

## Các điểm duyệt khác

- [RAM](../../specs/PCB-002.md) · Đối chiếu 3/4 khe và trường hợp 3 thanh trên bo 2 khe. Hiện riêng lỗi và gợi ý hiệu suất.
- [Lời mời](../03-flows/BP-04.md) · Thử mở lại popup đã ẩn và lời mời vừa hết hạn. Không tự từ chối khi ẩn.
- [Chuyển chủ](../../specs/ROM-008.md) · Hiện đúng nhãn chủ chính và chủ phụ sau khi làm mới. Chủ cũ mất quyền chốt.
- [Món và gói máy](../03-flows/BP-05.md) · Phản hồi số lượng và tổng tiền, âm thanh tắt mặc định. Duy trì nhãn mô phỏng đến bước chốt.

SCR-ACC-004 và quyền chi tiết của chủ phụ còn chờ duyệt. Chưa tạo giao diện chạy thật hoặc thay PDF.
