# I6C · Hợp đồng SQL cần rà soát cho API-IAM-002 đến 004

Bộ thử bổ sung vào cuối I5C trong cùng MySQL tạm. Không thay đổi 143 file nguồn. Không có SMTP, HTTP, cookie hay kiểm tra mật khẩu thực. Chuỗi theo định dạng PHC chỉ là dữ liệu giả để đi qua kiểm tra định dạng SQL. Mọi token được sinh trong container. Không gửi email tới địa chỉ thử.

| Thao tác | Đường gọi | Phần còn mở |
|---|---|---|
| register | u_mail_api gọi gear_identity.enroll_member. u_member_api gọi gear_identity.redeem_link cho VERIFY_EMAIL. | RegisterInput cho phép thiếu displayName, còn SQL yêu cầu tên đã trim dài 1–100. Đề xuất yêu cầu nhập tên. LAB hiện chỉ nhận Gmail. Chốt kênh xác minh trước khi tích hợp. |
| login | u_auth_api gọi credential_snapshot, backend kiểm tra mật khẩu, sau đó mới gọi open_session với id và status_version vừa đọc. | LAB gọi trực tiếp phần SQL sau xác thực. Chưa thử khâu xác minh mật khẩu, cấp cookie hoặc xử lý lỗi qua GraphQL. |
| logout | session_api gọi gear_service.session_logout với token phiên và CURRENT hoặc ALL. | SDL logout không có input. Đề xuất CURRENT cho logout mặc định. ALL cần lựa chọn rõ ràng của người dùng và hợp đồng riêng. |

AuthPayload.account có thể null. Đề xuất xác nhận chung khi đăng ký và chưa cấp phiên trước khi xác minh. DISPATCH_VERIFY và ACCEPTED là kết quả nội bộ. Không chuyển password_hash, token hoặc kết quả tra cứu thông tin đăng nhập vào phản hồi hay log.

## Bằng chứng cần có

- Đăng ký lỗi ở audit phải hoàn tác tài khoản. Đăng ký trùng không đổi tên, không tạo thêm link hoặc session.
- Trước xác minh, snapshot trống và yêu cầu mở phiên bị từ chối. Hai client cùng dùng một link chỉ có một lần VERIFIED.
- Từ chối phiên sai version, token sai độ dài và token trùng. Tạo ba phiên. CURRENT thu hồi một, ALL thu hồi hai phiên còn lại. Kiểm tra danh tính bằng me_read và bảy bản ghi audit theo thứ tự.
- Giữ nguyên tồn kho, lịch sử di chuyển, phân bổ bán, lần checkout và chia tiền. Không tự cập nhật Review60.csv. API HOLD.
