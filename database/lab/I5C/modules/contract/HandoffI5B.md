# Ghi chú cho thành viên phụ trách API

Dùng API60_review.csv làm danh mục theo mã thao tác. References_I4A giữ mốc đối chiếu ban đầu. Decisions18.csv ghi các mục cần bổ sung. Các trạng thái SQL chỉ phản ánh phạm vi LAB. Cột Resolver vẫn là NOT_RUN.

Tra AccessI5B.tsv theo thứ tự tài khoản thử, schema.đối tượng, quyền. File này chỉ liệt kê quyền trực tiếp của 16 tài khoản bổ sung. Tra tên đầy đủ trong signatures.tsv để biết thứ tự bind. Procedure nội bộ như gear_delivery_lab.claim_quote không phải điểm gọi API. Không dùng tài khoản owner, root hoặc gear_dev thay service.

| Phạm vi | Bằng chứng gần nhất | Việc cần chốt |
|---|---|---|
| API-ORD-041 và API-ORD-042 | I4N và I5A đã qua SQL LAB. Đọc QuoteCheckout.md. | Chọn đường checkout có token thay cho hai đường cũ, chốt quy tắc khi thanh toán thất bại và thời hạn lưu. |
| API-DEL-040 | Vùng giả lập, cá nhân 0 VND, phòng 30.000 VND | Duyệt vùng, phí, thời hạn và lưu địa chỉ. |
| categories | I4K thử GEAR, FOOD và COMBO | Chốt phạm vi chung hoặc theo màn hình. |
| Phân quyền | I4L kiểm tra thay đổi đồng thời và thu hồi phiên | Chốt RoleInput và trường phiên bản. |
| Reaction Time | I4I kiểm tra dữ liệu 5 lần và xếp hạng | Kiểm tra bộ đếm phía client và resolver. |

Đối với checkout mới, i4n_api gọi gear_delivery_lab.checkout_preview. i5a_api gọi gear_service.quoted_order hoặc gear_service.quoted_room. Không chuyển sang checkout cũ khi bị từ chối. Giữ nguyên requestKey và token khi thử lại yêu cầu chưa rõ kết quả. Không đưa token vào log. Các mức phí và quy tắc đã thử vẫn chờ duyệt. API HOLD.
