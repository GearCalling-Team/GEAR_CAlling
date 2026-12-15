# CAT — Danh mục và biến thể sản phẩm

SRS 04 v0.2, dự thảo. BRS-002. UI-01, UI-03, UI-11. Không phụ thuộc Q01–Q05.

Mỗi mã hàng bán được (SKU) đại diện cho một biến thể. Cùng tên sản phẩm hoặc cùng mã số ở hai nguồn dữ liệu chưa đủ để ghép hàng.

Giá bán là số nguyên đồng không âm. Số lượng mua là số nguyên dương. Hàng đã ẩn không nhận đơn mới. Giá tham khảo của nhà bán lẻ khác không thay thế giá cửa hàng.

**Kiểm chứng** — Đối chiếu mã, giá và lượng của từng biến thể trên danh sách, trang chi tiết, giỏ và bước xác nhận.

Chỉ mở luồng cần thiết. [BP-01](../03-flows/BP-01.md), [BP-02](../03-flows/BP-02.md), [BP-03](../03-flows/BP-03.md), [BP-07](../03-flows/BP-07.md).

## Ca sử dụng từ HLR

| Mã | Người dùng | Khi | Xử lý | Kết quả | Ngoại lệ |
| --- | --- | --- | --- | --- | --- |
| UC-CAT-001 | Khách | Cần điện thoại | Chọn hãng và tầm giá rồi mở biến thể | Thấy đúng giá | Bỏ lọc nếu trống. |
| UC-CAT-002 | Quản trị | Thêm sản phẩm | Nhập SKU và lưu thông số | Mục mới hiển thị | Trùng SKU thì từ chối. |

## FR-CAT-001 — Mã hàng (P0)

Quản trị viên tạo, sửa, ẩn sản phẩm và gán danh mục, hãng, SKU duy nhất.

- **FR-CAT-001-A** — Quản trị viên lưu mặt hàng có tên, hãng, nhóm, giá và SKU mới. Khi sửa, trang chi tiết phản ánh dữ liệu hiện hành.
- **FR-CAT-001-B** — Dùng SKU đã thuộc biến thể khác thì từ chối lưu. Sau khi ẩn, hàng không còn được nhận đặt mới.

Nguồn gồm CAT-HL-001, BR-CAT-001 và BP-02.

## FR-CAT-002 — Biến thể (P0)

Phân biệt PC, linh kiện, smartphone và từng biến thể dung lượng hoặc bộ nhớ.

- **FR-CAT-002-A** — Hai bản 128 GB và 256 GB có mã riêng. Chọn bản nào thì hiển thị giá và tồn của bản đó.
- **FR-CAT-002-B** — Bản 256 GB hết hàng không được tự đổi thành bản 128 GB hoặc dùng tồn của bản 128 GB.

Nguồn gồm CAT-HL-002, BR-CAT-001 và BP-02.

## FR-CAT-003 — Bộ lọc (P0)

Tìm theo tên, lọc theo loại, hãng, khoảng giá và phân trang. Giữ điều kiện khi quay lại.

- **FR-CAT-003-A** — Lọc đồng thời tên, hãng, loại và khoảng giá. Mọi kết quả ở từng trang đều thỏa điều kiện.
- **FR-CAT-003-B** — Không có kết quả thì cho sửa bộ lọc. Mở chi tiết rồi quay về vẫn giữ điều kiện đã chọn.

Nguồn gồm CAT-HL-003, BR-CAT-002 và BP-01, BP-02.

## FR-CAT-004 — Chi tiết (P0)

Hiện ảnh, thông số, giá bằng VND và trạng thái còn hàng trong trang chi tiết.

- **FR-CAT-004-A** — Trang chi tiết hiển thị ảnh, thông số, giá bằng đồng và tình trạng đúng mã đang chọn.
- **FR-CAT-004-B** — Khi đổi biến thể, giá và trạng thái tồn cùng đổi theo. Không giữ giá của mã trước.

Nguồn gồm CAT-HL-004, BR-CAT-002 và BP-01, BP-02.

## FR-CAT-005 — Hàng ngừng bán (P0)

Thông báo khi thiết bị đã ẩn hoặc hết hàng. Không cho chốt dòng bị ảnh hưởng.

- **FR-CAT-005-A** — SKU hết hàng còn xem được và có lý do không thể đặt.
- **FR-CAT-005-B** — SKU trong giỏ bị ẩn trước lúc chốt phải được chỉ rõ. Không tạo đơn chứa SKU đó.

Nguồn gồm CAT-HL-005, BR-CAT-003 và BP-02, BP-03.

## FR-CAT-006 — Giá hiện hành (P0)

Đối chiếu tồn và đơn giá khi chuyển sang bước xác nhận, kể cả khi giỏ đã lưu.

- **FR-CAT-006-A** — Giỏ đã lưu phải được so lại với giá và tồn ngay trước khi xác nhận.
- **FR-CAT-006-B** — Giá từ 180.000 lên 190.000 đ thì báo chênh 10.000 đ và chờ duyệt lại. Không sửa đơn cũ.

Nguồn gồm CAT-HL-006, BR-CAT-004 và BP-02, BP-03, BP-07.

## Quy tắc gốc

- **BR-CAT-001** — Mỗi biến thể bán riêng có một SKU duy nhất. Hai mã số cục bộ giống nhau chưa đủ để ghép dữ liệu.
- **BR-CAT-002** — Giá là số nguyên đồng Việt Nam không âm. Số lượng bán là số nguyên dương.
- **BR-CAT-003** — Hàng ẩn không nhận đơn mới. Hàng hết có thể xem nhưng không được chốt.
- **BR-CAT-004** — Máy chủ kiểm tra lại giá và lượng tồn khi đặt. Thêm vào giỏ chưa giữ hàng.

Xem [quyết định còn mở](../../DECISIONS.md) trước khi chốt chi tiết phụ thuộc. Chưa có kết quả chạy ứng dụng.
