# SHOP-03 · Shop v0.3 và từ điển CAT-02

19/12/2026 · **17.8.2B r2 · đã nhận ý kiến 12/12 nhóm** · Nhánh đề xuất `docs/cat-02-dictionary` từ `develop` sau khi cập nhật.
Người làm, người duyệt và PR theo [bảng tuần](CHECKLIST.md). Mốc đối chiếu `6fd0382`.

**Đọc trước** · [CAT](../docs/04-srs/CAT.md), FR-CAT-001–006, 031–037 và FR-PCB-031–033 theo Master v0.6 ngoài Git.

## Điểm dừng

Giữ 5 danh mục gồm PC, linh kiện PC, smartphone, Technology Accessories và Gaming Accessories. Food tách riêng. Mỗi sản phẩm có một danh mục chính và có thể có thẻ phụ. Mã SKU duy nhất và bất biến. Chỉ linh kiện đủ điều kiện thuộc CAT-02 vào Builder. Không suy tương thích từ tên hoặc thẻ.

## Phân nhóm 19/12/2026

Đồng ý cách phân nhóm 01–10. [Card mạng](CAT-02-11.md) đã có đề xuất sửa, chưa duyệt. Card âm thanh để sau. Số dòng dưới đây là thống kê nguồn, chưa phải số SKU LIVE. Nhóm HDD được đồng ý về phân loại nhưng chưa gán dòng nào.

Số dòng là số ứng viên theo nguồn. Riêng HDD có 1.617 dòng cần xác minh, chưa có dòng nào được gán chính thức.

| Mã đề xuất | Nhóm | Slug nguồn | Slug đích | Số dòng | Vai trò dự kiến | Đối chiếu | Ý kiến r2 |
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
| CAT-02-11 | Card mạng | — | network-card | 0 | Bán lẻ, có kiểm tra máy sẵn có | Chưa có nguồn | Cần sửa |
| CAT-02-12 | Card âm thanh | — | sound-card | 0 | Bán lẻ | Chưa có nguồn | Để sau |

## Đối chiếu số lượng

- Bản rà PC_Picker có 38.968 dòng thuộc 16 danh mục. 32.622 dòng khớp trực tiếp 8 nhóm, cộng 3.826 SSD bằng 36.448 ứng viên có thể xác định nhóm.
- Còn 1.617 ứng viên HDD chưa xác minh, 30 dòng thiếu loại ổ và 873 dòng ngoài CAT-02. Không suy HDD từ trường type dạng số. Giữ slug nguồn mainboard, ánh xạ sang motherboard ở đích.
- Không tự gán nhóm phụ kiện, không xóa hàng giá 0, dữ liệu nghi trùng hoặc mẫu kiểm thử. Chưa duyệt nhập, sửa nguồn hay mở bán. Kết quả GEAR không có danh mục thuộc phiên đọc riêng.

## Phần sẽ làm

- [ ] Chốt đề xuất card mạng bán lẻ. Không thêm điều kiện bắt buộc cho bộ máy. Để nhóm 12 ngoài đợt này.
- [ ] Sau khi chốt ánh xạ, thiết kế chuyển đổi JSON tại 17.8.2C, rà 11 trường lõi ở [DB-17](DB-17.md). Đối chiếu cùng một SKU trên Catalog, Builder và checkout.
- [ ] Chốt ánh xạ danh mục, slug và dữ liệu công khai cùng [API-08](API-08.md). Bàn giao quyền kho riêng ở [OPS-005](OPS-005.md).

**Nguồn** · GEAR_CAT02_Review_17.8.2B_r2.md và GEAR_CAT02_Mapping_17.8.2B_r2.md. Chỉ đối chiếu tài liệu và tổng số. Chưa chạy kiểm thử sản phẩm.

**Bước tiếp theo** · Duyệt các tình huống của [CAT-02-11](CAT-02-11.md), nhất là máy đã có kết nối và máy chưa rõ khe trống.
