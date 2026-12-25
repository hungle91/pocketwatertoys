# Pocket Water Toys — System Design

Cập nhật: 25/12/2026. Trạng thái: prototype Phase 0 đã có; tài liệu này mô tả đích đến của bản 1.0.
Phần sản phẩm (làm gì, thứ tự nào) nằm trong `product-spec.md`. Phần nào ở đây chưa có trong mã được ghi **(chưa làm)**.

## 1. Ràng buộc đã chốt

| Ràng buộc | Hệ quả kỹ thuật |
|---|---|
| Một người làm, viết bằng Claude Code | Ít lớp, ít thư viện, mọi thứ là file chữ và test chạy được từ dòng lệnh |
| Offline-first, không tài khoản, không backend | Mọi dữ liệu nằm trên máy; không đồng bộ giữa thiết bị |
| Android và iOS cùng lúc | Một mã nguồn Flutter; không viết mã native riêng nếu plugin đã có |
| Người dùng từ 13 tuổi | Không dùng SDK hay nội dung nhắm tới trẻ em |
| Chỉ phát hành khi xong mọi phase | Không cần cờ bật tắt tính năng từ xa, không cần di trú dữ liệu trước 1.0 |
| Pro mua một lần 3,99 USD, quảng cáo nhẹ | Một sản phẩm IAP không tiêu hao; quảng cáo không bao giờ xuất hiện trong lúc chơi |

## 2. Tổng quan

```
┌──────────────────────────── app (Flutter widgets) ───────────────────────────┐
│  Shelf   Play   Result   Settings   Pro   Daily   Challenges   Tank Lab      │
└───────┬──────────────────────────┬───────────────────────────────┬───────────┘
        │                          │                               │
┌───────▼────────┐        ┌────────▼────────┐             ┌────────▼─────────┐
│ game           │        │ services        │             │ theme            │
│ TankConfig     │        │ Store (lưu)     │             │ tokens, skins    │
│ TankSim        │        │ Ads, Purchases  │             │ (design-system)  │
│ TankGame (vẽ)  │        │ Analytics       │             └──────────────────┘
│ daily, rules   │        │ Feedback (rung, │
└───────┬────────┘        │  âm thanh)      │
        │                 └────────┬────────┘
   Forge2D (Box2D v3)      plugin: shared_preferences, google_mobile_ads,
                           in_app_purchase, firebase_analytics, flutter_soloud,
                           audio_session, vibration
```

Quy tắc phụ thuộc: `app` gọi `game`, `services`, `theme`. `game` không gọi `services` và không import Flutter widget. `services` không biết gì về `game`, và chỉ dùng token của `theme`.

## 3. Cấu trúc thư mục

Hiện tại (prototype):

```
lib/main.dart        kệ, màn chơi, đo H1/H6
lib/app/             settings.dart: màn cài đặt
                     result.dart: lớp kết quả, luật so kỷ lục, thẻ `DoneCard` dùng chung với hướng dẫn
                     skins.dart: luật dùng, mượn và trả vỏ; bảng chọn vỏ
                     tutorial.dart: màn hướng dẫn, thẻ gợi ý và chấm tiến độ
                     tutorial_game.dart: luật chuyển bước (`Lesson`) và phần vẽ gợi ý lên bể
                     tank_view.dart: bể, phần nhận chạm và nhãn hai bơm, dùng chung cho màn chơi và hướng dẫn
lib/sim.dart         vật lý và mô hình nước
lib/tank_game.dart   vẽ và chạm
lib/services/        store.dart: lưu cài đặt, tiến độ, kỷ lục
                     feedback.dart: các tín hiệu rung và tiếng
                     phone_output.dart: loa và motor thật (plugin)
lib/theme/           token giao diện, bộ màu vỏ
lib/l10n/            file .arb và mã sinh ra, 6 ngôn ngữ
assets/sounds/       bảy file WAV do tool/make_sounds.dart tạo
tool/make_sounds.dart  tổng hợp âm thanh
test/sim_test.dart   luật vật lý
test/tokens_test.dart  không viết cứng giá trị giao diện
test/l10n_test.dart  bộ khóa, chuỗi viết cứng, tràn chữ
test/store_test.dart lưu, đọc, dữ liệu hỏng, lỗi của máy
test/app_test.dart   lưu ván dở, mở app vào đúng màn, hoàn tác đổ lại, luồng tới lớp kết quả, tín hiệu khi chơi, cài đặt, giảm chuyển động, nhãn và vùng chạm, hướng dẫn, đổi vỏ
test/result_test.dart  luật so kỷ lục
test/skins_test.dart  luật mở, mượn và trả vỏ
test/pump_test.dart  viền nút bơm ở mọi vỏ
test/symbols_test.dart  ký hiệu trên vật khi bỏ màu
test/tutorial_test.dart  luật chuyển bước của hướng dẫn
test/feedback_test.dart  tắt âm, tắt rung, máy im lặng, rung theo lực bơm
test/sounds_test.dart  file âm thanh khớp với script
test/fake_output.dart  loa và motor giả cho test
website/             trang giới thiệu, chính sách riêng tư và điều khoản (mục 12.1)
```

Đích đến **(chưa làm)**. Chỉ tách file khi phase tương ứng bắt đầu, không tách trước.

```
lib/
  main.dart                 khởi động, tạo services, MaterialApp
  app/                      mỗi màn một file: shelf, play, result, settings, pro, daily, challenges, tank_lab
  game/
    tank_config.dart        dữ liệu mô tả một bể
    tank_sim.dart           vật lý và nước (từ sim.dart)
    tank_game.dart          vẽ và chạm
    daily.dart              ngày -> TankConfig
    challenges.dart         danh sách thử thách cố định
  services/
    store.dart  ads.dart  purchases.dart  analytics.dart  feedback.dart  phone_output.dart
  theme/
    tokens.dart  skins.dart
  l10n/                     file .arb, 6 ngôn ngữ
```

## 4. Lõi trò chơi

### 4.1 TankSim (đã có)

- Vật rắn chạy trong Box2D v3 qua `forge2d`. Đơn vị là mét, trục y hướng lên, bể rộng 6 và cao 9.
- Nước không phải hạt. Nước là một trường vận tốc tính bằng công thức: hai tia từ hai vòi cộng một dòng xoáy toàn bể. Mỗi vật bị kéo về phía vận tốc nước tại chỗ nó đứng.
- Vòng là hai hình tròn nhỏ ở hai đầu, ở giữa rỗng để cọc chui qua. Một thanh nối hai đầu va chạm với mọi thứ trừ thân cọc; thiếu nó thì các vòng lồng qua lỗ của nhau và móc vào đế cọc. Mỗi đầu chịu lực nước riêng nên vòng tự lật.
- Bơm: giữ thì lực tăng dần, hết hơi sau 1,6 giây, nhả ra mới hồi. Bơm trái làm nước xoay theo chiều kim đồng hồ, bơm phải ngược lại.
- Tính điểm: vật phải nằm đúng chỗ đủ lâu (vòng 0,4 giây, bóng 0,5 giây). Vật đã tính thì không bị nước đẩy nữa.
- Báo điểm: vật được tính khi còn đang rơi, nên tiếng, rung, số điểm trên màn hình và bảng kết quả đợi tới lúc nó chạm chỗ (`Piece.landed`). Các vật chạm chỗ cùng lúc được báo lần lượt, cách nhau 0,1 giây, để mỗi vật có tiếng và nhịp rung riêng. Đồng hồ và số lần bơm vẫn dừng lúc vật cuối được tính, và thoát ra hoặc đổ lại khi vật cuối đang rơi vẫn là xong ván.
- Báo va chạm: mỗi bước lấy cú va mạnh nhất giữa hai vật và cú va mạnh nhất vào cọc, rổ hoặc nền, từ 0,5 m/s trở lên, mỗi loại cách nhau ít nhất 0,08 giây. Va vào thành kính và nắp bể thì bỏ qua; vật đã tính mà còn đang rơi cũng vậy, vì lúc nó chạm chỗ đã có tiếng ghi điểm.
- Các hằng số cảm giác nằm ở đầu file và chưa được chỉnh trên máy thật.

### 4.2 TankConfig (chưa làm, cần từ Phase 2)

Hiện `TankSim` nhận `Toy` và chứa sẵn vị trí cọc, rổ. Bể hằng ngày, thử thách và Tank Lab đều cần một bể tùy biến, nên bước đầu của Phase 2 là thay `Toy` bằng dữ liệu:

```dart
class TankConfig {
  final Toy toy;
  final List<Peg> pegs;        // Ring Toss
  final List<Hoop> hoops;      // Water Hoops
  final int pieceCount;        // 3–10 vòng, 3–8 bóng
  final List<int> pieceColors; // chỉ số màu trong bảng màu
  final double waterDrag;      // "độ đặc" cho Tank Lab
  final Rule rule;             // none, colorMatch, pressLimit(n), narrow
}
```

Bản mặc định của mỗi món là một hằng `TankConfig`. Không tạo lớp cha, không tạo interface cho "món đồ chơi" trước khi có món thứ ba.

### 4.3 Bể hằng ngày (chưa làm, Phase 2)

- Khóa của ngày là ngày **theo giờ máy người dùng**, dạng `yyyymmdd`. Không dùng múi giờ cố định (lỗi `Asia/Seoul` của Retro Toy).
- `dailyConfig(toy, ngày)` là hàm thuần: cùng ngày cho cùng bể trên mọi máy. Dùng bộ sinh số tự viết (xorshift 32 bit) vì `dart:math Random` không cam kết cho cùng dãy số giữa các nền tảng và phiên bản.
- Bể sinh ra phải qua kiểm tra hợp lệ: cọc và rổ không chồng nhau, không chạm thành, tổng chỗ chứa đủ cho số vật.
- Vật lý không cần cho kết quả giống nhau giữa các máy. Chỉ bố cục bể là giống nhau.
- Người dùng đổi ngày trên máy sẽ chơi được bể khác. Chấp nhận, vì không có phần thưởng nào đáng để gian lận.

### 4.4 Vòng lặp và ngân sách hiệu năng

- Giữ cách vẽ nước hiện tại, không dùng fragment shader.
- Flame gọi `update(dt)` rồi `render(canvas)` mỗi khung. `dt` bị chặn ở 1/30 giây.
- Mục tiêu H6: ít nhất 95% khung hình xong trong 16,7 ms trên máy Android giá rẻ và iPhone (máy đo và lịch đo: `product-spec.md`, mục 7 và 8). Bản release trên Xiaomi 13T đạt 100% (24/12/2026), trung bình 1,6 ms phần mã và 4,1 ms phần GPU. **Chưa đo trên iPhone và máy Android giá rẻ.** Emulator cho 2,3 ms phần mã và 15,5 ms phần GPU giả lập, không dùng làm kết luận.
- Giới hạn để giữ ngân sách: tối đa 10 vật động, 160 bọt khí, không tạo `Paint` hay `Path` mới cho từng bọt.
- Nếu máy thật không đạt: giảm bọt trước, rồi mới xét phương án Unity (`product-spec.md`, mục 8).

### 4.5 Nhập liệu

Dùng `Listener` (pointer thô), không dùng nhận diện tap. Lý do: phải giữ được hai bơm cùng lúc và ngón tay trượt nhẹ không được làm nhả bơm. Nửa trái của vùng dưới bể là bơm trái, nửa phải là bơm phải.

### 4.6 Hướng dẫn

`TutorialScreen` là màn riêng, chạy `TutorialGame`: một `TankGame` với `pieceCount: 3`, vẽ thêm bàn tay, vòng hơi, mũi tên nước và đường tới cọc. Màn này không ghi `rounds`, `records` hay số ván xong, nên mở lại từ cài đặt không đụng tới ván Ring Toss đang dở. `Lesson` xem trạng thái của `TankSim` ở mỗi khung hình để biết đang hiện gợi ý nào (`TutorialHint`):

| Gợi ý | Qua khi |
|---|---|
| `hold` | một bơm hết hơi |
| `release` | bơm đó đầy hơi lại |
| `stir` | dòng xoáy vượt 4 (giữ một bơm khoảng một giây tạo khoảng 6) |
| `counter` | nước lặng (dòng xoáy dưới 1) sau khi người chơi đã bấm bơm ngược chiều. Nước tự lặng mà chưa bấm thì quay lại `stir` |
| `aim` | – |

Sau `hold`, `release` và `counter` có một lời khen (`holdDone`, `releaseDone`, `counterDone`) dài 1 giây. `stir` và `counter` cùng là bước 3 trên chấm tiến độ.

Vòng đầu tiên chạm chỗ trên cọc thì hướng dẫn xong, ở bất kỳ bước nào. Rời màn thì bể dừng ngay, để trong lúc chuyển màn không có vòng nào rơi trúng cọc và bơm cũ không ngắt tiếng, rung của ván mới.

## 5. Trạng thái và lưu trữ

Không dùng thư viện quản lý trạng thái. Mỗi service tạo một lần trong `main()` và truyền qua constructor. Service có dữ liệu để màn hình nghe thì là `ChangeNotifier`, màn hình nghe bằng `ListenableBuilder`.

Lưu bằng `SharedPreferencesAsync` của gói `shared_preferences` (`SharedPreferences` là API cũ, sắp bị ngừng). Mỗi khóa là một chuỗi JSON có trường `v` để đổi cấu trúc về sau. Đã có `settings`, `progress` (trừ sao thử thách), `records` và `rounds`; các khóa còn lại **(chưa làm)**.

`Store` chỉ đọc và ghi. Luật so kỷ lục, mở vỏ hay đếm phiên nằm ở nơi dùng. Món, chế độ và vỏ được lưu bằng tên dạng chuỗi (`rings`, `free`, `mint`), nên đổi tên giá trị trong `Toy` hoặc `Skin` làm mất dữ liệu cũ. Tên vỏ lạ thì bị bỏ qua, như một vỏ không còn dùng được. Ván dở là Map do `TankSim.save()` trả về; `Store` giữ nguyên, chỉ `TankSim` hiểu nội dung. Ván dở không khớp (sai kiểu, sai số vật, vật nằm ngoài bể) thì bị bỏ và món đó mở ván mới.

| Khóa | Nội dung | Ghi khi nào |
|---|---|---|
| `settings` | âm thanh, rung, giảm chuyển động; công tắc số liệu sử dụng **(chưa làm)**; `skins`: skin đã chọn của từng món; `freeSkins`: skin không phải Pro được chọn gần nhất của từng món | đổi cài đặt hoặc đổi skin |
| `progress` | đã xem hướng dẫn, số phiên, số ván xong (cả hai món), skin đang mượn và hạn mượn (UTC), sao thử thách | xong ván, xong hoặc bỏ qua hướng dẫn, mở phiên mới, mượn skin |
| `records` | thời gian tốt nhất và số lần bơm tốt nhất, lưu riêng nhau, theo món và chế độ (khóa dạng `rings.free`). Thời gian làm tròn đến 0,1 giây như trên lớp kết quả; bằng kỷ lục cũ thì không tính là phá | xong ván |
| `daily` | các ngày đã hoàn thành, theo món | xong bể hằng ngày |
| `rounds` | `byToy`: ván đang dở theo tên món, gồm vị trí, góc và đã tính điểm hay chưa của từng vật, thời gian, số lần bơm; thêm config từ Phase 2. `playing`: món đang chơi lúc app rời foreground, trống khi ở kệ. Không lưu vận tốc và trạng thái nước | rời màn chơi giữa ván, app rời foreground (`inactive`, `hidden`, `paused`); xong ván hoặc đổ lại thì xóa ván của món đó, hoàn tác đổ lại thì ghi lại |
| `pro` | đã mua Pro hay chưa (bản lưu tạm của cửa hàng) | sau mua hoặc khôi phục |
| `ads` | thời điểm interstitial gần nhất, số lần trong ngày | sau mỗi quảng cáo |

Khóa có JSON hỏng, sai kiểu hoặc `v` lạ thì về mặc định và bị ghi đè ngay lúc mở app; các khóa khác giữ nguyên. Thiếu một trường thì chỉ trường đó về mặc định, nên thêm trường mới không cần đổi `v`. Mất `pro` thì lấy lại bằng nút khôi phục mua.

Vỏ của một món (`skinOf` trong `lib/app/skins.dart`) là vỏ trong `skins`; nếu vỏ đó không còn dùng được thì là vỏ trong `freeSkins`, rồi tới vỏ mặc định của món. Vì vậy hết hạn mượn hay hoàn tiền Pro không cần ghi gì. `mint` mở khi số ván xong đạt 10, không lưu riêng. Mỗi lúc chỉ có một vỏ được mượn (`borrowSkin`); lượt mượn mới chỉ đổi vỏ của món đang mở bảng chọn. Màn chơi và hướng dẫn chốt vỏ một lần lúc mở, nên vỏ mượn hết hạn giữa ván vẫn giữ tới khi về kệ; app bị tắt giữa ván thì lần mở sau tính lại. Kệ tính lại khi quay về, khi app trở lại foreground và khi mở bảng chọn; không hẹn giờ. Chỉnh lùi đồng hồ máy thì mượn được lâu hơn; chấp nhận, như bể hằng ngày.

Mở app: `rounds.playing` có giá trị và món đó có ván dở thì vào thẳng màn chơi; nếu không, và chưa xem hướng dẫn, thì vào hướng dẫn. Cả hai có kệ nằm bên dưới. Còn lại thì vào kệ. Chạm một món có ván dở trên kệ thì chơi tiếp ván đó, không hỏi. Chỉ có một khóa `rounds` cho mọi món, nên JSON hỏng làm mất ván dở của cả hai món.

## 6. Kiếm tiền (chưa làm, Phase 1 và 3)

### 6.1 Quảng cáo

Plugin `google_mobile_ads`. Luật nằm ở một chỗ duy nhất (`Ads.mayShowInterstitial()`), có test.

| Loại | Vị trí | Điều kiện |
|---|---|---|
| Banner | kệ và lớp kết quả | không bao giờ ở màn chơi |
| Interstitial | khi rời lớp kết quả về kệ | không trong phiên đầu tiên; cách lần trước ít nhất 3 phút; tối đa 6 lần mỗi ngày |
| Rewarded | người dùng tự chọn mượn một skin Pro 24 giờ | tối đa 3 lần mỗi ngày |

- Một phiên là một lần mở app, hoặc một lần quay lại sau khi app ở nền ít nhất 30 phút.
- Không có quảng cáo khi mở app, lúc bắt đầu ván, hoặc khi về kệ giữa ván.
- Quảng cáo không tải được thì bỏ qua, không chặn người dùng.
- Người đã mua Pro: không khởi tạo banner và interstitial.

ID thật của AdMob, chỉ dùng cho bản release; bản debug dùng ID thử của Google:

| | Android | iOS |
|---|---|---|
| App ID | `ca-app-pub-6788084596628041~9307608712` | `ca-app-pub-6788084596628041~1429118692` |
| Banner | `ca-app-pub-6788084596628041/4286527964` | `ca-app-pub-6788084596628041/3800131162` |
| Interstitial | `ca-app-pub-6788084596628041/4414374686` | `ca-app-pub-6788084596628041/9982396130` |
| Rewarded | `ca-app-pub-6788084596628041/9894077866` | `ca-app-pub-6788084596628041/9587965266` |

### 6.2 Đồng ý và quyền riêng tư

Chỉ dùng quảng cáo không cá nhân hóa; không xin ATT, không hiện thông điệp IDFA (`docs/adr/0001-quang-cao-khong-ca-nhan-hoa.md`). Android không dùng mã định danh quảng cáo: manifest gỡ quyền `com.google.android.gms.permission.AD_ID` mà SDK quảng cáo tự thêm, bằng `tools:node="remove"`.

Thứ tự khi mở app lần đầu: hướng dẫn → về kệ lần đầu → form đồng ý của UMP (nơi luật yêu cầu) → khởi tạo SDK quảng cáo. Form không chen vào trước hướng dẫn, vì màn chơi không có quảng cáo nên chưa cần SDK. Chỉ gọi quảng cáo khi `canRequestAds()` trả về đúng. Cài đặt có mục mở lại form đồng ý. Firebase khởi tạo trước UMP, với thu thập analytics đang tắt (mục 7).

Cấu hình tài khoản do tác giả đặt trong AdMob: bật consent mode cho cả mục đích quảng cáo và mục đích analytics, để form UMP hỏi luôn về analytics; không tạo thông điệp riêng cho các bang của Mỹ.

Restricted data processing (RDP) bật trong mã: mọi yêu cầu quảng cáo gửi `extras: {'rdp': '1'}`, ở mọi nước. AdMob không có nút bật RDP cho cả tài khoản (tác giả kiểm 25/12/2026).

`docs/legal/` mô tả đúng các điều trên; `docs/legal/README.md` liệt kê từng khẳng định và nơi bảo đảm nó. Khai Data safety (Play) và App Privacy (Apple) phải khớp với những gì AdMob và Firebase Analytics thu thập. App 90s Retro Toy khai "không thu thập dữ liệu" dù có AdMob; không lặp lại lỗi này.

### 6.3 Pro

- Plugin `in_app_purchase`, một sản phẩm không tiêu hao, mã `pro_lifetime` trên cả hai cửa hàng.
- Không có backend nên không xác minh hóa đơn phía máy chủ. Tin kết quả của cửa hàng và lưu tạm vào `pro`. Rủi ro bị bẻ khóa được chấp nhận ở quy mô này.
- Mỗi lần mở app: nghe luồng giao dịch để nhận lần mua đang chờ và hoàn tiền. Cài đặt có nút khôi phục mua (Apple bắt buộc).
- Pro mua trên Android không chuyển sang iOS, vì không có tài khoản.

## 7. Đo lường (chưa làm, Phase 1)

Plugin `firebase_analytics`. Thu thập tắt từ đầu và chỉ bật khi cả hai điều sau đúng: công tắc "số liệu sử dụng" trong cài đặt đang bật (mặc định bật), và UMP báo máy không cần đồng ý (`notRequired`) hoặc form UMP đã cho phép analytics (đọc `UMP_consentModeValues`). Không đọc được kết quả của UMP thì analytics tắt ở vùng cần đồng ý. Không dùng consent mode kiểu advanced, vì nó vẫn gửi ping khi người dùng từ chối. Tắt công tắc thì gọi `setAnalyticsCollectionEnabled(false)` và `resetAnalyticsData()`.

Tắt thu thập ID quảng cáo, IDFV trên iOS và tín hiệu cá nhân hóa quảng cáo, cùng nguyên tắc với ADR 0001. Thời hạn giữ dữ liệu trong Firebase đặt 2 tháng; các báo cáo chuẩn không phụ thuộc thời hạn này. Không gửi ID tự tạo, không gửi nội dung người dùng nhập. Hướng dẫn không phải là ván nên không gửi sự kiện nào.

| Sự kiện | Tham số | Trả lời |
|---|---|---|
| `round_start` | toy, mode | H3: tỷ lệ người chơi món thứ hai |
| `round_done` | toy, mode, seconds, pumps | độ khó, thời lượng phiên |
| `daily_done` | toy, streak | H5: bể hằng ngày và D7 |
| `pro_view` | source (skin, settings, shelf) | phễu mua |
| `pro_purchase` | source | H4: tỷ lệ mua Pro |
| `ad_shown` | type | tần suất quảng cáo thực tế |

Retention D1 và D7 lấy từ báo cáo có sẵn của Firebase. Điểm dừng sau 90 ngày ở `product-spec.md` mục 8 dựa vào các số này.

## 8. Phản hồi: âm thanh và rung

Mọi tiếng và rung đi qua `Feedback`, nơi đọc cài đặt tắt âm, tắt rung và chế độ im lặng của máy. Tên và độ mạnh của các tín hiệu nằm trong `design-system.md`, mục 8. `Feedback` không gọi plugin mà gọi `FeedbackOutput`: app dùng `PhoneOutput`, test dùng bản giả. `TankGame` chỉ báo sự kiện qua callback, `PlayScreen` và `TutorialScreen` nối chúng vào `Feedback`.

**Tiếng**

- `flutter_soloud`, biên dịch không kèm bộ giải mã Ogg, Opus và FLAC (`hooks` trong `pubspec.yaml`) vì app chỉ dùng WAV.
- `tool/make_sounds.dart` tổng hợp mọi file trong `assets/sounds/`, không tải về nên không vướng giấy phép. Sửa script thì chạy lại `dart run tool/make_sounds.dart` và commit file mới; `test/sounds_test.dart` báo khi hai bên lệch nhau.
- Máy im lặng: iOS tự tắt tiếng nhờ category `ambient`, category này cũng không ngắt nhạc người dùng đang nghe. Android vẫn phát tiếng media khi im lặng, nên app đọc chế độ chuông qua `audio_session` lúc mở app, lúc quay lại foreground và ở mỗi lần bấm bơm, rồi tự tắt tiếng ở "im lặng" và "chỉ rung". Đổi chế độ khi đang giữ bơm thì có hiệu lực từ lần bấm sau.

**Rung**

- Chỉ dùng `vibration`, không dùng `HapticFeedback`. Trên Android gói này rung với mức ưu tiên báo thức, và hệ thống bỏ qua mọi rung có mức thấp hơn trong lúc đó, nên nhịp ghi điểm gọi qua `HapticFeedback` sẽ mất khi đang giữ bơm. Hệ quả: rung không theo công tắc "rung khi chạm" của Android, mà theo mức rung báo thức của máy và cài đặt trong app.
- Giữ bơm thì gửi một nhịp mới mỗi 0,1 giây theo lực tia. Tín hiệu khác chen vào thì rung bơm chờ nó xong. Trên Android, mỗi rung mới đều dừng rung cũ trước: Xiaomi 13T bỏ qua rung mới khi rung cũ của app chưa hết. Nhả bơm hoặc hết hơi thì dừng; riêng iOS để nhịp cuối tự hết (tối đa 0,12 giây), vì lệnh dừng của plugin tắt cả bộ máy rung và lần bấm sau phải chờ bật lại.
- Máy không chỉnh được cường độ: một nhịp 30 ms lúc bấm bơm, không rung liên tục. iPhone không có Core Haptics (iPhone 7 trở về trước) thì mọi tín hiệu đều thành nhịp rung cố định của hệ thống, dài hơn nhiều; plugin không cho chỉnh.

App rời foreground hoặc đóng màn chơi thì tiếng bọt và rung bơm dừng ngay, tới lần bấm sau mới có lại.

**Tác giả đã duyệt trên Xiaomi 13T (24/12/2026); iPhone chưa thử.** Log của 13T cho thấy các nhịp rung nối liền nhau và không nhịp nào bị bỏ qua. Chế độ im lặng mới kiểm trên emulator Android: loa không mở.

## 9. Đa ngôn ngữ

`gen-l10n` có sẵn trong Flutter, file `.arb`. Sáu ngôn ngữ lúc ra mắt: en, es, pt-BR, id, vi, ja. Không có chuỗi nào viết cứng trong widget. Bố cục phải chịu được chữ dài hơn 40% và chiều phải sang trái. `test/l10n_test.dart` kiểm bộ khóa, chuỗi viết cứng và tràn chữ ở cả sáu ngôn ngữ; chiều phải sang trái chưa có test.

- File nằm ở `lib/l10n/`, bản gốc là `app_en.arb`. Thêm hoặc đổi chuỗi thì sửa cả sáu file, rồi chạy `flutter gen-l10n`. Mã sinh ra được commit cùng.
- `app_pt.arb` chứa tiếng Bồ Đào Nha của Brazil. `gen-l10n` bắt buộc có file `pt` gốc nên không tách `pt_BR`; máy đặt tiếng Bồ Đào Nha vùng khác cũng dùng bản này.
- Ngôn ngữ theo hệ thống. Ngôn ngữ không hỗ trợ thì dùng tiếng Anh.
- Dùng `GlobalMaterialLocalizations` của `material_ui`, không dùng `AppLocalizations.localizationsDelegates` (danh sách đó dành cho `package:flutter/material.dart`).
- Số liệu H1 và H6 ở chân kệ chỉ dành cho tác giả nên giữ tiếng Anh, không đưa vào `.arb`.
- Bản dịch es, pt-BR, id, ja **chưa có người bản ngữ xem lại** (#49).

## 10. Xử lý lỗi

| Tình huống | Cách xử lý |
|---|---|
| Không có mạng | Chơi bình thường; không quảng cáo; trang Pro báo cần mạng một lần để mua |
| SDK quảng cáo hoặc analytics lỗi khi khởi tạo | Bắt lỗi, ghi log, app chạy tiếp không có phần đó |
| Mua bị hủy hoặc lỗi | Thông báo ngắn, không đổi trạng thái |
| Dữ liệu lưu hỏng | Về mặc định cho khóa đó |
| Máy không đọc được kho lưu | Ghi log, dùng mặc định và không ghi gì trong lần mở app đó, để không đè lên dữ liệu còn tốt |
| Âm thanh hoặc rung lỗi | Ghi log, app chạy tiếp không có phần đó |
| Máy không ghi được | Ghi log, giữ giá trị trong bộ nhớ, app chạy tiếp |
| Vật bị kẹt | Nút "đổ lại" luôn có ở thanh trên |
| App vào nền giữa ván | Lưu ván của món đang chơi ngay khi app rời foreground; mở lại thì tiếp tục đúng chỗ, kể cả khi app đã bị tắt. Bơm được nhả; đồng hồ chỉ chạy tiếp từ lần bơm đầu tiên, cả khi vào lại ván từ kệ. Flame tự dừng vòng lặp khi app bị che. Không lưu định kỳ: app crash thì quay về bản lưu gần nhất |
| Bấm nhầm đổ lại | Giữ trạng thái ván cũ 5 giây để hoàn tác, không hỏi xác nhận. Ván cũ chỉ nằm trong bộ nhớ: về kệ hoặc app bị tắt trong lúc đó thì mất. Hoàn tác xong, nước lặng và đồng hồ chờ lần bơm đầu tiên. Ván đã xong hoặc chưa bơm lần nào thì không có hoàn tác |

## 11. Kiểm thử

| Lớp | Cách kiểm | Trạng thái |
|---|---|---|
| Vật lý và luật tính điểm | `flutter test`, chạy Box2D thật trên máy phát triển | Có 30 test, gồm test bấm bơm ngẫu nhiên để bắt vật bị kẹt và test lưu rồi dựng lại ván |
| Sinh bể hằng ngày | Test: cùng ngày cho cùng bể; 365 ngày đều hợp lệ | Chưa làm |
| Luật quảng cáo | Test thuần với đồng hồ giả | Chưa làm |
| Lưu và đọc | Test với `InMemorySharedPreferencesAsync`, gồm dữ liệu hỏng và lỗi của máy | Có cho `settings`, `progress`, `records`, `rounds` |
| Luồng màn hình | Widget test: kệ → chơi → kết quả → kệ | Có, cùng với lưu ván dở, mở app vào đúng màn, hoàn tác đổ lại, tín hiệu, cài đặt (`app_test.dart`) |
| Kỷ lục | Test thuần cho luật so (`result_test.dart`) | Có |
| Vỏ máy | Test thuần cho luật mở và mượn, thời điểm truyền vào hàm (`skins_test.dart`); widget test cho bảng chọn, hết hạn giữa ván, dòng mở `mint` (`app_test.dart`); đọc điểm ảnh của viền nút bơm (`pump_test.dart`) | Có |
| Trợ năng | `meetsGuideline` trên mọi màn, nhãn và thao tác của hai bơm, bộ đếm, cờ giảm chuyển động của Android và iOS (`app_test.dart`); đọc điểm ảnh của ký hiệu (`symbols_test.dart`) | Có |
| Hướng dẫn | Test luật chuyển bước trên `TankSim` thật (`tutorial_test.dart`); widget test cho bỏ qua, kết thúc, mở lại (`app_test.dart`) | Có |
| Phản hồi | Test `Feedback` với `FakeOutput`; so file âm thanh với script. Nghe và cảm nhận rung thì thủ công trên máy thật | Có test; đã duyệt trên Xiaomi 13T, chưa thử trên iPhone |
| Mua, quảng cáo, đồng ý | Thủ công trên máy thật với tài khoản thử của hai cửa hàng | Chưa làm |
| Hiệu năng H6 | Thủ công, bản release, đọc số ở kệ | Xiaomi 13T đạt; chưa đo máy khác |

## 12. Build và phát hành

- App ID `com.xocami.pocketwatertoys`; bản debug thêm `.dev` để cài song song với bản release.
- Máy phát triển là Mac Mini; mọi thao tác Claude Code làm trên máy này.
- Android: min SDK 24, target SDK 36, NDK cần có để build Box2D. iOS: Xcode 26 trở lên, deployment target 15.0.
- `flutter build apk --release` cho bản thử; `flutter build appbundle` cho Play; `flutter build ipa` cho App Store.
- Android phải qua thử nghiệm kín 12 người trong 14 ngày trước khi xin quyền phát hành.
- Trang chính sách riêng tư (mục 12.1) và file `app-ads.txt` phải truy cập được trước khi bật quảng cáo.

### 12.1 Trang web

`website/` là site tĩnh cho `https://pocketwatertoys.xocami.com` (chưa đưa lên mạng), độc lập với Flutter, cùng cách build với trang của Smart Warranty.

- `node website/tools/build.mjs` (không cần cài gói) đọc `docs/legal/`, `src/` và `content/`, rồi sinh `index.html`, `privacy/`, `terms/`, `legal/`, `sitemap.xml`, `robots.txt`. Không sửa tay các file này; commit chúng cùng thay đổi. Trang web không dùng dấu gạch ngang dài (U+2014); script dừng nếu gặp.
- Tên miền nằm ở đầu `tools/build.mjs` và trong `docs/legal/`.
- Ngôn ngữ: mặc định tiếng Anh, `?language=vi` cho tiếng Việt (nhận cả `lang=`, `locale=`, `vi-VN`).
- `404.html` viết tay. Phải giữ: thiếu nó, Cloudflare Pages trả trang chủ với mã 200 cho đường dẫn lạ.
- Chạy thử: `python -m http.server 8765 --directory website`. Mở file trực tiếp thì không tải được CSS và bản dịch.
- Đưa lên mạng: host tĩnh, thư mục xuất bản `website`, không có lệnh build.

## 13. Việc theo phase

| Phase | Thay đổi hệ thống |
|---|---|
| 1. MVP nội bộ | `Store`, `Feedback`, `theme/tokens.dart`, l10n, hướng dẫn, cài đặt, `Ads`, `Purchases`, `Analytics`, tăng lên 10 vòng và 8 bóng với 3 rổ |
| 2. Giữ chân | `TankConfig`, `daily.dart`, `challenges.dart`, ảnh chia sẻ |
| 3. Kiếm tiền | Tank Lab, kho bể đã qua, thêm skin Pro, giá theo nước |
| 4. Mở rộng | Món 3 và 4 nếu H2 đạt; lúc này mới xét tách giao diện chung cho các món |

## 14. Điểm còn mở

1. H6 mới đo trên Xiaomi 13T; H1 chưa thử với người chơi.
2. Cảm giác nước mới chỉnh bằng số liệu mô phỏng.
3. iOS mới chạy bản debug trên Simulator, chưa chạy trên iPhone thật.
4. Chưa có phương án chống bẻ khóa Pro; chấp nhận cho đến khi có doanh thu đáng kể.
