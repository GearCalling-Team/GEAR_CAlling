# I7A · Phạm vi nghiệm thu bộ mock

Ngày 30/12/2026. Hai thành viên dùng chung tài liệu truy vấn để làm việc độc lập. Tham chiếu [IAM](../../docs/04-srs/IAM.md), [CAT](../../docs/04-srs/CAT.md), [ORD](../../docs/04-srs/ORD.md) và [hợp đồng đọc](../../database/lab/I5C/modules/contract/README.md).

| Mã | Hành động trong test.mjs | Mong đợi |
|---|---|---|
| AC-01 · FR-IAM-001, FR-CAT-001 | Khách đọc trang Shop đầu, chi tiết, ID lạ | 9/10 sản phẩm, SKU LIVE, không tìm thấy trả null |
| AC-02 · FR-CAT-002 | Đọc SKU 102 hoặc thiếu ID | Hết hàng hoặc báo thiếu ID |
| AC-03 · FR-ORD-001 | Đọc giỏ khi chưa đăng nhập, chưa có giỏ và khi có giỏ | Lỗi xác thực, null hoặc giỏ mẫu tương ứng |
| AC-04 · FR-IAM-001 | Đổi chế độ khách, thành viên, phiên thu hồi và tài liệu ngoài mẫu | Phản hồi đúng chế độ, từ chối tài liệu lạ |

Kết quả trên Node 24.24.0 với node test.mjs gồm 14 ca HTTP đạt và 60 tên trường gốc khớp bảng I6I. Các ca chỉ dùng dữ liệu giả trong bộ nhớ. Không kiểm tra resolver, quyền thật, phân trang trang hai hoặc kết nối MySQL. Mã lỗi là đề xuất. Bước sử dụng đầu tiên là chạy ShopFirstPage bằng client mock.
