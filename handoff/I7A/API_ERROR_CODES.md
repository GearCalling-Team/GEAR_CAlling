# Lỗi đề xuất cho đợt một

Bảng cần hai bên duyệt. Với lỗi GraphQL đọc extensions.code. UserError trong payload mutation thuộc phạm vi sau. Không trả SQL, stack hoặc bí mật cho client.

| Trường hợp | Kết quả đề xuất | FE |
|---|---|---|
| me khi không có phiên | me = null | Hiện nút đăng nhập |
| Phiên thu hồi hoặc đọc giỏ khi chưa đăng nhập | UNAUTHENTICATED | Xóa cache riêng và mời đăng nhập |
| Chưa tạo giỏ | myCart = null | Hiển thị giỏ trống, không ghi dữ liệu |
| SKU không công khai hoặc ID lạ | sku = null | Không hiển thị sản phẩm |
| SKU LIVE hết tồn | available = false | Khóa nút mua |
| Mất kết nối | Lỗi vận chuyển | Cho thử lại thao tác đọc |
| MOCK_DOCUMENT_MISMATCH | Chỉ có ở mock I7 | So khớp tài liệu và operationName |

Không dùng X-Mock-Mode trong Backend thật. Mã lỗi mock không thay thế quyết định API.
