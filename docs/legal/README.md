# docs/legal

Trạng thái (02/01/2027): **tác giả đã đọc và duyệt câu chữ, kể cả các câu sửa cho #26 (duyệt 26/12/2026), cho #32, #35, #56 và #67 (duyệt 27/12/2026), cho #57 (duyệt 28/12/2026), cho #37 và #38 (duyệt 30/12/2026); trang web đã dựng, chưa đưa lên mạng.** Các câu sửa cho #84 (sao của bể hằng ngày, 02/01/2027) chờ tác giả duyệt. Còn các điểm cần hỏi luật sư bên dưới, xử lý trước khi phát hành app. Tài liệu này không thay cho tư vấn pháp lý.

File này dành cho người làm dự án. Không đăng nó lên web; `website/` chỉ lấy bốn file dưới đây.

| File | Nội dung |
|---|---|
| `privacy/en.md`, `privacy/vi.md` | Chính sách riêng tư |
| `terms/en.md`, `terms/vi.md` | Điều khoản sử dụng |

Bản tiếng Anh là bản gốc. Sửa một bản thì sửa bản kia trong cùng thay đổi, đổi ngày ở đầu trang, rồi chạy `node website/tools/build.mjs` và commit file sinh ra.

Bốn file mô tả **đích của Phase 1**: app có AdMob (#26), mua Pro (#27) và Firebase Analytics (#28). Cả ba đã có trong mã: app hỏi App Store hoặc Google Play về giá và quyền sở hữu Pro (#27), quảng cáo AdMob cùng form đồng ý của UMP (#26), và số liệu sử dụng (#28). Từ Phase 2, bể hằng ngày (#32) đã có trong chính sách, và thử thách (#67) đã có trong chính sách lẫn điều khoản. Ảnh chia sẻ kết quả (#35), Tank Lab (#37) và kho bể đã qua (#38) đã có trong chính sách. Các tính năng sau đó tự cập nhật tài liệu khi vào mã.

## Địa chỉ

- Chính sách riêng tư: `https://pocketwatertoys.xocami.com/privacy/`
- Điều khoản sử dụng: `https://pocketwatertoys.xocami.com/terms/`

Thêm `?language=vi` để mở bản tiếng Việt. Ngày đang ghi là 02/01/2027 trong chính sách riêng tư và 27/12/2026 trong điều khoản; đưa lên mạng vào ngày khác thì sửa lại. Chỗ nào cần tác giả điền thì viết `[[OWNER: ...]]`: script build dừng khi còn chỗ trống như vậy.

## Điều tài liệu khẳng định và nơi bảo đảm nó đúng

Mỗi dòng là một câu trong chính sách hoặc điều khoản. Dòng nào sai thì sửa tài liệu, hoặc sửa mã và cấu hình.

| Khẳng định | Bảo đảm bởi |
|---|---|
| Dữ liệu lưu trên máy: cài đặt (gồm bể đã chỉnh trong Tank Lab), tiến độ (gồm số sao cao nhất của từng thử thách), kỷ lục, các ngày đã xong bể hằng ngày và số sao cao nhất trên bể của từng ngày, các ván dở, Pro (kèm lối vào trang Pro trong lúc một lần mua chờ duyệt), bộ đếm quảng cáo (mốc quảng cáo toàn màn hình gần nhất, số quảng cáo toàn màn hình và số lượt mượn trong ngày) | `docs/system-design.md` mục 5, `test/store_test.dart` |
| Dữ liệu có thể vào bản sao lưu của Google hoặc iCloud | App giữ cấu hình sao lưu mặc định (ghi chú từ #14) |
| Quảng cáo không cá nhân hóa, không xin ATT | ADR 0001. `adRequest()` trong `lib/services/phone_ads.dart` là nơi duy nhất tạo yêu cầu quảng cáo và luôn gắn `nonPersonalizedAds` (`test/ads_test.dart`). `Info.plist` không có `NSUserTrackingUsageDescription` |
| Không dùng mã định danh quảng cáo trên Android | Manifest gỡ quyền `AD_ID` và ba quyền `ACCESS_ADSERVICES_*`; manifest đã gộp của bản release không còn bốn quyền này (đọc 26/12/2026) |
| Không gửi mã định danh quảng cáo, IDFV hay tín hiệu cá nhân hóa qua analytics | Cờ trong `AndroidManifest.xml` và `Info.plist`, và `setConsent` luôn từ chối ba mục quảng cáo (`lib/services/phone_analytics.dart`, `docs/system-design.md` mục 7) |
| Ở EEA, Anh, Thụy Sĩ: form hiện lần đầu về kệ, trước khi gọi quảng cáo; số liệu chỉ gửi khi đồng ý; mở lại form từ Cài đặt | `Ads` chỉ khởi động SDK quảng cáo sau khi UMP cho phép (`docs/system-design.md` mục 6.2, `test/ads_test.dart`); đã thử với vùng EEA giả trên iOS Simulator (26/12/2026). Phần số liệu: `test/ads_test.dart`, `test/analytics_test.dart`, và log Firebase trên iOS Simulator và emulator Android với vùng EEA giả (26/12/2026); tác giả bật consent mode cho cả quảng cáo và analytics trong AdMob (#25) |
| Có công tắc số liệu sử dụng; tắt thì ngừng gửi, xóa dữ liệu trên máy, đổi ID | `test/analytics_test.dart`, `test/app_test.dart`; log trên hai máy ảo cho thấy tắt thu thập và `reset` (26/12/2026) |
| Dữ liệu gắn ID giữ 2 tháng | Tác giả đặt thời hạn giữ 2 tháng trong Firebase (#25) |
| Không bán, không chia sẻ dữ liệu; bật restricted data processing | `adRequest()` gửi `rdp=1` trong mọi yêu cầu quảng cáo (`test/ads_test.dart`), và mã native ghi khóa `gad_rdp` lúc mở app; `docs/system-design.md` mục 6.2 |
| Google xử lý số liệu theo điều khoản xử lý dữ liệu | Tác giả chấp nhận điều khoản xử lý dữ liệu của Google khi tạo dự án Firebase (#25) |
| Các sự kiện trong trò chơi: đủ bảy sự kiện của bảng; ở thử thách, sự kiện của ván có thêm thử thách nào và mấy sao; ở bể hằng ngày và bể đã qua có thêm mấy sao | `docs/system-design.md` mục 7, `test/app_test.dart`, `test/analytics_test.dart` |
| Dùng internet, trạng thái mạng, thanh toán của Google Play và rung; trên Android thành phần quảng cáo khai thêm quyền giữ máy thức và chạy foreground service | Manifest đã gộp của bản release, đọc ngày 26/12/2026 sau #26: `VIBRATE` (gói `vibration`), `com.android.vending.BILLING` (thư viện Play Billing), `INTERNET` và `ACCESS_NETWORK_STATE`, cùng `WAKE_LOCK` và `FOREGROUND_SERVICE` đi theo SDK quảng cáo (`play-services-measurement-sdk-api` 20.1.2 và `androidx.work:work-runtime` 2.7.0). Sau #28 thêm `com.google.android.finsky.permission.BIND_GET_INSTALL_REFERRER_SERVICE` của Firebase Analytics (đọc từ APK release, 26/12/2026). Ngoài ra chỉ có quyền nội bộ `DYNAMIC_RECEIVER_NOT_EXPORTED_PERMISSION` của `androidx.core`. Không có quyền vị trí |
| Banner chỉ ở kệ; quảng cáo toàn màn hình chỉ khi rời một ván đã xong để về kệ hoặc về màn chọn thử thách; không có quảng cáo trong lúc chơi; mượn vỏ 24 giờ, có giới hạn mỗi ngày, lượt mượn mới thay lượt trước | `docs/system-design.md` mục 6.1, `test/ads_test.dart`, `test/app_test.dart` |
| Ảnh kết quả chỉ có món, thời gian, số lần bơm, nhãn kỷ lục mới; ở bể hằng ngày thêm ngày của bể và chuỗi ngày; ở bể đã qua chỉ thêm ngày của bể; ở thử thách thêm số bài, luật và sao; ở Tank Lab thêm tên Tank Lab; chỉ tới nơi người chơi chọn; bản sao nằm trong file tạm | `lib/app/share.dart`, `test/share_test.dart`. `share_plus` ghi file vào thư mục tạm của app (đọc mã nguồn 13.3.1, 27/12/2026) |
| Trên iOS app chỉ thêm được ảnh vào thư viện, không xem được | `Info.plist` có `NSPhotoLibraryAddUsageDescription` và không có `NSPhotoLibraryUsageDescription` |
| Pro mua một lần, không chuyển giữa Android và iOS, hoàn tiền thì tắt | `docs/system-design.md` mục 6.3, `test/purchases_test.dart`. Trên Android, câu "hoàn tiền thì Pro tắt" chỉ đúng khi lệnh hoàn tiền kèm thu hồi quyền; hoàn tiền mà không thu hồi thì Pro vẫn bật, có lợi cho người mua. Chưa chạy với cửa hàng thật (#29) |
| Pro mở những gì trang Pro trong app mô tả | Trang Pro chỉ ghi quyền lợi đã có trong app (`docs/design-system.md` mục 9.11), gồm Tank Lab (#37) và kho bể đã qua (#38) |
| Tên các mục trong Cài đặt ("số liệu sử dụng", "Khôi phục mua", "Lựa chọn quyền riêng tư") | "Khôi phục mua" / "Restore purchases" khớp khóa `restorePurchases` trong `.arb` (25/12/2026). "Lựa chọn quyền riêng tư" / "Privacy choices" khớp khóa `settingPrivacy` (26/12/2026). "Số liệu sử dụng" / "Usage statistics" khớp khóa `settingStatistics` (26/12/2026) |

## Cần hỏi luật sư

1. **Việt Nam.** Số liệu sử dụng bật mặc định ở nơi không có form. Điều 9 Luật Bảo vệ dữ liệu cá nhân (91/2025/QH15) đòi sự đồng ý tự nguyện, kiểm chứng được, và im lặng không phải là đồng ý. Lối thoát nếu cần: đặt form UMP hiện ở mọi nước.
2. **Tuổi tự đồng ý.** App không hỏi tuổi. Tuổi tự đồng ý theo GDPR là 13 đến 16 tùy nước; tài liệu chỉ yêu cầu cha mẹ đồng ý thay.
3. **Đại diện tại EU.** GDPR Điều 27 có thể đòi nhà phát triển ngoài EU chỉ định đại diện tại EU. Chưa kiểm.
4. **Căn cứ pháp lý.** Chính sách ghi "lợi ích chính đáng" cho quảng cáo và số liệu ở nơi không đòi sự đồng ý.
5. **Giới hạn trách nhiệm và tòa án Việt Nam** trong điều khoản, với người tiêu dùng ở nước khác.
6. **Tuổi và quảng cáo.** Người dùng gồm cả nhóm 13–17 tuổi. Yêu cầu quảng cáo hiện để `ageRestrictedTreatment` là `unspecified`, với `maxAdContentRating` là `T` (#26). Có nên gắn `teen` cho mọi yêu cầu hay không.

## Chưa có nguồn xác nhận

- Gỡ `AD_ID` làm doanh thu quảng cáo Android giảm bao nhiêu.
- Câu trả lời đúng cho mục "Advertising ID" trên Play Console khi đã gỡ quyền nhưng vẫn có SDK AdMob (việc của #47).
- Trạng thái mặc định của hai ô consent mode trong AdMob.
- SDK AdMob trên iOS thu mã định danh nào khi không có IDFA. Chính sách ghi chung là "mã định danh của máy không phải mã định danh quảng cáo".
- Bản ghi đơn hàng mà Play Console và App Store Connect cho nhà phát triển thấy gồm những trường nào.
- SDK quảng cáo trên Android dùng hai quyền `WAKE_LOCK` và `FOREGROUND_SERVICE` vào việc gì cụ thể. Chính sách ghi chung là "việc chạy nền của chính nó".
- Thành phần `datatransport` của Google, đi kèm thư viện Play Billing, gửi những gì và khi nào. Chính sách ghi chung là "dữ liệu chẩn đoán về hoạt động của chính nó".
