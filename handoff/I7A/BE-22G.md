# BE-22G · Tồn thay đổi giữa kiểm tra và ghi giỏ

02/01/2027 · [FR-CAT-005/006](../../docs/04-srs/CAT.md), [FR-ORD-001](../../docs/04-srs/ORD.md). Tiếp nối [BE-22F](BE-22F.md). Yêu cầu từ chối ngay khi ghi giỏ là đề xuất củng cố kiểm tra hiện tại. Vẫn cần kiểm tra tồn khi checkout.

## Chạy

Chạy `npm run check:backend` rồi `npm run check:dev43:cart` từ gốc. Giữ điều kiện BE-22E/F. Cổng 3309 chỉ được đọc. Thử nghiệm chỉ ghi trên MySQL tạm phục hồi từ seed. Không chạy thủ tục thử trực tiếp trên nguồn.

1. Sau khi be22c_quantity báo đủ, một kết nối SQL khác giảm tồn một đơn vị trước khi yêu cầu HTTP gọi cart_set_line. Đây là cách tái hiện có kiểm soát, không đo tải. Chỉ sửa trực tiếp lượng và phiên bản kho trong bản sao, hoàn lại sau từng ca. Không mô phỏng bút toán bán hàng.
2. Nếu có dòng REPRO, thủ tục phục hồi chấp nhận số lượng vượt tồn mới. Ghi nhận lỗi dù lệnh kết thúc thành công. Nếu có INFO, thủ tục đó đã từ chối tình huống này. Giữ riêng bằng chứng của thủ tục gốc và ứng viên.
3. Dựng be22g_cart_set_line từ mã SQL tham chiếu. Trên đường GEAR, sau khóa giỏ, dòng giỏ và SKU, đọc tồn bằng FOR SHARE trong cùng giao dịch. Nếu thiếu bản ghi hoặc không đủ, trả SHORT để API trả OUT_OF_STOCK. Không giữ hàng khi thêm vào giỏ. Không sửa thủ tục FOOD.
4. Thử thêm mới và tăng số lượng khi tồn vừa giảm. Cả hai phải bị từ chối, giỏ, phiên bản và người mua B không thay đổi. Thử lại với số lượng bằng tồn hiện tại phải đạt. Xóa dòng không trừ tồn.
5. Gỡ ứng viên, thu hồi quyền cột bổ sung và khôi phục quyền gọi thủ tục cũ trước khi BE-22F gỡ tài khoản tạm. Việc chuyển lệnh chỉ ở bộ thử. Backend thường và Dev43 chưa chuyển sang ứng viên.

## Bằng chứng

Linux có 45/45 Node, khớp 60 mã và 14/14 HTTP mock. Hai MySQL Community 8.0.46 và HTTP GraphQL thật, Docker CLI mô phỏng. Với GC21-CPU-A, thủ tục tham chiếu nhận 8 khi tồn giảm xuống 7. Ứng viên từ chối thêm và sửa, chấp nhận đúng tồn, xóa và hoàn tác đạt. Chờ kết quả với thủ tục phục hồi từ Dev43 Windows.

## Tiếp theo

Nếu tái hiện trên bản sao Windows, đối chiếu thân thủ tục và thứ tự khóa với checkout trước khi đề xuất migration. Thử tranh chấp với giao dịch bán hàng và kiểm tra deadlock. Đối chiếu các thao tác báo giá, xem trước, tạo đơn và tra cứu trạng thái theo [BE-22B](BE-22B.md). Không suy ra checkout đạt từ kết quả giỏ.

## Windows · 02/01/2027

Chủ dự án báo 45/45 Node, 14/14 mock, khớp 60 mã. Trên bản sao sau seed, REPRO xác nhận cart_set_line gốc nhận số lượng vượt tồn mới. Ứng viên chặn thêm và sửa, cho phép đúng tồn và xóa. Đã hoàn tác, gỡ tài khoản và xóa container. Chưa sửa nguồn. Theo dõi [BE-22H](BE-22H.md).
