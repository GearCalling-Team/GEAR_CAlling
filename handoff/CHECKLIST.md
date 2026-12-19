# Kế hoạch tuần 51 · 14–20/12/2026

**Hôm nay · 19/12** · Mục tiêu là chốt đề xuất card mạng và chuẩn bị các trường cần rà cho 17.8.2C. Hai người có thể làm song song. Chưa phân công.

| Việc | Kết quả cần có | Làm / duyệt | Trạng thái |
| --- | --- | --- | --- |
| [CAT-02-11](CAT-02-11.md) | Duyệt đề xuất mua lẻ theo máy và nhu cầu kết nối | — / — | r2 chờ xác nhận |
| [SHOP-03](SHOP-03.md) | Giữ 10 nhóm đã đồng ý, 11 cần sửa, 12 để sau | — / — | 12/12 đã có ý kiến |
| [DB-17](DB-17.md) | Chốt ánh xạ, rồi soạn chuyển đổi JSON trên bản làm việc | — / — | Chưa bắt đầu 17.8.2C |
| [FE-11](FE-11.md) và [API-08](API-08.md) | Nguồn slug, giá, khả dụng và trường công khai | — / — | Có thiết kế Web v0.7 |
| [OPS-005](OPS-005.md) | Staff chỉ nhập kho, phiên bản và chống trùng | — / — | Chờ 17.8.3 |
| [SYNC-01-09](SYNC-01-09.md) | Ghi khác biệt với tài liệu cũ trên Git | — / — | Còn việc đồng bộ |

## Việc hôm nay

- [x] Đối chiếu ý kiến và bảng ánh xạ 17.8.2B r2. Phân biệt số ứng viên với SKU bán được.
- [ ] Chốt kiểm tra theo PCIe hoặc M.2, mục đích Wi-Fi hoặc Bluetooth và cách xử lý khi chưa biết khe trống.
- [ ] Rà 11 trường CPU, bo và RAM. Tách 1.617 ổ cần xác minh HDD khỏi 30 dòng chưa rõ loại.
- [ ] Song song, đối chiếu /products/:slug với product(id). Chưa chọn công cụ dựng trang.
- [ ] Ghi người nhận việc, nhánh, kết quả, điều chưa thử và một bước tiếp vào đúng file trước khi kết phiên.

## Mốc đã có bằng chứng

- [x] PR #4–7 cập nhật tài liệu PCB, ROM, GAM và đồng bộ 01–09. Xem [những quyết định đã thay đổi](SYNC-01-09.md).
- [x] PR #8 cập nhật MySQL đến 17.8.1, gồm phục hồi SP01, EER Full v0.7 và 66 CHECK.
- [x] 17.8.2 trên GEAR trả NO_CATEGORIES. 17.8.2A/B rà riêng 16 danh mục nguồn PC_Picker.
- [x] Ghi phạm vi Web v0.7. [15 kiểm tra Web](WEB-Trace.csv) chưa chạy.

## Chuyển tuần

- [ ] Chỉ chuyển sang 17.8.2C sau khi chốt phạm vi ánh xạ. Trình khảo sát trước khi tạo hoặc nhập dữ liệu mẫu. Chưa duyệt phát hành SKU.
- [ ] Sau từ điển mới chốt SP02. Rà quyền kho tại 17.8.3 và các đề xuất trigger tại 17.9.
- [ ] Sang tuần mới giữ việc dở, ghi lý do, đổi ngày, phân công người duyệt. Việc mới dùng [mẫu](TEMPLATE.md).

**Lời nhắn cho AI**

> Đọc AGENTS.md, HANDOFF.md, mục hôm nay của handoff/CHECKLIST.md và handoff/CAT-02-11.md. Chỉ rà phương án card mạng r2. Không gán tương thích khi thiếu thông tin, không thay đổi dữ liệu. Cuối phiên ghi điều đã xác nhận và bước tiếp theo.
