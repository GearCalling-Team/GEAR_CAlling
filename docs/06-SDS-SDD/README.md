# 06 · Thiết kế hệ thống GEAR_CAlling

Dự thảo v0.2.1 · 15/12/2026 · Mốc develop 52eda92 · Nhóm 2 người · MVP 12 tuần

Bo bốn khe có thể dùng một hoặc ba thanh RAM đúng chuẩn. Chủ phòng được chuyển quyền. Người chơi có thể trò chuyện và thấy ai đang nhập tin nhắn trong phòng GAM.

## Kiến trúc đề xuất

Một ứng dụng React và Vite gọi một backend Node.js và Express. Backend tổ chức thành 11 module dùng chung MySQL 8.0.46. Nhóm có thể triển khai một dịch vụ và ghi đơn, kho, lịch sử trong cùng giao dịch. Chi phí của lựa chọn này là phải giữ ranh giới ghi dữ liệu rõ ràng ngay trong mã.

| Thành phần | Trách nhiệm và giới hạn |
| --- | --- |
| Trình duyệt | Hiển thị giá dự kiến, lưu lựa chọn tạm và phiên bản đang xem. Máy chủ tính lại giá, quyền, tồn và hạn mức trước khi ghi. |
| API | Đề xuất GraphQL cho nghiệp vụ, WebSocket cho tin nhắn và trạng thái đang nhập trong GAM. HTTP phục vụ kiểm tra sức khỏe. Chi tiết API chờ tài liệu 08. |
| Dịch vụ ứng dụng | Xác thực, kiểm tra quyền trên đúng tài nguyên, điều phối giao dịch. Hàm kiểm tra linh kiện và chia tiền nhận dữ liệu chuẩn hóa, có thể thử độc lập. |
| Lưu trữ | Repository nhận kết nối của giao dịch hiện tại. Một thao tác liên quan nhiều module dùng chung kết nối. Chỉ dịch vụ điều phối được kết thúc giao dịch. |
| Môi trường thử | Đề xuất MySQL cổng 3309, schema gear_calling_dev và volume riêng. Nguồn pc_picker cổng 3308 dùng đối chiếu. Chưa khởi tạo máy chủ hay đổi dữ liệu trong bước này. |

## Đọc theo nhiệm vụ

[Bản PDF](GEAR_CAlling_06_SDS_SDD_v0.2.1.pdf) · [Sơ đồ kiểm tra cấu hình và đặt đơn](diagrams.md)

- [Ranh giới 11 module](modules.md) và [PC Builder](pc-builder.md).
- [Phòng, Food và Gaming](party.md) và [Đơn hàng, kho, phục hồi](checkout.md).
- [Kiểm chứng và bàn giao](verification.md), [đặc tả socket](../../specs/PCB-001.md) và [đặc tả RAM](../../specs/PCB-002.md).
- [Chuyển chủ và chủ phụ](../../specs/ROM-008.md), [chat GAM](../../specs/GAM-006.md), [sự kiện](chat-events.md) và [ca kiểm thử mới](changes-v02.md).

## Phạm vi phê duyệt

Xem [quyết định](../../DECISIONS.md) để phân biệt yêu cầu đã chốt và phương án đề xuất. Bản này chưa sửa SRS 04, ERD 05 hay DDL. Chưa triển khai ứng dụng hoặc kiểm thử tích hợp.
