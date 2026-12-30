# API-IAM-005 • setAccountRole

Bản thử dùng một procedure mới và bảng khóa một dòng trong gear_iam_lab. Chỉ dùng i4l_api ở phía server, kết nối sạch bật autocommit. Bind token phiên của người thao tác và ID tài khoản đích. Không lấy actorId hoặc quyền Admin từ payload. Không ghi token vào log.

```sql
CALL gear_iam_lab.role_action(?, ?, 'READ', NULL, NULL);
CALL gear_iam_lab.role_action(?, ?, 'GRANT', ?, ?);
CALL gear_iam_lab.role_action(?, ?, 'REVOKE', ?, ?);
```

READ trả ROLES/version/danh-sách. Hai lệnh ghi nhận role và expectedVersion. Resolver ánh xạ grant thành GRANT hoặc REVOKE. Chỉ chấp nhận MEMBER, STAFF, ADMIN. Người thao tác cần đồng thời là ADMIN và có iam.manage. Tài khoản đích phải hoạt động và đã xác minh. Từ chối tự thao tác và xóa vai trò cuối của tài khoản. Khi thu hồi ADMIN, chính người thực hiện phải là một Admin khác còn đủ quyền. Các thao tác qua procedure dùng chung khóa trước khi kiểm tra quyền để tránh hai Admin cùng thu hồi lẫn nhau. Không áp dụng khóa này cho thao tác SQL trực tiếp hay các luồng khóa tài khoản khác.

| Phản hồi | Xử lý đề xuất |
|---|---|
| CHANGED/version | Thành công. Tăng status_version, lưu lịch sử và thu hồi phiên tài khoản đích. Cần đăng nhập lại. |
| UNCHANGED/version | Đã ở trạng thái yêu cầu. Không tăng phiên bản, không ghi thêm audit. |
| STALE_ACCOUNT | Tải lại trạng thái và yêu cầu xác nhận. Không tự thử lại với phiên bản mới. |
| DENIED | Từ chối, không tiết lộ vai trò đích. |
| INVALID hoặc LAST_ROLE | Dữ liệu không hợp lệ hoặc không còn vai trò sau khi gỡ. |
| REVIEW_OVERRIDES | Có quyền ALLOW riêng cần rà soát trước khi cấp STAFF hay ADMIN. Không tự sửa quyền kho. |

## Những điểm cần nhóm API và BA duyệt

RoleInput hiện chỉ có accountId, role, grant. Đề xuất bổ sung expectedVersion kiểu Version và đường đọc trạng thái cho Admin. Không tự lấy version mới nhất trong mutation vì sẽ mất kiểm tra dữ liệu cũ. ActionPayload hiện chỉ có ok và errors. Cần đọc lại để có version mới. status_version cũng được dùng cho thay đổi mật khẩu nên xung đột có thể xuất hiện khi thông tin xác thực đổi.

LAB dùng vai trò cộng dồn. Đề xuất thu hồi mọi phiên của tài khoản đích khi quyền thay đổi. Không tự chuyển STAFF thành quyền kho. Cần quyết định cách xử lý quyền riêng còn lưu sau khi hạ vai trò, yêu cầu nhập lý do, xác thực lại và quy trình khôi phục Admin. Chưa thử hệ thống chỉ có đúng một Admin, hai Admin thu hồi lẫn nhau, đồng thời khóa tài khoản hoặc đăng nhập trên ứng dụng. Không dùng kết quả này để mở quyền quản trị trên Dev.
