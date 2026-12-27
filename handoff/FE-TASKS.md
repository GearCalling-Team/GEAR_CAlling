# FE-11 · Việc để đối chiếu với API

27/12/2026 · **REVIEW ONLY**. Hiện có thiết kế và bản xem trước ngoại tuyến. Dùng bảng này để rà màn hình, trạng thái và hợp đồng. Chờ quyết định mở lại trước khi triển khai. [API và D1–D7](API-INTEGRATION.md) · [Ca kiểm tra](FE-ACCEPTANCE.md) · [Thiết kế Web](FE-11.md).

## Đợt đầu · Shop và giỏ cá nhân

Đường dẫn dưới đây là đề xuất. FE-B dùng `/products` theo SCR-CAT-002 để rà. `/shop` là phương án cũ chưa chốt. [Bảng việc Claude](CLAUDE-FE.md) ghi các điểm lệch khác. Mã API rút gọn theo [bảng tra](API-SQL.csv). Mỗi hàng là một phần việc có thể duyệt riêng. Tất cả đang API_PENDING.

| Việc, màn hình | Quyền và API | Đầu ra cần đối chiếu | Còn chờ |
| --- | --- | --- | --- |
| FE-A · Khung chung và đăng nhập | Guest, Member · IAM-001/003/004 | Chờ xác định phiên, điều hướng nội bộ sau login, xóa cache riêng khi logout hoặc đổi người dùng. Không nháy menu quản trị. | D5 |
| FE-B · `/products` | Public · CAT-007, CAT-006 cho danh mục | Tìm, lọc, sắp xếp, phân trang 9/12, giữ điều kiện khi quay lại. Tách đang tải, rỗng, lỗi và offline. Không đưa các mẫu PC DRAFT lên lưới. | D3, D7 |
| FE-C · `/products/:slug` | Public · CAT-008/009 | Ảnh dự phòng, chọn đúng SKU, cập nhật giá và trạng thái. Tắt thêm giỏ nếu chưa xác định giá hoặc không bán. Guest đăng nhập rồi xác nhận lại. | D1–D3 |
| FE-D · Giỏ nhỏ | Chủ phiên · ORD-036/037/038 | Mở chỉ đọc 036. Khi người dùng xác nhận thêm, 037 nếu cần rồi 038. Tách trạng thái đang ghi, thay đổi giá và xung đột. | D2–D5 |
| FE-E · `/cart` | Chủ phiên · ORD-036/038/039 | Chung cache với giỏ nhỏ. Số lượng đích, xóa theo lineId, giữ version do server trả. Tải lại khi xung đột. Không gộp giỏ phòng. | D2–D5 |
| FE-F · `/checkout`, đợt sau | Người mua hoặc Host trong đúng phòng · DEL-040, ORD-041–045 | Xem phí và tổng, duyệt lại thay đổi, thanh toán mô phỏng, tra trạng thái khi mất phản hồi. | D6–D7 |

**Ưu tiên đối chiếu** · FE-B và FE-C dùng dữ liệu công khai trước. FE-A là điều kiện cho FE-D và FE-E. Thử giỏ riêng trước luồng phòng. Không cần đợi bộ dữ liệu PC hoàn chỉnh để rà cách hiển thị danh sách rỗng.

## Hướng dẫn cho người phụ trách giao diện và Claude

1. Đọc một dòng việc, các D liên quan và đúng FR trong [FR-INDEX](FR-INDEX.csv). Đối chiếu tài liệu mẫu từ bộ Claude Frontend Kit ngày 22/12. Ví dụ GraphQL trong Git chỉ phản ánh SDL hiện tại.
2. Khi được giao code, dùng nhánh từ develop đã cập nhật. Phạm vi gồm frontend, kiểm thử tương ứng và handoff. Giữ các tệp cục bộ chưa theo dõi. Ghi yêu cầu thay đổi hợp đồng vào API-08 trước khi đổi kiểu chung.
3. Theo thiết kế React + Vite + TypeScript, dùng chung kiểu dữ liệu cho mock và client GraphQL. TanStack Query quản lý dữ liệu server. Khóa cache theo phiên, phạm vi giỏ, bộ lọc và trang, không dùng token làm khóa. Không chuyển ngầm sang mock khi API lỗi.
4. Định dạng tiền ở lớp hiển thị. Giữ số tiền gốc chính xác. Thiếu tỷ giá đã duyệt thì giữ mã tiền gốc, không tự gắn USD. Không dựng trước thông tin phiên, cart, order hoặc phòng riêng.
5. Duyệt ở 360, 768, 1366 và 1920 px. Kiểm tra focus, nhãn phím, tăng chữ, giảm chuyển động và thông báo lỗi đọc được. Kiểm tra lại sau đổi ngôn ngữ và theme.

## Sau Shop

- [Builder](PCB-002.md) · Hiện số khe dùng và còn, cảnh báo riêng với lỗi. Bộ hai thanh cộng một thanh lẻ dùng ba khe. Ba trên bốn khe có thể hợp lệ, ba trên hai khe bị chặn. Thiếu thông số giữ UNKNOWN.
- [Food](FOD-001.md) · Tính khả dụng từng combo từ thành phần, làm mới khi món chung thay đổi. Không giữ tồn riêng cho combo.
- [Party](ROM-008.md) · Một Host và tối đa một Co-host. Chỉ Host sửa ngân sách và chốt giỏ phòng. [Gaming](GAM-001.md) P1 theo phòng, năm lượt hợp lệ. Chưa mở chat.
- [Kho](OPS-005.md) · Chỉ hiển thị thao tác và trường được phép. Backend vẫn kiểm tra từng yêu cầu.

Khi trả việc, ghi mã FE, FR, commit, chế độ, dữ liệu thử, ca đã chạy, bằng chứng đã che thông tin riêng, phần bị chặn và bước kế. MOCK_CONNECTED chỉ phản ánh mock. API_CONNECTED cần đối chiếu yêu cầu, phản hồi thật và UI. Kết quả từng ca ghi riêng.
