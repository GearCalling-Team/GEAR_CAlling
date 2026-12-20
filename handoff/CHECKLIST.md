# Kế hoạch tuần 52 · 21–27/12/2026

Lập ngày 19/12 · Buổi kế tiếp **thứ Tư 23/12** · Chưa phân công.

## 23/12 · Rà tiếp 17.8.2E

Mở [kế hoạch chi tiết](PLAN-2026-12-23.md). Mục tiêu là kiểm chứng thông số theo đúng mã sản phẩm và ghi rõ phần còn thiếu.

| Việc | Kết quả cần có | Làm / duyệt | Trạng thái |
| --- | --- | --- | --- |
| [DB-17](DB-17.md) | Đối chiếu 601 PSU và 780 SSD với báo cáo 17.8.2D | — / — | Đã phân loại, còn rà thông số |
| [SHOP-03](SHOP-03.md) | Rà 14 SSD ghi PCIe ở trường kích thước, ghi câu hỏi còn mở | — / — | Đã có bản nháp, còn xác minh |

- [x] Mở và đối chiếu gói riêng. Giữ thông số đề xuất tách khỏi bằng chứng.
- [ ] Chia danh sách PSU và SSD. Ghi bằng chứng đúng mã sản phẩm và thống kê phần chưa rà.
- [ ] Đối chiếu chéo, trình bảng tổng hợp, ghi kết quả và phần chưa thử. Mẫu giả ở F và G không xác nhận thuộc tính thật.
- [x] [PR #11](https://github.com/GearCalling-Team/GEAR_CAlling/pull/11) · Nhánh `docs/db17-ops005-1783` cập nhật kết quả và bàn giao thiết kế. Kịch bản migration được giữ riêng.

## Mốc đã có trước buổi làm

- [x] PR #4–7 cập nhật PCB, ROM, GAM và đồng bộ 01–09. [SYNC-01-09](SYNC-01-09.md) còn theo dõi khác biệt phiên bản.
- [x] PR #8 cập nhật MySQL đến 17.8.1, gồm phục hồi SP01, EER Full v0.7 và 66 CHECK. Lần đọc 17.8.2 trên GEAR trả NO_CATEGORIES.
- [x] PR #9 đã vào develop tại `b91f096` với bàn giao Web v0.7 và CAT-02 r2.
- [x] 17.8.2B r3 duyệt nhóm 01–11, hoãn 12. 17.8.2C đã chuyển thử riêng, không nhập Dev.
- [x] 17.8.2D phân loại 38.968 ID. Có 4.451 dòng đủ khóa nháp, chưa có dòng nào được duyệt bán.

- [x] 17.8.2E r4 · 1.381 bản nháp. F đạt hai lần chạy và hoàn tác. [G](../database/docs/reviews/17.8.2G_LAB.md) đạt khi khôi phục đủ 42 bảng trên Docker.
- [x] 17.8.3 · Đã viết [thiết kế kho](../database/docs/reviews/17.8.3_OPS005.md) và hai mẫu phản hồi cho API-08.
- [x] [17.8.3A](../database/docs/reviews/17.8.3A_LAB.md) · Thử UP, DOWN khi trống và UP lại. Đã chặn phiếu trùng trực tiếp trên bản sao. G07 và G09 còn giới hạn phạm vi.
- [ ] Đề xuất 17.8.3B · Phục hồi đủ bảng, view, routine, quyền trên máy chủ thử thứ hai và kiểm tra đường ghi hợp lệ của dịch vụ. Chưa triển khai Dev.

## Việc giữ lại cho các buổi sau

- [ ] [FE-11](FE-11.md) và [API-08](API-08.md) đối chiếu `/products/:slug` với `product(id)`, giá và khả dụng. [15 kiểm tra Web](WEB-Trace.csv) chưa chạy.
- [ ] Duyệt từ điển trước SP02. [OPS-005](OPS-005.md) rà quyền nhập kho và chống trùng tại 17.8.3. Rà đề xuất trigger tại 17.9.
- [ ] [QA-10](QA-10.md) trình khảo sát trước khi tạo dữ liệu mẫu. Chưa duyệt nhập hay phát hành SKU.
