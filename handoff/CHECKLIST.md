# Kế hoạch tuần 52 · 21–27/12/2026

Lập ngày 19/12 · Buổi kế tiếp **thứ Tư 23/12** · Chưa phân công.

## 23/12 · Đề xuất 17.8.2E

Mở [kế hoạch chi tiết](PLAN-2026-12-23.md). Mục tiêu là kiểm chứng thông số theo đúng mã sản phẩm và ghi rõ phần còn thiếu.

| Việc | Kết quả cần có | Làm / duyệt | Trạng thái |
| --- | --- | --- | --- |
| [DB-17](DB-17.md) | Đối chiếu 601 PSU và 780 SSD với báo cáo 17.8.2D | — / — | Chưa bắt đầu |
| [SHOP-03](SHOP-03.md) | Rà 14 SSD ghi PCIe ở trường kích thước, ghi câu hỏi còn mở | — / — | Chưa bắt đầu |

- [ ] Mở gói riêng, kiểm tra đầu vào. Nếu thiếu gói, chỉ soạn tiêu chí và ghi phần bị chặn.
- [ ] Chia danh sách PSU và SSD. Ghi bằng chứng đúng mã sản phẩm và thống kê phần chưa rà.
- [ ] Đối chiếu chéo, trình bảng tổng hợp, ghi kết quả và phần chưa thử. Chưa tạo thêm dữ liệu.
- [ ] Kết phiên ghi nhánh, PR và một bước tiếp vào đúng bàn giao. Việc mới dùng [mẫu](TEMPLATE.md).

## Mốc đã có trước buổi làm

- [x] PR #4–7 cập nhật PCB, ROM, GAM và đồng bộ 01–09. [SYNC-01-09](SYNC-01-09.md) còn theo dõi khác biệt phiên bản.
- [x] PR #8 cập nhật MySQL đến 17.8.1, gồm phục hồi SP01, EER Full v0.7 và 66 CHECK. Lần đọc 17.8.2 trên GEAR trả NO_CATEGORIES.
- [x] PR #9 đã vào develop tại `b91f096` với bàn giao Web v0.7 và CAT-02 r2.
- [x] 17.8.2B r3 duyệt nhóm 01–11, hoãn 12. 17.8.2C đã chuyển thử riêng, không nhập Dev.
- [x] 17.8.2D phân loại 38.968 ID. Có 4.451 dòng đủ khóa nháp, chưa có dòng nào được duyệt bán.

## Việc giữ lại cho các buổi sau

- [ ] [FE-11](FE-11.md) và [API-08](API-08.md) đối chiếu `/products/:slug` với `product(id)`, giá và khả dụng. [15 kiểm tra Web](WEB-Trace.csv) chưa chạy.
- [ ] Duyệt từ điển trước SP02. [OPS-005](OPS-005.md) rà quyền nhập kho và chống trùng tại 17.8.3. Rà đề xuất trigger tại 17.9.
- [ ] [QA-10](QA-10.md) trình khảo sát trước khi tạo dữ liệu mẫu. Chưa duyệt nhập hay phát hành SKU.
