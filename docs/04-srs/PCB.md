# PCB — Lắp cấu hình PC và chuyển vào giỏ

SRS 04 v0.2, dự thảo. BRS-003. UI-03, UI-04, UI-05. Giới hạn dữ liệu demo.

Thành viên chọn CPU, bo mạch, RAM, nguồn, vỏ và lưu trữ. GPU rời bắt buộc khi CPU thiếu đồ họa tích hợp. Từng lựa chọn cần ánh xạ đến SKU đã kiểm tra.

Phân biệt thiếu dữ liệu với không tương thích. Công thức TDP cộng 100 W là quy ước cho bài toán minh họa. Không dùng kết quả này để bảo đảm an toàn phần cứng thực tế.

**Kiểm chứng** — Chụp trạng thái giỏ trước và sau. Tách lỗi kỹ thuật linh kiện khỏi lỗi thiếu SKU hoặc hết hàng tại thời điểm mua.

Chỉ mở luồng cần thiết. [BP-03](../03-flows/BP-03.md), [BP-11](../03-flows/BP-11.md).

## Ca sử dụng từ HLR

| Mã | Người dùng | Khi | Xử lý | Kết quả | Ngoại lệ |
| --- | --- | --- | --- | --- | --- |
| UC-PCB-001 | Thành viên | Chọn RAM | Đối chiếu loại và số khe | Biết RAM phù hợp | Sai chuẩn thì đổi. |
| UC-PCB-002 | Thành viên | Mua cả bộ | Kiểm tra lại rồi thêm toàn bộ | Giỏ đủ dòng | Một dòng lỗi thì dừng. |

## FR-PCB-001 — Socket (P0)

Cho chọn linh kiện theo nhóm và lọc CPU, bo mạch theo socket tương ứng.

- **FR-PCB-001-A** — Chọn CPU socket A thì bộ lọc hiển thị bo mạch cùng socket có dữ liệu phù hợp.
- **FR-PCB-001-B** — Nếu đổi CPU làm bo đã chọn sai socket, đánh dấu xung đột và chặn chuyển cả bộ.

Nguồn gồm PCB-HL-001, BR-PCB-001 và BP-03.

## FR-PCB-002 — Bộ nhớ (P0)

Đối chiếu loại RAM và số khe của đúng bo mạch, tính đủ số thanh đã chọn.

- **FR-PCB-002-A** — Trên bo DDR5, 2 thanh DDR5 vừa đủ 2 khe. Bo 4 khe nhận 1 thanh 8 GB hoặc bộ 2 × 8 GB kèm 1 thanh lẻ 8 GB cùng chuẩn. Trường hợp 3 thanh dùng 3/4 khe, còn 1 khe, tổng 24 GB.
- **FR-PCB-002-B** — Bộ 2 thanh kèm 1 thanh lẻ cần 3 khe nên thiếu 1 khe trên bo 2 khe. RAM DDR4 trên bo DDR5 bị chặn dù còn khe. Cả hai trường hợp đều giữ nguyên giỏ.

Đếm số thanh của từng bộ nhân với số bộ được chọn, rồi cộng các thanh lẻ. Hiển thị tổng dung lượng, số khe đã dùng và số khe còn trống khi đủ dữ liệu. Dưới ngưỡng đề xuất 16 GB, chỉ gợi ý nâng cấp. Không chặn lưu hoặc thêm vào giỏ chỉ vì dung lượng thấp.

Nếu chưa có xung đột đã biết và thiếu chuẩn DDR, số khe hoặc số thanh, trả UNKNOWN. Nêu trường thiếu, cho lưu nháp nếu có SKU và chưa chuyển cả bộ vào giỏ. Nếu chỉ thiếu dung lượng, bỏ qua gợi ý nâng cấp.

Nguồn gồm PCB-HL-002, BR-PCB-001 và [BP-03](../03-flows/BP-03.md). Trong [đặc tả RAM](../../specs/PCB-002.md), A2 minh họa tiêu chí A, B1 và B2 minh họa tiêu chí B.

## FR-PCB-003 — Vỏ và đồ họa (P0)

Kiểm tra chuẩn vỏ máy và yêu cầu GPU rời nếu CPU không có iGPU.

- **FR-PCB-003-A** — Vỏ hỗ trợ chuẩn bo, CPU có iGPU thì không bắt buộc thêm GPU rời theo quy tắc demo.
- **FR-PCB-003-B** — Vỏ sai chuẩn hoặc CPU không có iGPU và thiếu GPU rời thì chỉ rõ từng lỗi cần sửa.

Nguồn gồm PCB-HL-003, BR-PCB-002 và BP-03.

## FR-PCB-004 — Nguồn điện (P0)

So sánh công suất nguồn với TDP ước tính cộng 100 W. Báo thiếu dữ liệu nếu chưa xác định được.

- **FR-PCB-004-A** — Tổng TDP đã biết 350 W cho ngưỡng demo 450 W. Nguồn 450 W đạt riêng phép kiểm tra này.
- **FR-PCB-004-B** — Nguồn 449 W báo thiếu. Nếu TDP chưa biết, báo thiếu dữ liệu và chặn mua, không tự coi là 0 W.

Nguồn gồm PCB-HL-004, BR-PCB-003 và BP-03.

## FR-PCB-005 — Bản nháp (P0)

Tính tổng giá theo SKU và số lượng. Lưu, mở lại bản nháp của đúng tài khoản.

- **FR-PCB-005-A** — Chủ cấu hình mở lại đúng SKU và lượng đã lưu. Ví dụ 2 đơn vị giá 500.000 đ đóng góp 1.000.000 đ.
- **FR-PCB-005-B** — Tài khoản khác không mở được bản riêng. Bản nháp thiếu thông số không thể chuyển thẳng thành đơn.

Nguồn gồm PCB-HL-005, BR-PCB-004 và BP-03, BP-11.

## FR-PCB-006 — Chuyển cả bộ (P0)

Kiểm tra đủ sáu nhóm cơ bản, GPU khi cần và tồn kho trước khi thêm cả bộ vào giỏ.

- **FR-PCB-006-A** — Đủ sáu nhóm, GPU nếu cần, đủ tồn và các kiểm tra đạt thì giỏ tăng đúng lượng từng SKU và tổng giá.
- **FR-PCB-006-B** — Chỉ một dòng chưa ánh xạ, bị ẩn hoặc thiếu tồn thì giữ nguyên toàn bộ giỏ ban đầu và chỉ rõ dòng lỗi.

Nguồn gồm PCB-HL-006, BR-PCB-004 và BP-03, BP-11.

## FR-PCB-007 — Lịch sử (P1)

Liệt kê lịch sử cấu hình đã lưu theo thời gian và mở lại từng bản.

- **FR-PCB-007-A** — Hai bản lưu khác thời điểm có thể phân biệt theo thời gian và mở riêng đúng linh kiện.
- **FR-PCB-007-B** — Lịch sử của B không lẫn bản riêng của A. Bản cũ vẫn phải kiểm tra lại trước khi mua.

Nguồn gồm PCB-HL-007, BR-PCB-004 và BP-03.

## Quy tắc gốc

- **BR-PCB-001** — CPU và bo mạch phải cùng socket. Loại RAM phải phù hợp và số thanh không vượt số khe thực tế.
- **BR-PCB-002** — Vỏ phải hỗ trợ chuẩn bo mạch. Nếu không có iGPU thì cấu hình cần GPU rời.
- **BR-PCB-003** — Ước tính nguồn dùng tổng TDP đã biết cộng dự phòng 100 W. Quy tắc này chỉ phục vụ bộ dữ liệu demo.
- **BR-PCB-004** — Chỉ chuyển cấu hình đủ linh kiện và đủ thông số bắt buộc sang giỏ. Nếu một dòng lỗi, giữ nguyên giỏ cũ.

Xem [quyết định còn mở](../../DECISIONS.md) trước khi chốt chi tiết phụ thuộc. Chưa có kết quả chạy ứng dụng.
