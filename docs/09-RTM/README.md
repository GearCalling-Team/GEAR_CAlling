# 09 · Truy vết yêu cầu

Bản rà soát từ GEAR_CAlling_RTM_09.xlsx. Giữ nguyên tệp Excel. Có 69 FR và 138 tiêu chí A/B, tất cả chưa chạy. Các liên kết đến màn hình, API và bảng dữ liệu là phương án thiết kế cần duyệt.

## Cách tra một yêu cầu

1. Lọc theo FR trong [ma trận 69 dòng](fr-matrix.csv). Hai cột tiêu chí chỉ tới [SRS 04](../04-srs/trace.csv). Tra HLR trong [bảng 03](../03-flows/coverage-v03.csv).
2. Tra mã SCR trong [52 màn hình](../07-UI-UX/screen-inventory.csv) và mã API trong [60 thao tác](../08-API/operations.csv). Xem cột phụ thuộc khi có chức năng mới ở phần mở rộng hoặc chỉ có sự kiện WebSocket.
3. Mở [20 kỳ vọng khác Excel](ac-changes.csv) khi cập nhật AC Execution. Đối chiếu theo mã tiêu chí, giữ nguyên bằng chứng và lịch sử chạy của các bản trước. Cột kỳ vọng cũ chỉ dùng để so sánh.

| So với Excel | Số kỳ vọng khác | Trọng tâm |
| --- | --- | --- |
| PCB | 2 | Số thanh và số khe |
| ROM | 6 | Mời trực tiếp, chuyển chủ và giới hạn vai trò |
| BUD | 1 | Thứ tự chia |
| FOD | 1 | Số lượng, tiền và âm thanh |
| GAM | 10 | Phản xạ, hạng và chat |

Tại PR #6 đã có 17 kỳ vọng khác Excel. Lần này thêm 3 mã khác Excel ở FOD và ROM, đồng thời sửa 6 kỳ vọng GAM vốn đã khác. 118 kỳ vọng còn lại khớp Excel. Đây là số thay đổi nội dung, không phải số ca đạt.

Ví dụ FR-GAM-003 liên kết BP-10, SCR-GAM-002/003, API-GAM-056 và game_results. Khi ghi lại cùng mã, kiểm tra cả dãy số đo. Lịch sử cá nhân SCR-ACC-004 còn mở. Các cổng chất lượng như [NFR-02](../04-srs/QUALITY.md) nằm ngoài 138 tiêu chí. Tài liệu 10 sẽ lập riêng.
