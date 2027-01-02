# BE-22J — Báo phí và xem trước giỏ cá nhân trên bản sao Dev43

02/01/2027 · API-DEL-040, API-ORD-041 · [FR-DEL-002](../../docs/04-srs/DEL.md), [FR-ORD-001/002/003](../../docs/04-srs/ORD.md), [FR-IAM-005](../../docs/04-srs/IAM.md).

## Kết quả nguồn Windows BE-22I

0/10 chữ ký khớp, cả 10 UNSEEN. Truy vấn chỉ đọc tìm chính xác schema và tên, chưa gọi các thủ tục. Không suy ra thiếu 10 API hay 10 bảng.

| Nhóm | Tên cần kiểm tra | Việc tiếp theo |
|---|---|---|
| gear_delivery_lab | delivery_quote, checkout_preview | Thử hai module LAB trên bản sao ở bước này |
| gear_service | quoted_order, quoted_room | Đối chiếu checkout_order, checkout_room và điều kiện dùng báo giá trước khi ghép |
| gear_status_lab | checkout_status, host_room, receipt, orders_page, cancel_order | Kiểm tra trạng thái, quyền chủ, thông tin riêng và trả tồn |
| gear_ops_lab | advance_order | Kiểm tra quyền Staff và phiên bản đơn |

Dòng INFO BE-22J liệt kê tên liên quan trong sáu schema nguồn theo từ khóa. Tên tương tự cần rà cả tham số, quyền và hành vi. Không tự đổi tên hay chuyển hướng lời gọi.

## Tiêu chí chấp nhận

- Chỉ đọc nguồn 3309. Trên máy chủ khác UUID và cổng, sau khi phục hồi seed, chỉ cài module delivery và preview khi schema và chủ sở hữu tạm đều chưa tồn tại. Mỗi tài khoản API chỉ được gọi thủ tục tương ứng.
- Thử HTTP GraphQL khi quyền gọi giỏ v1 đã bị thu hồi. Chặn người khác, ngoài vùng, chính sách hết hạn, phiên bản cũ, mã giảm sai, giá đổi và thiếu tồn. Không sinh báo giá khi bị từ chối.
- Đối chiếu tổng tiền và phí, chủ báo giá, token đã băm, hạn còn hiệu lực tối đa 5 phút. Giỏ, số đơn, số dòng lịch sử kho và lượng tồn sau thử phải giữ nguyên. Gỡ quyền, schema và tài khoản tạm. Nếu bị ngắt, hủy container thử theo cơ chế BE-22E.

## Điểm chưa chốt

Phí giỏ cá nhân ở tuyến LAB mẫu là 0 đ. Cần thử phí cấu hình khác 0 và đối chiếu phí lưu trên đơn theo FR-DEL-002 trước nghiệm thu. Chưa thử dùng token hết hạn để đặt đơn trong luồng này. Chưa mở checkout, checkoutStatus hay thao tác đơn trên bản sao này. Không chạy SQL LAB trực tiếp trên Dev43.

## Triển khai và kiểm chứng

Từ gốc repo với Docker Desktop Linux, chạy `npm run check:backend` rồi `npm run check:dev43:cart`. Nhập mật khẩu tại máy. Giữ điều kiện seed của [BE-22I](BE-22I.md). Xem [bộ thử](../../backend/integration/be22j.js). Nếu REVIEW vẫn là 0/10, ghi nhận riêng với kết quả của bản sao.

Linux đạt 53/53 Node, 14/14 mock, 60 mã khớp. Hai MySQL 8.0.46 với Docker CLI mô phỏng và nguồn mẫu thu gọn đã qua báo phí, xem trước, dọn dữ liệu và hoàn tác v2. Lần thử đầu dùng nguồn rút gọn thiếu trigger cập nhật SKU.

## Sửa lỗi phục hồi MYSQL_1449 · FR-CAT-006, FR-IAM-005

Windows đạt 53/53 Node, 14/14 mock. Bản sao dừng ở bước đổi giá hoặc tồn. Trên MySQL 8.0.46 đã tái hiện lỗi 1449 khi cập nhật giá với [trigger SKU](../../database/lab/I5C/base/04_triggers.inc). Bản xuất giữ DEFINER nhưng không sao chép tài khoản hệ thống. Dòng REPRO BE-22G là thử nghiệm khác.

- Chỉ sau kiểm tra cổng và UUID bản sao, đối chiếu trigger BEFORE UPDATE, chủ sku_owner@localhost, quyền tồn dư và bốn cột rename_permit. Sai điều kiện thì dừng trước khi tạo tài khoản. Không sửa trigger, tài khoản hay quyền trên Dev43.
- Tạo tài khoản khóa đăng nhập trên bản sao. Chỉ cho đọc skus và rename_permit, chạy trigger và cập nhật code_locked, version. Sau đổi và trả giá, kiểm tra giá gốc và phiên bản tăng đúng hai lần. Gỡ tài khoản và kiểm tra không còn quyền bảng hoặc cột. Nếu lỗi, container tạm được dọn theo BE-22E.
- Windows thấy 8 tên liên quan, gồm checkout_order và checkout_room. Theo [SQL nền](../../database/lab/I5C/base/routines/13_checkout.inc), checkout_order có 7 tham số. [quoted_order](../../database/lab/I5C/modules/install/consume.sql) có 12, bổ sung người nhận, điện thoại, địa chỉ, phí và token. Cần xác minh chữ ký thực tế trên Dev43 trước khi thử gửi đơn. Không thay tên trực tiếp.

Sau sửa, Linux đạt 55/55 Node, 14/14 mock. Hai MySQL 8.0.46 với Docker CLI mô phỏng và trigger SKU thật đã qua báo phí, xem trước, kiểm tra khóa, gỡ quyền và hoàn tác. Windows đã xác nhận 55/55 Node, 14/14 mock và toàn bộ quy trình kể cả gỡ chủ trigger. Nguồn giữ 10 UNSEEN. Tiếp tục [BE-22K](BE-22K.md).
