# Pocket Water Toys — System Design

Cập nhật: 27/12/2026. Trạng thái: prototype Phase 0 đã có; tài liệu này mô tả đích đến của bản 1.0.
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
│  Shelf   Play   Result   Settings   Pro   Challenges   Tank Lab   Past tanks │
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
                           in_app_purchase, firebase_core, firebase_analytics,
                           flutter_soloud,
                           audio_session, vibration, share_plus
```

Quy tắc phụ thuộc: `app` gọi `game`, `services`, `theme`. `game` không gọi `services` và không import Flutter widget. `services` không biết gì về `game`, và chỉ dùng token của `theme`.

Service có luật cần test thì không gọi plugin trực tiếp mà nói chuyện với một interface nhỏ: `Feedback` với `FeedbackOutput`, `Purchases` với `Billing`, `Ads` với `AdSdk`, `Analytics` với `AnalyticsSdk`. App nối bản thật (`PhoneOutput`, `PhoneBilling`, `PhoneAds`, `PhoneAnalytics`), test nối bản giả.

## 3. Cấu trúc thư mục

Hiện tại (prototype):

```
lib/main.dart        kệ và ô banner (`AdSlot`), màn chơi, bộ đếm phiên (`Sessions`),
                     `ShelfWatch` báo cho `Ads` biết kệ có đang hiện không, đo H1/H6
lib/app/             settings.dart: màn cài đặt, cuối trang là số đo H1/H6
                     pro.dart: trang Pro, thông báo ngắn, nút khôi phục mua dùng chung với cài đặt
                     result.dart: lớp kết quả, luật so kỷ lục, thẻ `DoneCard` dùng chung với hướng dẫn
                     skins.dart: luật dùng, mượn và trả vỏ; bảng chọn vỏ, nền và trang trí
                     clay.dart: bề mặt đất sét của giao diện: thẻ, kiểu nút, nút tròn, tấm nền, thanh trên của trang
                     skin_case.dart: vỏ máy thu nhỏ của kệ, bảng chọn và trang Pro
                     backdrops.dart: mốc mở và luật dùng nền bể; thẻ "Nền" của bảng chọn; cửa sổ bể nhỏ
                     decors.dart: mốc mở và luật dùng bộ trang trí; thẻ "Trang trí" của bảng chọn
                     milestones.dart: mốc mở khóa (`Milestone`), dùng chung cho nền bể, bộ trang trí và hai vỏ `mint`, `sky`
                     album.dart: album sticker: sticker nào đã có, trang album, số sticker trên kệ
                     sheet_choice.dart: một ô của bảng chọn, hàng cuộn ngang của mỗi thẻ (`ChoiceRow`), và hàng các ô mở theo mốc (`MilestoneChoices`) của nền và trang trí
                     daily.dart: luật chuỗi ngày
                     challenges.dart: màn chọn thử thách; thẻ luật, sao và số lần bơm của màn chơi; luật giữ sao cao nhất
                     medals.dart: hình huy chương, phần huy chương trên thanh của màn chơi, huy chương cao nhất của một món
                     tank_lab.dart: màn Tank Lab, nút vào từ món đồ, bể đã chỉnh của từng món
                     archive.dart: màn kho bể hằng ngày đã qua, route của ván trên một ngày đã qua
                     share.dart: ảnh chia sẻ kết quả: các dòng chữ và phần vẽ
                     tutorial.dart: màn hướng dẫn và chấm tiến độ
                     tutorial_game.dart: luật chuyển bước (`Lesson`) và phần vẽ gợi ý lên bể
                     tank_view.dart: bể, phần nhận chạm, nhãn hai bơm và thẻ ở đầu bể (`HintCard`, và `StartCard` hiện tới lần bơm đầu), dùng chung cho màn chơi và hướng dẫn
lib/game/            tank_config.dart: `TankConfig` mô tả một bể và luật của nó; kích thước của bể và đích; hai bể Free; phần kiểm hợp lệ (`valid`)
                     tank_sim.dart: vật lý, mô hình nước và phần chấm luật (`broken`)
                     tank_game.dart: vẽ và chạm
                     daily.dart: khóa ngày theo giờ máy; bể hằng ngày của từng món, với luật và mốc bơm
                     challenges.dart: `RuledTank`: bể có luật, mốc và luật tính sao; 32 thử thách (`Challenge`)
                     lab.dart: bể của Tank Lab, dựng từ mức nước, số vật và số đích
                     medals.dart: mốc số lần bơm của ba huy chương ở chơi tự do và luật tính huy chương
lib/services/        store.dart: lưu cài đặt, tiến độ, kỷ lục, ván dở, các ngày đã xong, Pro, bộ đếm quảng cáo
                     feedback.dart: các tín hiệu rung và tiếng
                     phone_output.dart: loa và motor thật (plugin)
                     purchases.dart: luật Pro (`Purchases`) và interface `Billing`
                     phone_billing.dart: App Store và Google Play thật (plugin)
                     ads.dart: luật quảng cáo (`Ads`) và interface `AdSdk`
                     phone_ads.dart: AdMob và UMP thật (plugin), hàm `adRequest()`
                     analytics.dart: luật đo lường (`Analytics`) và interface `AnalyticsSdk`
                     phone_analytics.dart: Firebase Analytics thật (plugin)
                     phone_share.dart: bảng chia sẻ của máy (plugin)
lib/theme/           token giao diện, bộ màu vỏ, danh sách nền bể, danh sách sticker (`stickers.dart`), bộ trang trí và phần vẽ hoa văn của chúng (`decors.dart`), hoa văn riêng của từng vỏ (`skin_prints.dart`), ảnh vật và đích của bốn món và ảnh đáy bể (`toy_art.dart`)
lib/l10n/            file .arb, 9 ngôn ngữ; mã sinh ra nằm cùng chỗ và không commit
assets/sounds/       bảy file WAV do tool/make_sounds.dart tạo
tool/make_sounds.dart  tổng hợp âm thanh
tool/make_challenge_lines.dart  tìm chuỗi bơm đạt 3 sao cho từng thử thách, ghi vào test/challenge_lines.json; với DAILY_DAYS thì kiểm bể hằng ngày nào cũng đạt được 3 sao và không ghi gì
test/sim_test.dart   luật vật lý; người chơi bấm bơm ngẫu nhiên trên bể Free, bể hằng ngày, thử thách và mọi bể của Tank Lab; luật của bể và cờ `broken`; suýt vào và thời gian đã giữ
test/last_piece_test.dart  phần của vật cuối trong một ván, với cùng người chơi ngẫu nhiên
test/trace_test.dart  mã băm của mười một ván bơm ngẫu nhiên: vật lý không đổi thì mã không đổi
test/game_test.dart  đích được vẽ theo `TankConfig`; nền bể nằm sau vật và đủ sáng; hoa văn trên vỏ giữ đủ tương phản; vật vừa chạm chỗ nảy, bọt bung ra và không quá 160, quầng sáng sau đích dày dần và thấy được khi không có màu, đích lắc khi suýt vào, giảm chuyển động thì không nảy và không lắc, ảnh chia sẻ không có hiệu ứng; `lib/game/` không import services, app hay widget
test/tank_config_test.dart  từng luật của phần kiểm hợp lệ; hai bể Free và bể hướng dẫn hợp lệ
test/daily_test.dart  khóa ngày; bể hằng ngày của 10 năm: hợp lệ, trong khoảng rút, luật và mốc, mã băm
test/challenges_test.dart  danh sách thử thách, luật tính sao, mốc đang đếm tới, phát lại chuỗi bơm mẫu
test/medals_test.dart  huy chương ở ngay dưới, đúng và ngay trên từng mốc; số trên huy chương đủ tương phản
test/lab_test.dart   mọi bể mà các nút của Tank Lab dẫn tới đều hợp lệ và không quá 10 vật
test/tokens_test.dart  không viết cứng giá trị giao diện
test/l10n_test.dart  bộ khóa, chuỗi viết cứng, tràn chữ
test/store_test.dart lưu, đọc, dữ liệu hỏng, lỗi của máy
test/app_test.dart   lưu ván dở, mở app vào đúng màn, hoàn tác đổ lại, luồng tới lớp kết quả, tín hiệu khi chơi, cài đặt, giảm chuyển động, nhãn và vùng chạm, hướng dẫn, đổi vỏ, bộ đếm phiên, trang Pro và các lối vào, bể hằng ngày, kho bể đã qua, huy chương, thử thách, Tank Lab, chia sẻ kết quả, ô banner, interstitial khi rời lớp kết quả, mượn vỏ, mục mở lại form đồng ý
test/result_test.dart  luật so kỷ lục; các dòng của lớp kết quả hiện lần lượt, nhãn kỷ lục, huy chương và sao nảy
test/share_test.dart  chữ trên ảnh chia sẻ ở bốn chế độ
test/streak_test.dart  luật chuỗi ngày
test/skins_test.dart  luật mở, mượn và trả vỏ
test/backdrops_test.dart  mốc mở của từng nền, nền của từng món
test/decors_test.dart  mốc mở của từng bộ trang trí, bộ của từng món
test/album_test.dart   sticker nào đã có, thứ tự và ảnh của chúng
test/pump_test.dart  viền nút bơm ở mọi vỏ
test/symbols_test.dart  ký hiệu trên vật khi bỏ màu, với mọi bộ trang trí; màu và huy hiệu của đích có màu; vành rổ vẽ theo cỡ của bể
test/tutorial_test.dart  luật chuyển bước của hướng dẫn
test/feedback_test.dart  tắt âm, tắt rung, máy im lặng, rung theo lực bơm, tiếng ghi điểm cao dần, suýt vào không rung
test/sounds_test.dart  file âm thanh khớp với script
test/fake_output.dart  loa và motor giả cho test
test/purchases_test.dart  luật Pro: mua, hủy, lỗi, chờ duyệt, khôi phục, hoàn tiền, đối chiếu
test/fake_billing.dart  cửa hàng giả cho test
test/ads_test.dart   luật quảng cáo: interstitial, lượt mượn, đồng ý, banner, tắt tiếng, yêu cầu quảng cáo
test/fake_ads.dart   SDK quảng cáo giả cho test
test/analytics_test.dart  luật đo lường: đồng ý, công tắc, bản debug, sự kiện
test/fake_analytics.dart  Firebase giả cho test
ios/Runner/Pro.storekit  cửa hàng thử của Xcode, gắn vào scheme Runner (mục 11)
website/             trang giới thiệu, chính sách riêng tư và điều khoản (mục 12.1)
```

Đích đến **(chưa làm)**, trừ các file của `game/` đã có. Chỉ tách file khi phase tương ứng bắt đầu, không tách trước.

```
lib/
  main.dart                 khởi động, tạo services, MaterialApp
  app/                      mỗi màn một file: shelf, play, result, settings, pro, challenges, tank_lab; daily là luật chuỗi ngày
  game/
    tank_config.dart        dữ liệu mô tả một bể
    lab.dart                lựa chọn trong Tank Lab -> TankConfig
    tank_sim.dart           vật lý và nước
    tank_game.dart          vẽ và chạm
    daily.dart              ngày -> TankConfig
    challenges.dart         danh sách thử thách cố định
  services/
    store.dart  ads.dart  purchases.dart  phone_billing.dart  analytics.dart  feedback.dart  phone_output.dart
  theme/
    tokens.dart  skins.dart  backdrops.dart  decors.dart
  l10n/                     file .arb, 9 ngôn ngữ
```

## 4. Lõi trò chơi

### 4.1 TankSim (đã có)

- Vật rắn chạy trong Box2D v3 qua `forge2d`. Đơn vị là mét, trục y hướng lên, bể rộng 6 và cao 9.
- Nước không phải hạt. Nước là một trường vận tốc tính bằng công thức: hai tia từ hai vòi cộng một dòng xoáy toàn bể. Mỗi vật bị kéo về phía vận tốc nước tại chỗ nó đứng.
- Vòng là hai hình tròn nhỏ ở hai đầu, ở giữa rỗng để cọc chui qua. Một thanh nối hai đầu va chạm với mọi thứ trừ thân cọc; thiếu nó thì các vòng lồng qua lỗ của nhau và móc vào đế cọc. Mỗi đầu chịu lực nước riêng nên vòng tự lật.
- Bơm: giữ thì lực tăng dần, hết hơi sau 1,6 giây, nhả ra mới hồi. Bơm trái làm nước xoay theo chiều kim đồng hồ, bơm phải ngược lại.
- Cá (món Câu cá) là một thanh hai đầu tròn, dài 0,92 và dày 0,32; miệng là mũi của đầu phía trước. Hai đầu chịu lực nước riêng như cái vòng, và có thêm một lực xoắn dựng đầu cá lên (`_noseUp`), nên khi nước lặng cá đứng trên đuôi.
- Lưỡi câu (`Lure`) không phải vật rắn: cá bơi xuyên qua dây và lưỡi. Một lưỡi câu bận từ lúc một con cá cắn tới lúc con cá đó tới chỗ treo, và trong lúc đó không nhận cá khác.
- Cá đã tính thì ra khỏi vật lý (`Body.isEnabled = false`) và được sim tự dời theo đường thẳng, 4 m/s, tới chỗ treo riêng của nó dưới nắp bể, vừa đi vừa quay miệng lên; tới nơi thì `landed`. Vì vậy cá đã câu không cản và không bị cá khác đẩy. Ván lưu giữa lúc kéo thì khi mở lại con cá đó đã ở chỗ treo.
- Xu (món Thả xu) nhìn nghiêng là một thanh hai đầu tròn, dài 0,72 và dày 0,12. Hai đầu chịu lực nước riêng như cái vòng, và có thêm một lực xoắn dựng xu lên cạnh (`_edgeUp`, đầu nào lên trên cũng được), nên khi nước lặng xu chìm dựng đứng.
- Ống heo (`Bank`) là một khối đặc năm cạnh: hộp rộng 0,9 dưới mái hai dốc, cao 1,7 tính từ nóc. Khe là đỉnh mái và không phải lỗ thật, nên không xu nào chui vào hay kẹt trong khe; xu nằm ngang trượt khỏi mái. Xu được tính khi nó dựng đứng (sin của góc từ 0,9, tức nghiêng dưới 26°) và đầu dưới của nó cách đỉnh mái dưới 0,3 trong 0,25 giây. Một khe nhận xu tiếp theo ngay, kể cả khi xu trước còn đang rơi.
- Xu đã tính thì ra khỏi vật lý như cá và được sim dời với cùng tốc độ tới chỗ của nó trong ống heo, vừa đi vừa quay nằm ngang: xu đầu nằm cách đáy 0,32, mỗi xu sau cao hơn 0,12, đủ chỗ cho 8 xu dưới mái. Sim nhớ ống heo của từng xu từ lúc nó được tính (`Piece.bank`), vì tâm của một xu nghiêng có thể gần ống bên cạnh hơn; thứ tự trong chồng là số xu của ống đó đang nằm thấp hơn. Ván lưu không có trường mới: xu đang rơi được lưu ở chỗ nó sẽ nằm, nên khi mở lại xu đó đã nằm trong ống, và ống heo của một xu là ống có tâm gần nó nhất.
- Tính điểm: vật phải nằm đúng chỗ đủ lâu (vòng 0,4 giây, bóng 0,5 giây; miệng cá cách lưỡi câu trống dưới 0,35 trong 0,5 giây; xu dựng đứng ở khe 0,25 giây). Vật đã tính thì không bị nước đẩy nữa.
- Vòng đã tính thì không rời cọc. Nó có thể được tính khi còn ở sát đỉnh cọc, mà nước vẫn đẩy các vòng chưa tính: chúng nâng mép nó hoặc đội nó từ dưới lên. Vì vậy khi mép cao của vòng vượt đỉnh cọc, sim không cho nó lên hay xoay tiếp và kéo nó xuống, càng vượt nhiều càng nhanh (`_keepOnPeg`, `_pullBack`). Lúc nào một vòng được tính thì không đổi. Trước đó 3 trên 1000 ván bấm ngẫu nhiên trên bể Free (seed 0–999) xong với một vòng đã tính nằm dưới đáy; nay không ván nào, cũng như trong 3000 ván khác trên bể đó, 3653 bể hằng ngày, 800 ván thử thách và 1680 ván Tank Lab (01/01/2027).
- Đoạn cuối của ván (#82): khi chỉ còn 2 vật chưa tính (`_ending`), `TankSim` giúp người chơi một chút, ở mọi chế độ. Số vật còn lại đếm từ các vật đã tính, nên ván dở mở lại theo đúng luật đó.
  - Câu cá và Thả xu: chỉ phải giữ nửa thời gian (0,25 và 0,125 giây), và tầm của lưỡi câu và của khe rộng thêm 0,05 (0,40 và 0,35). Đích dành cho màu khác, hoặc ống heo làm lệch thăng bằng, thì không giúp (`_helps`, #86): ở đó vật vẫn phải giữ đủ thời gian như trước, để phần giúp không làm người chơi phá luật.
  - Ring Toss và Water Hoops: nước đẩy ngang một vật đang ở ngay trên đích về phía giữa đích gần nhất, 1,5 m/s² cho vòng và 2,5 m/s² cho bóng (`_nudgeToTarget`), yếu dần khi cách giữa dưới 0,3 m. Vùng đẩy rộng 1 m mỗi bên, từ 0,3 m dưới tới 1,5 m trên đỉnh cọc hoặc vành. Chỉ đẩy về đích nhận được vật đó: đúng màu, rổ còn chỗ (4 bóng, vành hẹp 3), cọc không làm lệch luật thăng bằng; vật kia đang ở đúng chỗ trên đích thì đếm như đã tính. Luật tính điểm của hai món này giữ nguyên, vì nới nó không giúp gì: vật cuối chậm vì hiếm khi tới được đích, không phải vì không giữ đủ lâu.
  - Số đo (01/01/2027, người chơi giả lập bấm ngẫu nhiên, bể Free, 1000 ván mỗi món). "Phần của vật cuối" là tổng giây từ vật áp chót tới vật cuối, chia cho tổng giây của các ván; tác giả đặt đích là nhiều nhất 25%. Đo lại bằng `flutter test test/last_piece_test.dart --dart-define=ROUNDS=1000`, khoảng 4 phút.

    | | Ring Toss | Water Hoops | Câu cá | Thả xu |
    |---|---|---|---|---|
    | Phần của vật cuối, trước | 34% | 41% | 40% | 36% |
    | Phần của vật cuối, sau | 21% | 23% | 19% | 24% |
    | Trung vị một ván, trước (giây) | 422 | 166 | 310 | 258 |
    | Trung vị một ván, sau (giây) | 312 | 111 | 181 | 189 |
- Báo điểm: vật được tính khi còn đang rơi, nên tiếng, rung, số điểm trên màn hình và bảng kết quả đợi tới lúc nó chạm chỗ (`Piece.landed`). Các vật chạm chỗ cùng lúc được báo lần lượt, cách nhau 0,1 giây, để mỗi vật có tiếng và nhịp rung riêng. Đồng hồ và số lần bơm vẫn dừng lúc vật cuối được tính, và thoát ra hoặc đổ lại khi vật cuối đang rơi vẫn là xong ván.
- Báo va chạm: mỗi bước lấy cú va mạnh nhất giữa hai vật và cú va mạnh nhất vào cọc, rổ hoặc nền, từ 0,5 m/s trở lên, mỗi loại cách nhau ít nhất 0,08 giây. Va vào thành kính và nắp bể thì bỏ qua; vật đã tính mà còn đang rơi cũng vậy, vì lúc nó chạm chỗ đã có tiếng ghi điểm.
- Vật đang ở đúng chỗ: `holdOn(target)` là phần thời gian phải giữ mà một vật đã giữ được trên đích đó, từ 0 đến 1; `TankGame` đọc mỗi khung để vẽ quầng sáng. Đích dành cho màu khác thì luôn là 0. Đích đánh số theo thứ tự trong `TankConfig`.
- Báo suýt vào (`onNearMiss`): một vật rời đích sau ít nhất nửa thời gian phải giữ (`_nearMissShare`), cách nhau ít nhất 1 giây cho cả bể (`_nearMissGap`). Không báo khi vật được tính, khi đích dành cho màu khác, và khi con cá mất lưỡi câu vì cá khác vừa cắn. Chỉ ghi lại, không đổi vật lý hay luật tính điểm. Người chơi giả lập bấm ngẫu nhiên, 20 ván mỗi món trên bể Free, suýt vào trung bình 0,35 lần mỗi ván ở Ring Toss, 0,15 ở Water Hoops, 9 ở Câu cá và 7 ở Thả xu (01/01/2027). Với đoạn cuối của #82, 100 ván mỗi món: 0,5; 0,15; 9 và 4. Ở đoạn cuối, thời gian phải giữ của cá và xu còn một nửa, nên nửa thời gian đó cũng vậy.
- Các hằng số cảm giác nằm ở đầu `lib/game/tank_sim.dart` và chưa được chỉnh trên máy thật.

### 4.2 TankConfig

`TankSim` và `TankGame` nhận một `TankConfig` (`lib/game/tank_config.dart`): món, vị trí các đích, màu của từng vật và luật của bể. Bể hằng ngày, thử thách và Tank Lab dựng bể của mình bằng lớp này.

```dart
class TankConfig {
  const TankConfig.rings({required this.pegs, required this.pieceColors, this.pressLimit, this.balance, this.waterDrag = normalDrag});
  const TankConfig.hoops({required this.hoops, required this.pieceColors, this.pressLimit, this.narrow = false, this.waterDrag = normalDrag});
  const TankConfig.fishing({required this.lures, required this.pieceColors, this.pressLimit, this.waterDrag = normalDrag});
  const TankConfig.coins({required this.banks, required this.pieceColors, this.pressLimit, this.balance, this.waterDrag = normalDrag});
  factory TankConfig.free(Toy toy); // bể của chế độ Free: freeRings, freeHoops, freeFishing, freeCoins

  final Toy toy;
  final List<Peg> pegs;        // Ring Toss: Peg(x, base, top, {color})
  final List<Hoop> hoops;      // Water Hoops: Hoop(x, y, {color})
  final List<Lure> lures;      // Câu cá: Lure(x, y, {color}), lưỡi câu; không gọi là Hook vì dễ đọc nhầm thành Hoop
  final List<Bank> banks;      // Thả xu: Bank(x, y, {color}), ống heo; (x, y) là khe ở đỉnh mái
  final List<int> pieceColors; // mỗi vật một chỉ số trong bảng màu
  final int? pressLimit;       // luật: số lần bơm được phép
  final int? balance;          // luật của Ring Toss và Thả xu: độ lệch được phép giữa các cọc hoặc ống heo
  final bool narrow;           // luật của Water Hoops: mọi rổ của bể có vành hẹp
  final double waterDrag;      // nước kéo vật mạnh tới đâu, 1/s; bể thường là 2,0
  double get rimHalf;          // nửa bề rộng vành: hoopHalf hoặc narrowHoopHalf
  int get pieceCount => pieceColors.length;
  Map<String, Object?> toJson();
  bool get valid;              // một ván trên bể này luôn xong được mà không phá luật
}
```

- Bốn constructor có tên, nên không dựng được bể trộn đích của hai món. Constructor của mỗi món chỉ nhận các luật món đó có.
- Về hình học, config chỉ mang vị trí đích. Kích thước của bể, sàn, vòi, vật, thân cọc, vành và lưới là hằng chung trong cùng file; vành có hai cỡ, `hoopHalf` 0,52 và `narrowHoopHalf` 0,46, và `narrow` chọn cỡ cho cả bể; đế cọc còn viết thẳng trong sim và phần vẽ. File này không import forge2d, nên mã chỉ dùng `TankConfig` test được mà không cần `initializeForge2D()`.
- Màu của từng vật được ghi rõ, không suy từ số vật. Bể Free của Ring Toss có 10 vòng 5 màu, của Water Hoops có 8 bóng 4 màu, của Câu cá có 6 cá 4 màu, của Thả xu có 8 xu 4 màu.
- `toJson()` là dấu nhận dạng của bể: hai bể là một khi JSON trùng nhau (mục 5). Trường luật chỉ được ghi khi bể có luật đó, nên bể không luật cho ra đúng JSON như trước khi có luật. `waterDrag` cũng vậy: chỉ được ghi khi khác 2,0. `lures` chỉ được ghi ở bể câu cá và `banks` chỉ ở bể thả xu, nên JSON của bể các món cũ giữ nguyên. Không có `fromJson`: app không dựng bể từ dữ liệu đã lưu (mục 4.9).
- `valid` cho biết một ván trên bể này có luôn xong được không, và xong được mà không phá luật: không vật nào kẹt, các đích chứa hết số vật, và luật của bể giữ được về cấu trúc. Nó không xét độ khó. Nó chỉ trả đúng hoặc sai. `TankSim` và các constructor không gọi nó và không ném lỗi với bể không hợp lệ. Bộ sinh bể hằng ngày gọi nó (mục 4.3), test của thử thách gọi nó (mục 4.7), và các nút của Tank Lab gọi nó (mục 4.9).
- Không tạo lớp cha hay interface cho "món đồ chơi". Đã xét lại khi làm món thứ ba (#42) và giữ nguyên: ba món dùng chung gần hết `TankSim` (nước, bơm, va chạm, lưu ván) và chỉ khác ở hình của vật, phép kiểm đích và việc sau khi tính. Chỗ mà mỗi món làm một kiểu (đích, hình của vật, lực nước, phép kiểm đích, thời gian giữ) là `switch (toy)` đủ nhánh, nên thêm món thì trình biên dịch chỉ ra chỗ phải sửa. Chỗ chỉ một món có là `if (toy == …)`: của Câu cá là lực dựng đầu và việc ghi lưỡi câu đang bận; của Thả xu là lực dựng xu, việc ghi ống heo của xu, việc đếm xu theo ống heo đó, và việc lưu xu đang rơi ở chỗ nó sẽ nằm. Hai món này chung nhau việc đưa vật đã tính ra khỏi vật lý rồi dời nó tới chỗ (`_carried`, `_carry`). Xét lại lần nữa khi làm món thứ tư (#43) và vẫn giữ nguyên: Thả xu chỉ thêm một nhánh vào mỗi `switch (toy)` và dùng lại việc dời vật của Câu cá.

Luật của `valid` là số đo, không phải hình học. Người chơi giả lập bấm một bơm ngẫu nhiên 0,2–1,6 giây rồi nghỉ 0,2–1,7 giây; một họ bể đạt khi mọi ván xong trong 3600 giây mô phỏng. Số đo và lý do của từng luật nằm ở #31. Các số đo trong mục này có từ trước khi đoạn cuối được giúp (#82, mục 4.1), nên thời gian nay ngắn hơn. Đo lại ngày 01/01/2027 với đoạn cuối mới, mọi ván đều xong: 1000 ván trên mỗi bể Free, 20 ván trên mỗi bể Tank Lab (1920 ván, lâu nhất 1818 giây), và 6400 ván trên bể vành hẹp hợp lệ sinh ngẫu nhiên (lâu nhất 3189 giây). Các ngưỡng giữ nguyên.

| | Ring Toss | Water Hoops | Câu cá | Thả xu |
|---|---|---|---|---|
| Lưới | mọi vị trí là bội của 0,1 m | như bên | như bên | như bên |
| Số vật | 3–10 | 3–8 | 3–6 | 3–8 |
| Số đích | ít nhất 1 cọc | theo chỗ chứa: ít nhất 2 rổ | ít nhất 1 lưỡi câu | ít nhất 1 ống heo |
| Chỗ chứa | cọc nào cũng chứa hết số vòng: cao từ 0,4 + 0,2 × số vòng, và không quá 2,4 | tổng chỗ từ số bóng + 4, mỗi rổ 4 chỗ | lưỡi câu nào cũng nhận lần lượt mọi con cá; dưới nắp bể có 6 chỗ treo | ống heo nào cũng chứa hết 8 xu |
| x của đích | 1,0–5,0, trừ 1,7 và 4,3 | 0,7–0,9; 1,2–4,8; 5,1–5,3 | 0,5–5,5 | 1,4–4,6 |
| Độ cao | đế 2,4–5,0 | vành 4,6–8,0 | 3,0–8,0 | khe 3,6–7,4 |
| Hai đích | cách nhau từ 2,2; hoặc từ 1,7 khi hai đế lệch từ 1,6 | cách nhau từ 1,8 | cách nhau từ 0,8 theo mọi hướng | cách nhau từ 1,2; hoặc lệch dọc từ 2,0 |
| Đích dễ tới | – | – | mỗi màu cá có ít nhất một lưỡi câu nhận nó ở x tới 1,5, x từ 4,5, hoặc y từ 6,5 | mỗi màu xu có ít nhất một ống heo nhận nó với khe từ 5,6 |
| Giữa bể | – | rổ có x 2,3–3,7 thì vành từ 6,0. Bể vành hẹp: không rổ nào ở x 2,8–3,2 | – | – |
| Nước (`waterDrag`) | 1,3–3,0 | 1,3–3,0. Dưới 2,0 thì không rổ nào áp thành (x 0,7–0,9 và 5,1–5,3). Bể vành hẹp: chỉ 2,0 | 1,3–3,0 | 1,3–3,0 |

- Hàm đổi mọi số sang phần mười mét rồi so trên số nguyên. So bằng double thì sai: `4.8 - 3.0 >= 1.8` và `6.6 - 4.2 >= 2.4` đều cho `false`, nên hai bể Free sẽ trượt luật của chính mình. Vì vậy vị trí lệch lưới 0,1 m là không hợp lệ, và thử thách, Tank Lab chỉ đặt đích theo bước 0,1 m.
- Các ngưỡng đo với kích thước hiện tại của bể, vật và đích. Đổi một kích thước trong `tank_config.dart` thì phải đo lại.
- Hàm không xét chỉ số màu của vật và của đích. Chỉ số ngoài bảng màu làm phần vẽ lỗi. Mọi bể của app lấy màu từ mã, và test của thử thách và của Tank Lab kiểm chỉ số.
- Hai luật của cọc đến từ lần chạy 10 năm bể hằng ngày (mục 4.3). Hai cọc gần nhau và ngang tầm thì hai chồng vòng thành một cái kệ hẹp hơn một vòng, và vòng nằm trên kệ không rời, vì giữa bể nước gần như đứng yên: cách 2,0 thì khoảng 2% số ván kẹt, cách 2,2 thì không ván nào trong 600. Ở x 1,7 và 4,3, đế cọc cách thành kính 1,08, vừa một vòng rộng 1,10 nằm kẹt.
- Chưa đo: đế cọc 2,4 mới có số đo ở một vị trí (bể Free của Ring Toss); cọc cao khác 2,4 trong bể nhiều cọc; hai cọc ngang tầm, cân giữa bể, cách nhau 2,3–2,8 (mới đo lệch tâm). Tank Lab không cho chỉnh các số này.

**Số đo của nước** (30/12/2026, máy phát triển, cùng người chơi giả lập). Các ngưỡng khác của `valid` được đo ở 2,0.

| `waterDrag` | Bể | Ván | Kết quả |
|---|---|---|---|
| 1,0 | bảy bể mẫu của cả hai món | 33 mỗi bể, hạn 3600 giây | 5 ván không xong, đều ở bể 1 hoặc 2 cọc với 10 vòng |
| 4,0 và 5,0 | như trên | như trên | 56 và 97 ván không xong; vật lơ lửng dưới nắp bể |
| 1,3 | bể Ring Toss hợp lệ bất kỳ | 700, hạn 12 giờ | xong hết; trung vị 775 giây, lâu nhất 4482 |
| 1,3 | bể Water Hoops không có rổ áp thành | 1800, hạn 6 giờ | xong hết; trung vị 134 giây, lâu nhất 869 |
| 3,0 | bể Ring Toss hợp lệ bất kỳ | 700, hạn 12 giờ | xong hết; trung vị 681 giây, lâu nhất 7702 |
| 3,0 | bể Water Hoops hợp lệ bất kỳ | 700, hạn 12 giờ | xong hết; trung vị 123 giây, lâu nhất 3234 |

Luật "nước loãng thì không rổ áp thành" đến từ một bể có rổ ở x 0,9; 2,9; 5,3 với vành 5,0; 8,0; 6,4: ở 1,3, 109 trên 150 ván không xong trong 6 giờ, còn ở 2,0 thì xong hết trong 2039 giây. Bóng không kẹt; nước loãng gần như không đưa nó vào được các rổ đó.

**Số đo của Câu cá** (#42, 30/12/2026, máy phát triển, cùng người chơi giả lập, hạn 3600 giây, nước 2,0).

| Bể | Ván | Kết quả |
|---|---|---|
| bể Free | 100 | xong hết; trung vị 317 giây, lâu nhất 907 |
| 200 bể có ba lưỡi câu đặt ngẫu nhiên trong vùng hợp lệ, 6 cá | 600 | xong hết; trung vị 597 giây, p95 1711, lâu nhất 2769 |
| 100 bể như trên, 3 cá | 300 | xong hết; trung vị 448 giây, lâu nhất 2354 |
| bể một lưỡi câu, 6 cá, 42 vị trí (x 0,5–3,0; y 3,0–7,5) | 10 mỗi bể | 38 trên 420 ván không xong; trung vị của ván xong 437–3462 giây tùy vị trí, chậm nhất ở x 2,0–3,0 với y 3,0–5,0 |
| ba lưỡi câu trùng một chỗ, 6 cá, 30 vị trí (x 1,0–3,0; y 4,0–6,5) | 10 mỗi bể, hạn 4 giờ | xong hết, nhưng 44 trên 300 ván lâu hơn 3600 giây; lâu nhất 11519, ở x 2,0 với y 4,5 |
| ba lưỡi câu trong vùng nước lặng (x 1,5–4,5; y 4,0–5,5), cách nhau từ 1,0; 1,5; 2,0 | 600 mỗi mức, hạn 4 giờ | lâu nhất 3466; 4031; 1835 giây. Ở mức 1,5 có một ván lâu hơn 3600 giây |

- Không ván nào kẹt theo nghĩa của Ring Toss và Water Hoops, vì trong bể không có gì giữ cá lại. Ván chậm là vì miệng cá hiếm khi dừng đủ lâu ở lưỡi câu: ở giữa bể, dưới 5,5, nước gần như đứng yên.
- Thêm lưỡi câu không làm ván chậm đi, vì lưỡi câu không chắn gì. Vì vậy chỉ cần một lưỡi câu dễ tới là ván xong trong giờ, dù các lưỡi câu khác ở đâu. `valid` đòi điều đó cho từng màu cá, để ván xong được cả khi người chơi giữ luật đúng màu.
- Hai lưỡi câu cách nhau dưới 0,8 thì một miệng cá có thể ở trong tầm của cả hai (tầm lớn nhất 0,40), và cá luôn vào lưỡi câu đứng trước trong danh sách. Nếu hai lưỡi câu dành cho hai màu thì người chơi không giữ luật được, nên `valid` không nhận.

Đo lại cho #86 (02/01/2027, với đoạn cuối của #82, hạn 3600 giây, 6 cá). Dò một lưỡi câu ở 66 chỗ (x 0,5–3,0; y 3,0–8,0; 8 ván mỗi chỗ, nước 2,0): ở x 0,5–1,5 hoặc y từ 6,5 thì mọi ván xong, lâu nhất 1972 giây; ở x 2,0–3,0 với y tới 6,0 thì 15 ván không xong, mọi ván đó có y tới 4,5. Sau đó 4500 ván trên bể `valid` sinh ngẫu nhiên, 500 mỗi ô, hạn 4 giờ. Mọi ván xong trong 3600 giây; mỗi ô ghi trung vị và lâu nhất (giây):

| Nước | 1 lưỡi câu | 2 | 3 |
|---|---|---|---|
| 1,3 | 639; 2860 | 421; 1722 | 296; 1202 |
| 2,0 | 474; 1661 | 300; 1362 | 215; 917 |
| 3,0 | 491; 2942 | 323; 2759 | 230; 3048 |

- Tầm cắn 0,30 cho trung vị 475 giây trên bể dò đầu tiên (40 ván); 0,35 cho 358 giây, gần với Ring Toss, nên được chọn. Trong sáu cách đặt ba lưỡi câu (60 ván mỗi cách, trung vị 317–563 giây), bể Free dùng cách nhanh nhất.
- Chưa đo: người thật; cảm giác trên máy thật. Kích thước con cá, lực dựng đầu và tốc độ kéo là số khởi đầu.

**Số đo của Thả xu** (#43, 30/12/2026, máy phát triển, cùng người chơi giả lập, hạn 3600 giây, nước 2,0, 8 xu).

| Bể | Ván | Kết quả |
|---|---|---|
| bể Free | 400 | xong hết; trung vị 261 giây, lâu nhất 767 |
| hai cách đặt gần nhất với bể Free | 400 mỗi cách | xong hết; trung vị 264 và 283 giây, lâu nhất 1068 và 963 |
| sáu cách đặt ba ống heo giữa hai vòi (x 1,9–4,1), kể cả bể Free | 100 mỗi cách | xong hết; trung vị 256–360 giây, lâu nhất 647–940 |
| bể Free với 3 tới 7 xu | 4 mỗi số xu | xong hết |
| ba ống heo ở chỗ ba rổ của bể Free Water Hoops, trên hai vòi; chưa có lực dựng xu, tầm 0,2 | 10 | 7 ván không xong; giữ một bơm thì xu chỉ lên tới 3,0, vì đáy ống heo chắn ngay trên vòi |

- Ống heo đứng giữa hai vòi (x của khe 2,2–3,8, hai vòi ở 0,9 và 5,1), để tia nước đưa xu lên dọc hai thành kính rồi xu rơi xuống giữa bể. Đặt trên vòi thì xu bị ép vào đáy ống heo.
- Các số cảm giác được dò trên hai cách đặt giữa hai vòi, 10 tới 20 ván mỗi mức, khi ống heo còn cao 1,6. Không có lực dựng xu, tầm 0,2: trung vị 1431 và 1609 giây. Thêm lực dựng 0,2: 802 và 637. Thêm nữa tầm 0,25: 494 và 385; tầm 0,3: 225 và 236, ngang Water Hoops, nên được chọn. Lực kéo xu nằm ngang (dấu ngược) làm không ván nào xong.
- Xu là thanh dài 0,72 và ống heo là vật cứng, nên một khe hẹp giữa hai ống heo giữ được xu. Đo cho #86 (02/01/2027, với đoạn cuối của #82, 8 xu): 2600 cặp ống heo đặt ngẫu nhiên, một ván mỗi cặp, hạn 3600 giây. 17 ván không xong, và cả 17 có hai ống heo cách nhau 0,9 hoặc 1,0 theo chiều ngang, lệch dọc dưới 1,7: xu nằm trong khe rộng tới 0,1 giữa hai ống. Cách từ 1,2 thì không ván nào kẹt trong 1662, lệch dọc từ 1,7 thì không ván nào trong 763 ở khoảng cách dưới 1,2. `valid` đòi lệch dọc 2,0, bằng hai ống gần nhau nhất của bể Free.
- Ống heo thấp mà đứng một mình thì ván quá lâu: dò 72 chỗ (6 ván mỗi chỗ), khe ở 3,6–4,0 có ván không xong trong 3000 giây, khe từ 5,6 với x từ 1,0 thì lâu nhất 1860. Khe trên 7,4 thì nước loãng khó đưa xu qua: ở 1,3, 3 trên 700 ván một ống heo không xong, cả ba có khe ở 7,9–8,0.
- 4500 ván trên bể `valid` sinh ngẫu nhiên, 500 mỗi ô, hạn 4 giờ, mọi ván xong trong 3600 giây; trung vị và lâu nhất (giây):

| Nước | 1 ống heo | 2 | 3 |
|---|---|---|---|
| 1,3 | 849; 3090 | 512; 1760 | 367; 1577 |
| 2,0 | 434; 1330 | 296; 903 | 229; 698 |
| 3,0 | 401; 2249 | 268; 2508 | 196; 853 |

- Chưa đo: người thật; cảm giác trên máy thật. Kích thước đồng xu, lực dựng xu, tầm của khe và thời gian giữ là số khởi đầu.

**Luật (#33).** Luật là ràng buộc thêm trên một bể, dành cho thử thách (mục 4.7) và bể hằng ngày (mục 4.3). Bể Free và bể Tank Lab không có luật.

- **Luật chỉ chấm.** Trừ vành hẹp, vật lý và cách tính điểm giữ y như ván không luật. Khi người chơi phá luật, `TankSim.broken` bật và không tắt lại; ván vẫn chơi tiếp và vẫn tới `done`. Phá luật thì ván chỉ còn 1 sao, và màn chơi báo ngay (mục 4.7). Không chọn kiểu "vật phá luật không được tính": vật đã tính thì nước không đẩy nữa, nhưng nó vẫn là vật rắn. Một vật sai màu nằm trong đích sẽ bị vật đúng màu đè lên và kẹt mãi, nên ván không xong được.
- **Trường rời, ghép được.** Mỗi luật là một trường tùy chọn và một phép kiểm; không có lớp cho luật. Một bể được có nhiều luật. Enum `Rule` trong `challenges.dart` chỉ gọi tên luật chính của một bể có sao.
- **Đúng màu** (`color` của `Peg`, `Hoop`, `Lure` và `Bank`). Mỗi đích có nhiều nhất một màu, là một chỉ số trong bảng màu của vật. Đích không màu nhận mọi vật; đích có màu chỉ nhận vật cùng màu. Một bể được trộn hai loại đích, và nhiều đích được chung một màu. Cờ bật lúc một vật được tính trên đích khác màu.
- **Giới hạn bơm** (`pressLimit`). Cờ bật lúc bắt đầu lần bơm thứ n+1. Đếm như `presses`: mỗi bơm một lần, bơm sau khi xong ván không tính. Bơm không bao giờ bị khóa.
- **Thăng bằng** (`balance`, Ring Toss và Thả xu). Sau mỗi bước mô phỏng có vòng được tính, số vòng đã tính trên cọc nhiều nhất và cọc ít nhất lệch nhau quá `balance` thì cờ bật. Hai vòng được tính trong cùng một bước thì đếm cả hai rồi mới so, để kết quả không phụ thuộc thứ tự duyệt. Số vòng trên mỗi cọc được đọc từ vị trí các vòng đã tính (cọc gần nhất theo x), nên ván khôi phục tính tiếp được mà không lưu thêm gì. Xu thì đếm theo ống heo mà nó đã vào (`Piece.bank`), vì xu nghiêng lúc được tính có thể ở gần ống bên cạnh hơn; ván khôi phục đọc ống heo của xu từ chỗ nó nằm.
- **Vành hẹp** (`narrow`, chỉ Water Hoops). Luật duy nhất đổi bể chứ không chấm: mọi rổ của bể có vành `narrowHoopHalf` 0,46 (miệng 0,80, so với 0,92). Chỉ vành thu lại; đáy lưới giữ `netBottomHalf` 0,38 và lưới vẫn sâu 1,8. Bóng được tính khi cách tâm rổ dưới nửa vành trừ 0,10. Bể thường giữ đúng số 0,42 viết trong `TankSim`: `hoopHalf - 0.1` là một double khác, và bảy mã băm của `trace_test.dart` không được đổi. Luật này không phá được, nên không bật `broken`.
- **Thời điểm.** Đúng màu và thăng bằng dùng thời điểm "được tính" của sim, khi vật còn đang rơi, không đợi "chạm chỗ" (`Piece.landed`).
- **Vẽ.** Đích có màu mang màu của vật và treo một huy hiệu có ký hiệu của màu đó (`design-system.md`, mục 3.3). Các luật khác không có gì trên bể: màn chơi ghi luật bằng chữ trên thẻ luật và đếm số lần bơm trên thanh (`design-system.md`, mục 9.4 và 9.15).
- **Một cờ.** `broken` không ghi luật nào bị phá. Mỗi bể có sao chỉ có một luật phá được, nên biết được lý do từ config. `TankGame.tally` báo số lần bơm và `broken` cho màn chơi trong cùng một tín hiệu, để hai số không bao giờ lệch nhau.

| Luật | Bể hợp lệ (`valid`) khi |
|---|---|
| Đúng màu | Màu nào của vật cũng có đích nhận. Water Hoops: một rổ chắc chắn tính được 3 bóng, nên số bóng mỗi màu không quá 3 × số rổ màu đó; phần dư của mọi màu phải vừa các rổ không màu, mỗi rổ 3 bóng. Câu cá và Thả xu: mỗi màu có một đích dễ tới nhận nó (bảng trên) |
| Thăng bằng | Ít nhất 2 cọc hoặc 2 ống heo, `balance` từ 1. Không đi cùng đích có màu, vì màu đã định số vật mỗi đích. Thả xu: mọi ống heo có khe từ 5,6, vì ống nào cũng phải có xu |
| Giới hạn bơm | `pressLimit` từ 1. Không xét n có đủ để xong hay không: đó là việc cân độ khó của thử thách (mục 4.7) |
| Vành hẹp | Mọi luật của Water Hoops trong bảng trên, và không rổ nào có x 2,8–3,2 |

Số đo với người chơi giả lập trên ván thường, không luật nào được áp (27/12/2026, seed 0–99; chi tiết ở #33): chỉ bấm một bơm thì 95–100% số vật vào đích bên kia, nên chọn bơm lái được vật. Bấm ngẫu nhiên thì gần như không ván nào đúng màu hết (0 trên 100 với 10 vòng hoặc 8 bóng), và chỉ 2 ván 10 vòng không bao giờ lệch quá 1. Số lần bơm trung vị: 205 (10 vòng), 95 (8 bóng). Người thật mới chơi một bể đúng màu 4 vòng (tác giả, #33).

**Số đo của vành hẹp** (27/12/2026, máy phát triển, cùng người chơi giả lập, hạn 3600 giây trừ khi ghi khác). Chưa người thật nào chơi bể vành hẹp.

Chọn cỡ, trên vị trí ba rổ của bể Free, 100 seed mỗi ô. Mỗi ô ghi số ván không xong và trung vị (giây):

| Nửa vành | Miệng | 8 bóng | 6 bóng | 4 bóng | Lưới tính được 4 bóng |
|---|---|---|---|---|---|
| 0,52 (vành thường) | 0,92 | 0; 177 | 0; 126 | 0; 85 | có |
| 0,48 | 0,84 | 0; 187 | 0; 130 | 0; 101 | có |
| 0,46 | 0,80 | 0; 233 | 0; 158 | 0; 106 | có |
| 0,44 | 0,76 | 4; 300 | 1; 179 | 0; 117 | không |
| 0,42 | 0,72 | 3; 318 | 0; 185 | 1; 123 | không |

Cỡ được chọn là cỡ nhỏ nhất trong 0,44; 0,46; 0,48 mà lưới vẫn tính được 4 bóng và không ván nào kẹt: 0,46.

- **Rổ hẹp ở giữa bể làm kẹt bóng.** Trên bể hợp lệ theo luật của vành thường, sinh ngẫu nhiên (hai ván mỗi bể), vành 0,46 để lại 14 ván không xong trên 2000; vành thường 0 trên 2000. Vành 0,48 cũng để lại 9 ván như vậy trên 3600, nên nới vành không giải quyết được. Mọi ván kẹt cùng một kiểu: rổ có x 2,8–3,2 đã tính 3 bóng, bóng thứ tư nằm trong miệng rổ, tâm thấp hơn vành 0,05–0,13, tức là cao hơn vạch tính điểm (thấp hơn vành 0,15), và không rời. Trong lưới hẹp các bóng xếp thẳng hơn nên bóng thứ tư nằm cao hơn; ở hai bên bể tia nước nhấc được nó ra, còn giữa bể thì nước quá yếu.
- **Vùng kẹt là x 2,8–3,2.** Bể 3 rổ 8 bóng, 400 ván cho mỗi vị trí của rổ giữa: số ván kẹt trong miệng rổ đó là 7, 7, 4, 9, 8 ở x 2,8; 2,9; 3,0; 3,1; 3,2, và 0 ở x 2,5–2,7 và 3,3–3,5. Đo thêm 2000 ván cho mỗi vị trí 2,6; 2,7; 3,3; 3,4: không ván nào kẹt. Bể 2 rổ 4 bóng có một rổ trong vùng đó cũng kẹt (6 trên 2000 ván). Cùng họ bể với vành thường: 0 ván kẹt trên 4400.
- **Với luật đó, mọi ván xong.** 6400 ván trên bể vành hẹp hợp lệ sinh ngẫu nhiên (bể bất kỳ; 3 rổ 8 bóng; 2 rổ 3–4 bóng), hạn 4 giờ: không ván nào không xong. Trung vị 147, 307 và 148 giây; p99 994, 1887 và 924 giây.
- **Bể vành hẹp có ván rất chậm.** Một ván trong 6400 cần 13568 giây: bể có hai rổ áp thành với vành 8,0 và 8 bóng; vành thường xong bể đó trong 248 giây. Lưới hẹp thường chỉ tính 3 bóng, nên 8 bóng cần cả ba rổ, kể cả rổ khó vào nhất. Trên 8000 ván của họ 3 rổ 8 bóng ở mép vùng kẹt, 3 ván cần hơn 3600 giây (lâu nhất 4762). `valid` không xét độ khó; vì vậy hai thử thách vành hẹp (mục 4.7) chỉ có 4 và 6 bóng, và vành cao nhất là 6,4.
- Vì luật này, bố cục ba rổ của bể Free (rổ giữa ở x 3,0) không hợp lệ cho bể vành hẹp. Bể vành hẹp 3 rổ có rổ giữa ở x 2,5–2,7 hoặc 3,3–3,5, nên luôn có một rổ áp thành: ví dụ x 0,8; 2,7; 4,6.
- Chưa đo: người chơi có chủ đích; vành hẹp ghép với đúng màu (mỗi rổ được tính là 3 bóng cho từng màu, mà lưới hẹp cũng thường chỉ tính 3); ngưỡng tính điểm theo chiều ngang không có tác dụng trong ván thật, vì bóng trong lưới không bao giờ lệch tâm quá 0,15; test của nó giữ một quả bóng đứng yên ngoài vật lý.

### 4.3 Bể hằng ngày

`lib/game/daily.dart` sinh bể của từng ngày. Nút "Hôm nay" trên kệ mở `PlayScreen(toy, Mode.daily)`; không có màn riêng.

```dart
int dayKey(DateTime time);                 // yyyymmdd theo giờ máy
RuledTank dailyTank(Toy toy, int day);     // drawDaily(toy, day) ?? thử thách đầu tiên của món
RuledTank? drawDaily(Toy toy, int day);    // null khi 100 lượt rút đều không hợp lệ
```

- Khóa của ngày là ngày **theo giờ máy người dùng**, dạng `yyyymmdd`, cùng dạng với `ads.day` (mục 5). `dayKey` gọi `toLocal()` rồi đọc năm, tháng, ngày. Không dùng múi giờ cố định (lỗi `Asia/Seoul` của Retro Toy). Người gọi truyền thời điểm vào; `daily.dart` không đọc đồng hồ.
- `dailyTank(toy, ngày)` là hàm thuần: cùng ngày cho cùng bể và cùng mốc trên mọi máy. Nó trả một `RuledTank` (mục 4.7): bể, luật và mốc 3 sao. Bộ sinh số là xorshift 32 bit tự viết, vì `dart:math Random` không cam kết cho cùng dãy số giữa các nền tảng và phiên bản. Seed là `(day * 0x9E3779B1 + hằng của món * 0x85EBCA6B) & 0xFFFFFFFF`, bằng 0 thì thành 1, rồi bỏ 8 số đầu. Hằng của món ghi rõ trong một `switch` (`rings` là 1, `hoops` là 2, `fishing` là 3, `coins` là 4), nên đổi thứ tự enum `Toy` không làm đổi bể. Phép nhân vượt 2⁵³: bể chỉ trùng nhau trên máy có int 64 bit (Android, iOS, máy test), không trùng trên web.
- Mọi vị trí bám lưới 0,1 m và được tính từ số nguyên bằng một phép chia (`n / 10`), nên JSON của bể trùng nhau trên mọi bộ xử lý. Đỉnh cọc là `(đế + 24) / 10`, không phải `base + 2.4`: `4.9 + 2.4` cho 7.300000000000001.
- Cách sinh: rút luật, số vật, số đích và màu của đích một lần, rồi rút vị trí các đích trong khoảng rút bên dưới và đưa bể qua `valid` (mục 4.2). Không đạt thì chỉ rút lại vị trí, tối đa 100 lượt; hết lượt thì `drawDaily` trả `null` và `dailyTank` trả thử thách đầu tiên của món; không ngày nào trong mười năm đầu cần tới nó. `valid` là luật duy nhất, bộ sinh không có bộ luật riêng. Bể 3 cọc trượt `valid` nhiều hơn bể 2 cọc (61% so với 19% số lượt); nếu rút lại cả bể thì ngày 3 cọc chỉ còn khoảng 19% thay vì một phần ba.
- Mỗi bể một luật chính (#84), để bể hằng ngày khác với chơi tự do. Không có `waterDrag`, không đòi khác hôm qua: hai ngày liền có thể cùng luật.

| | Ring Toss | Water Hoops |
|---|---|---|
| Luật, các luật chia đều số ngày | đúng màu, giới hạn bơm, thăng bằng (`balance` 2) | đúng màu, giới hạn bơm, vành hẹp kèm giới hạn bơm |
| Số vật | 6–10 vòng, màu `i % 5`. Đúng màu: 6 vòng, hoặc 4 vòng trên một nửa số bể 2 cọc | 5–8 bóng, màu `i % 4`. Đúng màu: 4 hoặc 6. Vành hẹp: 4–6 |
| Số đích | 2 cọc cho hai phần ba số ngày, 3 cọc cho phần còn lại, ở mọi luật | luôn 3 rổ |
| Màu của đích | đúng màu: mỗi cọc một màu khác nhau, rút từ 5 màu, và số vòng mỗi màu bằng nhau | đúng màu: hai rổ bên hai màu khác nhau, rút từ 4 màu; rổ giữa không màu |
| x | 2 cọc: 1,3–4,7 và cách nhau từ 2,2, đều trên các cặp (trái, phải) qua được `valid`: 91 cặp, trừ 17 cặp có cọc ở 1,7 hoặc 4,3. 3 cọc: cố định 1,3; 3,0; 4,7 | cố định 1,2; 3,0; 4,8. Vành hẹp: rổ giữa ở 2,5–2,7, hai rổ kia cách nó từ 1,8 (rổ trái ở 0,7–0,9, rổ phải ở 4,3–4,8 hoặc 5,1–5,3); một nửa số ngày thì soi gương |
| Độ cao | cọc luôn cao 2,4. 2 cọc: mỗi đế 2,6–5,0. 3 cọc: cao-thấp-cao hoặc thấp-cao-thấp, mỗi kiểu một nửa số ngày; đế thấp 2,6–3,4, đế cao 4,2–5,0 | vành hai rổ bên 4,6–8,0; vành rổ giữa 6,0–8,0. Vành hẹp: không vành nào quá 7,0, vì rổ hẹp áp thành với vành cao có ván rất chậm (mục 4.2) |

| | Câu cá (#86) | Thả xu (#86) |
|---|---|---|
| Luật, các luật chia đều số ngày | đúng màu, giới hạn bơm | đúng màu, giới hạn bơm, thăng bằng (`balance` 2) |
| Số vật | giới hạn bơm: 4–6 cá, màu `i % 4`. Đúng màu: 4 hoặc 6 | giới hạn bơm: 5–8 xu; thăng bằng: 6–8; màu `i % 4`. Đúng màu: 4 hoặc 6 |
| Số đích | luôn 3 lưỡi câu | luôn 3 ống heo |
| Màu của đích | như Water Hoops: hai đích bên hai màu khác nhau, rút từ 4 màu; đích giữa không màu | như bên |
| x | trái 0,6–1,5; giữa 2,5–3,5; phải 4,5–5,4 | trái 1,4–1,8; giữa 3,0; phải 4,2–4,6 |
| Độ cao | hai bên 3,5–7,2; giữa 5,0–7,2. Cao hơn thì cá treo dưới nắp che mất lưỡi câu | 4,0–7,4, ít nhất một ống heo từ 5,6. Đúng màu: hai ống heo bên từ 5,6. Thăng bằng: cả ba từ 5,6 |

- Khoảng rút hẹp hơn `valid`, vì đích đứng trên vòi hoặc áp thành làm ván chậm hơn.
- **Mốc và giới hạn bơm là công thức (#84).** Bảng tính sẵn thì phải phát hành lại khi hết bảng, còn đo trên máy người dùng thì mỗi máy một số. Công thức chỉ dùng số nguyên, nên mọi máy ra cùng một mốc:

| | `goal`, với n vật | `pressLimit` |
|---|---|---|
| Ring Toss, mọi luật | 40 + 5n | `goal` × 5/3, tròn đến 5 |
| Water Hoops, giới hạn bơm | 5 + 5n | như trên |
| Water Hoops, đúng màu | 10 + 5n | – |
| Water Hoops, vành hẹp | 15 + 5n | như trên |
| Câu cá và Thả xu, mọi luật | 20 + 5n | như trên |

- Mốc khoảng 1,5 lần và giới hạn khoảng 2,5 lần trung vị của người chơi "cẩn thận", như ở thử thách (mục 4.7). Số đo (02/01/2027, máy phát triển; 80 bể rút ngẫu nhiên mỗi loại, 2 lần mỗi bể; "cụt" là 48 lần thử liền đều phá luật):

| Loại bể | Trung vị số lần bơm theo số vật | Cụt, trên 160 ván |
|---|---|---|
| Ring Toss, giới hạn bơm | 6: 45; 7: 51; 8: 51; 9: 56; 10: 57 | 0 |
| Ring Toss, thăng bằng 2 | 6: 42; 7: 51; 8: 55; 9: 57; 10: 63 | 6 |
| Ring Toss, thăng bằng 1 (không dùng) | 6: 63; 7: 44; 8: 59; 9: 59; 10: 67 | 26 |
| Ring Toss, đúng màu, 2 cọc | 4: 39; 6: 51 | 11 |
| Ring Toss, đúng màu, 3 cọc | 6: 50 | 25 |
| Water Hoops, giới hạn bơm | 5: 21; 6: 24; 7: 26; 8: 30 | 0 |
| Water Hoops, đúng màu, rổ giữa không màu | 4: 19; 6: 28 | 22 |
| Water Hoops, đúng màu, ba màu (không dùng) | 6: 27 | 66 |
| Water Hoops, vành hẹp | 4: 24; 5: 24; 6: 32 | 0 |
| Câu cá, giới hạn bơm | 4: 25; 5: 30; 6: 32 | 0 trên 240 |
| Câu cá, đúng màu, lưỡi câu giữa không màu | 4: 28; 6: 37 | 4 |
| Thả xu, giới hạn bơm | 5: 29; 6: 32; 7: 32; 8: 37 | 0 trên 320 |
| Thả xu, đúng màu, ống heo giữa không màu | 4: 25; 6: 31 | 6 |
| Thả xu, thăng bằng 2 | 6: 30; 7: 32; 8: 36 | 17 trên 240 |

Năm dòng cuối đo cho #86 cùng ngày, với 40 bể đầu tiên của mỗi luật và số vật trong mười năm.

- Bể đúng màu 3 cọc và đúng màu của Water Hoops cụt gần bằng thăng bằng 1 mà vẫn được dùng. Luật thăng bằng nới được lên 2, còn đúng màu thì không có mức nào để nới, và thử thách `hoops.5`, `hoops.7` cũng cụt 2 và 1 trong 5 lần (mục 4.7). Cụt ở đây là người chơi giả lập không lùi lại được, không phải bể không giải được.
- Vị trí đích không có trong công thức: thêm độ cao trung bình, cao nhất hay thấp nhất của đích, hoặc số cọc, thì phần phương sai giải thích được gần như không tăng (nhiều nhất từ 0,10 lên 0,21, ở bể thăng bằng; ở các bể khác không quá 0,03). Phần lớn dao động là giữa hai lần chơi trên cùng một bể.
- **Mọi bể đều đạt được ba sao.** `flutter test tool/make_challenge_lines.dart --dart-define=DAILY_DAYS=3653` tìm cho từng bể của mười năm một chuỗi bơm xong ván, không phá luật và trong mốc. Kết quả 02/01/2027: cả 7306 bể của hai món đầu đều có, sau khoảng 24 phút trên 10 nhân; cả 7306 bể của Câu cá và Thả xu cũng đều có, sau 15 phút. Lệnh này không ghi file nào. Chạy lại sau khi đổi bộ sinh, mốc, `valid` hoặc hằng cảm giác nước.
- **Đóng băng.** Sau 1.0, bể và mốc của một ngày không được đổi: hai bản app phải cho cùng bể, và kho bể đã qua (#38) gọi lại hàm này. Đổi bộ sinh, `valid` hoặc một kích thước trong `tank_config.dart` đều làm đổi bể, nên `test/daily_test.dart` giữ mã băm của 10 năm bể cùng mốc và các kích thước đó. Trước 1.0 thì cập nhật mã tự do. Chưa có cơ chế phiên bản; sau 1.0 muốn đổi thì rẽ nhánh theo ngày.
- Vật lý không cần cho kết quả giống nhau giữa các máy. Chỉ bố cục bể là giống nhau.
- Người dùng đổi ngày trên máy sẽ chơi được bể khác. Chấp nhận, vì không có phần thưởng nào đáng để gian lận.
- **Ngày của ván.** `PlayScreen` chốt ngày lúc mở và giữ bể đó tới khi về kệ, kể cả khi đổ lại hoặc chơi lại sau nửa đêm. Ván xong được tính cho ngày của bể, không phải ngày lúc xong. Kệ tính lại ngày khi quay về và khi app trở lại foreground; không hẹn giờ, nên kệ để mở qua nửa đêm còn dấu tích cũ tới lúc đó, nhưng chạm vào thì vẫn mở bể của ngày mới.
- **Sao.** Ván xong trên bể của một ngày được 1–3 sao theo `RuledTank.stars`, kể cả khi chơi từ kho bể đã qua. `daily.stars` giữ số sao cao nhất (`earnStars`), chỉ tăng. Xong với một sao vẫn giữ chuỗi ngày. Sao này không được cộng vào mốc mở khóa (mục 5), để số của các mốc đó giữ nguyên nghĩa.
- **Chuỗi ngày.** `streakOn(day, done)` trong `lib/app/daily.dart` đếm các ngày liền nhau tới `day` có ít nhất một món xong bể. `day` chưa xong thì đếm tới hôm trước; ngày sau `day` bị bỏ qua. Lớp kết quả đếm tới ngày của bể, kệ đếm tới hôm nay. Chỉnh giờ máy hoặc bay qua đường đổi ngày có thể làm đứt hay kéo dài chuỗi; chấp nhận.
- **Kho bể đã qua (#38).** `ArchiveScreen` (`lib/app/archive.dart`, route `/archive`, nút lịch trên kệ) chọn một ngày bằng `CalendarDatePicker` của Material rồi mở `PlayScreen(toy, Mode.archive, pastDay: ngày)`. Ai cũng mở được màn này; không có Pro thì các nút chơi dẫn tới trang Pro.
  - Các ngày đi từ 01/01/2027, ngày đầu của khoảng mà `test/daily_test.dart` giữ mã băm, tới hôm qua theo giờ máy. Đồng hồ ở trước 02/01/2027 thì chỉ có đúng hôm qua. Màn chốt ngày lúc mở, như màn chơi.
  - Xong ván thì cộng vào `roundsDone` và ghi sao vào `daily.stars`. Không ghi vào `daily.done`, nên không vá được chuỗi ngày và không mở sớm nền hay bộ trang trí theo mốc chuỗi; không gửi `daily_done`, để H5 vẫn chỉ đo bể của hôm nay. Không có kỷ lục.
  - Route của ván là `/archive/rings.20270203`, do `onGenerateRoute` đọc (`parsePastRoute`), nên màn lịch luôn nằm dưới ván, kể cả khi app mở thẳng vào ván.
  - Mỗi món có một ván dở (`rings.archive`) kèm `day`. Mở ngày khác của món đó thì bắt đầu ván mới và ván dở cũ bị thay; vì vậy lịch mở ra ở ngày của ván dở được lưu gần nhất, và nút của món nói trước ván nào sẽ bị thay.
  - Mất Pro giữa ván thì như Tank Lab (mục 4.9).
  - Trên Android, lịch của Material tự rung khi chọn ngày mà không hỏi cài đặt của app. Màn này đặt `platform` của `Theme` quanh lịch thành iOS để tắt việc đó; `Feedback.tap` lo tín hiệu.
  - Lịch hiện dưới số của mỗi ngày tổng số sao của mọi món, qua `dayBuilder` của `CalendarDatePicker`, và trên nút của mỗi món là sao của ngày đang chọn.
- Đồng hồ vào app qua tham số `clock` của `PocketWaterToysApp`, để test đổi ngày.
- Số đo (27/12/2026, máy phát triển): người chơi giả lập xong bể của cả 3653 ngày ở cả hai món, mỗi ván có 4 giờ mô phỏng. Ring Toss: trung vị 348 giây, p90 629, p99 1047; hai ván cần hơn một giờ (4476 và 5755 giây), đều là bể 3 cọc có vòng cuối đứng nghiêng cạnh cọc giữa, nơi nước yếu. Water Hoops: trung vị 136 giây, p90 259, p99 417, lâu nhất 858. Lần chạy đầu, khi hai cọc còn được cách nhau 2,0 và đứng ở x bất kỳ, có 2 ván Ring Toss kẹt hẳn; số đo nằm ở #31. Chưa có người thật chơi các bể này.
- Đo lại với đoạn cuối của #82 (01/01/2027): xong cả 7306 ván. Ring Toss: trung vị 267 giây, p90 445, p99 646, lâu nhất 988. Water Hoops: trung vị 96 giây, p90 168, p99 263, lâu nhất 425.
- Đo lại với bể có luật (#84, 02/01/2027): xong cả 7306 ván. Ring Toss: trung vị 264 giây, p90 452, p99 687, lâu nhất 1287. Water Hoops: trung vị 100 giây, p90 211, p99 505, lâu nhất 1416, là một bể vành hẹp. Chưa có người thật chơi các bể này.
- Câu cá và Thả xu (#86, 02/01/2027): xong cả 7306 ván. Câu cá: trung vị 181 giây, p90 336, p99 528, lâu nhất 896. Thả xu: trung vị 165 giây, p90 299, p99 461, lâu nhất 866. Chưa có người thật chơi các bể này.

### 4.4 Vòng lặp và ngân sách hiệu năng

- Giữ cách vẽ nước hiện tại, không dùng fragment shader.
- Nền bể là một ảnh JPEG 1260 × 1890 (bằng bề ngang bể trên điện thoại lớn nhất), 80–210 KB mỗi ảnh, vẽ bằng một lệnh `drawImageRect` thay cho dải màu nước. `TankView` tải ảnh và đưa cho `TankGame.backdrop`, vì `lib/game/` không biết tới asset. Kệ, bảng chọn và bể dùng chung một ảnh trong bộ nhớ đệm của Flutter, nên vào ván từ kệ là thấy nền ngay. App mở thẳng vào ván, hoặc ảnh lỗi, thì thấy dải màu nước trước. Tác giả báo H6 vẫn đạt trên Xiaomi 13T với bản release có nền bể (28/12/2026, không ghi lại con số); chưa đo trên iPhone và máy Android giá rẻ.
- Vật và đích của Thả xu là một ảnh PNG 216 × 532, của Câu cá là một ảnh 276 × 290, mỗi ảnh dưới 60 KB, của Ring Toss là một ảnh 608 × 614 (43 KB), của Water Hoops là một ảnh 548 × 622 (330 KB); vị trí từng hình trong ảnh ở `lib/theme/toy_art.dart`. `TankView` tải và đưa cho `TankGame.art`, cũng như nền bể; chưa có ảnh thì game tự vẽ. Mỗi vật và mỗi đích tốn một lệnh `drawImageRect`, riêng mỗi vòng hai lệnh và mỗi rổ bốn lệnh, cá có trang trí thêm nhiều nhất hai. Ảnh vật màu xám, `ColorFilter` nhân nó với màu của vật. Đáy bể là một ảnh 1260 × 147 (93 KB) chung cho bốn món (`TankGame.floorPicture`), mỗi khung hình tốn một `clipPath` và một `drawImageRect`. Chưa đo H6 từ khi có các ảnh này.
- Khối nhựa của vỏ (khung bể, tấm dưới bể, vành quanh nút) cũng ghi một lần vào một `Picture` khi đổi cỡ.
- Hoa văn trên vỏ là một `Path` cho mỗi bộ (bộ `plain`: cho mỗi vỏ), ghi một lần vào `Picture` khi đổi cỡ; chấm và sao nằm dưới bể hoặc khung thì bỏ qua, hình của vỏ thì bỏ cả khi chỉ chạm khung, sọc thì vẽ suốt; mỗi khung hình chỉ phát lại nó. Hoa văn trên nút và hình trên đích là `Path` dựng sẵn một lần, chỉ dời và phóng. Mảng sẫm trên vật thêm nhiều nhất tám cung cho mỗi vòng và ba cho mỗi bóng. Tác giả báo H6 vẫn đạt trên Xiaomi 13T với bản release có bộ trang trí (28/12/2026, không ghi lại con số); chưa đo trên iPhone và máy Android giá rẻ. Máy nào không đạt thì bỏ phần trên vật trước.
- Flame gọi `update(dt)` rồi `render(canvas)` mỗi khung. `dt` bị chặn ở 1/30 giây.
- Mục tiêu H6: ít nhất 95% khung hình xong trong 16,7 ms trên máy Android giá rẻ và iPhone (máy đo và lịch đo: `product-spec.md`, mục 7 và 8). Bản release trên Xiaomi 13T đạt 100% (24/12/2026), trung bình 1,6 ms phần mã và 4,1 ms phần GPU. **Chưa đo trên iPhone và máy Android giá rẻ.** Tác giả quyết định bỏ qua lần đo trên iPhone (#8, 30/12/2026). Emulator cho 2,3 ms phần mã và 15,5 ms phần GPU giả lập, không dùng làm kết luận.
- Quầng sáng sau đích thêm hai nét vẽ cho mỗi đích đang có vật ở đúng chỗ. H6 chưa đo lại với quầng sáng (#81).
- Giới hạn để giữ ngân sách: tối đa 10 vật động, 160 bọt khí kể cả bọt của hiệu ứng, không tạo `Paint` hay `Path` mới cho từng bọt.
- Nếu máy thật không đạt: giảm bọt trước, rồi mới xét phương án Unity (`product-spec.md`, mục 8).

### 4.5 Nhập liệu

Dùng `Listener` (pointer thô), không dùng nhận diện tap. Lý do: phải giữ được hai bơm cùng lúc và ngón tay trượt nhẹ không được làm nhả bơm. Nửa trái của vùng dưới bể là bơm trái, nửa phải là bơm phải.

### 4.6 Hướng dẫn

`TutorialScreen` là màn riêng, chạy `TutorialGame`: một `TankGame` trên `TutorialGame.tank` (bể Free của Ring Toss với 3 vòng), vẽ thêm bàn tay, vòng hơi, mũi tên nước và đường tới cọc. Màn này không ghi `rounds`, `records` hay số ván xong, nên mở lại từ cài đặt không đụng tới ván Ring Toss đang dở. `Lesson` xem trạng thái của `TankSim` ở mỗi khung hình để biết đang hiện gợi ý nào (`TutorialHint`):

| Gợi ý | Qua khi |
|---|---|
| `hold` | một bơm hết hơi |
| `release` | bơm đó đầy hơi lại |
| `stir` | dòng xoáy vượt 4 (giữ một bơm khoảng một giây tạo khoảng 6) |
| `counter` | nước lặng (dòng xoáy dưới 1) sau khi người chơi đã bấm bơm ngược chiều. Nước tự lặng mà chưa bấm thì quay lại `stir` |
| `aim` | – |

Sau `hold`, `release` và `counter` có một lời khen (`holdDone`, `releaseDone`, `counterDone`) dài 1 giây. `stir` và `counter` cùng là bước 3 trên chấm tiến độ.

Vòng đầu tiên chạm chỗ trên cọc thì hướng dẫn xong, ở bất kỳ bước nào. Rời màn thì bể dừng ngay, để trong lúc chuyển màn không có vòng nào rơi trúng cọc và bơm cũ không ngắt tiếng, rung của ván mới.

### 4.7 Thử thách

`lib/game/challenges.dart` giữ danh sách 32 thử thách, mỗi món 8, xếp từ dễ đến khó. File chỉ import `tank_config.dart`. Màn chọn, thẻ luật và phần trên thanh nằm ở `lib/app/challenges.dart`; `PlayScreen(toy, Mode.challenge, challenge: …)` chơi một thử thách.

```dart
class RuledTank {         // dùng chung với bể hằng ngày (mục 4.3)
  final TankConfig tank;
  final int goal;         // số lần bơm nhiều nhất để có 3 sao
  Rule get rule;          // luật chính: color, pressLimit, balance, narrow
  int stars({required int presses, required bool broken});
  int? pressTarget({required int presses, required bool broken});
}
class Challenge extends RuledTank {
  final String id;        // 'rings.1'; khóa lưu sao
  String get key;         // 'challenge.rings.1'; khóa lưu ván dở
}
const challenges = [...];
```

- **Sao cộng dồn.** 1 sao khi xong ván; 2 sao khi xong mà không phá luật; 3 sao khi không phá luật và số lần bơm không vượt `goal`. Không có sao theo thời gian. Gọi `stars` giữa ván thì được số sao ván đó còn đạt được. Đây là luật sao duy nhất; `pressTarget` dựa vào nó và trả mốc mà thanh trên đang đếm tới: `goal` khi còn 3 sao, `pressLimit` khi còn 2 sao, `null` khi không còn sao nào phụ thuộc số lần bơm.
- **Mất sao giữa ván.** Màn chơi nghe `TankGame.tally`; số sao còn giữ giảm thì gọi `Feedback.locked()` và ván chơi tiếp. Đổ lại, hoàn tác đổ lại và mở lại ván dở đã mất sao thì không có tín hiệu, vì sao không mất vào lúc đó.
- **Xong ván.** `progress.stars` giữ số sao cao nhất của từng thử thách (`earnStars`), chỉ tăng. Ván được tính vào `roundsDone`, không tính vào kỷ lục và chuỗi ngày.
- **Mỗi bể một luật chính.** Vành hẹp không phá được nên đi kèm `pressLimit`, để sao thứ hai có nghĩa. Không ghép luật khác, vì `goal` đã thêm một mốc bơm vào mọi thử thách.
- **`id` không đổi sau 1.0** và không dùng lại, dù thứ tự, bể hay mốc thay đổi, vì sao và ván dở được lưu theo nó. Đổi mốc không lấy lại sao đã đạt. Sao của `id` không còn trong danh sách thì không được cộng vào tổng, và ván dở của `id` đó không được mở.
- **Bể đúng màu có 4–6 vật.** Nhiều hơn thì dễ vào thế mà mọi lần bơm tiếp đều phá luật: với 10 vòng 2 màu, người chơi "cẩn thận" bên dưới bị cụt 3 trong 5 lần.
- **Chuỗi bơm mẫu.** `test/challenge_lines.json` có cho mỗi thử thách một chuỗi bơm đạt 3 sao, mỗi lần bơm là `[bơm, số bước giữ, số bước nghỉ]`. Test phát lại chúng. `flutter test tool/make_challenge_lines.dart` tìm lại cả 32 chuỗi trong khoảng 20 giây; chạy nó sau khi đổi bể, mốc hoặc hằng cảm giác nước. Flutter hoặc Xcode mới cũng có thể làm hỏng chuỗi, như mã băm của `trace_test.dart`.
- **Mốc là số khởi đầu.** `goal` khoảng 1,5 lần và `pressLimit` khoảng 2,5 lần trung vị số lần bơm của người chơi "cẩn thận", làm tròn đến 5. Tác giả chỉnh lại sau khi chơi (#67). Chưa người thật nào chơi 16 bể của Câu cá và Thả xu.
- **Mốc giữ nguyên sau #82.** Đoạn cuối dễ hơn nên mỗi thử thách cần ít lần bơm hơn một chút. Người chơi "cẩn thận" (20 lần mỗi bể, 01/01/2027): `goal` trước đây bằng 0,7–1,9 lần trung vị của họ, nay 0,9–2,2 lần, quanh mức 1,5 đã nhắm. Chưa có số đo nào của người thật để chỉnh mốc theo.

Người chơi "cẩn thận" bấm ngẫu nhiên tới khi có vật được tính, bỏ đoạn nào phá luật rồi thử lại từ cùng chỗ, và đi tiếp từ đoạn tốn ít lần bơm nhất cho mỗi vật trong 4 đoạn đạt. Lệnh tìm chuỗi bơm mẫu dùng cùng cách này, và bỏ thêm đoạn nào vượt `goal`. Số đo ngày 27/12/2026 trên máy phát triển: người chơi ngẫu nhiên xong cả 60 ván ở mỗi bể (hạn 3600 giây), với trung vị 156–220 lần bơm ở Ring Toss và 70–83 ở Water Hoops; người chơi "cẩn thận" cần trung vị 31–55 và 22–39. Hai bể `hoops.5` và `hoops.7` làm người chơi "cẩn thận" bị cụt 2 và 1 trong 5 lần. Bảng đầy đủ nằm ở #34.

Câu cá và Thả xu (#86, 02/01/2027, với đoạn cuối của #82). `goal` và `pressLimit` lấy 1,5 và 2,5 lần trung vị của người chơi "cẩn thận", 60 lần mỗi bể, không tính giới hạn bơm; "ngẫu nhiên" là 60 ván, đều xong:

| Bài | Luật | `goal` / `pressLimit` | "Cẩn thận": trung vị; cụt trên 60 | Ngẫu nhiên: trung vị; lâu nhất (giây) |
|---|---|---|---|---|
| `fishing.1` | giới hạn bơm | 40 / 70 | 28; 0 | 201; 500 |
| `fishing.2` | đúng màu | 60 | 41; 0 | 244; 616 |
| `fishing.3` | giới hạn bơm | 40 / 70 | 27; 0 | 182; 473 |
| `fishing.4` | đúng màu | 50 | 32; 1 | 191; 408 |
| `fishing.5` | giới hạn bơm, một lưỡi câu | 70 / 115 | 46; 0 | 313; 740 |
| `fishing.6` | đúng màu, ba màu | 55 | 38; 4 | 211; 501 |
| `fishing.7` | giới hạn bơm | 60 / 105 | 41; 0 | 229; 566 |
| `fishing.8` | đúng màu, ba màu | 55 | 36; 2 | 205; 533 |
| `coins.1` | giới hạn bơm | 50 / 85 | 34; 0 | 230; 633 |
| `coins.2` | đúng màu | 55 | 37; 0 | 264; 691 |
| `coins.3` | thăng bằng 2 | 50 | 33; 2 | 213; 666 |
| `coins.4` | giới hạn bơm | 45 / 75 | 29; 0 | 166; 425 |
| `coins.5` | đúng màu | 40 | 27; 4 | 134; 383 |
| `coins.6` | thăng bằng 1 | 60 | 40; 7 | 176; 624 |
| `coins.7` | đúng màu, ba màu | 50 | 32; 6 | 184; 437 |
| `coins.8` | giới hạn bơm, một ống heo | 80 / 135 | 54; 0 | 361; 878 |

### 4.8 Ảnh chia sẻ kết quả

Nút chia sẻ trên lớp kết quả tạo một ảnh PNG 1080 × 1920 rồi mở bảng chia sẻ của hệ thống. Có ở mọi chế độ chơi; hướng dẫn không có. Hình và chữ trên ảnh: `design-system.md` mục 9.16.

- **Vẽ riêng, không chụp màn hình.** `drawShareImage` (`lib/app/share.dart`) ghi vào một `PictureRecorder`: các dòng chữ, hoa văn của bộ trang trí trải hết bề ngang, rồi gọi `TankGame.renderToy` (phần của `render` không có hoa văn trên vỏ và không có hiệu ứng khi vật vào đích) để vẽ món đồ như đang thấy, phóng cho vừa chỗ. Màn chơi không có quảng cáo và hàm chỉ vẽ những thứ trên, nên ảnh không thể có quảng cáo. Phần vẽ chạy xong trước lần `await` đầu tiên, nên rời màn chơi trong lúc nén ảnh không làm hỏng gì; rời hoặc chơi lại rồi thì bảng chia sẻ không mở.
- **Plugin `share_plus`.** Flutter không có sẵn cách mở bảng chia sẻ với một file, và app không viết mã native khi đã có plugin (mục 1). Plugin tự ghi file tạm, có sẵn `FileProvider` cho Android và không thêm quyền nào. `lib/services/phone_share.dart` là file duy nhất import nó. Ở đây không có luật nào để giữ trong service, nên app chỉ nhận một hàm (`ShareImage`), và test đưa hàm giả.
- **Chỉ gửi ảnh, không kèm chữ.** README của `share_plus` cảnh báo một số app không nhận đúng khi gửi ảnh cùng chữ. Địa chỉ trang web được in lên ảnh.
- **Lưu ảnh trên iOS.** Mục "Lưu hình ảnh" của bảng chia sẻ cần `NSPhotoLibraryAddUsageDescription`. Câu giải thích có chín bản trong `ios/Runner/<ngôn ngữ>.lproj/InfoPlist.strings`. Quyền này chỉ cho thêm ảnh, không cho xem ảnh. Người chơi từ chối quyền, hoặc iOS lưu lỗi, thì app không biết: `share_plus` 13.3.1 trả về cùng kết quả như khi đóng bảng.
- **iPad.** Bảng chia sẻ neo vào nút vừa chạm (`sharePositionOrigin`).
- Từ lúc chạm tới lúc bảng đóng, chạm lần nữa không có tác dụng.
- Interstitial khi rời lớp kết quả vẫn theo mục 6.1, dù người chơi vừa chia sẻ hay không.

### 4.9 Tank Lab

`lib/game/lab.dart` dựng bể từ ba lựa chọn của người chơi; `lib/app/tank_lab.dart` là màn chỉnh của một món. Chỉ dành cho Pro.

```dart
enum LabWater { thin, normal, thick }      // waterDrag 1,3; 2,0; 3,0
typedef LabSetup = ({LabWater water, int pieces, int targets});
TankConfig labTank(Toy toy, LabSetup setup);
LabSetup? fitLab(Toy toy, LabSetup setup); // bớt vật tới khi vừa; null khi không số vật nào vừa
```

| Số đích | Ring Toss | Water Hoops | Câu cá | Thả xu |
|---|---|---|---|---|
| 1 | cọc ở x 2,0, đế 4,0 | – (một rổ không đủ chỗ cho 3 bóng) | lưỡi câu (3,0; 7,0) | ống heo (3,0; 6,8) |
| 2 | hai cọc của bể Free | rổ (1,2; 5,0) và (4,8; 5,0) | (1,2; 5,0) và (4,8; 5,0) | (1,8; 5,8) và (4,2; 5,8) |
| 3 | cọc ở x 1,3; 3,0; 4,7, đế 4,4; 2,6; 4,4 | ba rổ của bể Free | ba lưỡi câu của bể Free | ba ống heo của bể Free |
| Số vật | 3–10 vòng, màu `i % 5` | 3–4 bóng với 2 rổ, 3–8 bóng với 3 rổ, màu `i % 4` | 3–6 cá, màu `i % 4` | 3–8 xu, màu `i % 4` |

- **Người chơi chỉnh số lượng, không đặt vị trí.** Vì vậy chỉ có 186 bể (72, 24, 36 và 54), và test chơi hết từng bể. Mặc định là bể Free.
- **`valid` là luật duy nhất.** Mỗi nút cộng, trừ hỏi `fitLab`, và tắt khi không còn bể nào khác để tới. Bớt rổ thì số bóng tự giảm cho vừa. `fitLab` không bao giờ trả quá 10 vật (mục 4.4).
- **Lưu ba lựa chọn, không lưu bể.** `settings.lab` giữ tên mức nước, số vật và số đích của từng món. Quá nhiều vật thì bớt cho vừa; số khác không dựng được bể hợp lệ, tên nước lạ, hoặc mục thiếu trường thì món đó về bể Free, và các cài đặt khác giữ nguyên. Đổi vị trí đích trong bản sau thì bể của người chơi đổi theo.
- **Ván** chạy trên `PlayScreen(toy, Mode.lab)`, route `/rings.lab/play`, nằm trên màn chỉnh `/rings.lab`, nên Back về màn chỉnh, kể cả khi app mở thẳng vào ván. Ván dở lưu ở khóa `rings.lab`; đổi bể thì ván dở của bể cũ bị bỏ khi mở ván, vì config không khớp (mục 5).
- **Xong ván** thì cộng vào `roundsDone` như thử thách. Không có kỷ lục, vì bể thay đổi.
- **Mất Pro** (hoàn tiền) khi đang ở Tank Lab thì chơi tiếp được tới khi về kệ, như vỏ máy. App bị tắt giữa ván và mở lại khi không còn Pro thì vào kệ.

Số đo (30/12/2026): 20 ván trên mỗi bể trong 96 bể, 1920 ván, đều xong trong 3600 giây; lâu nhất 2430 giây (1 cọc, 10 vòng, nước loãng); với đoạn cuối của #82 thì lâu nhất 1818 giây (01/01/2027). Trung vị của từng bể là 72–428 giây ở Water Hoops và 181–1167 ở Ring Toss; bể 1 cọc chậm nhất. Câu cá và Thả xu (#86, 02/01/2027): 20 ván trên mỗi bể trong 90 bể, 1800 ván, đều xong trong 3600 giây; lâu nhất 1600 giây (một lưỡi câu, nước đặc) và 1573 (một ống heo, nước loãng). Ba mức nước chưa có người thật nào chơi.

### 4.10 Huy chương

`lib/game/medals.dart` giữ ba mốc của mỗi món (`medalPresses`) và luật tính (`medalFor`): huy chương tốt nhất có mốc không nhỏ hơn số lần bơm, `null` khi vượt mốc đồng. Gọi giữa ván thì được huy chương ván đó còn đạt được. Chỉ chơi tự do có huy chương: bể của nó không đổi, còn thử thách đã có sao. Phần giao diện ở `lib/app/medals.dart`.

- **Không lưu gì về huy chương.** Huy chương cao nhất của một món (`bestMedal`) suy ra từ số lần bơm ít nhất ở chơi tự do, `records.bestPresses`. Số đó chỉ giảm, nên huy chương chỉ tăng, và người chơi đã có kỷ lục thì có huy chương ngay. Vì vậy từ bản 1.0 không hạ mốc nào, nếu không sẽ lấy lại huy chương đã đạt; nâng mốc thì được.
- **Tụt mốc giữa ván** không gọi `Feedback.locked()`, khác với mất sao ở ván có sao (mục 4.7): chơi tự do là để thư giãn.
- **Mốc là số khởi đầu.** Vàng bằng 1,5 lần trung vị số lần bơm của người chơi "cẩn thận" (mục 4.7), như `goal` của thử thách; bạc 2 lần, đồng 3 lần; làm tròn đến 5. Chưa có số đo nào của người thật.

Số lần bơm của người chơi giả lập trên bể tự do (01/01/2027, với đoạn cuối của #82):

| Món | "Cẩn thận", 20 ván: ít nhất / trung vị / nhiều nhất | Ngẫu nhiên, 300 ván: p10 / p25 / trung vị / p75 / p90 |
|---|---|---|
| Ring Toss | 37 / 66 / 114 | 100 / 130 / 162 / 209 / 262 |
| Water Hoops | 19 / 31 / 50 | 34 / 46 / 60 / 77 / 110 |
| Câu cá | 18 / 38 / 49 | 51 / 71 / 96 / 130 / 169 |
| Thả xu | 19 / 34 / 59 | 62 / 80 / 105 / 132 / 166 |

## 5. Trạng thái và lưu trữ

Không dùng thư viện quản lý trạng thái. Mỗi service tạo một lần trong `main()` và truyền qua constructor. Service có dữ liệu để màn hình nghe thì là `ChangeNotifier`, màn hình nghe bằng `ListenableBuilder`.

Lưu bằng `SharedPreferencesAsync` của gói `shared_preferences` (`SharedPreferences` là API cũ, sắp bị ngừng). Mỗi khóa là một chuỗi JSON có trường `v` để đổi cấu trúc về sau. Đã có `settings`, `progress`, `records`, `daily`, `rounds`, `pro` và `ads`.

`Store` chỉ đọc và ghi. Luật so kỷ lục, mở vỏ hay đếm phiên nằm ở nơi dùng. Món, chế độ và vỏ được lưu bằng tên dạng chuỗi (`rings`, `free`, `mint`), nên đổi tên giá trị trong `Toy`, `Mode`, `Skin`, `Backdrop`, `Decor` hoặc `LabWater` làm mất dữ liệu cũ. Tên vỏ, nền hoặc bộ trang trí lạ thì bị bỏ qua, như một thứ không dùng được. Ván dở là Map do `TankSim.save()` trả về, gồm cả config của bể (`TankConfig.toJson()`) và cờ `broken` (mục 4.2); `Store` giữ nguyên, chỉ `TankSim` hiểu nội dung; riêng `day` do màn chơi ghi thêm, và màn bể đã qua đọc `day` cùng `presses` để báo ván nào sẽ bị thay. `TankSim` chỉ nhận ván dở khi config trong ván trùng với config được yêu cầu, so bằng chuỗi JSON; nó không bao giờ dựng bể từ dữ liệu đã lưu. Ván dở không khớp (bể khác, không có config, sai kiểu, sai số vật, vật nằm ngoài bể) thì bị bỏ và món đó mở ván mới. Vì vậy đổi một bể Free hay bể của một thử thách, hoặc thêm trường vào `toJson()`, làm ván dở của bể cũ bị bỏ một lần. Trường luật không gây việc đó, vì chỉ bể có luật mới ghi nó. Ván lưu từ bản chưa có luật thiếu `broken` và được nhận như ván chưa phá luật.

| Khóa | Nội dung | Ghi khi nào |
|---|---|---|
| `settings` | âm thanh, rung, giảm chuyển động; công tắc số liệu sử dụng; `skins`: skin đã chọn của từng món; `freeSkins`: skin không phải Pro được chọn gần nhất của từng món; `backdrops`: nền bể đã chọn của từng món; `decors`: bộ trang trí đã chọn của từng món; `lab`: bể Tank Lab của từng món (`water`, `pieces`, `targets`, mục 4.9) | đổi cài đặt, đổi skin, đổi nền, đổi bộ trang trí hoặc chỉnh Tank Lab |
| `progress` | đã xem hướng dẫn, số phiên, số ván xong (mọi món), skin đang mượn và hạn mượn (UTC); `stars`: số sao cao nhất của từng thử thách, theo `id` | xong ván, xong hoặc bỏ qua hướng dẫn, mở phiên mới, mượn skin |
| `records` | thời gian tốt nhất và số lần bơm tốt nhất, lưu riêng nhau, theo món và chế độ (khóa dạng `rings.free`). Bể hằng ngày, kể cả của ngày đã qua, thử thách và Tank Lab không có kỷ lục. Thời gian làm tròn đến 0,1 giây như trên lớp kết quả; bằng kỷ lục cũ thì không tính là phá. Huy chương cao nhất của mỗi món suy ra từ số lần bơm tốt nhất, không lưu riêng (mục 4.10) | xong ván |
| `daily` | `done`: các ngày đã xong (`yyyymmdd`), theo món. Khoảng 3 KB cho mỗi món mỗi năm. Chuỗi ngày được tính lại từ đây, không lưu riêng. `stars`: số sao cao nhất trên bể của từng ngày, khóa dạng `rings.20270109`, khoảng 7 KB cho mỗi món mỗi năm; có cả ngày chơi từ kho bể đã qua, là ngày không nằm trong `done`. Dữ liệu từ bản chưa có sao thiếu trường này và được nhận như chưa có sao nào; một mục hỏng trong `stars` bị bỏ riêng nó, để không mất chuỗi ngày | xong ván trên bể hằng ngày hoặc bể đã qua |
| `rounds` | `unfinished`: ván đang dở theo món và chế độ (`rings.free`, `rings.daily`, `rings.lab`, `rings.archive`), hoặc theo thử thách (`challenge.rings.1`); ván của bể hằng ngày, kể cả của ngày đã qua, có thêm `day`, vì hai ngày có thể trùng bể. Ván gồm config của bể, vị trí, góc và đã tính điểm hay chưa của từng vật, thời gian, số lần bơm, đã phá luật hay chưa. `playing`: khóa của ván đang chơi lúc app rời foreground, trống khi ở kệ. Không lưu vận tốc và trạng thái nước | rời màn chơi giữa ván, app rời foreground (`inactive`, `hidden`, `paused`); xong ván hoặc đổ lại thì xóa ván đó, hoàn tác đổ lại thì ghi lại |
| `pro` | `owned`: tài khoản cửa hàng có Pro hay không, theo câu trả lời gần nhất của cửa hàng. `pendingSource`: lối vào trang Pro của lần mua đang chờ duyệt (mục 7). Chỉ `Purchases` ghi | khi câu trả lời của cửa hàng khác bản lưu (mục 6.3); khi một lần mua chờ duyệt và khi nó xong |
| `ads` | `lastFullScreen`: thời điểm quảng cáo toàn màn hình gần nhất, interstitial hoặc rewarded (UTC). `day`: ngày của hai bộ đếm, dạng `yyyymmdd` theo giờ máy. `interstitials`: số interstitial đã hiện trong ngày. `loans`: số lượt mượn đã nhận trong ngày. Chỉ `Ads` ghi | khi một quảng cáo toàn màn hình lên màn hình, khi nó đóng, khi nhận thưởng |

Khóa có JSON hỏng, sai kiểu hoặc `v` lạ thì về mặc định và bị ghi đè ngay lúc mở app; các khóa khác giữ nguyên. Thiếu một trường thì chỉ trường đó về mặc định, nên thêm trường mới không cần đổi `v`. Mất `pro` thì lần đối chiếu kế tiếp với cửa hàng tự bật lại (mục 6.3).

Vỏ của một món (`skinOf` trong `lib/app/skins.dart`) là vỏ trong `skins`; nếu vỏ đó không còn dùng được thì là vỏ trong `freeSkins`, rồi tới vỏ mặc định của món. Vỏ Pro dùng được khi `store.pro` bật hoặc khi đang mượn nó. Vì vậy hết hạn mượn hay hoàn tiền Pro không cần ghi gì, và vỏ Pro đã chọn tự quay về khi Pro bật lại. `mint` mở khi số ván xong đạt 10 và `sky` khi đạt 50, theo mốc như nền bể (bên dưới). Mỗi lúc chỉ có một vỏ được mượn (`borrowSkin`); lượt mượn mới chỉ đổi vỏ của món đang mở bảng chọn. Màn chơi và hướng dẫn chốt vỏ một lần lúc mở, nên vỏ mượn hết hạn giữa ván vẫn giữ tới khi về kệ; app bị tắt giữa ván thì lần mở sau tính lại. Kệ tính lại khi quay về, khi app trở lại foreground và khi mở bảng chọn; không hẹn giờ. Chỉnh lùi đồng hồ máy thì mượn được lâu hơn; chấp nhận, như bể hằng ngày.

Mốc mở khóa (`Milestone` trong `lib/app/milestones.dart`) gồm một loại và một con số: số ván xong, tổng sao của các thử thách còn trong danh sách, hoặc chuỗi ngày dài nhất từng đạt. Không lưu gì về việc đã mở: mốc được tính lại từ `progress` và `daily`, là những thứ chỉ tăng, nên đứt chuỗi không khóa lại nền. Vì vậy từ bản 1.0 không nâng con số của một mốc và không bỏ thử thách nào khỏi danh sách (sao của nó sẽ thôi được cộng). Số còn thiếu của mốc chuỗi ngày tính theo chuỗi hiện tại, không theo chuỗi dài nhất. Pro không mở mốc nào.

Album sticker (`stickersOf` trong `lib/app/album.dart`, #85) cũng không lưu gì: số sticker là tổng số phần tử của `daily.done`, tức là số bể hằng ngày đã xong đúng ngày, tính chung mọi món, và sticker thứ n là giá trị thứ n của enum `Sticker` (`lib/theme/stickers.dart`). Vì vậy bể đã qua không cho sticker (nó chỉ ghi `daily.stars`), người chơi từ trước có sticker ngay, và từ bản 1.0 không đổi thứ tự hay bỏ giá trị nào của `Sticker`, chỉ thêm vào cuối. Sticker mới mở được báo trên lớp kết quả qua `openLooks`, như nền và bộ trang trí.

Nền của một món (`backdropOf` trong `lib/app/backdrops.dart`) là nền trong `backdrops` nếu nền đó đã mở, nếu không là nền mặc định `water`. Màn chơi và hướng dẫn chốt nền một lần lúc mở, như vỏ. Xong ván thì `PlayScreen` so các mốc trước và sau khi ghi để biết ván đó vừa mở gì. Bộ trang trí (`decorOf` trong `lib/app/decors.dart`) theo đúng các luật này, với bộ nguyên bản (`plain`) thay cho `water`. `TankSim` không biết tới nó, nên vật lý và kỷ lục không đổi.

Phiên: `Sessions` trong `lib/main.dart` tăng `progress.sessions`. Phiên 1 là lần mở app đầu tiên, kể cả khi app vào thẳng hướng dẫn. App quay lại sau ít nhất 30 phút rời foreground thì cộng một phiên. Mốc rời foreground chỉ nằm trong bộ nhớ, nên app bị tắt thì lần mở sau luôn là phiên mới. Luật dùng đồng hồ máy và nhận thời điểm làm tham số; chỉnh đồng hồ làm đếm lệch, chấp nhận như vỏ mượn. Thẻ Pro trên kệ và luật interstitial (mục 6.1) đọc số này. `Sessions` báo cho `Ads` mỗi lần mở phiên (`onStart`), để tính 3 phút từ đầu phiên.

Mở app: `rounds.playing` có giá trị và khóa đó có ván dở thì vào thẳng màn chơi, trừ ván dở trên bể hằng ngày của ngày khác, ván dở của thử thách không còn trong danh sách và ván Tank Lab hoặc ván trên bể đã qua khi không còn Pro; nếu không, và chưa xem hướng dẫn, thì vào hướng dẫn. Cả hai có kệ nằm bên dưới. Ván thử thách có route `/challenges/<id>`, nên giữa nó và kệ còn có màn chọn; ván Tank Lab cũng vậy, với màn chỉnh (mục 4.9), và ván trên bể đã qua, với màn lịch (mục 4.3). Còn lại thì vào kệ. Chạm một món trên kệ hoặc một ô trên màn chọn mà có ván dở thì chơi tiếp ván đó, không hỏi. Chỉ có một khóa `rounds` cho mọi ván, nên JSON hỏng làm mất mọi ván dở.

## 6. Kiếm tiền (Phase 1 và 3)

### 6.1 Quảng cáo

Plugin `google_mobile_ads` 9.3.0, kèm sẵn UMP. `Ads` (`lib/services/ads.dart`) giữ mọi luật và nói chuyện với interface `AdSdk`. `PhoneAds` (`lib/services/phone_ads.dart`) là file duy nhất import plugin; test dùng `test/fake_ads.dart`. Trên Android, plugin dùng SDK mặc định (`play-services-ads`), không bật `USE_NEXT_GEN_SDK`; SDK này đang ở chế độ bảo trì, xét lại lúc phát hành. iOS lấy SDK qua Swift Package Manager.

| Loại | Vị trí | Điều kiện |
|---|---|---|
| Banner | chỉ ở kệ, trong `adSlot` | không ở màn chơi và không ở lớp kết quả: AdMob không cho banner nổi trên nội dung app. Màn hẹp hơn 320 dp thì không có |
| Interstitial | khi rời màn chơi lúc lớp kết quả đang hiện | đủ cả bốn điều bên dưới |
| Rewarded | người dùng tự chọn mượn một skin Pro 24 giờ | dùng được từ phiên 1; tối đa 3 lượt mỗi ngày, chỉ tính khi nhận thưởng |

**Interstitial** hiện khi đủ cả bốn điều (`Ads.mayShowInterstitial()`, nơi duy nhất giữ luật tần suất):

1. `progress.sessions` từ 2 trở lên.
2. Đã qua 3 phút kể từ quảng cáo toàn màn hình gần nhất (interstitial hoặc rewarded) và kể từ đầu phiên. Mốc được ghi lúc quảng cáo lên màn hình và ghi lại lúc nó đóng, nên 3 phút tính từ lúc quảng cáo đóng; app bị tắt giữa quảng cáo thì tính từ lúc nó hiện.
3. Hôm nay chưa đủ 6 lần. Ngày tính theo giờ máy.
4. Chưa có Pro.

- Đồng hồ bị chỉnh lùi thì coi như đã đủ 3 phút. Chỉnh sang ngày khác thì hai bộ đếm ngày bắt đầu lại; chấp nhận, như vỏ mượn.
- Kích ở ba lối rời lớp kết quả: nút "Về kệ" (ở ván thử thách là "Về màn chọn"), mũi tên trên thanh, nút Back của hệ thống. Không kích ở "Chơi lại", khi rời giữa ván, khi vật cuối còn rơi hoặc bọt còn nổi khắp bể (ván xong nhưng chưa có lớp kết quả), ở thẻ xong của hướng dẫn, hay ở ván Tank Lab và ván trên bể đã qua, kể cả khi Pro vừa bị tắt giữa ván.
- Màn chọn thử thách không có banner và không tải quảng cáo nào. Interstitial chỉ được tải khi kệ hiện, nên mỗi lần rời kệ có nhiều nhất một interstitial, dù người chơi xong bao nhiêu thử thách trước khi về kệ.
- App gọi hiện rồi về kệ hoặc màn chọn ngay, không chờ. Chỉ hiện quảng cáo đã tải sẵn; bộ đếm tăng lúc quảng cáo lên màn hình.
- Interstitial chỉ được tải sẵn khi nó còn có thể hiện: từ phiên 2 và khi chưa đủ 6 lần trong ngày. Quảng cáo tải sẵn quá 1 giờ thì không hiện nữa và được tải lại khi kệ hiện.
- `setAppMuted` theo công tắc âm thanh của app.

**Banner.** Cỡ cố định 320 × 50. Banner bị hủy khi một màn khác che kệ và tải lại khi về kệ. Bảng chọn vỏ không phải là màn nên không làm hủy; trang Pro mở đè lên bảng thì có. `ShelfWatch`, một `NavigatorObserver` trong `lib/main.dart`, báo cho `Ads` biết kệ có đang hiện không.

**Mượn vỏ.** Quảng cáo rewarded bắt đầu tải khi bảng chọn vỏ hiện lời mời (`design-system.md`, mục 9.10). Lượt mượn được trao ngay khi SDK báo nhận thưởng, lúc quảng cáo còn trên màn hình. Mượn vỏ khác khi đang mượn thì vỏ mới thay vỏ cũ, không hỏi, và vẫn tính một lượt.

- Một phiên là một lần mở app, hoặc một lần quay lại sau khi app ở nền ít nhất 30 phút.
- Không có quảng cáo khi mở app, lúc bắt đầu ván, hoặc khi về kệ giữa ván. Mở app vào thẳng ván dở thì lần về kệ đầu tiên không có interstitial, vì SDK chưa khởi động (mục 6.2).
- Lời gọi tới SDK mà chờ mạng thì có hạn 10 giây; quá hạn coi như lỗi. Lời gọi chờ người dùng (form đồng ý, quảng cáo đang phát) không có hạn. Lỗi nào cũng chỉ làm mất quảng cáo, không chặn người chơi.
- Người đã mua Pro: SDK quảng cáo không khởi động. Mua Pro giữa chừng thì banner bị gỡ ngay và không còn gì được tải; interstitial đã tải sẵn không bao giờ hiện.

App ID thật nằm trong manifest và `Info.plist` ở mọi kiểu build. Ad unit thật chỉ dùng cho bản release; bản debug và profile dùng ad unit thử của Google.

ID thật của AdMob:

| | Android | iOS |
|---|---|---|
| App ID | `ca-app-pub-6788084596628041~9307608712` | `ca-app-pub-6788084596628041~1429118692` |
| Banner | `ca-app-pub-6788084596628041/4286527964` | `ca-app-pub-6788084596628041/3800131162` |
| Interstitial | `ca-app-pub-6788084596628041/4414374686` | `ca-app-pub-6788084596628041/9982396130` |
| Rewarded | `ca-app-pub-6788084596628041/9894077866` | `ca-app-pub-6788084596628041/9587965266` |

`--dart-define` để thử: `TEST_ADS=true` ép ad unit thử trong bản release; `UMP_DEBUG_EEA=true` giả vùng EEA; `UMP_TEST_DEVICE=<mã băm>` khai một máy thật là máy thử của UMP. Emulator và simulator tự là máy thử.

### 6.2 Đồng ý và quyền riêng tư

Chỉ dùng quảng cáo không cá nhân hóa; không xin ATT, không hiện thông điệp IDFA (`docs/adr/0001-quang-cao-khong-ca-nhan-hoa.md`). Android không dùng mã định danh quảng cáo: manifest gỡ bằng `tools:node="remove"` quyền `com.google.android.gms.permission.AD_ID` và ba quyền `ACCESS_ADSERVICES_AD_ID`, `ACCESS_ADSERVICES_ATTRIBUTION`, `ACCESS_ADSERVICES_TOPICS` mà SDK quảng cáo tự thêm. Hai quyền `WAKE_LOCK` và `FOREGROUND_SERVICE` của SDK được giữ. iOS: `Info.plist` có `GADApplicationIdentifier` và `SKAdNetworkItems` theo danh sách của Google (50 mục, bản 30/01/2026), không có `NSUserTrackingUsageDescription`.

**Thứ tự, ở mọi lần mở app.** UMP và SDK quảng cáo chỉ bắt đầu khi kệ hiện lần đầu trong lần mở đó: ở lần mở đầu tiên là sau hướng dẫn, khi mở vào thẳng ván dở là lúc về kệ. Màn chơi không có quảng cáo nên trước đó chưa cần SDK.

1. Gọi `requestConsentInfoUpdate`.
2. Ngay sau lời gọi đó, không chờ nó xong, hỏi `canRequestAds()`. Đúng, tức UMP còn nhớ câu trả lời của lần mở trước, thì khởi động SDK luôn.
3. Khi bước 1 xong, hiện form đồng ý nếu UMP báo cần.
4. Sau form, hỏi `canRequestAds()` lần nữa và khởi động SDK nếu chưa. SDK chỉ khởi động một lần.

- Khởi động SDK là đặt `maxAdContentRating` thành `T` rồi mới gọi `initialize()`. `ageRestrictedTreatment` để `unspecified`; không gắn `tagForUnderAgeOfConsent`.
- Mất mạng hoặc UMP lỗi: không có quảng cáo, ô banner để trống. App hỏi lại UMP mỗi lần kệ hiện và khi người chơi bấm mượn vỏ. UMP đã trả lời thì không bị hỏi lại trong lần mở đó.
- Người có Pro vẫn thấy form ở vùng cần đồng ý, vì số liệu sử dụng dựa vào câu trả lời đó (mục 7); SDK quảng cáo không khởi động.
- Cài đặt có mục "Lựa chọn quyền riêng tư" mở lại form. Mục này chỉ hiện khi UMP báo `required`.
- Firebase khởi tạo trong `main()`, trước UMP, với thu thập analytics đang tắt; `Ads` báo câu trả lời của UMP cho `Analytics` (mục 7).

Cấu hình tài khoản do tác giả đặt trong AdMob: bật consent mode cho cả mục đích quảng cáo và mục đích analytics, để form UMP hỏi luôn về analytics; không tạo thông điệp riêng cho các bang của Mỹ.

Restricted data processing (RDP) bật trong mã, ở mọi nước, bằng hai cách. Hàm `adRequest()` trong `phone_ads.dart` là nơi duy nhất tạo `AdRequest`, luôn với `nonPersonalizedAds: true` và `extras: {'rdp': '1'}`; test kiểm giá trị và quét mã để không có `AdRequest(` thứ hai. Khóa `gad_rdp` được ghi bằng mã native lúc mở app: `MainActivity` ghi số 1 vào SharedPreferences mặc định, `AppDelegate` ghi `true` vào `UserDefaults`. AdMob không có nút bật RDP cho cả tài khoản (tác giả kiểm 25/12/2026).

`docs/legal/` mô tả đúng các điều trên; `docs/legal/README.md` liệt kê từng khẳng định và nơi bảo đảm nó. Khai Data safety (Play) và App Privacy (Apple) phải khớp với những gì AdMob và Firebase Analytics thu thập. App 90s Retro Toy khai "không thu thập dữ liệu" dù có AdMob; không lặp lại lỗi này.

### 6.3 Pro

- Plugin `in_app_purchase` cùng `in_app_purchase_storekit`, `in_app_purchase_android` và `in_app_purchase_platform_interface`, khai trực tiếp vì `PhoneBilling` import thẳng chúng. Một sản phẩm không tiêu hao, mã `pro_lifetime` trên cả hai cửa hàng. Giá hiển thị là chuỗi cửa hàng trả về, tải lại mỗi lần mở trang Pro.
- Không có backend nên không xác minh hóa đơn phía máy chủ. Tin câu trả lời của cửa hàng và lưu vào `pro`. Rủi ro bị bẻ khóa được chấp nhận ở quy mô này.
- Pro thuộc về tài khoản cửa hàng. Pro mua trên Android không chuyển sang iOS, vì không có tài khoản riêng.
- `Purchases` (`lib/services/purchases.dart`) giữ mọi luật và là nơi duy nhất ghi `store.pro`. Kệ, cài đặt, bảng chọn vỏ và sau này `Ads` chỉ đọc `store.pro`. `Purchases` cũng là `ChangeNotifier` cho trạng thái của trang Pro: giá, đang mua, đang chờ duyệt.

**Đối chiếu với cửa hàng.** `Purchases` hỏi cửa hàng lúc mở app, đầu mỗi phiên (mục 5), sau mỗi sự kiện của cửa hàng trên iOS và sau mỗi lần mua lỗi. Câu trả lời đi theo ba nhánh:

1. "Đang sở hữu": bật `pro`, kể cả khi chưa ai bấm khôi phục. Máy mới hoặc app cài lại tự có Pro.
2. Rõ ràng "không sở hữu": tắt `pro` ngay, dù bản lưu đang bật. Nhánh này xử lý hoàn tiền, và cả cờ `pro` đi theo bản sao lưu sang một tài khoản cửa hàng khác (app giữ cấu hình sao lưu mặc định của hệ điều hành).
3. Không trả lời được (mất mạng, lỗi, không có dịch vụ cửa hàng, quá 10 giây): giữ bản lưu, không có hạn.

Vậy app tắt Pro khi cửa hàng thu hồi quyền: iOS ngay khi sự kiện tới, Android ở lần đối chiếu kế tiếp. Trên Android, hoàn tiền mà không thu hồi quyền thì Pro vẫn bật. Đăng xuất hoặc đổi tài khoản cửa hàng thì mất Pro tới khi đăng nhập lại.

Câu trả lời của một lần đối chiếu bắt đầu trước một lần mua thành công thì bị bỏ, để không tắt nhầm Pro vừa mua. Pro tự bật hoặc tự tắt khi người chơi không ở trang Pro thì không có thông báo; đang giữa ván thì vỏ giữ tới khi về kệ, như vỏ mượn hết hạn.

**Hai cửa hàng khác nhau ở chỗ nào** (`lib/services/phone_billing.dart`, đọc từ mã nguồn plugin, chưa chạy trên máy thật):

| | iOS (chỉ StoreKit 2) | Android |
|---|---|---|
| Hỏi quyền sở hữu | `SK2Transaction.currentEntitlements()`: không hiện hộp thoại, không gồm giao dịch đã hoàn tiền và giao dịch không qua xác minh của StoreKit | `queryPurchases` của billing client. Plugin ép mã trả lời thành `ok`, nên mã thật đọc từ `billingResult.responseCode`, qua `billingClientManager` (thành viên `@visibleForTesting` của plugin, một dòng `// ignore`). Mã khác `ok` là "không trả lời được" |
| Sự kiện mua thành công | Chỉ là tín hiệu "có thay đổi": plugin báo hoàn tiền cũng bằng trạng thái `purchased`. App hỏi lại quyền sở hữu rồi mới bật hoặc tắt | Được tin ngay |
| Hoàn tiền | Có sự kiện, xử lý như trên | Không có sự kiện; thấy ở lần đối chiếu kế tiếp |
| Mua lỗi | `buyNonConsumable` ném lỗi | Sự kiện `error` trên luồng giao dịch |
| Kết thúc giao dịch | `SK2Transaction.unfinishedTransactions()` rồi `SK2Transaction.finish`, sau mỗi lần hỏi. Không dùng `completePurchase` của plugin: nó lỗi với id 0 của cửa hàng thử trong Xcode | Xác nhận (`acknowledgePurchase`) ở sự kiện mua và ở mỗi lần đối chiếu; quá 3 ngày không xác nhận thì Play tự hoàn tiền |
| Chờ duyệt | Chỉ biết lúc vừa mua (Ask to Buy). Mở lại app thì trang Pro hiện lại nút mua; Pro tự bật khi được duyệt | Thấy lại lần mua đang chờ ở mỗi lần hỏi, nên trang Pro vẫn báo sau khi mở lại app |

- Luồng giao dịch của plugin được nghe từ trước `runApp`: App Store chỉ gửi giao dịch chưa kết thúc một lần, ngay sau khi mở app. Lần đối chiếu đầu không chặn khung hình đầu.
- "Khôi phục mua" (trang Pro và cài đặt, Apple bắt buộc) chạy cùng phép hỏi đó và báo một trong ba kết quả: có Pro, không có lần mua nào, không tới được cửa hàng. Trên Android còn kết quả thứ tư là lần mua đang chờ duyệt. Riêng iOS gọi `AppStore.sync()` trước khi hỏi, và iOS có thể hiện hộp đăng nhập Apple; lúc mở app không bao giờ gọi `sync()`. Không dùng `restorePurchases()` của plugin.
- Mua lỗi thì đối chiếu lại; nếu hóa ra tài khoản đã có Pro thì báo "Đã khôi phục Pro". Lần mua iOS không qua xác minh của StoreKit không được tính: app báo lỗi mua.
- Chờ duyệt không lưu xuống máy.
- Mọi lời gọi cửa hàng có hạn 10 giây, trừ hai lời gọi chờ người dùng thao tác trên hộp thoại của hệ thống: tờ mua của iOS và `AppStore.sync()`.
- Bản debug mang ID `.dev` nên không thấy `pro_lifetime` trên cả hai cửa hàng: trang Pro của bản debug báo chưa kết nối được cửa hàng, trừ khi chạy từ Xcode với `Pro.storekit` (mục 11).
- `Purchases` gửi `pro_view` và `pro_purchase` qua `Analytics` (mục 7). Các lối vào trang Pro truyền `ProSource` làm tham số của route.

## 7. Đo lường

Plugin `firebase_analytics`, cùng `firebase_core` để gọi `initializeApp()` và plugin Gradle `com.google.gms.google-services` để đọc `google-services.json`. `shared_preferences_android` được khai trực tiếp vì `PhoneAds` đọc SharedPreferences mặc định, nơi UMP ghi. `Analytics` (`lib/services/analytics.dart`) giữ mọi luật và nói chuyện với interface `AnalyticsSdk`. `PhoneAnalytics` (`lib/services/phone_analytics.dart`) là file duy nhất import plugin; test dùng `test/fake_analytics.dart`. `main()` gọi `Firebase.initializeApp()` trước `runApp`, trước UMP; lỗi thì ghi log và app chạy tiếp.

**Khi nào gửi.** Thu thập tắt từ đầu (cờ native) và chỉ bật khi đủ ba điều: bản release (bản debug và profile chỉ gửi khi build với `--dart-define=ANALYTICS=true`, vì dùng chung dự án Firebase); công tắc "số liệu sử dụng" đang bật (mặc định bật); và UMP báo `notRequired` hoặc chữ số thứ tư của `UMP_consentModeValues` là `1`. Đọc khóa đó lỗi ở vùng cần đồng ý thì tắt.

- `Ads` hỏi UMP (mục 6.2) rồi báo cho `Analytics`: sau lần cập nhật đồng ý và form, và sau "Lựa chọn quyền riêng tư". Người có Pro cũng vậy.
- Trước khi UMP trả lời trong lần mở đó, SDK giữ trạng thái bật/tắt của lần trước, để không mất `round_done` của ván dở được mở thẳng. UMP không trả lời (mất mạng) thì cũng giữ. Tắt rồi bật lại công tắc khi UMP chưa trả lời thì số liệu còn tắt tới khi UMP trả lời.
- UMP ghi `UMP_consentModeValues` vào `UserDefaults` trên iOS và SharedPreferences mặc định trên Android; app đọc bằng `shared_preferences`.
- UMP tự gọi `setConsent` của Firebase và cấp cả các mục quảng cáo khi người chơi đồng ý. Sau mỗi câu trả lời, app gọi `setConsent` lần nữa: `analytics_storage` theo kết quả, ba mục quảng cáo luôn từ chối.
- Không dùng consent mode kiểu advanced, vì nó vẫn gửi ping khi người dùng từ chối.
- Tắt công tắc thì gọi `setAnalyticsCollectionEnabled(false)` và `resetAnalyticsData()`. Rút đồng ý trong form chỉ tắt thu thập.

**Cờ native** (`AndroidManifest.xml`, `Info.plist`), đều tắt: thu thập lúc mở app, `ad_storage`, `ad_user_data`, tín hiệu cá nhân hóa quảng cáo, tự gửi `screen_view`; riêng Android thêm ID quảng cáo và đọc chuỗi TCF (`google_analytics_tcf_data_enabled`), riêng iOS thêm IDFV và `GOOGLE_ANALYTICS_TCF_DATA_ENABLED`. Thời hạn giữ dữ liệu trong Firebase đặt 2 tháng; các báo cáo chuẩn không phụ thuộc thời hạn này. Không gửi ID tự tạo, không gửi nội dung người dùng nhập. Hướng dẫn không phải là ván nên không gửi sự kiện nào.

- `round_start`: lần bơm đầu của một ván mới. Chơi tiếp ván dở và hoàn tác đổ lại không tính lại.
- `pro_view`: không gửi khi máy đã có Pro.
- `pro_purchase`: chỉ lần mua thực hiện trong app, một lần. Đang chờ duyệt thì `source` được lưu trong khóa `pro`, để gửi khi Pro bật, kể cả ở lần mở sau. Khôi phục không gửi. Google Play còn báo được lần mua đang chờ, nên câu trả lời "không sở hữu" thì xóa `source`. Giới hạn đã biết: Ask to Buy bị từ chối trên iOS thì `source` còn lưu, lần khôi phục sau đó bị tính là mua.
- `ad_shown`: interstitial và rewarded. Banner đã có số liệu trong AdMob; AdMob cũng tự ghi `ad_query`, `ad_impression` vào Firebase.
- `share`: chạm nút chia sẻ, kể cả khi sau đó người chơi đóng bảng chia sẻ. Không đo được ảnh gửi tới đâu hay mang về bao nhiêu lượt cài.
- `daily_done`: lần đầu xong bể của một món trong ngày, sau `round_done`. Chơi lại bể đó không gửi nữa. `streak` tính tới ngày của bể.

| Sự kiện | Tham số | Trả lời |
|---|---|---|
| `round_start` | toy, mode; ở thử thách thêm challenge | H3: tỷ lệ người chơi món thứ hai |
| `round_done` | toy, mode, seconds, pumps; ở thử thách thêm challenge, stars; ở bể hằng ngày và bể đã qua thêm stars | độ khó, thời lượng phiên; thử thách nào quá khó |
| `daily_done` | toy, streak | H5: bể hằng ngày và D7 |
| `pro_view` | source (skin, settings, shelf, lab, archive) | phễu mua |
| `pro_purchase` | source | H4: tỷ lệ mua Pro |
| `ad_shown` | type | tần suất quảng cáo thực tế |
| `share` | toy, mode | có ai dùng ảnh kết quả không, và từ chế độ nào |

Ở Tank Lab, `mode` là `lab`; không gửi mức nước, số vật hay số đích. Trên bể đã qua, `mode` là `archive`; không gửi ngày của bể. Ở bể hằng ngày và bể đã qua, `stars` là số sao của chính ván đó; không gửi luật của bể. Ở thử thách, `mode` là `challenge`, `challenge` là `id` (`rings.1`) và `stars` là số sao của chính ván đó, không phải số cao nhất đã lưu. Muốn thấy `challenge` và `stars` trong báo cáo Firebase thì tác giả phải khai chúng là custom dimension trong Firebase Console.

Retention D1 và D7 lấy từ báo cáo có sẵn của Firebase. Điểm dừng sau 90 ngày ở `product-spec.md` mục 8 dựa vào các số này.

## 8. Phản hồi: âm thanh và rung

Mọi tiếng và rung đi qua `Feedback`, nơi đọc cài đặt tắt âm, tắt rung và chế độ im lặng của máy. Tên và độ mạnh của các tín hiệu nằm trong `design-system.md`, mục 8. `Feedback` không gọi plugin mà gọi `FeedbackOutput`: app dùng `PhoneOutput`, test dùng bản giả. `TankGame` chỉ báo sự kiện qua callback (`onPress`, `onEmpty`, `onHit`, `onNearMiss`, `onLand`, `onStep`), `PlayScreen` và `TutorialScreen` nối chúng vào `Feedback`. Đích lắc khi một vật suýt vào là việc của riêng `TankGame`.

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

`gen-l10n` có sẵn trong Flutter, file `.arb`. Chín ngôn ngữ: en, es, pt-BR, id, vi, ja, fr, de, ko (ba ngôn ngữ cuối thêm ở #44). Không có chuỗi nào viết cứng trong widget. Bố cục phải chịu được chữ dài hơn 40% và chiều phải sang trái. `test/l10n_test.dart` kiểm bộ khóa, file của iOS, chuỗi viết cứng và tràn chữ ở mọi ngôn ngữ; chiều phải sang trái chưa có test.

- File nằm ở `lib/l10n/`, bản gốc là `app_en.arb`. Thêm hoặc đổi chuỗi thì sửa cả chín file, rồi chạy `flutter gen-l10n`. Mã sinh ra nằm trong `.gitignore`.
- `app_pt.arb` chứa tiếng Bồ Đào Nha của Brazil. `gen-l10n` bắt buộc có file `pt` gốc nên không tách `pt_BR`; máy đặt tiếng Bồ Đào Nha vùng khác cũng dùng bản này.
- Ngôn ngữ theo hệ thống. Ngôn ngữ không hỗ trợ thì dùng tiếng Anh (`preferred-supported-locales` trong `l10n.yaml`).
- Dùng `GlobalMaterialLocalizations` của `material_ui`, không dùng `AppLocalizations.localizationsDelegates` (danh sách đó dành cho `package:flutter/material.dart`).
- Số liệu H1 và H6 ở cuối trang cài đặt chỉ dành cho tác giả nên giữ tiếng Anh, không đưa vào `.arb`.
- Bản dịch es, pt-BR, id, ja (#49), fr, de, ko **chưa có người bản ngữ xem lại**.

## 10. Xử lý lỗi

| Tình huống | Cách xử lý |
|---|---|
| Không có mạng | Chơi bình thường; không quảng cáo; trang Pro báo chưa kết nối được cửa hàng và có nút thử lại |
| Cửa hàng không trả lời (mất mạng, lỗi, không có dịch vụ cửa hàng, quá 10 giây) | Giữ `pro` đã lưu, không có hạn (mục 6.3) |
| SDK quảng cáo hoặc analytics lỗi khi khởi tạo | Bắt lỗi, ghi log, app chạy tiếp không có phần đó |
| UMP không trả lời, form lỗi, quảng cáo không tải được hoặc không hiện được, lời gọi quá 10 giây | Ghi log, app chạy tiếp không có quảng cáo đó. Ô banner giữ chỗ trống; bảng chọn vỏ báo "Hiện chưa có quảng cáo. Thử lại sau." App thử lại khi kệ hiện lần sau (mục 6.1, 6.2) |
| Mua bị hủy | Không hiện gì, không đổi trạng thái |
| Mua lỗi | Thông báo ngắn, không đổi trạng thái; app hỏi lại cửa hàng, nếu tài khoản đã có Pro thì bật và báo "Đã khôi phục Pro" |
| Dữ liệu lưu hỏng | Về mặc định cho khóa đó |
| Máy không đọc được kho lưu | Ghi log, dùng mặc định và không ghi gì trong lần mở app đó, để không đè lên dữ liệu còn tốt |
| Âm thanh hoặc rung lỗi | Ghi log, app chạy tiếp không có phần đó |
| Máy không ghi được | Ghi log, giữ giá trị trong bộ nhớ, app chạy tiếp |
| Không tạo được ảnh kết quả hoặc không mở được bảng chia sẻ | Ghi log, thông báo ngắn "Không chia sẻ được. Thử lại sau." Người chơi tự đóng bảng thì không hiện gì |
| Vật bị kẹt | Nút "đổ lại" luôn có ở thanh trên |
| App vào nền giữa ván | Lưu ván của món đang chơi ngay khi app rời foreground; mở lại thì tiếp tục đúng chỗ, kể cả khi app đã bị tắt. Bơm được nhả; đồng hồ chỉ chạy tiếp từ lần bơm đầu tiên, cả khi vào lại ván từ kệ. Flame tự dừng vòng lặp khi app bị che. Không lưu định kỳ: app crash thì quay về bản lưu gần nhất |
| Bấm nhầm đổ lại | Giữ trạng thái ván cũ 5 giây để hoàn tác, không hỏi xác nhận. Ván cũ chỉ nằm trong bộ nhớ: về kệ hoặc app bị tắt trong lúc đó thì mất. Hoàn tác xong, nước lặng và đồng hồ chờ lần bơm đầu tiên. Ván đã xong hoặc chưa bơm lần nào thì không có hoàn tác |

## 11. Kiểm thử

| Lớp | Cách kiểm | Trạng thái |
|---|---|---|
| Vật lý và luật tính điểm | `flutter test`, chạy Box2D thật trên máy phát triển | Có 128 test trong `sim_test.dart`, gồm test bấm bơm ngẫu nhiên để bắt vật bị kẹt trên bể Free, bể hằng ngày, thử thách và cả 186 bể của Tank Lab, test vòng đã tính bị vòng khác đội lên vẫn ở trên cọc, test nước càng đặc thì vật chìm càng lâu, test lưu rồi dựng lại ván, test từ chối ván của bể khác, test bể có đích dời chỗ, test của từng luật (giữ luật, phá luật, cờ `broken` qua lưu và khôi phục, ván lưu từ bản chưa có luật) và test vành hẹp (bóng vào giữa vành thì được tính, bóng mà vành thường nhận thì trượt vành hẹp, ngưỡng tính điểm theo chiều ngang, người chơi giả lập xong 60 bể vành hẹp 2 và 3 rổ trong 4 giờ mô phỏng). Món Câu cá có nhóm test riêng: cắn câu sau 0,5 giây, chỉ miệng cá cắn, tầm cắn 0,35, lưỡi câu bận trong lúc kéo, cá đã câu không cản cá khác, cá tới nắp cùng lúc được báo lần lượt, ván lưu giữa lúc kéo, và người chơi giả lập xong bể Free với 3 tới 6 cá. Món Thả xu cũng có nhóm test riêng: xu dựng đứng ở khe 0,25 giây thì vào và nằm ngang dưới đáy ống heo, xu nằm ngang hoặc nghiêng quá thì không, tầm 0,3 của khe, xu nghiêng ra ngoài vẫn rơi vào đúng ống heo của khe đó, nước lặng thì xu tự dựng đứng, xu nằm trên mái thì trượt xuống, một ống heo chứa đủ 8 xu chồng lên nhau, khe nhận xu tiếp theo khi xu trước còn rơi, ván lưu giữa lúc xu rơi, và người chơi giả lập xong bể Free với 3 tới 8 xu. Suýt vào có nhóm test riêng cho cả bốn món: rời đi sớm, rời đi sau nửa thời gian, được tính, hai lần trong một giây, đích khác màu, lưỡi câu bị cá khác lấy mất. Hai vật cuối có nhóm test riêng: nửa thời gian và tầm rộng hơn, nước đẩy về đích, không đẩy về đích khác màu, rổ đầy hoặc cọc làm lệch thăng bằng, cá và xu không được giúp ở đích sai luật, đích gần nhất khi vật ở giữa hai đích, chỗ mà vật kia sắp chiếm, ván dở mở lại, và vật thứ ba từ cuối thì chưa được giúp. `last_piece_test.dart` đo phần của vật cuối trên bể Free: 100 ván mỗi món với ngưỡng 30%, vì số ván ít thì số đo dao động; đủ 1000 ván thì ngưỡng là 25%. `trace_test.dart` giữ mã băm của mười một ván bơm ngẫu nhiên, bảy của hai món đầu, hai của Câu cá và hai của Thả xu: Box2D trên máy phát triển lặp lại đúng từng bit, nên mã đổi nghĩa là vật lý đổi. Chỉ cập nhật mã trong thay đổi cố ý đổi cảm giác nước hoặc đổi một bể Free; nâng Flutter hoặc Xcode cũng có thể làm đổi mã. `game_test.dart` kiểm đích được vẽ theo `TankConfig` và `lib/game/` không import services, app hay widget |
| Phần kiểm hợp lệ của bể | Test thuần, không cần Box2D (`tank_config_test.dart`): mỗi luật có một bể giữ luật và một bể phá luật, hai bể chỉ khác nhau một số; các bể Free và bể hướng dẫn hợp lệ; JSON của bể không luật giữ nguyên | Có |
| Sinh bể hằng ngày | Test thuần, không cần Box2D (`daily_test.dart`): khóa ngày đổi lúc nửa đêm giờ máy; trên 10 năm (01/01/2027–31/12/2036) mọi bể hợp lệ và không ngày nào phải lùi về bể thay thế; bể nằm trong khoảng rút và dùng hết khoảng đó; các luật của một món chia đều số ngày; mốc và giới hạn bơm đúng cho từng luật và số vật; một năm có ít nhất 350 bể khác nhau; mã băm của 10 năm bể cùng mốc và các kích thước mà bể hằng ngày dùng trong `tank_config.dart`. `sim_test.dart`: người chơi bấm bơm ngẫu nhiên xong bể của 60 ngày đầu, mỗi ván có 4 giờ mô phỏng, trung vị không quá 468 giây (Ring Toss), 167 (Water Hoops), 270 (Câu cá) và 285 (Thả xu). Chạy tay cả 10 năm bằng `--dart-define=DAILY_DAYS=3653` khi đổi bộ sinh, `valid` hoặc hằng cảm giác nước; và `tool/make_challenge_lines.dart` với cùng tham số đó, để biết bể nào cũng đạt được ba sao | Có. Lần chạy 3653 ngày với Câu cá và Thả xu (#86, 02/01/2027): cả 7.306 ván xong, lâu nhất 896 giây, và mọi bể đạt được ba sao. Lần chạy với bể có luật của hai món đầu (#84, 02/01/2027): cả 7.306 ván xong và mọi bể đạt được ba sao. Lần chạy với đoạn cuối của #82 (01/01/2027): cả 7.306 ván xong, lâu nhất 988 giây. Lần chạy trước đó (27/12/2026): cả 7.306 ván xong; hai ván Ring Toss cần hơn một giờ (4476 và 5755 giây). Chưa có người thật chơi các bể này |
| Thử thách | `challenges_test.dart`: đủ 8 thử thách mỗi món với `id` cố định; mọi bể hợp lệ, có đúng một luật chính, `goal` nhỏ hơn `pressLimit`, chỉ số màu nằm trong bảng màu; luật tính sao ở đúng mốc và ngay trên mốc; phát lại chuỗi bơm mẫu của cả 32 thử thách và đạt 3 sao. `sim_test.dart`: người chơi bấm bơm ngẫu nhiên xong mọi thử thách với 5 seed | Có. Tác giả báo cả 16 bài của Ring Toss và Water Hoops hoàn thành được trên máy thật (#36, 28/12/2026). Chưa có người thật chơi 16 bài của Câu cá và Thả xu |
| Thử thách trên màn hình | Widget test (`app_test.dart`): mở cả 32 thử thách từ kệ và Back từng tầng; thẻ luật của từng loại luật, biến mất ở lần bơm đầu; phá luật thì còn 1 sao và ván chơi tiếp; số lần bơm ở `goal`, `goal` + 1, `pressLimit`, `pressLimit` + 1; lớp kết quả 1, 2, 3 sao; sao chỉ tăng; ván dở riêng và mở app vào đúng ván; hoàn tác đổ lại; interstitial; tham số `challenge` và `stars`; nhãn và vùng chạm. Tràn chữ ở mọi ngôn ngữ nằm ở `l10n_test.dart` | Có. Đã xem bản debug bằng tiếng Việt trên iOS Simulator và emulator Android 17, trên emulator cả ở cỡ chữ 2,0 (27/12/2026). Trên emulator, với ad unit thử, interstitial hiện khi rời lớp kết quả về màn chọn, và đóng quảng cáo thì màn chọn hiện ra với sao mới. Chưa thử với TalkBack hay VoiceOver |
| Tank Lab | Test thuần (`lab_test.dart`): đi hết mọi nút từ bể Free, ra đúng 72, 24, 36 và 54 bể, bể nào cũng hợp lệ và không quá 10 vật; số sai không dựng ra bể. Widget test (`app_test.dart`): chưa có Pro thì tới trang Pro; bể được chơi và được giữ đúng như đã chỉnh, riêng từng món; nút tắt ở hai đầu; không kỷ lục, không quảng cáo; ván dở giữ khi bể không đổi; mở app vào đúng ván, và vào kệ khi không còn Pro; dữ liệu hỏng về bể Free; nhãn và vùng chạm. Chữ ở mọi ngôn ngữ nằm ở `l10n_test.dart` | Có. Đã xem bản debug bằng tiếng Việt trên iOS Simulator với cửa hàng giả (30/12/2026). Chưa thử: máy thật, cảm giác của nước loãng và nước đặc, TalkBack, VoiceOver |
| Luật quảng cáo | Test `Ads` với `FakeAds` và đồng hồ giả (`ads_test.dart`): bốn điều kiện của interstitial, phiên mới sau 30 phút, đồng hồ lùi, quảng cáo quá 1 giờ, 3 lượt mượn mỗi ngày, thứ tự đồng ý, vùng EEA, mất mạng, Pro, banner, tắt tiếng; giá trị của `adRequest()` và việc không có `AdRequest(` thứ hai. Widget test cho ô banner, ba lối rời lớp kết quả, các lối không được kích, mở app vào ván dở, mượn vỏ, mục mở lại form (`app_test.dart`) | Có. `PhoneAds` không có test tự động |
| Quảng cáo và đồng ý trên máy ảo | Thủ công, bản debug với ad unit thử của Google. Để tới lớp kết quả nhanh, ghi một ván gần xong vào bộ nhớ của app rồi mở lại. Vùng EEA: build với `--dart-define=UMP_DEBUG_EEA=true` | Đã thử 26/12/2026 trên iPhone 18 Pro Simulator (iOS 27.3) và emulator Android 17: banner ở kệ, interstitial khi rời lớp kết quả (nút "Về kệ" trên iOS, Back hệ thống trên Android), mượn vỏ, bộ đếm `ads` và khóa `gad_rdp`. Riêng iOS: form EEA, từ chối rồi quảng cáo vẫn tải, mở lại form từ cài đặt, máy có Pro thì không có ô và không có yêu cầu quảng cáo. Riêng Android: quảng cáo vẫn tải sau khi gỡ bốn quyền, chế độ máy bay thì ô để trống và app chạy tiếp. Trước khi kệ hiện, app không gửi byte nào ra mạng trên Android (đọc bộ đếm theo UID) và không mở kết nối HTTP nào trên iOS. Chưa kiểm: xem "Chưa kiểm" bên dưới |
| Lưu và đọc | Test với `InMemorySharedPreferencesAsync`, gồm dữ liệu hỏng và lỗi của máy | Có cho `settings`, `progress` (gồm sao thử thách), `records`, `daily`, `rounds`, `pro`, `ads` |
| Luồng màn hình | Widget test: kệ → chơi → kết quả → kệ | Có, cùng với lưu ván dở, mở app vào đúng màn, hoàn tác đổ lại, tín hiệu, cài đặt (`app_test.dart`) |
| Kỷ lục | Test thuần cho luật so (`result_test.dart`) | Có |
| Huy chương | Test thuần cho từng mốc ở ngay dưới, đúng và ngay trên mốc (`medals_test.dart`); widget test: số lần bơm đếm tới từng mốc và tụt mốc không có tiếng, huy chương của ván trên lớp kết quả, huy chương cao nhất trên kệ chỉ tăng và còn sau khi mở lại app, bốn chế độ kia không có (`app_test.dart`); bố cục ở 9 ngôn ngữ (`l10n_test.dart`) | Có. Chưa xem trên máy thật |
| Bể hằng ngày trên màn hình | Test thuần cho chuỗi ngày (`streak_test.dart`); widget test với đồng hồ giả: vào từ kệ, dấu tích, chuỗi, `daily_done` một lần, thẻ luật và số lần bơm ở từng mốc, sao chỉ tăng, chuỗi giữ được với một sao, ván qua nửa đêm, ván dở của hôm qua, ván dở riêng với chơi tự do (`app_test.dart`) | Có. Tác giả báo bể đổi đúng lúc nửa đêm ở ít nhất 3 múi giờ trên máy thật (#36, 28/12/2026) |
| Kho bể đã qua | Widget test với đồng hồ giả (`app_test.dart`): chọn ngày và chơi đúng bể của ngày đó ở cả bốn món; chưa có Pro thì tới trang Pro; ngày đầu và ngày cuối; đồng hồ trước 2027; không vá chuỗi ngày, không kỷ lục, không quảng cáo; sao được ghi, chỉ tăng, hiện trên lịch và trên nút; ván dở của từng món, và lời báo trước khi ngày khác thay nó; mở app vào đúng ván, và vào kệ khi không còn Pro; lịch không tự rung; nhãn và vùng chạm. Chữ trên ảnh chia sẻ ở `share_test.dart`, mọi ngôn ngữ ở `l10n_test.dart` | Có. Đã xem bản debug bằng tiếng Việt trên iOS Simulator với cửa hàng giả (30/12/2026). Chưa thử: máy thật, TalkBack, VoiceOver |
| Vỏ máy | Test thuần cho luật mở và mượn, thời điểm truyền vào hàm (`skins_test.dart`); widget test cho bảng chọn, hết hạn giữa ván, dòng mở `mint` (`app_test.dart`); hai mốc của `mint` và `sky` ở ngay dưới và đúng mốc; đọc điểm ảnh của viền nút bơm (`pump_test.dart`) | Có |
| Album sticker | Test thuần (`album_test.dart`): mỗi bể xong đúng ngày cho đúng một sticker, tính chung mọi món; bể đã qua, ván khác và sao thì không; đủ 24 thì dừng; thứ tự cố định; mỗi sticker một ảnh riêng, góc trong suốt. Widget test: thẻ trên kệ, trang album, nhãn cho trình đọc màn hình, dòng báo trên lớp kết quả chỉ ở lần xong đầu (`app_test.dart`); tên không bị ngắt giữa chữ ở 9 ngôn ngữ (`l10n_test.dart`) | Có. Chưa xem trên máy thật |
| Nền bể | Test thuần cho năm mốc ở ngay dưới và đúng mốc, chuỗi dài nhất, nền của từng món (`backdrops_test.dart`); đọc điểm ảnh: nền phủ kín bể và nằm sau vật, viền vật đạt tương phản 5 trên từng file ảnh (`game_test.dart`); widget test cho thẻ "Nền", ổ khóa, lưu, dòng báo mở nền (`app_test.dart`) | Có. Ảnh tải lỗi chưa có test |
| Bộ trang trí | Test thuần cho năm mốc ở ngay dưới và đúng mốc, bộ của từng món (`decors_test.dart`); đọc điểm ảnh: mực và viền nút trên hoa văn của mọi vỏ (`game_test.dart`), sáu loại vật khi bỏ màu, trang trí chỉ làm vật sẫm đi, hình trên đích mang màu của đích (`symbols_test.dart`); widget test cho thẻ "Trang trí", ổ khóa, lưu, dòng báo mở bộ, hoa văn trên ảnh chia sẻ (`app_test.dart`); ba thẻ vừa một dòng ở mọi ngôn ngữ (`l10n_test.dart`, tiếng Nhật không đo được vì thiếu phông) | Có |
| Trợ năng | `meetsGuideline` trên mọi màn, nhãn và thao tác của hai bơm, bộ đếm, cờ giảm chuyển động của Android và iOS (`app_test.dart`); đọc điểm ảnh của ký hiệu trên vật, của màu và huy hiệu trên đích có màu, và của vành rổ thường và hẹp (`symbols_test.dart`) | Có |
| Ảnh chia sẻ | Test thuần cho chữ trên ảnh (`share_test.dart`); widget test với hàm chia sẻ giả: ảnh đúng cỡ và đúng màu vỏ ở ba chế độ, vị trí nút, sự kiện `share`, chạm hai lần, lỗi, chữ mang kiểu của app, rời màn hoặc chơi lại trước khi ảnh xong, hướng dẫn không có nút (`app_test.dart`). Bảng chia sẻ thật: thủ công | Có. Đã thử bản debug 27/12/2026. iPhone 17e Simulator (iOS 27.3), tiếng Anh, chơi tự do và một thử thách: bảng chia sẻ mở, "Lưu hình ảnh" hỏi quyền rồi ảnh nằm trong Photos. Emulator Android 17, tiếng Việt, cả ba chế độ: bảng chia sẻ mở với ảnh xem trước, đóng bảng thì về lại lớp kết quả và chia sẻ lại được. Tác giả chia sẻ được ảnh từ bản release trên Xiaomi 13T, Android 16 (27/12/2026). Trên iPhone thật, tác giả chia sẻ được ảnh và lưu được vào Photos (#36, 28/12/2026). Chưa thử: iPad, từ chối quyền ảnh |
| Hướng dẫn | Test luật chuyển bước trên `TankSim` thật (`tutorial_test.dart`); widget test cho bỏ qua, kết thúc, mở lại (`app_test.dart`) | Có |
| Phản hồi | Test `Feedback` với `FakeOutput`; so file âm thanh với script. Nghe và cảm nhận rung thì thủ công trên máy thật | Có test; đã duyệt trên Xiaomi 13T, chưa thử trên iPhone |
| Luật Pro | Test `Purchases` với `FakeBilling` (`purchases_test.dart`): mua, hủy, lỗi, chờ rồi duyệt, khôi phục, hoàn tiền, cửa hàng không trả lời, cờ `pro` từ bản sao lưu, cuộc đua giữa đối chiếu và mua. Widget test cho bốn trạng thái của trang Pro, các lối vào, nút Back, thẻ trên kệ theo số phiên (`app_test.dart`). Bộ đếm phiên với thời điểm truyền vào | Có. `PhoneBilling` không có test tự động |
| Pro trên iOS Simulator | Thủ công, chạy app từ Xcode với `ios/Runner/Pro.storekit` (cửa hàng thử cục bộ, một sản phẩm `pro_lifetime`, đã gắn vào scheme Runner): mua, hủy, chờ duyệt, hoàn tiền, khôi phục. Hoàn tiền và duyệt nằm ở Debug ▸ StoreKit ▸ Manage Transactions… của Xcode. Chờ duyệt cần Ask to Buy: thêm `"_askToBuyEnabled": true` vào `settings` của file rồi chạy lại, và không commit dòng đó. Khôi phục mở hộp đăng nhập giả lập của Xcode; bấm Cancel ở đó thì app báo chưa kết nối được cửa hàng. `flutter run` không nạp file này và bản release không dùng nó | Đã thử 26/12/2026 trên iPhone 18 Pro Simulator (iOS 27.3, Xcode 27.3): cả năm tình huống đúng, và Pro còn bật sau khi chạy lại app |
| Luật đo lường | Test `Analytics` với `FakeAnalytics` (`analytics_test.dart`): đồng ý, công tắc, bản debug, SDK lỗi, bảy sự kiện. Đường UMP → `Analytics` và `ad_shown` ở `ads_test.dart`, `pro_purchase` ở `purchases_test.dart`, sự kiện từ màn hình ở `app_test.dart` | Có. `PhoneAnalytics` và phần đọc đồng ý trong `PhoneAds` không có test tự động |
| Đo lường trên máy ảo | Thủ công, bản debug với `--dart-define=ANALYTICS=true --dart-define=UMP_DEBUG_EEA=true`, đọc log Firebase. iOS: mở app bằng `xcrun simctl launch` với `-FIRDebugEnabled`, đọc `log stream --level debug`. Android: `adb shell setprop log.tag.FA VERBOSE` và `log.tag.FA-SVC VERBOSE`, đọc `logcat` (sự kiện ở `FA-SVC`) | Đã thử 26/12/2026 trên iPhone 18 Pro Simulator và emulator Android 17: từ chối thì tắt (`2222`), đồng ý thì bật (`1111`) và ba mục quảng cáo vẫn bị từ chối, `round_start` và `pro_view` được ghi, tắt công tắc thì tắt thu thập và `reset`. Chưa thử: DebugView trên console, bản release, máy thật, `round_done`, `pro_purchase`, `ad_shown`, vùng không cần đồng ý |
| Mua thật, quảng cáo thật, đồng ý thật | Thủ công trên máy thật với tài khoản thử của hai cửa hàng và ad unit thật | Chưa làm (#29) |
| Hiệu năng H6 | Thủ công, bản release, đọc số ở cuối trang cài đặt | Xiaomi 13T đạt; chưa đo máy khác |

**Chưa kiểm về quảng cáo (chuyển sang #29 và #41):**

- Tiếng của app có còn chạy sau một quảng cáo có tiếng không: máy ảo không nghe được.
- Ad unit thật, bản release và máy thật; quảng cáo thật không có để tải (no fill); form ở vùng EEA thật.
- Form EEA trên Android và mất mạng trên iOS: mỗi thứ mới thử trên một nền tảng.
- Hạn 10 giây của các lời gọi trong `PhoneAds`, và banner tự làm mới.
- Trên iOS, lúc mở app có một lần tra tên miền trước lời gọi của UMP; chưa biết của thành phần nào. Không có kết nối nào được mở theo sau nó.
- Màn hẹp hơn 320 dp mới có widget test.

## 12. Build và phát hành

- App ID `com.xocami.pocketwatertoys`; bản debug thêm `.dev` để cài song song với bản release.
- Máy phát triển là Mac Mini; mọi thao tác Claude Code làm trên máy này.
- Ba file cấu hình Firebase (`android/app/google-services.json`, `ios/Runner/GoogleService-Info.plist` và `GoogleService-Info-dev.plist`) bị gitignore, nên bản clone mới và worktree phải chép vào. Thiếu thì build lỗi. Trên iOS, một build phase chép file plist theo bundle ID.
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
| 2. Giữ chân | `TankConfig`, `daily.dart`, `challenges.dart`, ảnh chia sẻ, nền bể, bộ trang trí và mốc mở khóa |
| 3. Kiếm tiền | Tank Lab, kho bể đã qua, thêm skin Pro, giá theo nước |
| 4. Mở rộng | Món 3, Câu cá (#42): `Toy.fishing`, `Lure`, `TankConfig.fishing`, kệ hai tầng trên điện thoại. Món 4, Thả xu (#43): `Toy.coins`, `Bank`, `TankConfig.coins`, món thứ hai của tầng kệ dưới. Đã xét hai lần và không tách giao diện chung cho các món (mục 4.2) |

## 14. Điểm còn mở

1. H6 mới đo trên Xiaomi 13T; H1 chưa thử với người chơi (tác giả quyết định bỏ qua, #9, 30/12/2026).
2. Cảm giác nước mới chỉnh bằng số liệu mô phỏng.
3. Trên iPhone thật mới thử chia sẻ ảnh kết quả (#36, 28/12/2026); phần còn lại của iOS mới chạy bản debug trên Simulator.
4. Chưa có phương án chống bẻ khóa Pro; chấp nhận cho đến khi có doanh thu đáng kể.
5. Món Câu cá và món Thả xu chưa có người thật chơi và chưa chạy trên máy thật; các số của chúng đến từ mô phỏng (mục 4.2).
