# Bàn giao cho nhóm hai người

**31/12 · BE-01** · [Kế hoạch Backend 3 tuần](I7A/BACKEND-PLAN.md) · [Checklist từng ngày](I7A/BACKEND-CHECKLIST.md) · [PR #19](https://github.com/GearCalling-Team/GEAR_CAlling/pull/19) đã có 7/7 bài kiểm thử cho server và 3 truy vấn Shop trên nguồn giả. Chờ rà PR, giữ Dev43 chỉ đọc. Các ghi chú bên dưới là mốc trước BE-01.

30/12 · [Đã giao API đợt 1](I7A/SPRINT-01.md) · Chốt thiết kế SQL + Docker làm mốc. Cho phép phát triển 5 Query và kiểm thử resolver với dữ liệu giả cục bộ. Kết nối Dev43 vẫn HOLD.

30/12 · [Phiếu API và QA](I7A/API-QA.md) · [Bảng tiến độ](I7A/API_PROGRESS.csv) · [SQL LAB](DB-I5C.md) · [VIP/Rush nháp sau MVP](../specs/VIP-RUSH-DRAFT.md). Ưu tiên I6I cho ánh xạ và I7A cho đợt một. Các mốc cũ dùng để truy vết.

[Toàn dự án theo 11 nhóm](PROJECT.md) · [Claude và mẫu giao việc](CLAUDE-FE.md) · [62 màn hình](FE-SCREENS.csv) · [Kế hoạch chuyển Dev](DB-3309.md).

28/12 · [Dev43 · H.6](../database/docs/reviews/17.12H_DEV43.md) · **Dev43 chỉ đọc · tích hợp Dev HOLD**. Mở [CHECKLIST](CHECKLIST.md), tra mã trong [FR-INDEX.csv](FR-INDEX.csv) và đọc bàn giao theo việc.

## Đối chiếu trước khi bàn giao chính thức

- API đọc [sáu thao tác và D1–D7](API-INTEGRATION.md), tra [60 thao tác ↔ SQL](API-SQL.csv).
- FE đọc [việc theo màn hình](FE-TASKS.md). QA tra [14 ca đề xuất](FE-ACCEPTANCE.md).
- DB đọc [kết quả LAB](../database/docs/reviews/17.12E_LAB.md) và [12 nhóm điều kiện](DB-3309.md).

## Danh mục ngày 28/12/2026

| Mã | Phạm vi | Điểm dừng |
| --- | --- | --- |
| [SYNC-01-09](SYNC-01-09.md) | Đồng bộ đặc tả và quyết định | PR #7 đã merge · còn chênh phiên bản |
| [DB-17](DB-17.md) | SQL, Docker, Workbench và EER | E.8 LAB đạt · H.6 đạt · Dev43 chỉ đọc |
| [SHOP-03](SHOP-03.md) | Shop v0.3 và từ điển CAT-02 | Đã duyệt 01–11 · 12 hoãn |
| [CAT-02-11](CAT-02-11.md) | Card mạng bán lẻ và máy sẵn có | Đã duyệt hướng kiểm tra · mẫu LAB chưa xác minh SKU nguồn |
| [OPS-005](OPS-005.md) | Nhập kho và đối soát theo SKU | Nhập đầu N đạt trên LAB · API chờ kiểm thử |
| [API-08](API-08.md) | Hợp đồng API Web | Đã lập bảng đối chiếu · chưa chạy resolver |
| [IAM-001](IAM-001.md) | Guest, đăng nhập và phân quyền | P/Q, U–X trên LAB · chưa có phiên Web thật |
| [FE-11](FE-11.md) | Tích hợp giao diện Web v0.12 | Bản xem trước ngoại tuyến · chưa nối API |
| [PCB-001](PCB-001.md) | Socket và kiểm tra cấu hình | SP02 theo version · chờ đối chiếu items |
| [PCB-002](PCB-002.md) | RAM, số khe và cảnh báo dung lượng | PR #4 đã merge · AC chưa chạy |
| [SOC-001](SOC-001.md) | Lưu và chia sẻ cấu hình | Chờ hợp đồng phiên bản |
| [FOD-001](FOD-001.md) | Thực đơn, giỏ và combo | 17.11E đã thử combo trong LAB |
| [ROM-001](ROM-001.md) | Tham gia phòng, lời mời và đồng bộ | Đã có quy tắc · chờ hợp đồng |
| [ROM-008](ROM-008.md) | Host, Co-host và ngân sách | Đã chốt quyền · Git còn quy tắc cũ |
| [ORD-001](ORD-001.md) | Giỏ, giao hàng, chốt đơn và xử lý đơn | Checkout đã thử trên LAB · chưa chạy ứng dụng |
| [GAM-001](GAM-001.md) | Reaction Time trong phòng | P1 · đã chốt cách xếp hạng |
| [GAM-006](GAM-006.md) | Chat phòng và trạng thái đang nhập | Hoãn sau MVP |
| [QA-10](QA-10.md) | Khảo sát dữ liệu và kế hoạch kiểm thử | Chờ duyệt dữ liệu · hoãn tài liệu 10 đầy đủ |

## Web v0.7

[WEB-001 trong FE-11](FE-11.md) · [15 kiểm tra chưa chạy](WEB-Trace.csv). Mục tiếp theo là slug và dữ liệu công khai.

## Căn cứ khi có khác biệt

- Master 01–09 v0.7 bổ sung Web, 17.8.2B r3 cập nhật phân nhóm sau bản Master. Xem [SHOP-03](SHOP-03.md). Chưa áp dụng phần đặc tả ngoài handoff lên Git. Không áp chồng các bản vá cũ vì có thể ghi lùi tiến độ.

- Git `develop` tại `f878766` là mốc đối chiếu bàn giao. Quy tắc làm việc ở [AGENTS](../AGENTS.md). [SYNC-01-09](SYNC-01-09.md) chỉ rõ các mục Git còn cũ. Những file ngoài Git dưới đây được dùng để đối chiếu, không phải tệp đính kèm trong repo.
- `GEAR_CAlling_Master_01-09_v0.6.zip` · FR_Matrix.csv và AC_Register.csv là nguồn của bảng tra. 55 P0, 20 P1, 1 P2, 22 chưa chốt và 2 theo nhóm. Có 70 FR thiết kế Full, 29 đang rà Shop và FR-SOC-005 hoãn. Đây là ảnh chụp trạng thái thiết kế ngày 17/12. Khi thay phiên bản, so lại theo ID và duy trì một đường dẫn chính cho mỗi FR.
- `GEAR_CAlling_SQL_Roadmap_20261217.md` và DB_Objects.csv · dùng cho thứ tự SQL. Log khôi phục 17.6.3 ngày 18/12 thay trạng thái chờ trong tài liệu 17/12. Mô hình Full v0.7 theo PR #8 mô tả 42 bảng. Mô hình J là bản LAB riêng. Xem [mốc MySQL](../database/docs/DATABASE_STATUS.md).
- `GEAR_CAlling_08_API_Review_20261218.html` · đề xuất hợp đồng. `GEAR_CAlling_11_Frontend_Integration_Handoff_v0.12.zip` · bản xem trước, INTEGRATION.md và screen_mapping.csv. Dùng bằng chứng thực thi riêng khi triển khai.
- Ưu tiên quyết định mới đã được chủ dự án xác nhận. Ghi rõ khác biệt chưa xử lý. Không biến phương án đang rà thành yêu cầu đã duyệt.

## Nhận và trả việc

1. Kiểm tra `git status -sb` và `git log -1 --oneline`. Lấy nhánh mới từ develop đã cập nhật, ghi SHA thật. Tên nhánh trong các tệp chỉ là gợi ý. Ghi người làm và người duyệt ở bảng tuần.
2. Mở đúng mục SRS hoặc [mẫu đặc tả](../specs/TEMPLATE.md) khi cần. Nếu phát sinh mã mới, dùng [mẫu bàn giao](TEMPLATE.md), thêm vào danh mục và kế hoạch. Dùng lại tệp có sẵn cho mã cũ.
3. Cuối phiên thay điểm dừng bằng tệp đã sửa, lệnh và kết quả thật, phần chưa thử, vướng mắc, đúng một việc tiếp. Lưu lịch sử qua Git. Chỉ cập nhật [HANDOFF](../HANDOFF.md) khi có thay đổi chung.
4. Tạo PR về develop. Ghi “đã merge” sau khi xác nhận SHA. Không đưa dữ liệu cá nhân, token, .env, dump, báo cáo quyền hoặc mật khẩu vào Git hay lời nhắn AI.

## Lời nhắn ngắn cho AI

> Tiếp tục [MÃ]. Đọc AGENTS.md, HANDOFF.md, dòng [MÃ] trong handoff/CHECKLIST.md và handoff/[MÃ].md. Làm bước tiếp theo trong phạm vi đó. Chỉ mở thêm mục FR/AC cần thiết. Giữ nguyên thay đổi ngoài phạm vi. Cuối phiên ghi kết quả thật, việc chưa thử, điểm vướng và một bước tiếp theo vào đúng handoff và checklist.
