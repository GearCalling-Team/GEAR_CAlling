# Checklist Backend và API · 31/12/2026 – 22/01/2027

[Kế hoạch 3 tuần](BACKEND-PLAN.md) · [Phiếu A1](SPRINT-01.md) · [D1–D7](../API-INTEGRATION.md) · [Bảng chung](API_PROGRESS.csv) · [Theo dõi QA ngoại tuyến](API-QA-TRACKER.html)

**Việc đầu tiên ngày 31/12** · Rà [PR #19](https://github.com/GearCalling-Team/GEAR_CAlling/pull/19) bằng [lệnh chạy từ bản sạch](https://github.com/GearCalling-Team/GEAR_CAlling/blob/2ab56ee795858b873fa7667e526a52484df66ccb/backend/README.md). Đã làm trước phần khởi tạo. Không cần dựng lại backend hoặc khởi động Docker.

Người làm backend chịu trách nhiệm mã và bằng chứng API. Người làm FE/QA rà màn hình, hành vi và dữ liệu. Chủ dự án quyết định thay đổi hợp đồng, phạm vi tích hợp, cập nhật bảng chung và duyệt PR. Dấu kiểm ở đây xác nhận việc ghi trên dòng đó, không xác nhận đã merge.

## 31/12 · BE-01 · Làm trước ngày khởi động

- [x] Đối chiếu schema, 60 mã và 68 dòng tham chiếu. Chạy lại 14/14 ca mock I7A.
- [x] Dựng Express 5, Apollo Server và JavaScript ES Modules trong backend/ trên nhánh feature/api-01-shop-read từ 04dd641. Không sửa SDL.
- [x] API-CAT-007, 008, 009 dùng nguồn giả. [Bằng chứng mã 4d8c43f](https://github.com/GearCalling-Team/GEAR_CAlling/blob/2ab56ee795858b873fa7667e526a52484df66ccb/handoff/I7A/BE-01.md) gồm T01–T04 và 3 ca bổ sung, đạt 7/7. Chưa nối SQL hoặc UI.
- [ ] Rà PR #19 trên máy nhóm. Kiểm tra cổng 4018, ShopFirstPage trả 9/10 sản phẩm, SKU 102 hết hàng, ID 999 trả null. Ghi kết quả và giới hạn.
- [ ] Chỉ khi PR danh mục đã vào develop mới tạo nhánh feature/api-01-self-read để làm T05–T08.

## Tuần 1 · Chốt 5 truy vấn đọc

- [ ] **04/01 · Backend và QA** · Xác nhận cài sạch, chạy lại lệnh cổng 4018 theo README. Xử lý góp ý BE-01. Tách kết quả 4017 khỏi kết quả resolver.
- [ ] **05/01 · CAT** · Rà FR-CAT-002–005. Giá, phân trang 9/12, SKU ẩn, tên trùng, phản hồi rỗng và trường công khai. Ghi lựa chọn D1 và D3.
- [ ] **07/01 · IAM và ORD** · API-IAM-001, API-ORD-036. FR-IAM-001/003/004, FR-ORD-001. Phiên A/B do server cấp, kiểm tra Guest, thu hồi, không tạo giỏ khi đọc và tiền dạng chuỗi.
- [ ] **08/01 · QA 1** · Chạy T01–T08 qua GraphQL, sửa, chạy lại. Lưu kết quả trước và sau. Chốt D1–D5 và phạm vi A2. Không tự mở ghi Dev.

## Tuần 2 · Phiên và ghi giỏ nếu A2 được duyệt

- [ ] **11/01 · IAM** · API-IAM-002/003/004. Đăng ký, đăng nhập, đăng xuất với tài khoản thử. Kiểm tra sai phiên và đổi người dùng. Tách trạng thái OAuth và email khỏi đăng nhập cục bộ.
- [ ] **12/01 · ORD** · API-ORD-037/038. Hai lần mở trả cùng giỏ. Hai món giá 75.000 đồng có tổng 150.000 đồng. Thay đổi giá phải duyệt lại.
- [ ] **14/01 · ORD** · API-ORD-039. Từ chối xóa chéo chủ và ghi theo phiên bản cũ. Ghi rõ cách tải lại khi xung đột.
- [ ] **15/01 · QA 2** · Hồi quy A1, kiểm A2, sửa và chạy lại. Chạy W01, W04–W10 nếu có giao diện thực sự gọi API. Chốt các luồng demo.

Nếu A2 chưa được duyệt, dùng ba ngày triển khai để hoàn thiện A1, viết ca âm và ví dụ D2–D5. Giữ nguyên ngày kiểm thử.

## Tuần 3 · Ghép nối và bàn giao

- [ ] **18/01 · Backend và DB** · Đối soát trên đích thử độc lập đã duyệt nếu có. Kiểm tra phiên bản SQL, quyền tối thiểu và dữ liệu trước, sau. Thiếu đích thì ghi BLOCKED cho phần SQL.
- [ ] **19/01 · FE và API** · Rà D1, D3, D7. Kiểm tra HTML công khai, slug, SKU bị ẩn, đổi giá và loại dữ liệu riêng. Đối chiếu KT-WEB-02/04/06/07/10 trên bản Web khi có.
- [ ] **21/01 · Nhóm** · Khóa bản thử, chạy kịch bản Guest → Shop → đăng nhập → giỏ → đăng xuất trong phạm vi đã làm. D6 và API 040–043 chỉ là thiết kế nếu đủ thời gian.
- [ ] **22/01 · QA 3** · Hồi quy trên bản sạch, xử lý lỗi quyền và tiền trước, chạy lại, báo cáo phần chưa thử, PR, hướng dẫn demo và rủi ro.

## Cách ghi nhận từng lần chạy

| Ngày | API hoặc FR và ca | Lớp, môi trường, SHA | Bước và kỳ vọng | Thực tế | Kết quả | Bằng chứng và người rà |
|---|---|---|---|---|---|---|
| 30/12 | CAT-007–009 · T01–T04 | GraphQL + bộ nhớ · 4d8c43f | npm --prefix backend test · đúng dữ liệu công khai | 4 ca chính và 3 bổ sung đạt | PASS | [PR #19](https://github.com/GearCalling-Team/GEAR_CAlling/pull/19) · chờ rà |
| 31/12 | BE-01 · chạy lại trên máy nhóm | Chờ SHA thực tế | Cài sạch và thử ShopFirstPage | Chưa chạy trên máy nhóm | NOT_RUN | Chờ người rà |

Ghi PASS, FAIL, BLOCKED hoặc NOT_RUN cho từng lớp. Không cộng mock vào resolver hoặc SQL. Chỉ đánh dấu Integrated khi có bằng chứng FE gọi backend được duyệt. Không đưa token, cookie, dữ liệu cá nhân, JSON kết quả chưa lọc hoặc bản sao DB lên Git.
