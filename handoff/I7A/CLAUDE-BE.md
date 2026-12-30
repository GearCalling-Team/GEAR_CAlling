# Prompt cho thành viên Backend

[Đợt 1 đã giao](SPRINT-01.md). Đọc ca T01–T08. Triển khai 5 Query và kiểm thử qua GraphQL server cục bộ với repository giả. Giữ kết nối Dev43 ở HOLD.

Bạn phụ trách Backend GEAR CAlling. Đọc AGENTS.md, HANDOFF.md, docs/08-API/schema.graphql, handoff/API-I6I/Operations60.csv và Routes.csv. Kiểm tra nhánh, thư mục thực tế, phiên bản và công cụ test hiện có. Làm trên nhánh Backend riêng. Giữ API HOLD với Dev.

Đợt một chỉ triển khai các trường products, product, sku, me, myCart với lớp truy cập dữ liệu giả lập có thể thay thế. Bắt đầu bằng products. Không thay schema, quyền SQL hay frontend. Nếu thiếu nền tảng server, nêu lựa chọn tối thiểu và tách phần khởi tạo khỏi logic nghiệp vụ.

- Dùng tài liệu GraphQL trong contracts làm test đầu cuối qua server GraphQL của Backend. Không gọi máy chủ mock để giả báo resolver đã chạy.
- Shop dùng dữ liệu giả chỉ gồm GEAR LIVE ở đầu ra. Thử thêm DRAFT, HIDDEN và FOOD ở đầu vào. Lọc trước khi đếm. Kiểm tra phân trang 9/12, ID lạ, SKU hết tồn và không lộ giá vốn. Xem gear_read_lab.shop_live trong LAB.
- me và myCart lấy phiên từ context do Backend xác thực. Không tin accountId hoặc X-Mock-Mode từ client. Kiểm thử hai chủ khác nhau, phiên thu hồi, chưa có giỏ và giỏ rỗng. Đọc myCart hai lần không tạo giỏ. Đường SQL tham chiếu là me_read và my_cart_read, chưa kết nối Dev.
- Giữ Money và Version dạng chuỗi thập phân. Không suy diễn số tiền bằng float. Không để thông tin nhạy cảm đi vào log.
- Trả về danh sách tệp đã sửa, lệnh test, kết quả, giới hạn và đề xuất PR. Không tự merge. Ghi riêng kiểm thử resolver với dữ liệu giả và tích hợp SQL thật.
