# Chỉ dùng quảng cáo không cá nhân hóa

Ngày: 24/12/2026.

Người dùng của app gồm cả nhóm 13–17 tuổi, và chủ dự án muốn lần mở đầu ít hộp thoại. Vì vậy AdMob luôn yêu cầu quảng cáo không cá nhân hóa, và trên iOS app không xin quyền theo dõi (ATT) cũng không hiện thông điệp IDFA. Đổi lại, doanh thu mỗi lượt hiển thị thường thấp hơn; chấp nhận vì doanh thu quảng cáo dự kiến vốn nhỏ.

## Hệ quả

- Form đồng ý UMP vẫn cần ở nơi luật yêu cầu.
- App không được đọc IDFA hay truyền dữ liệu để theo dõi người dùng qua app khác. Thêm SDK nào làm việc đó thì phải xét lại quyết định này.
- Khai App Privacy và Data safety theo đúng cách dùng này.
- Bổ sung 25/12/2026: Android theo cùng nguyên tắc. Manifest gỡ quyền `com.google.android.gms.permission.AD_ID` mà SDK quảng cáo tự thêm, nên mã định danh quảng cáo luôn là số 0. Firebase Analytics không thu mã định danh quảng cáo, và không thu IDFV trên iOS. Ảnh hưởng tới doanh thu quảng cáo Android chưa đo được.
- Bổ sung 26/12/2026, khi quảng cáo vào mã (#26): manifest gỡ thêm ba quyền `ACCESS_ADSERVICES_AD_ID`, `ACCESS_ADSERVICES_ATTRIBUTION` và `ACCESS_ADSERVICES_TOPICS` của Privacy Sandbox mà SDK quảng cáo tự thêm. Mọi yêu cầu quảng cáo đi qua một hàm duy nhất, luôn gắn `nonPersonalizedAds` và `rdp=1`. iOS khai `SKAdNetworkItems` theo danh sách của Google: SKAdNetwork đo lượt cài mà không cần ATT và không dùng IDFA. Trên emulator Android, quảng cáo thử vẫn tải sau khi gỡ bốn quyền.
