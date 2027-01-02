# BE-22H · Kiểm tra tồn khi ghi giỏ GEAR và thử hai giao dịch

02/01/2027 · P0 · [FR-CAT-005/006](../../docs/04-srs/CAT.md), [FR-ORD-001](../../docs/04-srs/ORD.md). Tiếp nối lỗi [BE-22G](BE-22G.md).

## Phạm vi

- Khi dựng MySQL LAB mới, cart_set_line dùng [cùng thân thủ tục](../../backend/integration/gear-cart.js) với ứng viên BE-22G. Kiểm tra tồn bằng FOR SHARE trong giao dịch, sau khi khóa giỏ, dòng và SKU. Nếu thiếu bản ghi hoặc không đủ thì trả SHORT và rollback. Không giữ hàng hoặc trừ kho khi ghi giỏ. Giữ food_set_line riêng. Quyền đọc hai cột tồn của cart_owner chuyển từ tập lệnh Food sang bước thiết lập giỏ chung.
- Luồng checkout tham chiếu khóa giỏ trước khi trừ kho. Thử nghiệm dưới đây chỉ kiểm chứng tranh chấp một dòng inventory, chưa chứng minh không có deadlock trong mọi giao dịch nhiều SKU hoặc thay thế kiểm thử checkout.
- Không sửa SQL nguồn I5C, quyền hay thủ tục trên Dev43 gốc. Cần migration được duyệt riêng trước khi mở ghi. Thủ tục GEAR giới hạn loại sản phẩm, cần rà các bên gọi FOOD và COMBO trước khi thay thế trên Dev43.

## Kiểm thử Windows

Từ gốc, chạy `npm run check:backend`, `npm run check:db`, sau đó `npm run check:dev43:cart`. Lệnh cuối dùng cùng điều kiện nguồn và lời nhắc root cục bộ như BE-22E. Chỉ chia sẻ các dòng kết quả.

| Ca | Bằng chứng cần có |
|---|---|
| LAB mặc định | Gọi thẳng cart_set_line với 5 khi tồn 4, cả thêm và sửa đều trả SHORT. Đọc lại giỏ không đổi. |
| Bản sao trước sửa | REPRO nếu thủ tục phục hồi từ nguồn còn lỗi. Dòng này dự kiến vẫn xuất hiện trước khi chuyển sang ứng viên. |
| Bản sao với ứng viên, COMMIT | Kết nối thứ hai giảm tồn 1 nhưng giữ giao dịch. Xác nhận yêu cầu giỏ thực sự chờ khóa bản ghi inventory trong performance_schema.data_lock_waits. COMMIT rồi kiểm OUT_OF_STOCK và giỏ không đổi. |
| Bản sao với ứng viên, ROLLBACK | Giữ khóa như trên rồi hoàn tác giao dịch kho. Yêu cầu bằng tồn được chấp nhận một lần. Kiểm tổng, phiên bản, xóa dòng và đối chiếu tồn. |

Chỉ cấp quyền SELECT và UPDATE theo cột cho tài khoản tạm be22h_writer trên bản sao. Xóa tài khoản trước khi gỡ ứng viên. Nếu không thấy chờ khóa, kiểm tra performance_schema, hai kết nối và thời gian chờ. Không suy ra PASS từ thời lượng chạy. Nếu lỗi, giữ nguyên Dev43 và kiểm tra bước dọn container.

## Kết quả Linux

Node 47/47, mock HTTP 14/14, khớp 60 mã. MySQL Community 8.0.46 qua TCP/TLS chạy hồi quy LAB đến T132. Hai máy chủ thử với seed BE-21B và thủ tục tham chiếu qua Docker CLI mô phỏng đã tái hiện lỗi cũ, xác nhận chờ khóa thật ở cả hai nhánh, gỡ quyền và hoàn tác. Chưa chạy Docker Windows cho BE-22H.

## Windows · 02/01/2027

Log chủ dự án đạt Node 47/47, HTTP mock 14/14, khớp 60 mã, hồi quy LAB đến T132. Gọi thẳng cart_set_line trong LAB từ chối thêm và sửa vượt tồn. Bản sao Dev43 vẫn tái hiện lỗi thủ tục gốc. Ứng viên chờ khóa, từ chối sau COMMIT và nhận đúng tồn sau ROLLBACK. Đã gỡ quyền, hoàn tác và xóa hai container tạm. Tiếp theo [BE-22I](BE-22I.md).
