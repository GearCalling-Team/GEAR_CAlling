# BE-22O — Quyền gọi Checkout và Order trên bản sao

02/01/2027 · [FR-IAM-005](../../docs/04-srs/IAM.md) và các thủ tục phục vụ gửi lại đơn [FR-ORD-004](../../docs/04-srs/ORD.md). Xem [bảng 10 thủ tục BE-22N](BE-22N.md) và [mã kiểm tra](../../backend/integration/be22o.js).

## Cách chạy và tiêu chí

Bật Docker Desktop Linux. Từ thư mục gốc chạy `npm run check:backend` rồi `npm run check:dev43:cart`. Nhập mật khẩu tại máy. Không gửi thông tin đăng nhập hoặc bản xuất. Giữ điều kiện seed của BE-22E.

| Thời điểm | Điều kiện |
|---|---|
| Nguồn Dev43 | Vẫn chỉ đọc. Báo cáo 0/10 UNSEEN của Windows chỉ phản ánh tên đầy đủ được tìm trên nguồn. Hai thủ tục cũ có 7 và 13 tham số |
| Trước khi cài trên bản sao | Không có 10 thủ tục hay quyền gọi tồn dư. Hai chữ ký cũ phải khớp. Ghi nhận quyền hiện tại của party_owner và bảy tài khoản thử trong bộ nhớ |
| Khi BE-22L đã cài cả hai thủ tục phòng | Khớp 10 chữ ký theo thứ tự, hướng, tên và kiểu tham số. Từng thủ tục dùng SQL SECURITY DEFINER, đúng chủ localhost đã khóa đăng nhập. So sánh SHOW GRANTS với danh sách cho phép. Tài khoản submit gọi bốn thủ tục, sáu tài khoản còn lại mỗi tài khoản gọi một thủ tục |
| Sau khi gỡ | So sánh lại chữ ký, quyền và số quyền còn sót trước khi xóa tài khoản thử. Bất kỳ khác biệt nào đều dừng lượt thử. Khi lỗi, kiểm tra cả thông báo dọn container cuối log |

Hai dòng cần thấy trên bản sao

```text
PASS BE-22O clone | 10/10 signatures, locked definers and 7 API accounts
PASS BE-22O rollback | original signatures and scoped grants restored
```

## Giới hạn và bước kế tiếp

BE-22O chỉ thêm truy vấn đọc trên bản sao. Quyền thử không đại diện cho quyền dịch vụ trên nguồn. Kiểm tra chữ ký không so sánh thân thủ tục. Việc gỡ quyền không hoàn tác giao dịch đã ghi. Các giao dịch thử nằm trong container dùng một lần.

Trước khi đề xuất migration, đối chiếu chỉ đọc schema đích, quyền hiện có và phụ thuộc của chủ thủ tục trên nguồn. Chốt chính sách phí giao hàng, thời hạn báo giá và cách giữ báo giá đang hiệu lực khi đổi phiên bản. Thử chuyển và trả lại tuyến API trên bản sao sau khi đã tạo đơn. Đối chiếu đơn, lịch sử và sổ kho trước và sau. Không dùng lệnh xóa schema LAB trên Dev43.

## Bằng chứng

Linux đạt 70/70 Node, 14/14 HTTP mock và khớp 60 mã. Hai MySQL 8.0.46 với nguồn mẫu dựng từ SQL nền và Docker CLI mô phỏng đã qua cả hai bước BE-22O, gồm lần chạy lại sau khi siết kiểm tra quyền tồn dư. Chờ xác nhận Windows với Docker Desktop và bản sao từ Dev43.
