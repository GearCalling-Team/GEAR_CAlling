# Lộ trình SQL · Workbench và Docker Desktop

> 2026-12-29 | [I5C SQL LAB and API review](../../handoff/DB-I5C.md) | 43 core tables, 81 procedures in LAB. Dev43 remains at 64 procedures as of H6. API HOLD.


[12 nhóm và thứ tự chuyển Dev 3309](../../handoff/DB-3309.md) · Ưu tiên SQL và Docker trước API.

**28/12/2026** · [Dev43 đã chuyển và thử phục hồi](reviews/17.12H_DEV43.md). Tiếp theo đối chiếu SQL, Workbench, EER và Compose. API HOLD. Các mục dưới lưu kế hoạch cũ.

## 17.8.2 · Danh mục và PC Builder

Bắt đầu bằng CPU, bo mạch chủ và RAM trong [SHOP-03](../../handoff/SHOP-03.md). Đối chiếu [FR-PCB-001 và FR-PCB-002](../../docs/04-srs/PCB.md). Với mỗi nhóm, ghi mã, nhóm cha, điều kiện vào Builder, khóa JSON, kiểu, đơn vị, nguồn, trường bắt buộc và cách xử lý khi thiếu. Rà các khóa hiện có `tdp_w`, `wattage_w`, `has_igpu` và các slug `cpu`, `gpu`, `psu` của `vw_build_summary`.

Phạm vi hiện tại là nhóm 01–11, hoãn 12. Điều kiện để chốt từ điển là cùng một SKU cho cùng kết luận tại Catalog, Builder và checkout. Kiểm tra socket, DDR, số thanh vật lý theo từng kit và số khe. Thiếu thông số bắt buộc trả UNKNOWN, cho lưu nháp và chặn mua cả bộ. Chỉ viết SP02 sau khi duyệt từ điển.

## 17.8.3 · Kho và API

Sau [17.8.3A](reviews/17.8.3A_LAB.md), B–D đã thử phục hồi và giới hạn hoàn. 17.9.4N đã thử nhập lần đầu đối với GEAR và FOOD. Bảng sau giữ các khoảng trống của **Dev 42 bảng** để đối chiếu với bản thử khi rà hợp đồng API.

Đối chiếu [FR-OPS-005](../../handoff/OPS-005.md) với quyền hiệu lực, chứng từ, khóa yêu cầu và phiên bản. Quyền mặc định trong [SQL mẫu](../design/02_permissions.sql) chưa đủ để suy ra quyền của từng tài khoản. So sánh kết quả nhập cùng chứng từ hai lần, hoàn từng phần và thay đổi quyền giữa hai yêu cầu.

| Phần cần quyết định | Khoảng trống hiện tại | Điều kiện trước khi viết SQL phụ thuộc |
|---|---|---|
| CAT-02 và PCB | categories có id, slug, name. Chưa có cấu trúc nhóm cha và từ điển 12 nhóm linh kiện đã chốt. | Duyệt mã nhóm, cách phân cấp, quy tắc tham gia Builder, tên trường JSON, kiểu, đơn vị và trường bắt buộc. Không suy chuẩn từ tên hoặc tag. |
| Nhập và điều chỉnh tồn | stock_moves.kind mới có RECEIPT, SALE, RETURN. Thiếu chứng từ bền vững và khóa chống ghi trùng riêng cho kho. | Chốt mã dòng chứng từ, khóa yêu cầu, quy tắc gửi lại, điều chỉnh tăng/giảm và hoàn từng phần. |
| Phân quyền kho | Staff cần quyền cụ thể còn hiệu lực. Giá bán không thay thế giá vốn. | Đối chiếu inventory.receive, adjust, return, history, read và cost.read theo hợp đồng API. Chỉ Admin quản lý cấp quyền. |
| Chốt đơn | Có inventory.version và checkout_attempts. | Kiểm thử tranh chấp SKU cuối, rollback toàn bộ khi một dòng lỗi và gửi lại không tạo giao dịch kép. |

## 17.9 · Tám đề xuất ban đầu và bảy trigger thử nghiệm

Dev giữ 0 trigger. Bản LAB 43 bảng kiểm tra 7/7 trường hợp bị chặn tại 17.9.3. Bảng dưới là đề xuất ban đầu, chưa ánh xạ một đối một sang bảy trigger thực tế. Chưa duyệt triển khai trên Dev.

| Đề xuất | Khuyến nghị khi rà thiết kế | Ca kiểm tra cần có |
|---|---|---|
| TRG01–03 · build_items | Chưa cần cập nhật tổng bằng Trigger vì vw_build_summary đã tổng hợp theo version_id. Chỉ giữ nếu có thêm yêu cầu lưu tổng hoặc bảo vệ lịch sử. | Sửa giỏ nháp không làm thay đổi phiên bản cũ. |
| TRG04 · skus | Ưu tiên xem xét BEFORE UPDATE bảo vệ mã SKU bất biến. Đối chiếu quyền cập nhật cột và quy tắc chữ hoa, chữ thường. | Từ chối đổi mã, cho phép thay giá hợp lệ mà không đổi mã. |
| TRG05–08 · stock_moves và audit_events | Bản kiểm tra 17.6.3 tái lập SELECT và INSERT cho gear_dev trên hai bảng này. Cần xác định tài khoản nào khác được sửa hoặc xóa trước khi thêm Trigger. | Kiểm tra từ chối cập nhật hoặc xóa bằng tài khoản ứng dụng. Tách lỗi quyền khỏi lỗi Trigger. |

## Thứ tự dự kiến cho thủ tục và hàm

Danh sách SP/FN là kế hoạch theo mã thiết kế. 16 thủ tục dịch vụ ở O gồm cả thủ tục hỗ trợ. Cần đối chiếu chức năng và ca thử trước khi đánh dấu từng mã hoàn thành.

| Ưu tiên | Đối tượng | Bài kiểm tra đầu tiên |
|---|---|---|
| P0 | SP02 sp_validate_build_data | Nhận version_id, trả lỗi/cảnh báo và trường thiếu. Kit 2 thanh cộng 1 thanh lẻ dùng 3/4 khe, còn 1. Bo 2 khe hoặc sai DDR phải chặn. Thiếu DDR trả UNKNOWN, cho lưu nháp và chặn mua cả bộ. |
| P0 | SP03 sp_get_build_details | Chủ xem được phiên bản của mình. Người ngoài không có quyền bị từ chối. |
| P0 | SP04–SP05 | Một Host, tối đa một Co-host khác Host. Xem trước lời mời DIRECT hết hạn, chạy lặp không đổi thêm. |
| P0 | SP06–SP07 | Đơn 90.000 + phí 10.000 − giảm 5.000 = 95.000 đồng. Tồn 10 trừ 2 còn 8. Báo lệch, không tự sửa tồn. |
| P1 | SP08–SP10 | Xếp hạng phòng, báo cáo bán hàng, thống kê sản phẩm. Đối chiếu bằng kết quả tính tay. |
| P2–P4 | FN01–FN09, SP11–SP12 | Theo ưu tiên từng đối tượng trong DB_Objects.csv. Nếu SP02 phụ thuộc FN04–FN05, chốt thứ tự tạo hàm trước khi đóng gói. |

**Trước khi tạo hoặc nhập dữ liệu mẫu**, trình danh sách nhóm, số lượng, tình huống và kết quả kỳ vọng để duyệt. Sau khi duyệt, thử trên bản sao trước. Với V01, sản phẩm có 2 SKU LIVE và 1 HIDDEN chỉ hiện 2 dòng. Với V02, phân biệt thiếu bản ghi tồn và tồn bằng 0. Ghi kết quả thực tế riêng cho từng View và thủ tục.

## Kiểm thử trước khi thay đổi Dev

- So DDL tạo mới với bản đang chạy. Kiểm tra riêng migration trên bản sao, bao gồm quyền và đường khôi phục. Giữ riêng PC_Picker.
- Dùng container thử có volume mới và UUID khác Dev. Sao lưu có routine, xác minh SHA-256, đối chiếu định nghĩa view, thủ tục, quyền, số dòng và tham chiếu mồ côi sau phục hồi.
- Khi số đối tượng thay đổi, phiên bản hóa bộ kiểm tra, giữ `GEAR_42V18` để đối chiếu lịch sử. Không dùng số dòng nền cũ làm tiêu chí cho dữ liệu nghiệp vụ mới.
