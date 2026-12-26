# Nguồn ảnh và quyền dùng

Đọc ngày 26/12/2026. Ảnh gốc ở `art/`, tạo bằng [Asset House](https://assethouse.cloud) với model Nano Banana 3. `tool/make_images.dart` làm ra bản app đóng gói.

| Nguồn | Điều liên quan |
|---|---|
| [Giấy phép Asset House](https://assethouse.cloud/license/), không ghi ngày hiệu lực | Miễn phí cho dự án cá nhân và thương mại. Không nhận quyền sở hữu ảnh tạo ra. Không bảo đảm ảnh là độc quyền, có bản quyền được hay không vướng quyền người khác. Phải theo điều khoản của nhà cung cấp và model đã dùng. Không cần ghi công |
| [Điều khoản bổ sung Gemini API](https://aistudio.google.com/docs/terms), hiệu lực 23/03/2026 | Google không nhận quyền sở hữu nội dung tạo ra và có thể tạo nội dung giống hay tương tự cho người khác. Không cấm và cũng không nói rõ là cho phép dùng thương mại. Người dùng chịu trách nhiệm về việc dùng nội dung |

Giả định: ảnh tạo qua khóa API của Google AI Studio. Nếu tạo qua công cụ khác (ví dụ Antigravity) thì điều khoản khác, chưa đọc.

Rủi ro: ảnh không chắc độc quyền, nên icon có thể khó đăng ký nhãn hiệu (#45).

## Dung lượng bản release khi thêm ảnh

| Bản | Trước | Sau | Thêm |
|---|---|---|---|
| APK Android (`app-release.apk`, byte) | 60.248.225 | 60.862.764 | khoảng 0,6 MB |
| `Runner.app` iOS, chưa ký (KB) | 28.508 | 29.892 | khoảng 1,4 MB |
