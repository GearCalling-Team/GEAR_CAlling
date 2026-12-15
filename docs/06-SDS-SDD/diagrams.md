# Hai luồng cần thống nhất trước khi triển khai

## 1. Kiểm tra cấu hình trước khi ghi giỏ

Một kết quả đạt kỹ thuật chưa đủ để ghi giỏ. Ví dụ bộ RAM đúng chuẩn nhưng SKU đã ẩn thì người mua vẫn giữ được cấu hình đã lưu.

```mermaid
flowchart TD
    A["Người dùng chọn linh kiện"] --> B["CAT đọc SKU và thông số"]
    B --> C{"PCB phát hiện xung đột?"}
    C -->|Có| D["INCOMPATIBLE"]
    C -->|Không| E{"Đủ dữ liệu bắt buộc?"}
    E -->|Không| F["UNKNOWN"]
    E -->|Có| G["COMPATIBLE"]
    G --> H{"Đủ quyền, giá, tồn và đúng phiên bản?"}
    H -->|Có| I["ORD ghi đủ bộ vào giỏ"]
    H -->|Không| J["Giữ nguyên giỏ và nêu lý do"]
    D --> J
    F --> J
```

Các ca đối chiếu nằm trong [socket](../../specs/PCB-001.md) và [RAM](../../specs/PCB-002.md).

## 2. Một lần đặt nhóm và lần gửi lại

Mỗi người tham gia trên sơ đồ là một vai trò logic trong ứng dụng. ORD, ROM và OPS dùng cùng giao dịch khi xác nhận đơn. Mô phỏng thanh toán chỉ chạy trong ứng dụng.

```mermaid
sequenceDiagram
    participant U as Chủ chính
    participant O as ORD
    participant R as ROM và BUD
    participant S as OPS
    participant D as MySQL
    U->>O: Xác nhận kèm khóa và phiên bản
    O->>D: Tra khóa theo người đặt đã xác thực
    alt Đã tồn tại khóa
        D-->>O: Nội dung và trạng thái đã ghi
        O-->>U: Kết quả cũ, đang xử lý hoặc xung đột
    else Lần đầu
        O->>D: Tạo PENDING và bắt đầu giao dịch xử lý
        O->>R: Kiểm tra chủ chính, phòng khóa và hạn mức
        O->>S: Kiểm tra tổng nhu cầu theo SKU
        alt Đủ điều kiện và mô phỏng thành công
            O->>D: Ghi đơn, dòng và phần chia
            S->>D: Ghi xuất kho
            O->>D: Ghi lịch sử, cập nhật phòng và commit
            O-->>U: Trả mã đơn
        else Thiếu điều kiện hoặc mô phỏng thất bại
            O->>D: Lưu FAILED và giữ nguyên giỏ, kho
            O-->>U: Trả lý do
        end
    end
```

Nếu mất phản hồi sau commit, gửi lại cùng khóa và nội dung. Nếu không rõ giao dịch đã ghi thành công hay chưa, đối chiếu kết quả theo khóa như [quy tắc phục hồi](checkout.md). R03 và R04 còn mở.
