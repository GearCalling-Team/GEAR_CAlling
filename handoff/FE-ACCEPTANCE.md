# QA-10 · Kiểm tra chung cho API và frontend

27/12/2026 · **NOT_RUN** ở cả hai cột. Đây là danh sách ca đề xuất, chưa cộng vào [181 AC theo Master](FR-INDEX.csv), [15 ca Web](WEB-Trace.csv) hoặc tỷ lệ migration. Dùng [phiếu D1–D7](API-INTEGRATION.md) để xử lý điểm chưa chốt. Mã FR trong bảng bỏ tiền tố FR-.

| Ca | FR · việc | Thao tác và kết quả cần quan sát | Mock | API + UI |
| --- | --- | --- | --- | --- |
| W01 | IAM-001/003 · A | Không có phiên → me null, vào Shop được. Phiên hết hạn → báo đăng nhập lại, gỡ dữ liệu riêng. | NOT_RUN | NOT_RUN |
| W02 | CAT-002/003 · B | Lọc danh mục có LIVE, DRAFT và HIDDEN. Chỉ đếm LIVE, đổi 9/12 không lặp SKU do phân trang sai. Tách không kết quả và lỗi. | NOT_RUN | NOT_RUN |
| W03 | CAT-004/005 · C | Mở liên kết trực tiếp, đổi SKU, thử ẩn sản phẩm và thiếu giá. Ảnh, giá và nút mua theo đúng lựa chọn. Chưa rõ tồn thì không hứa còn hàng. | NOT_RUN | NOT_RUN |
| W04 | IAM-003/004 · A/C | Guest muốn mua → đăng nhập, quay về đúng lựa chọn. Không theo URL ngoài. Đổi tài khoản không thấy cache giỏ cũ. | NOT_RUN | NOT_RUN |
| W05 | ORD-001 · D | Chưa có giỏ → gọi myCart hai lần vẫn không tạo. Hai lần ensureMyCart cùng chủ trả cùng id. Cần kiểm tra số giỏ ở phía dịch vụ. | NOT_RUN | NOT_RUN |
| W06 | ORD-001 · D/E | Đặt hai đơn vị giá 75.000 VND trên giỏ rỗng. Hai giao diện cùng hiện 150.000 VND. Tải lại giữ đúng số lượng và version. | NOT_RUN | NOT_RUN |
| W07 | ORD-001 · D/E | Hai tab dùng cùng version, tab đầu đổi số lượng. Tab sau nhận xung đột và đọc lại, không tự ghi đè. Thử xóa nhầm lineId khác chủ phải bị chặn. | NOT_RUN | NOT_RUN |
| W08 | CAT-005/006, ORD-003 · C/E | Đổi giá sau khi xem. Hiện chênh lệch và yêu cầu duyệt lại. Giảm tồn trước xác nhận phải chặn mua quá tồn. | NOT_RUN | NOT_RUN |
| W09 | IAM-004, ORD-001 · E | Dùng giỏ của người khác, dòng của phòng hoặc phiên đã thu hồi. Không lộ dữ liệu hay cập nhật trái quyền. | NOT_RUN | NOT_RUN |
| W10 | ORD-001 · D/E | Giả lập offline, HTTP 200 có errors và lỗi trong CartPayload. Hiện thông báo tương ứng, không báo thành công giả, không tự gửi lại. | NOT_RUN | NOT_RUN |
| W11 | ORD-004/005/006 · F | Checkout mất phản hồi → tra khóa cũ. Phát lại cùng nội dung chỉ có một đơn. Đổi nội dung cùng khóa báo xung đột. Thanh toán mô phỏng lỗi không để đơn bán thành công. | NOT_RUN | NOT_RUN |
| W12 | FOD-005, ORD-006 · F | Hai combo dùng chung món. Mua một combo, tải lại khả dụng cả hai. Hủy hợp lệ hoàn đúng một lần, gọi lại không hoàn thêm. | NOT_RUN | NOT_RUN |
| W13 | IAM-005, BUD-001 · phòng | Host cấp và thu hồi Co-host. Không có hai Co-host. Admin ngoài phòng không tự trở thành Host. Thử sửa ngân sách trái quyền. | NOT_RUN | NOT_RUN |
| W14 | PCB-002 · Builder | Một thanh trên bốn khe hợp lệ nếu đúng chuẩn. Kit 2 + 1 trên bốn khe hợp lệ khi đủ điều kiện, trên hai khe báo quá số khe. Cảnh báo dung lượng thấp không chặn. | NOT_RUN | NOT_RUN |

Ghi riêng từng lần chạy theo `ca / phiên bản / môi trường / vai trò / mong đợi / thực tế / PASS, FAIL, BLOCKED hoặc NOT_RUN / bằng chứng / người duyệt`. Khi chỉ chạy mock, đánh giá hành vi giao diện, giữ các kết luận về dữ liệu và quyền thật ở NOT_RUN. Chưa có dịch vụ hoặc thiếu tài khoản thử thì ghi rõ nguyên nhân. Không đưa thông tin phiên hay ảnh chứa dữ liệu thật lên Git.
