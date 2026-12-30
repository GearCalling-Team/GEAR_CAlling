# GEAR CAlling · Đọc cấu hình PC · I6H


## API-PCB-013 · myBuilds

Thủ tục thử trong LAB là gear_pc_lab.my_builds(session, page, size). Truyền phiên từ ngữ cảnh đăng nhập. Quyền build.own và ID chủ lấy từ phiên. Mỗi cấu hình chiếm một dòng dù đã lưu nhiều phiên bản. Bản thử sắp ID giảm dần và trả ID, tên, số phiên bản mới nhất và tổng cấu hình của chủ. Kiểm tra 13 cấu hình, 14 phiên bản theo hai kích thước trang và đối chiếu vw_build_summary.

Còn thiếu owner, phân trang versions lồng nhau và tổng số khi trang yêu cầu trống. Chốt cách trả pageInfo trước khi viết resolver. Không suy ra tổng bằng 0 chỉ vì trang cuối không có dòng.

## API-SOC-058 · sharedBuild

Dịch vụ gốc gear_write.shared_build nhận token nhị phân 32 byte. Quy ước chuyển từ GraphQL String sang bytes cần thống nhất với shareBuild. Dùng tham số bind, giữ kín token. Chỉ đọc phiên bản được chia sẻ. I6H thử chia sẻ bản 1 sau khi bản 2 đã được lưu, ẩn một SKU rồi thu hồi liên kết.

| SQL | Trường API đề xuất | Việc cần chốt |
|---|---|---|
| sku_id | Dùng nội bộ | Không trả ID hoặc chủ cấu hình trong SharedBuildItem |
| code | label | Chọn mã SKU hoặc bổ sung tên hiển thị công khai |
| quantity | quantity | Số lượng của phiên bản đã chia sẻ |
| unit_price | indicativePrice | Giá hiện tại, cần quy ước Money và tiền tệ |
| Chưa có | SharedBuild.name | Bổ sung tên công khai an toàn hoặc dùng tên chung đã thống nhất |

Token sai, token bị thu hồi và bản chia sẻ hết dòng LIVE đều có thể trả cùng tập rỗng. Đề xuất trả null thống nhất cho đến khi có quyết định khác. Không dùng thông tin tài khoản để suy ra tên build.
