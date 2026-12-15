# Kiểm chứng các thay đổi v0.2.1

Các tình huống dưới đây là tiêu chí đề xuất. Chưa triển khai hoặc chạy kiểm thử ứng dụng.

## Kiểm thử tích hợp

| Mã | Thao tác | Kết quả mong đợi |
| --- | --- | --- |
| PCB-02 | Nâng 1 × 8 GB thành 2 × 8 GB trên bo 4 khe, cùng chuẩn. | Số khe dùng đổi từ 1 lên 2. Tổng lên 16 GB, gợi ý dung lượng biến mất. Giá tính theo đơn vị bán. |
| PCB-03 | Giữ nguyên bộ 2 × 8 GB và 1 thanh lẻ 8 GB cùng chuẩn DDR5. Đổi bo 2 khe sang bo 4 khe. | Bo 2 khe thiếu 1 khe. Bo 4 khe đạt, dùng 3/4 khe, còn 1 khe, tổng 24 GB. Không đếm theo số dòng giỏ. |
| ROM-01 | A chuyển chủ cho B, chưa có quyền chủ phụ. | Chỉ B là chủ chính. A là thành viên. Yêu cầu cũ của A không thể chốt đơn. |
| ROM-02 | A đề cử B khi Admin chưa duyệt. Sau đó Admin duyệt B. | Trước duyệt có một chủ. Sau duyệt có A chính và B phụ. Hai người vẫn chỉ được tính mỗi người một lần. |
| ROM-03 | Hai yêu cầu duyệt B và C cùng lúc cho một vị trí phụ. | Chỉ một yêu cầu thành công. Phòng có tối đa 2 chủ. Bản cũ phải tải lại. |
| ROM-04 | A chuyển chủ cho B đang là chủ phụ. A rời sau khi chuyển. | B chỉ giữ vai trò chính. A rời theo quy tắc thành viên. Tính lại giỏ và phần chia một lần khi A rời. |
| GAM-01 | Hai người nhập. Một người gửi, một người dừng. | Tin xuất hiện một lần. Chỉ báo người gửi tắt ngay, người còn lại hết sau 3 giây ngừng gõ. |
| GAM-02 | Cắt mạng khi đang nhập rồi kết nối lại. | Chỉ báo cũ tự mất trong 5 giây. Không gửi nội dung nháp. Tin gửi lại cùng mã không nhân đôi. |
| GAM-03 | Người phòng khác hoặc người vừa rời thử đọc chat. | Không đọc được tin, không thấy ai đang gõ và không nhận sự kiện mới. Ván, điểm và giỏ không đổi. |

## Đồng bộ tài liệu trước khi triển khai

PDF 04 và 05 vẫn ở phiên bản cũ. Xem bản Markdown về [R01](../04-srs/ROM.md), [chia tiền](../04-srs/BUD.md) và [bảng truy vết](../09-RTM/README.md). Đề xuất giữ rooms.host_id cho chủ chính hiện tại, thêm co_host_id tùy chọn, lưu người duyệt và nhật ký. Kiểm tra hai mã khác nhau và cả hai đều là thành viên.

Giữ join_seq theo thời điểm vào phòng, không kiểm tra chủ hiện tại phải ở vị trí 1. Giữ chủ chính cố định sau đặt để bảo toàn liên kết người mua. Dự kiến bổ sung game_messages cho tin đã gửi. Trạng thái nhập chỉ tồn tại tạm thời. DDL hiện tại chưa thay đổi.
