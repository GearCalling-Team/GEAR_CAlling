# GEAR_CAlling · Bàn giao toàn dự án

30/12 · [Đã giao API đợt 1](I7A/SPRINT-01.md) · Chốt thiết kế SQL + Docker làm mốc. Cho phép phát triển 5 Query và kiểm thử resolver với dữ liệu giả cục bộ. Kết nối Dev43 vẫn HOLD.

30/12 · [API và QA đợt một](I7A/API-QA.md) · [Tiến độ 60 thao tác](I7A/API_PROGRESS.csv). Tách [VIP và Rush](../specs/VIP-RUSH-DRAFT.md) khỏi 11 nhóm và số FR hiện tại.

28/12/2026 · [Dev43 · H.6](../database/docs/reviews/17.12H_DEV43.md) · **Dev43 chỉ đọc · tích hợp Dev HOLD**. Ưu tiên đối chiếu SQL, EER và Docker. Web đang rà thiết kế. Thanh toán mô phỏng, Android sau Web.

## Nhận việc trong một phiên

| Phụ trách | Đọc đúng phần cần thiết | Đầu ra cho người nhận tiếp |
| --- | --- | --- |
| Chủ dự án và BA | [Quyết định](../DECISIONS.md), [đồng bộ 01–09](SYNC-01-09.md) | Chốt phạm vi dữ liệu, quy tắc còn khác và phiên bản tài liệu được dùng. Duyệt riêng thay đổi Dev. |
| SQL | [DB-17](DB-17.md), [kế hoạch Dev 3309](DB-3309.md) | Danh mục đối tượng đích, phiên bản, quyền tối thiểu, ca migration, bằng chứng khôi phục và chênh lệch. |
| Backend và API | [D1–D7](API-INTEGRATION.md), [60 thao tác I6I](API-I6I/Operations60.csv) | Đề xuất schema và ví dụ thành công, sai quyền, xung đột. Ghi phiên bản, môi trường và những thao tác chưa có đường xử lý. |
| Claude phụ trách FE | [Quy ước](../CLAUDE.md), [phiếu công việc](CLAUDE-FE.md) | Trước mắt rà Shop cho Guest. Sau khi giao code, làm từng màn hình, tách mock và API thật, ghi ca đã thử. |
| QA và người duyệt | [QA-10](QA-10.md), [14 ca liên lớp](FE-ACCEPTANCE.md), [15 ca Web](WEB-Trace.csv) | Tách kết quả LAB, migration, resolver, mock, trình duyệt. Mỗi kết quả gắn với bản chạy và bằng chứng đã lọc. |

Tên phụ trách ở đây chỉ vai trò. Hai thành viên ghi người làm và người duyệt khi nhận việc trong [CHECKLIST](CHECKLIST.md). Claude hỗ trợ FE, người trong nhóm duyệt thay đổi.

## Tra theo 11 nhóm nghiệp vụ

Số FR / AC theo [FR-INDEX](FR-INDEX.csv), tổng 100 / 181. Đây là phạm vi truy vết. Không dùng tỷ lệ các dòng đã có tài liệu để tính tiến độ triển khai.

| Nhóm | FR / AC | Việc API và DB phải làm rõ | Claude đối chiếu trên Web |
| --- | ---: | --- | --- |
| [IAM](IAM-001.md) | 18 / 31 | Phiên, xác minh, OAuth, kiểm quyền tài nguyên. Các quyền kho nằm ở [OPS](OPS-005.md). | FE-A/G/M · Guest, đăng nhập, tài khoản và quyền quản trị. |
| [CAT](SHOP-03.md) | 13 / 20 | Danh mục công khai, phân trang, định danh, giá và khả dụng của SKU. | FE-B/C/M · Danh sách, chi tiết, quản lý. Tách hàng DRAFT. |
| [PCB](PCB-001.md) | 10 / 18 | items chưa lưu và SP02 theo phiên bản. Đối chiếu [RAM](PCB-002.md) và [card mạng](CAT-02-11.md). | FE-H · Giữ nháp khi thiếu dữ liệu, chặn mua cả bộ nếu chưa đủ điều kiện. |
| [SOC](SOC-001.md) | 5 / 10 | Chia sẻ đúng phiên bản, thu hồi, chủ bản sao và dữ liệu được công khai. | FE-I · Link chỉ đọc. Tạm hoãn trang cộng đồng. |
| [FOD](FOD-001.md) | 6 / 12 | Khả dụng combo từ tồn chung. Chốt phiếu và duyệt số phần là hai thao tác riêng. | FE-J/K/M · Menu, đích giỏ, phiếu phòng, quản lý món. |
| [ROM](ROM-001.md) | 8 / 16 | Lời mời, gói thuê mô phỏng, thành viên, đồng bộ và [chuyển chủ](ROM-008.md). | FE-K · Host và tối đa một Co-host. Kiểm tra lại quyền khi đổi vai trò. |
| [BUD](ROM-008.md) | 6 / 12 | Kiểm tổng hạn mức, phần dư theo join_seq, lưu phần chia khi chốt. | FE-K · Hiển thị vượt mức. Chuyển Host không đổi thứ tự chia. |
| [ORD](ORD-001.md) | 8 / 17 | Giỏ riêng và phòng, giá đã xem, version, khóa chống lặp, trạng thái đơn. | FE-D/E/F/N · Giỏ nhỏ và đầy đủ, xác nhận, lịch sử và hủy. |
| [DEL](ORD-001.md) | 6 / 12 | Địa chỉ, báo phí, phạm vi người xem và bản chụp khi chốt. | FE-F · Duyệt thay đổi phí trước thanh toán mô phỏng. |
| [OPS](OPS-005.md) | 15 / 23 | Tách quyền nhập, điều chỉnh, hoàn, xem chi phí và [xử lý đơn](ORD-001.md). | FE-M · Màn hình quản lý chỉ hiện trường được phép. |
| [GAM](GAM-001.md) | 5 / 10 | Xác thực thành viên, đủ 5 lượt, phát lại, đồng hạng. | FE-L · Reaction Time P1 sau Party. [Chat](GAM-006.md) hoãn sau MVP. |

## Những việc có thể đối chiếu ngay

1. API và FE cùng xem SCR-CAT-002/003. Thống nhất route danh sách, cách tra slug, đơn vị tiền và cách hiển thị khi chưa biết tồn. Ghi vào D1, D3, D7.
2. API và SQL so 036–039. `myCart` chỉ đọc. Chốt nguồn giá đã thấy, version, quyền chủ và cách xử lý xung đột. Ghi vào D2, D4 và D5.
3. QA kiểm tra kỳ vọng W01–W10, ghi riêng câu hỏi về địa chỉ, báo phí và gửi lại ở D6. Dùng [mẫu bàn giao](TEMPLATE.md) khi phát sinh việc mới.

[Chỉ mục chi tiết](README.md) lưu phiên bản và các tài liệu theo module. Tránh sao chép tiến độ sang nhiều tệp. Cập nhật kết quả ở đúng module, trạng thái ở checklist và điểm dừng chung ở HANDOFF khi có thay đổi lớn.
