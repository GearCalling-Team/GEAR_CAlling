# DB-17 / API-08 • Rà procedure trước tích hợp

29/12/2026 · API HOLD · Bản rà mã nguồn, chưa chạy resolver.

Đọc Procedures64.csv bằng UTF-8. Mỗi dòng là một procedure. DirectServiceAccount là tên tài khoản MySQL được cấp EXECUTE trực tiếp theo mã nguồn. Không có mật khẩu trong bảng. Đây là điểm bắt đầu đối chiếu với quyền nghiệp vụ theo phiên và theo chủ tài nguyên.

| Group | Số lượng | Phạm vi |
| --- | ---: | --- |
| SERVICE | 44 | Có tài khoản dịch vụ trong số 21 tài khoản. Cần rà hợp đồng trước khi tích hợp. |
| INTERNAL | 5 | post_move, checkout_sale, room_sale, party_actor và party_right phục vụ thao tác nội bộ. |
| OPERATOR_REVIEW | 13 | Nhóm gear_frame chưa có quyền trực tiếp cho tài khoản dịch vụ. Cần quyết định đường gọi phù hợp. |
| VERIFY | 2 | SP01 lịch sử và SP43 kiểm tra tính toàn vẹn. Không mở thành endpoint công khai. |

GraphQLReferences lấy từ handoff/API-SQL.csv tại ab39c9e theo tên tham chiếu. Năm mục gear_frame được tài liệu API nhắc tới nhưng chưa có EXECUTE trực tiếp cho tài khoản dịch vụ. Gồm sp_get_build_details, sp_get_room_leaderboard, sp_get_sales_report, sp_reconcile_inventory và sp_validate_build_data. Cần DB và API chốt cách đọc theo quyền trước khi triển khai. Không thay bằng root hay mở rộng quyền gear_dev.

## Ví dụ giỏ cá nhân

- API-ORD-037 dùng cart_api gọi gear_service.cart_open. Nhánh thành công trả hai tập kết quả, đầu giỏ gồm result, cart_id, cart_version và các dòng giỏ ở tập thứ hai. Không dùng cho API-ORD-036 myCart vì có thể tạo giỏ.
- API-ORD-038 dùng cart_set_line cho giỏ cá nhân. Truyền giá người mua đã thấy khi số lượng dương. Phân biệt PRICE_CHANGED, STALE_CART và UNAVAILABLE. Nhánh thành công có thể trả CHANGED/version hoặc UNCHANGED/version. Chốt cách đọc lại CartPayload và kiểm tra giá trước tích hợp.
- ExplicitStartTransaction chỉ ghi nhận có câu lệnh START TRANSACTION trong thân procedure. Dùng kết nối sạch, kiểm tra yêu cầu autocommit và đọc đủ các tập kết quả trước khi trả kết nối về pool.

LiteralStatusHints chỉ liệt kê một số chuỗi tĩnh trong SELECT hoặc SIGNAL. Các kết quả tạo qua CONCAT, biến và tập dòng cần rà nguồn riêng. Source là đường dẫn tương đối trong gói DB đang kiểm tra. Resolver giữ NOT_RUN cho tới khi có bằng chứng thực thi. Không suy ra đã có endpoint hoặc đã hoàn tất API từ số lượng procedure.
