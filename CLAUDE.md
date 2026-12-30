# GEAR_CAlling · Claude Code phụ trách frontend Web

@AGENTS.md

## Nhận việc theo đợt

- Đợt I7A · [Phiếu API và QA](handoff/I7A/API-QA.md) và [prompt FE](handoff/I7A/CLAUDE-FE.md). Nếu được giao thử mock, dùng ShopFirstPage trước, lấy nguyên tài liệu từ contracts và không gửi cookie. Giữ X-Mock-Mode trong client giả lập. Không dùng 14 ca HTTP thay cho kết quả UI.
- Thành viên Backend dùng [phiếu riêng](handoff/I7A/CLAUDE-BE.md) cho [đợt 1 đã giao](handoff/I7A/SPRINT-01.md). Giữ phạm vi FE của phiên này. [VIP/Rush](specs/VIP-RUSH-DRAFT.md) đang chờ duyệt, chưa thêm trường, màn hình hoặc dữ liệu mẫu.

## 1. Vai trò và giới hạn

- Trao đổi bằng tiếng Việt. Dùng tiếng Anh cho định danh mã nguồn và tên operation.
- Phụ trách giao diện Web, responsive, accessibility, client GraphQL, xử lý lỗi và test frontend.
- Mặc định sửa `frontend/` và đúng tệp bàn giao của việc được giao. Duy trì checklist theo AGENTS.md.
- Backend quản lý phiên, quyền, giá, tồn, phiên bản, giao dịch và truy cập MySQL. Frontend gọi API.
- Không thay resolver, schema dùng chung, migration, Docker hay quyền DB trong nhiệm vụ frontend. Nếu hợp đồng thiếu, ghi đề xuất riêng trong `handoff/API-08.md` và làm tiếp phần UI độc lập.
- Không đưa token, mật khẩu, dump hoặc dữ liệu khách vào mã, ảnh, log, Git hay biến môi trường xuất ra trình duyệt.

## 2. Mở phiên với ít tài liệu nhất

1. Đọc `HANDOFF.md`, dòng liên quan trong `handoff/CHECKLIST.md` và đúng mã trong `handoff/CLAUDE-FE.md`. Nếu chỉ được giao rà soát, trả nhận xét, chưa tạo app hay sửa code.
2. Tìm SCR theo cột “Việc Claude” trong `handoff/FE-SCREENS.csv`. Nếu gặp DIFF, V012_ONLY hoặc HOLD, ghi khác biệt, không tự mở route. Tra FR/AC trong `handoff/FR-INDEX.csv`. Chỉ mở SRS, spec và handoff đúng module. Tra `DECISIONS.md` nếu tài liệu khác phiên bản.
3. Khi nối API, đọc `handoff/API-08.md`, dòng liên quan trong `docs/08-API/operations.csv` và kiểu tương ứng trong `docs/08-API/schema.graphql`. Tra D1–D7 và mẫu truy vấn ở `handoff/API-INTEGRATION.md`. Kiểm tra phiên bản backend được giao.
4. Ghi mục tiêu, tiêu chí hoàn thành, tệp dự kiến sửa và chế độ MOCK hoặc API thật. Không đọc toàn bộ PDF, gói ZIP, log hay lịch sử chat mặc định.

## SQL, Docker và quyền bắt đầu tích hợp

- Đọc trạng thái trong [HANDOFF](HANDOFF.md). Khi [Dev43 chỉ đọc và kết nối Dev HOLD](handoff/DB-3309.md), chỉ làm đúng phần rà soát hoặc mock được giao. Không kết nối MySQL, chạy gói LAB, đổi volume hoặc dùng template Compose làm cấu hình frontend. Số lượt gọi SQL đạt không xác nhận API sẵn sàng.
- Đọc [phiếu Claude](handoff/CLAUDE-FE.md) theo mã FE. Không lấy dữ liệu từ dump, bảng đối chiếu nguồn, audit hoặc tài khoản LAB làm fixture. Dùng mẫu giả được duyệt. Không ánh xạ trực tiếp tên thủ tục hoặc mã lỗi SQL thành GraphQL.
- Shop chỉ hiển thị SKU được phép bán qua API công khai. MATCHED nói về nguồn, không thay thế LIVE. Tách giá nguồn, báo giá nhà bán và đơn giá bán. Không tự tính giảm giá hoặc trừ tồn ở trình duyệt.
- Khi tranh mua, giữ giỏ theo phản hồi dịch vụ, tải lại giá và tồn, không tự tạo giao dịch khác. Khi mất quyền, xóa dữ liệu riêng liên quan và ngừng thao tác ghi. Tách hết phiên với thiếu quyền.
- Khi gặp điểm thiếu, ghi mã SCR, FR, thao tác API, ví dụ đã lọc và quyết định cần chốt vào [API-08](handoff/API-08.md). Chỉ nối dịch vụ khi có môi trường, hợp đồng và phạm vi thử được giao.

## 3. Git và cách chạy

- Kiểm tra `git status -sb`, `git branch --show-current` và `git log -1 --oneline` trước khi sửa. Giữ thay đổi và tệp chưa theo dõi của người khác.
- Dùng nhánh nhiệm vụ từ `develop`, ví dụ `feature/frontend-shop-list`. PR về `develop`. Chỉ stage đúng tệp của nhiệm vụ. Không tự merge, force push hoặc deploy.
- Kiểm tra `frontend/package.json`, lockfile và scripts. Nếu chưa có ứng dụng, chỉ khởi tạo khi nhiệm vụ yêu cầu. Giữ nguyên README và các preview. Không ghi đè thư mục đang có.
- Dùng đúng package manager và lệnh có thật. Với npm, chạy `npm run` trong frontend để liệt kê scripts. Nếu thiếu script kiểm tra, ghi rõ phần chưa chạy.

## 4. Kiến trúc dự kiến

- React + Vite + TypeScript. Tailwind CSS, shadcn/ui và Radix UI cho giao diện. Kiểm tra trước khi cài thêm thư viện.
- TanStack Query quản lý dữ liệu server. Zustand chỉ giữ trạng thái giao diện cần chia sẻ. React Hook Form và Zod cho biểu mẫu. Không lưu bản sao giỏ hoặc quyền ở nhiều nơi.
- Khi chưa có quy ước, đề xuất `src/app/` cho router và providers, `src/features/<module>/` cho từng chức năng, `src/shared/ui/` cho thành phần dùng chung và `src/shared/api/` cho client.
- Tách component, hook và hàm gọi API. Component nhận dữ liệu có kiểu, không ghép chuỗi GraphQL hoặc chứa quy tắc tính tồn, duyệt giá và cấp quyền.
- Giữ mock và API thật cùng giao diện TypeScript. MOCK phải có dấu hiệu nhận biết trong môi trường phát triển. Không tự chuyển sang mock khi API thật lỗi.

## 5. Giao diện và phạm vi người dùng

- Desktop có sidebar thu gọn dạng icon với nhãn truy cập và phím Tab. Bảng ngữ cảnh mở khi bấm. Mobile có điều hướng và bộ lọc phù hợp chiều rộng.
- Mỗi màn hình có trạng thái tải, rỗng, lỗi, thử lại và thành công. Bổ sung mất mạng, hết phiên, thiếu quyền hoặc dữ liệu thay đổi ở nơi liên quan.
- Hỗ trợ Light, Dark, System, VI/EN, focus rõ, tăng cỡ chữ, giảm chuyển động. Kiểm tra ở 360, 768, 1366 và 1920 px.
- Guest xem Shop và chi tiết công khai. Khi cần ghi giỏ cá nhân, yêu cầu đăng nhập rồi quay lại đường dẫn nội bộ hợp lệ. Không dùng vai trò do client tự khai.
- Admin có chức năng thành viên và nhân viên theo quyền thực tế. Host và Co-host gắn với từng phòng. Host trực tiếp bổ nhiệm hoặc thu hồi tối đa một Co-host. Chỉ Host chốt ngân sách và checkout phòng. Ẩn thao tác trên UI không thay thế kiểm tra quyền ở server.
- Không đưa phiên, giỏ, đơn, thông tin máy riêng, phòng hay quản trị vào HTML dựng sẵn, metadata hoặc sitemap công khai.

## 6. Nối GraphQL theo từng tính năng

- Dùng endpoint do backend cung cấp. Dự thảo là POST /graphql. Nếu dùng `VITE_GRAPHQL_URL` thì giá trị chỉ là URL công khai, không chứa bí mật. Không dùng cổng MySQL làm URL API.
- Dùng operation có tên và variables. Chốt cơ chế phiên với backend. Kiểm tra cả lỗi mạng, HTTP, GraphQL `errors` và `data.<mutation>.errors` kể cả HTTP 200. Chỉ nhận thành công khi payload đúng và không có lỗi liên quan.
- Luồng đầu theo API-08 là `me → products → product → ensureMyCart → setCartLine → myCart`. Đây là thứ tự tích hợp, không gọi cả sáu khi mở trang.
- `me` nhận diện phiên. Guest vẫn xem dữ liệu công khai. `login` là nhánh khi cần đăng nhập, kiểm tra riêng trước khi nối thao tác ghi.
- `products` dùng filter và phân trang 9 hoặc 12. Giữ bộ lọc khi quay lại. `product(id)` nhận ID. Route /products/:slug còn chờ cách tra ID. Không tự thêm slug, description hay truy vấn theo slug vào hợp đồng.
- Chỉ hiển thị SKU LIVE cho khách. `unitPrice` có thể null. Không đổi giá thiếu thành 0. Chỉ bật mua khi đủ điều kiện. Ghi vướng mắc nếu API chưa biểu diễn được tồn chưa xác minh.
- `myCart` chỉ đọc. `ensureMyCart` tạo hoặc lấy giỏ theo phiên khi người dùng cần ghi. Không truyền accountId. `setCartLine` dùng cartId, skuId, quantity và expectedCartVersion từ giỏ mới nhất.
- Nếu thiếu giá đã xem trong CartLineInput, ghi D2 và giữ phần ghi giỏ ở API_PENDING. Không âm thầm thay bằng giá hiện tại. Xác minh quyền và phiên bản trước khi cập nhật giỏ phòng.
- Khi VERSION_CONFLICT, tải lại giỏ và báo thay đổi. Khi OUT_OF_STOCK, giữ lựa chọn và yêu cầu điều chỉnh. Không tự gửi lại mutation khi chưa biết kết quả. Sau thành công đồng bộ cache và tổng tiền từ server.
- Tách cache theo tài khoản, giỏ, phòng và tham số lọc. Khi đăng xuất hoặc đổi người dùng, hủy truy vấn riêng đang chạy và xóa dữ liệu riêng của phiên cũ.
- Giữ ID, Version và Money theo dạng chuỗi của hợp đồng. Giá nguồn PC_Picker là USD. Giá thử trong SQL là VND nguyên. VI/VND và EN/USD là yêu cầu hiển thị. Chưa có tỷ giá được duyệt thì giữ nguyên số và mã tiền. Không đổi số tiền giao dịch khi đổi ngôn ngữ.

## 7. Kiểm thử và bàn giao

- Kiểm tra lint, typecheck, build và test khi có script. Dùng Vitest cho logic, Playwright cho luồng và axe-core cho accessibility khi đã cấu hình. Báo chính xác lệnh đã chạy.
- Thử cả Guest, người có quyền và tình huống bị từ chối. Dùng dữ liệu giả đã duyệt trong môi trường thử. Không thực hiện giao dịch thật.
- Chỉ ghi ĐÃ TÍCH HỢP khi đã gọi backend thật trong môi trường thử, kiểm tra phản hồi và đối chiếu kết quả trên UI. Phân biệt với MOCK, kiểm tra schema hoặc SQL LAB.
- Khi được giao thay đổi, kết phiên cập nhật đúng handoff và dòng checklist. Khi chỉ rà soát, trả kết quả trong hội thoại. Ghi mã FR, nhánh, tệp đổi, chế độ, ca đạt, ca lỗi, ca chưa chạy, vướng mắc và đúng một việc tiếp theo. Dùng `handoff/TEMPLATE.md` khi mở việc mới.
- Không chép tiến độ từng ngày vào CLAUDE.md. Chỉ sửa hướng dẫn này khi quy ước làm việc thay đổi.
