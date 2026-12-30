# API-OPS-048 và API-OPS-053 • Đề xuất I.4G

Áp dụng cho đơn thanh toán mô phỏng bằng VND theo đặc tả ab39c9e. Hai thủ tục mới chỉ nằm trong LAB. Gọi qua hai pool tách biệt với autocommit bật, kết nối sạch. Bind token phiên 32 byte từ ngữ cảnh xác thực. Không ghi token vào log.

## advanceOrder

Dùng i4g_write_api. Truyền phiên, orderId, expectedVersion, state. Giữ ID và phiên bản dạng chuỗi số nguyên khi nối với JavaScript.

```sql
CALL gear_ops_lab.advance_order(?, ?, ?, ?);
```

Chỉ Staff hoặc Admin có order.process. Giả định đường đi tuần tự PENDING → PREPARING → SHIPPING → COMPLETED. Cần xác nhận riêng nếu đơn nhận tại chỗ được bỏ qua SHIPPING. Hủy đơn tiếp tục dùng luồng riêng có lý do và xử lý kho. Không gọi SALE khi đổi trạng thái.

| Kết quả | Cách xử lý đề xuất |
|---|---|
| CHANGED/id/version/state | Trả trạng thái và phiên bản mới làm căn cứ đọc lại đơn qua đường đọc có quyền. Tránh ghi lại nếu mất phản hồi. |
| STALE_ORDER | Tải lại đơn trước khi người dùng xác nhận. Không tự tăng version để thử lại. |
| INVALID_TRANSITION hoặc ORDER_CLOSED | Từ chối bước nhảy, đi lùi, hủy qua advanceOrder hoặc sửa đơn đã đóng. |
| DENIED, NOT_FOUND, UNPAID | Ánh xạ sang lỗi đã duyệt. Không trả SQL hoặc dữ liệu thanh toán nội bộ. |

Mỗi bước thành công tăng version một lần, ghi lịch sử và audit cùng giao dịch. LAB dùng hai kết nối cùng phiên Staff và cùng version. Chưa trả đầy đủ OrderPayload, chưa thử ghi xen kẽ với thao tác hủy.

## salesSummary

Dùng i4g_read_api với Admin có reports.read. Bind phiên, from UTC, to UTC. Chuyển DateTime có offset sang UTC trước khi bind DATETIME(6). Khoảng thời gian lấy đầu và loại cuối. Ngày Việt Nam bắt đầu lúc 17 giờ UTC ngày hôm trước.

```sql
CALL gear_ops_lab.sales_summary(?, ?, ?);
```

Trả completedCount và total. Đếm theo completed_at của đơn COMPLETED. Cộng total đã gồm phí giao hàng và trừ giảm giá. Giữ số VND chính xác khi trả Money. Từ chối INVALID_DATE_RANGE hoặc DENIED. Dữ liệu thử gồm một đơn hủy và một đơn phòng 105.000 + 30.000 = 135.000 VND. So sánh với gear_frame.sp_get_sales_report và vw_daily_sales_summary.

Chỉ số này chưa trừ hoàn tiền sau hoàn tất. Chưa có chính sách quy đổi USD hoặc báo cáo doanh thu thuần. Không suy ra rằng mọi đơn bị hủy sẽ được lọc chỉ nhờ điều kiện thời gian, vì completed_at của đơn hủy cũng là NULL. Chưa thử resolver hoặc ranh giới nửa đêm bằng dữ liệu riêng.
