# SHOP-03 · Shop v0.3 và từ điển CAT-02

28/12/2026 · **17.11B/D chỉ thử trên LAB** · Nhánh đề xuất `docs/cat-02-dictionary` từ `develop` sau khi cập nhật.
Người làm, người duyệt và PR theo [bảng tuần](CHECKLIST.md). Mốc Git đối chiếu `6eb46a6`.

**Đọc trước** · [CAT](../docs/04-srs/CAT.md), FR-CAT-001–006, 031–037 và FR-PCB-031–033 theo Master v0.6 ngoài Git.

## Điểm dừng

Giữ 5 danh mục gồm PC, linh kiện PC, smartphone, Technology Accessories và Gaming Accessories. Food tách riêng. Mỗi sản phẩm có một danh mục chính và có thể có thẻ phụ. Mã SKU duy nhất và bất biến. Chỉ linh kiện CAT-02 đủ điều kiện mới vào Builder. Không suy tương thích từ tên hoặc thẻ.

## Phân nhóm 19/12/2026

Đồng ý cách phân nhóm 01–11, gồm [card mạng](CAT-02-11.md) bán lẻ tùy chọn và hướng kiểm tra với máy sẵn có. Card âm thanh để sau. Số dòng dưới đây là thống kê nguồn, chưa phải số SKU LIVE. Nhóm HDD được đồng ý về phân loại nhưng chưa gán dòng nào.

Số dòng là số ứng viên theo nguồn. Riêng HDD có 1.617 dòng cần xác minh, chưa có dòng nào được gán chính thức.

| Mã đề xuất | Nhóm | Slug nguồn | Slug đích | Số dòng | Vai trò dự kiến | Đối chiếu | Ý kiến r3 |
| --- | --- | --- | --- | --- | --- | --- | --- |
| CAT-02-01 | CPU | cpu | cpu | 1.340 | Bắt buộc | Khớp nhóm | Đồng ý |
| CAT-02-02 | Bo mạch chủ | mainboard | motherboard | 4.249 | Bắt buộc | Khớp nhóm | Đồng ý |
| CAT-02-03 | RAM | ram | ram | 11.323 | Bắt buộc | Khớp nhóm | Đồng ý |
| CAT-02-04 | Card đồ họa | gpu | gpu | 5.669 | Khi cần GPU rời | Khớp nhóm | Đồng ý |
| CAT-02-05 | Nguồn | psu | psu | 2.681 | Bắt buộc | Khớp nhóm | Đồng ý |
| CAT-02-06 | Vỏ máy | case | case | 5.293 | Bắt buộc | Khớp nhóm | Đồng ý |
| CAT-02-07 | SSD | internal-storage | ssd | 3.826 | SSD hoặc HDD | Đúng loại SSD | Đồng ý |
| CAT-02-08 | HDD | internal-storage | hdd | 1.617 | SSD hoặc HDD | Chờ chứng cứ | Đồng ý |
| CAT-02-09 | Tản nhiệt CPU | cpu-cooler | cpu-cooler | 1.967 | Tùy chọn | Khớp nhóm | Đồng ý |
| CAT-02-10 | Quạt vỏ | case-fan | case-fan | 100 | Tùy chọn | Khớp nhóm | Đồng ý |
| CAT-02-11 | Card mạng | — | network-card | 0 | Bán lẻ, có kiểm tra máy sẵn có | Chưa có nguồn | Đồng ý |
| CAT-02-12 | Card âm thanh | — | sound-card | 0 | Bán lẻ | Chưa có nguồn | Để sau |

## Đối chiếu số lượng

- Bản rà PC_Picker có 38.968 dòng thuộc 16 danh mục. 32.622 dòng khớp trực tiếp 8 nhóm, cộng 3.826 SSD bằng 36.448 ứng viên có thể xác định nhóm.
- Còn 1.617 ứng viên HDD chưa xác minh, 30 dòng thiếu loại ổ và 873 dòng ngoài CAT-02. Không suy HDD từ trường type dạng số. Giữ slug nguồn mainboard, ánh xạ sang motherboard ở đích.
- Không tự gán nhóm phụ kiện, không xóa hàng giá 0, dữ liệu nghi trùng hoặc mẫu kiểm thử. Chưa duyệt nhập, sửa nguồn hay mở bán. Kết quả GEAR không có danh mục thuộc phiên đọc riêng.

## Chuyển thử 17.8.2C

Trong 36.448 dòng xác định được nhóm, 28.527 có ít nhất một thông số đề xuất, 7.919 chưa có trường chuyển an toàn và 2 dòng phải giữ riêng vì xung đột. Cộng ba nhóm còn lại ở trên được 38.968 dòng. Không dòng nào tự động được duyệt bán.

**Nguồn riêng** · Bảng ánh xạ 17.8.2B r3 và báo cáo chuyển thử 17.8.2C. Chưa thử cùng một SKU xuyên suốt Catalog, Builder và checkout. Slug và dữ liệu công khai chờ [API-08](API-08.md). Quyền nhập kho theo [OPS-005](OPS-005.md).

## Sau phân loại 17.8.2D

Theo [DB-17](DB-17.md), 4.451 dòng đủ khóa nháp. Đề xuất ưu tiên 1.381 dòng giá nguồn dương và chưa gắn cờ nghi trùng. Giữ 3.070 dòng còn lại. Giá gốc PC_Picker là USD. Chưa duyệt giá bán hay quyền dùng ảnh.

## Bản nháp E và thử nghiệm F/G

Trong 1.381 ứng viên có 41 dòng đã rà thông số, 184 dòng cần căn cứ và 1.156 chưa tra. 36.446 mã đề xuất đã bao gồm nhóm 1.381 này. Giữ 2.522 dòng chưa gán mã. Mã cửa hàng mô phỏng và giá mẫu không xác nhận sản phẩm thật. F/G dùng 34 SKU giả lập trong [lab](../database/docs/reviews/17.8.2G_LAB.md).

## Duyệt giá trong [LAB O](../database/docs/reviews/17.9.4O_LAB.md)

Admin có email đã xác minh, phiên hợp lệ và `catalog.manage` mới được duyệt. Staff có ALLOW riêng vẫn bị từ chối. Nháp chưa có tồn hoặc giá được duyệt. Nhập hàng không tự mở bán. Duyệt giá không đảm bảo còn hàng. Tách DRAFT → LIVE, duyệt lại LIVE, ẩn và mở lại. Checkout kiểm tra lại giá và tồn.

Bản E r4 có 10 SSD dùng thông tin mẫu để rà, chưa đủ căn cứ xác minh. Không dùng mã mô phỏng làm mã hãng, không gộp theo tên hoặc giá.

## Rà soát 27/12 · Chưa triển khai Web

[17.11B và D](../database/docs/reviews/17.11E_LAB.md) tách 22 mẫu PC DRAFT khỏi 8 SKU Shop LIVE. Bản rà E r4 trước đó giữ riêng. Y có category_save và brand_save. Chưa xác nhận sửa mọi trường của sản phẩm.

## 28/12 · [SQL và Compose](../database/docs/reviews/17.12E_LAB.md)

LAB có 49 SKU, gồm 22 DRAFT và 27 LIVE thử. 18 dòng nguồn USD có 3 ghép thử, 15 chờ. Không nhầm 15 dòng này với danh sách SSD ở E r4. Giá tham khảo không thay giá bán.

**Bước tiếp theo** · Rà D1–D3 cùng FE. Giữ danh sách 13 SSD thiếu căn cứ và 138 dòng cần phân biệt danh tính của E r4, có thể giao nhau.
