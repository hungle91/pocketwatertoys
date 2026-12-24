# Chỉ dùng quảng cáo không cá nhân hóa

Ngày: 24/12/2026.

Người dùng của app gồm cả nhóm 13–17 tuổi, và chủ dự án muốn lần mở đầu ít hộp thoại. Vì vậy AdMob luôn yêu cầu quảng cáo không cá nhân hóa, và trên iOS app không xin quyền theo dõi (ATT) cũng không hiện thông điệp IDFA. Đổi lại, doanh thu mỗi lượt hiển thị thường thấp hơn; chấp nhận vì doanh thu quảng cáo dự kiến vốn nhỏ.

## Hệ quả

- Form đồng ý UMP vẫn cần ở nơi luật yêu cầu.
- App không được đọc IDFA hay truyền dữ liệu để theo dõi người dùng qua app khác. Thêm SDK nào làm việc đó thì phải xét lại quyết định này.
- Khai App Privacy và Data safety theo đúng cách dùng này.
