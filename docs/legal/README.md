# docs/legal

Trạng thái (25/12/2026): **tác giả đã đọc và duyệt câu chữ; trang web đã dựng, chưa đưa lên mạng.** Còn các điểm cần hỏi luật sư bên dưới, xử lý trước khi phát hành app. Tài liệu này không thay cho tư vấn pháp lý.

File này dành cho người làm dự án. Không đăng nó lên web; `website/` chỉ lấy bốn file dưới đây.

| File | Nội dung |
|---|---|
| `privacy/en.md`, `privacy/vi.md` | Chính sách riêng tư |
| `terms/en.md`, `terms/vi.md` | Điều khoản sử dụng |

Bản tiếng Anh là bản gốc. Sửa một bản thì sửa bản kia trong cùng thay đổi, đổi ngày ở đầu trang, rồi chạy `node website/tools/build.mjs` và commit file sinh ra.

Bốn file mô tả **đích của Phase 1**: app có AdMob (#26), mua Pro (#27) và Firebase Analytics (#28). Trong mã mới có phần mua Pro: app hỏi App Store hoặc Google Play về giá và quyền sở hữu Pro. Quảng cáo và số liệu chưa vào mã. Ảnh chia sẻ (#35) và các tính năng sau đó tự cập nhật tài liệu khi vào mã.

## Địa chỉ

- Chính sách riêng tư: `https://pocketwatertoys.xocami.com/privacy/`
- Điều khoản sử dụng: `https://pocketwatertoys.xocami.com/terms/`

Thêm `?language=vi` để mở bản tiếng Việt. Ngày đang ghi trong bốn file là 25/12/2026; đưa lên mạng vào ngày khác thì sửa lại. Chỗ nào cần tác giả điền thì viết `[[OWNER: ...]]`: script build dừng khi còn chỗ trống như vậy.

## Điều tài liệu khẳng định và nơi bảo đảm nó đúng

Mỗi dòng là một câu trong chính sách hoặc điều khoản. Dòng nào sai thì sửa tài liệu, hoặc sửa mã và cấu hình.

| Khẳng định | Bảo đảm bởi |
|---|---|
| Dữ liệu lưu trên máy: cài đặt, tiến độ, kỷ lục, ván dở, Pro, bộ đếm quảng cáo | `docs/system-design.md` mục 5 |
| Dữ liệu có thể vào bản sao lưu của Google hoặc iCloud | App giữ cấu hình sao lưu mặc định (ghi chú từ #14) |
| Quảng cáo không cá nhân hóa, không xin ATT | ADR 0001, #26 |
| Không dùng mã định danh quảng cáo trên Android | #26 gỡ quyền `AD_ID` khỏi manifest |
| Không gửi mã định danh quảng cáo, IDFV hay tín hiệu cá nhân hóa qua analytics | #28, `docs/system-design.md` mục 7 |
| Ở EEA, Anh, Thụy Sĩ: form hiện trước khi gọi quảng cáo; số liệu chỉ gửi khi đồng ý | #26, #28; tác giả bật consent mode cho cả quảng cáo và analytics trong AdMob (#25) |
| Có công tắc số liệu sử dụng; tắt thì ngừng gửi, xóa dữ liệu trên máy, đổi ID | #28 |
| Dữ liệu gắn ID giữ 2 tháng | Tác giả đặt thời hạn giữ 2 tháng trong Firebase (#25) |
| Không bán, không chia sẻ dữ liệu; bật restricted data processing | #26 gửi `rdp=1` trong mọi yêu cầu quảng cáo, `docs/system-design.md` mục 6.2 |
| Google xử lý số liệu theo điều khoản xử lý dữ liệu | Tác giả chấp nhận điều khoản xử lý dữ liệu của Google khi tạo dự án Firebase (#25) |
| Các sự kiện trong trò chơi: năm trong sáu sự kiện của bảng; `daily_done` vào chính sách khi Phase 2 gọi nó (#32) | `docs/system-design.md` mục 7 |
| Chỉ dùng internet, trạng thái mạng, thanh toán của Google Play và rung | Manifest đã gộp của bản release, đọc ngày 25/12/2026 sau #27: `VIBRATE` (gói `vibration`), `com.android.vending.BILLING` (thư viện Play Billing 9.1.0), `INTERNET` và `ACCESS_NETWORK_STATE` (`datatransport` 3.1.8, đi kèm Play Billing). Ngoài ra chỉ có quyền nội bộ `DYNAMIC_RECEIVER_NOT_EXPORTED_PERMISSION` của `androidx.core`. Không có quyền vị trí. Kiểm lại sau #26 và #28 |
| Quảng cáo chỉ ở kệ và màn kết quả; mượn vỏ 24 giờ, có giới hạn mỗi ngày | `docs/system-design.md` mục 6.1 |
| Pro mua một lần, không chuyển giữa Android và iOS, hoàn tiền thì tắt | `docs/system-design.md` mục 6.3, `test/purchases_test.dart`. Trên Android, câu "hoàn tiền thì Pro tắt" chỉ đúng khi lệnh hoàn tiền kèm thu hồi quyền; hoàn tiền mà không thu hồi thì Pro vẫn bật, có lợi cho người mua. Chưa chạy với cửa hàng thật (#29) |
| Pro mở những gì trang Pro trong app mô tả | Trang Pro chỉ ghi quyền lợi đã có trong app (`docs/design-system.md` mục 9.11); #37 và #38 tự thêm dòng của mình |
| Tên các mục trong Cài đặt ("số liệu sử dụng", "Khôi phục mua") | "Khôi phục mua" / "Restore purchases" khớp khóa `restorePurchases` trong `.arb` (25/12/2026). "số liệu sử dụng" đối chiếu khi #28 thêm chuỗi |

## Cần hỏi luật sư

1. **Việt Nam.** Số liệu sử dụng bật mặc định ở nơi không có form. Điều 9 Luật Bảo vệ dữ liệu cá nhân (91/2025/QH15) đòi sự đồng ý tự nguyện, kiểm chứng được, và im lặng không phải là đồng ý. Lối thoát nếu cần: đặt form UMP hiện ở mọi nước.
2. **Tuổi tự đồng ý.** App không hỏi tuổi. Tuổi tự đồng ý theo GDPR là 13 đến 16 tùy nước; tài liệu chỉ yêu cầu cha mẹ đồng ý thay.
3. **Đại diện tại EU.** GDPR Điều 27 có thể đòi nhà phát triển ngoài EU chỉ định đại diện tại EU. Chưa kiểm.
4. **Căn cứ pháp lý.** Chính sách ghi "lợi ích chính đáng" cho quảng cáo và số liệu ở nơi không đòi sự đồng ý.
5. **Giới hạn trách nhiệm và tòa án Việt Nam** trong điều khoản, với người tiêu dùng ở nước khác.

## Chưa có nguồn xác nhận

- Gỡ `AD_ID` làm doanh thu quảng cáo Android giảm bao nhiêu.
- Câu trả lời đúng cho mục "Advertising ID" trên Play Console khi đã gỡ quyền nhưng vẫn có SDK AdMob (việc của #47).
- Cách đọc `UMP_consentModeValues` từ Flutter trên từng nền tảng. Google chỉ có mẫu Kotlin và Swift.
- Trạng thái mặc định của hai ô consent mode trong AdMob.
- SDK AdMob trên iOS thu mã định danh nào khi không có IDFA. Chính sách ghi chung là "mã định danh của máy không phải mã định danh quảng cáo".
- Bản ghi đơn hàng mà Play Console và App Store Connect cho nhà phát triển thấy gồm những trường nào.
- Thành phần `datatransport` của Google, đi kèm thư viện Play Billing, gửi những gì và khi nào. Chính sách ghi chung là "dữ liệu chẩn đoán về hoạt động của chính nó".
