# Giá `pro_lifetime` theo nước (#40)

Soạn 30/12/2026. Tác giả đã duyệt bảng giá ngày 30/12/2026. **Chưa đặt trên store nào**, tác giả tự đặt.

## Bảng giá

Giá gốc giữ 3,99 USD (`product-spec.md` mục 2). Ba nước giảm giá là ba nước #40 nêu tên. Con số giảm là ước đoán theo sức mua, không dựa trên nghiên cứu thị trường hay tỷ giá đã tra.

| Nước | Giá |
|---|---|
| Mỹ (nước gốc) | 3,99 USD |
| Việt Nam | 49.000 ₫ |
| Indonesia | Rp 29.000 |
| Brazil | R$ 11,90 |
| Các nước còn lại | Để store tự quy đổi từ 3,99 USD |

Store không có đúng mức này thì chọn mức gần nhất.

## App Store Connect

Cần Account Holder đã ký **Paid Apps Agreement** (mục Business). Chưa ký thì không bán được.

1. Apps ▸ Pocket Water Toys ▸ In-App Purchases ▸ `pro_lifetime`. Chưa có thì tạo loại Non-Consumable, mã đúng `pro_lifetime`.
2. Price Schedule ▸ Add Pricing.
3. Nước gốc: United States. Giá: 3,99.
4. Ở bảng giá từng nước, đổi Việt Nam, Indonesia, Brazil theo bảng trên. Các nước khác để nguyên.
5. Next ▸ Confirm.

Nước tự đặt giá thì Apple không tự điều chỉnh nữa. Nước để nguyên thì Apple tự điều chỉnh theo thuế và tỷ giá.

## Google Play Console

Cần hồ sơ thanh toán (payments profile). App phải khai quyền `com.android.vending.BILLING`. Kinh nghiệm thường thấy là phải đưa một bản lên kênh internal trước khi tạo được sản phẩm; trang trợ giúp đã đọc không nói điều này.

1. Monetize with Play ▸ Products ▸ One-time products ▸ Create one-time product, mã `pro_lifetime`.
2. Purchase option: loại **Buy**.
3. Availability and pricing: chọn mọi nước ▸ Set prices ▸ Bulk edit pricing ▸ 3,99 USD ▸ Apply.
4. Bấm biểu tượng sửa ở cột Price của Việt Nam, Indonesia, Brazil và nhập giá theo bảng.
5. Activate.

Google quy đổi một lần, không nói là tự cập nhật theo tỷ giá.

## Kiểm sau khi đặt

- [ ] App Store Connect và Play Console đều có giá cho mọi nước đang bán.
- [ ] Trang Pro hiện đúng giá địa phương trên máy thật, với tài khoản thử của Việt Nam (làm cùng #41). Bản debug không thấy sản phẩm.

Trang Pro hiện nguyên chuỗi giá cửa hàng trả về (`lib/app/pro.dart`, có test trong `test/purchases_test.dart`), nên không cần sửa mã.

## Nguồn

- [Apple: đặt giá cho mua trong app](https://developer.apple.com/help/app-store-connect/manage-in-app-purchases/set-a-price-for-an-in-app-purchase)
- [Google: one-time products](https://support.google.com/googleplay/android-developer/answer/16430488)
