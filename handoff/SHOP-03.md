# SHOP-03 · Shop v0.3 và từ điển CAT-02

18/12/2026 · **Đã chọn phạm vi · chờ từ điển** · Nhánh đề xuất `docs/cat-02-dictionary` từ `develop` sau khi cập nhật.
Người làm, người duyệt và PR theo [bảng tuần](CHECKLIST.md). Mốc đối chiếu `f318a4b`.

**Đọc trước** · [CAT](../docs/04-srs/CAT.md), FR-CAT-001–006, 031–037 và FR-PCB-031–033 theo Master v0.6 ngoài Git.

## Điểm dừng

Giữ 5 danh mục gồm PC, linh kiện PC, smartphone, Technology Accessories và Gaming Accessories. Food tách riêng. Mỗi sản phẩm có một danh mục chính và có thể có thẻ phụ. Mã SKU duy nhất và bất biến. Chỉ linh kiện đủ điều kiện thuộc CAT-02 vào Builder. Không suy tương thích từ tên hoặc thẻ.

## Phần sẽ làm

- [ ] Lập từ điển 12 nhóm CAT-02 để duyệt. Mỗi dòng ghi mã, nhóm cha, có tham gia Builder, khóa JSON của SKU, kiểu, đơn vị, bắt buộc, nguồn xác minh và xử lý khi thiếu.
- [ ] Ưu tiên socket CPU/bo, DDR, số khe, số thanh mỗi kit, dung lượng, iGPU, kích cỡ vỏ và công suất. Đối chiếu [PCB-001](PCB-001.md) và [PCB-002](PCB-002.md).
- [ ] `categories` mới có id, slug, name. Chốt ánh xạ code, parentId, priority và tagIds trước khi thay SDL hoặc thiết kế migration. Tách quyết định cấu trúc khỏi dữ liệu mẫu.
- [ ] Ghi hợp đồng Guest xem SKU LIVE, chọn biến thể đổi đúng ảnh, giá và trạng thái. Giữ bộ lọc, trang 9 hoặc 12 sản phẩm. Tồn thiếu khác tồn 0. Hàng ẩn hoặc hết hàng chặn mua tương ứng.
- [ ] Bàn giao [kho](OPS-005.md) và nhóm API cùng mã SKU. Chưa nhập danh mục, ảnh hay dữ liệu PC_Picker.

**Hoàn thành khi** · 12 nhóm được rà soát, mỗi trường bắt buộc có cách xử lý thiếu. Một SKU được đánh giá giống nhau ở catalog, Builder và checkout.

**Bước tiếp theo** · Lập bảng trường CPU, bo mạch và RAM để duyệt cách đặt khóa trước khi điền đủ 12 nhóm.
