# Tuần 52 · 21–27/12/2026

Cập nhật 22/12 từ mốc Git `f878766` và kết quả LAB 21/12. Chưa phân công. [Kế hoạch thứ Tư 23/12](PLAN-2026-12-23.md).

## Đã có bằng chứng

- [x] [CAT-02](SHOP-03.md) · E r4 có 1.381 nháp. F/G dùng mẫu giả trên bản sao. Giữ nguyên 38.968 ID nguồn.
- [x] [OPS-005](OPS-005.md) · 17.8.3A–D đã thử ràng buộc, phát hiện và chặn hoàn vượt trong LAB, phục hồi hạn mức.
- [x] [DB-17](DB-17.md) · 17.9.1–3 thử bảo vệ lịch sử. 17.9.4A–L đối chiếu Dev, thử kho, đơn, phòng, phân quyền, phục hồi và Compose cách ly.
- [x] [M–O](../database/docs/reviews/17.9.4O_LAB.md) · Giỏ 23/23, nhập đầu 33/33, danh mục và đối soát O 45/45, ma trận 128/128. Chỉ LAB.

## 23/12 · Đề xuất chia việc

| Việc | Đầu ra | Làm / duyệt | Trạng thái |
| --- | --- | --- | --- |
| [DB-17](DB-17.md) và [API-08](API-08.md) | Bảng các thao tác ghi còn thiếu, quyền và cách thử | — / — | Ưu tiên SQL · 91 dòng chờ backend |
| [SHOP-03](SHOP-03.md) | Bằng chứng theo đúng mã cho 13 SSD còn thiếu | — / — | Tiếp tục E r4 |
| [QA-10](QA-10.md) | Ca thu hồi quyền, giá cũ, trùng và rollback theo từng lớp | — / — | Chưa chạy ứng dụng |

- [ ] Kiểm tra mốc Git và bằng chứng mới hơn O trước khi nhận việc. Giữ nguyên tệp chưa theo dõi.
- [ ] Ghi kết quả thật, ca chưa thử, nhánh, người duyệt, PR và một bước tiếp theo vào bàn giao tương ứng. Dùng [mẫu](TEMPLATE.md) khi cần.

## Còn mở

- [ ] Dev HOLD. Rà chuyển quyền và phục hồi trước khi đề nghị triển khai. Chưa cấp lại quyền ghi trực tiếp.
- [ ] Duyệt từ điển trước SP02. Trình khảo sát trước đợt dữ liệu mẫu mới. Chưa nhập PC_Picker.
- [ ] [FE-11](FE-11.md) và API đối chiếu slug, khả dụng và hiển thị tiền sau phần SQL. [15 kiểm tra Web](WEB-Trace.csv) chưa chạy.
