# Pocket Water Toys — Design System và Token

Cập nhật: 30/12/2026. Áp dụng từ Phase 1. Mục 11 liệt kê những chỗ mã còn lệch.

Nguồn sự thật của token là `lib/theme/tokens.dart`, bộ màu vỏ ghép ở `lib/theme/skins.dart`. Tài liệu này giải thích; giá trị lấy theo mã.

## 1. Nguyên tắc

1. **Món đồ chơi là giao diện.** Màn chơi là một món đồ nhựa chiếm cả màn hình, không phải một game có khung UI bao quanh.
2. **Nhựa bóng, màu kẹo, một phong cách.** Vật và đích của cả bốn món là ảnh (mục 3.3); bể, nút bơm, vỏ máy, ký hiệu, dây câu và bọt khí vẽ bằng mã; còn lại ảnh chỉ dùng để trang trí (tường và ván kệ, nền bể, icon app). Không dùng logo, tên hay kiểu dáng của hãng đồ chơi có thật.
   Phần giao diện quanh món đồ (thẻ, nút, bảng chọn, các trang) là **đất sét mờ** (claymorphism, mục 5.1): mềm, dày, màu nhạt hơn để món đồ nhựa bóng vẫn nổi nhất. Không dùng kiểu này cho vỏ máy, bể, vật và nút bơm.
3. **Một tầng điều hướng.** Kệ → món đồ → về kệ. Riêng thử thách có thêm một màn chọn ở giữa (mục 9.14). Kết quả là lớp phủ, không phải màn riêng.
4. **Không chặn người chơi.** Không popup che màn hình, không quảng cáo trong lúc chơi, không đồng hồ đếm ngược.
5. **Không phân biệt chỉ bằng màu.** Mỗi màu vật luôn đi kèm một ký hiệu.
6. **Chữ ít, biểu tượng nhiều.** Bố cục chịu được chữ dài hơn 40% và chiều phải sang trái.

## 2. Ba lớp token

```
Primitive   giá trị thô:            color.brown.800 = #4A3424
    ↓
Semantic    mục đích:               color.ink = color.brown.800
    ↓
Component   dùng trong thành phần:  resultCard.title = color.ink
```

Widget và mã vẽ chỉ dùng lớp semantic hoặc component. Không viết màu, cỡ chữ hay `Duration` thô ngoài `tokens.dart`; `test/tokens_test.dart` kiểm điều này.

Tên token trong tài liệu dùng dấu chấm. Trong Dart, đổi thành camelCase trong các lớp hằng: `color.ink` → `AppColors.ink`, `text.title` → `AppText.title`, `space.md` → `Space.md`, `radius.md` → `Radii.md`, `shadow.sm` → `Shadows.sm`, `motion.fast` → `Motion.fast`, `toyCase.width` → `ToyCaseTokens.width`. Ba màu nước là một danh sách `AppColors.water`, sáu màu vật là `AppColors.pieces` (`piece.1` ở chỉ số 0), ba màu huy chương là `AppColors.medals` (vàng ở chỉ số 0).

## 3. Màu

### 3.1 Primitive

| Token | Giá trị | Ghi chú |
|---|---|---|
| `color.brown.800` | `#4A3424` | mực chính |
| `color.brown.600` | `#6F5340` | mực phụ |
| `color.brown.400` | `#A89684` | chỉ cho trạng thái tắt |
| `color.wood.500` | `#B07A4B` | ván kệ |
| `color.cream.100` | `#F6E7CE` | tường sau kệ |
| `color.white` | `#FFFFFF` | |
| `color.black` | `#000000` | bóng đổ, vùng tối và hoa văn trên nhựa; luôn có độ trong suốt |
| `color.water.100` | `#D9F5FB` | mặt nước |
| `color.water.300` | `#9BE0F2` | giữa bể |
| `color.water.500` | `#5CC3E6` | đáy bể |
| `color.slate.400` | `#8595A4` | vành vòi phun |
| `color.slate.600` | `#4B5A68` | vòi phun |
| `color.ice.50` | `#F4FBFD` | sàn bể |
| `color.red.600` | `#D92B3A` | |
| `color.purple.600` | `#6B3FD4` | |
| `color.green.700` | `#0B7F4A` | |
| `color.orange.700` | `#C2460E` | |
| `color.blue.700` | `#1F4FD8` | |
| `color.pink.700` | `#C2247A` | |
| `color.danger.700` | `#B3261E` | |
| `color.gold.300` | `#FFD76A` | nhãn Pro, huy chương vàng |
| `color.silver.200` | `#D5DCE3` | huy chương bạc |
| `color.bronze.300` | `#E5A571` | huy chương đồng |
| `color.peach.100` | `#FFDCCB` | |
| `color.lilac.100` | `#E6DEFB` | |
| `color.sky.100` | `#DCE8FF` | |

### 3.2 Semantic

| Token | Trỏ tới | Dùng cho | Tương phản đã đo |
|---|---|---|---|
| `color.surface.wall` | cream.100 | nền kệ (phía sau ảnh tường), cài đặt, trang Pro, màn khởi động | – |
| `color.surface.card` | white | thẻ kết quả, bảng chọn, tấm clay, nút tròn | – |
| `color.surface.card.peach` | peach.100 | thẻ "Thử thách", ô thử thách của Ném vòng | mực 9,0; chỗ tối nhất 8,1 |
| `color.surface.card.lilac` | lilac.100 | thẻ Pro, ô thử thách của Bóng rổ nước | mực 9,0; chỗ tối nhất 8,1 |
| `color.surface.card.sky` | sky.100 | nút phụ, tab, nút cộng trừ, nút chia sẻ, công tắc tắt, thẻ "Album sticker" | mực 9,4; `color.action` 5,4; chỗ tối nhất 4,8; khi nhấn 4,5 |
| `color.ink` | brown.800 | chữ và biểu tượng chính | 9,5 trên wall; 11,6 trên card |
| `color.ink.muted` | brown.600 | chữ phụ, **chỉ trên wall và card** | 5,8 trên wall; 7,0 trên card |
| `color.ink.disabled` | brown.400 | mục bị tắt | 2,3 (chấp nhận cho trạng thái tắt) |
| `color.action` | blue.700 | nút chính, liên kết | chữ trắng 6,6; trên wall 5,4 |
| `color.danger` | danger.700 | xóa dữ liệu, lỗi | 6,5 trên card |
| `color.success` | green.700 | đã hoàn thành | 5,1 trên card |
| `color.pro` | gold.300 | nhãn và viền Pro | mực 8,4 trên nền này |
| `color.medal` vàng / bạc / đồng | gold.300 / silver.200 / bronze.300 | mặt huy chương, luôn có viền `color.ink` và số thứ hạng | mực 8,4 / 8,4 / 5,5 |
| `color.medal.ribbon` | red.600 | hai đuôi dây của huy chương, có viền `color.ink` | chỉ để trang trí |
| `color.water.top` / `.mid` / `.bottom` | water.100 / 300 / 500 | dải màu nước, điểm dừng 0 / 0,55 / 1 | – |
| `color.target.glow` | gold.300 | viền sáng quanh cọc trong hướng dẫn; quầng sau đích khi một vật đang ở đúng chỗ (mục 9.3) | trong hướng dẫn chỉ để trang trí, cọc đã có viền riêng; quầng sau đích có viền `color.piece.outline` |
| `color.piece.outline` | brown.800 | viền mọi vật trong nước, và viền vòm, đế của nút bơm trên vỏ máy (mục 9.2); có độ trong suốt thì là bóng của khung bể và của vòm nút | 10,2 / 7,9 / 5,8 trên ba mức nước |
| `color.piece.symbol` | white | ký hiệu trên vật (mục 3.3) | 4,8–6,6 trên sáu màu vật |
| `color.target` | white | cọc, vành rổ, lưới; luôn có viền | 1,1 / 1,5 / 2,0 trên ba mức nước |
| `color.tank.floor` | ice.50 | sàn bể, khi ảnh `floor.png` chưa nạp | – |
| `color.nozzle` | slate.600 | thân vòi phun, có viền và lỗ `color.piece.outline` | – |
| `color.nozzle.lip` | slate.400 | mặt vành quanh miệng vòi | – |
| `color.shelf.board` | wood.500 | ván kệ (phía sau ảnh ván) | – |

Ba màu nhạt là `AppColors.cardPeach`, `cardLilac` và `cardSky`. Chữ trên đó luôn dùng `color.ink`; riêng trên `sky` được dùng `color.action`. `test/clay_test.dart` đo các cặp này ở chỗ tối nhất của bề mặt, và chữ trắng ở chỗ sáng nhất của nút chính.

Một số primitive dùng chung cho giao diện và game: `blue.700`, `brown.800`, `green.700`, `red.600`, `white`, `gold.300`. Muốn đổi màu giao diện thì trỏ token semantic sang primitive khác, không sửa giá trị ở đó.

`color.ink.muted` không dùng trên vỏ máy: trên vỏ hồng chỉ đạt 2,95. Chữ trên vỏ máy luôn dùng `color.ink`.

### 3.3 Màu vật trong nước

Sáu màu dưới đây có độ sáng gần như bằng nhau (tương phản giữa chúng chỉ 1,0–1,4). Người mù màu không phân biệt được bằng màu, nên **ký hiệu là bắt buộc**, và luật "đúng màu" luôn hiện cả ký hiệu ở đích.

| Token | Màu | Ký hiệu | Tương phản với nước (trên / giữa / đáy) |
|---|---|---|---|
| `piece.1` | red.600 | chấm tròn | 4,2 / 3,3 / 2,4 |
| `piece.2` | purple.600 | sọc ngang | 5,6 / 4,4 / 3,2 |
| `piece.3` | green.700 | tam giác | 4,4 / 3,5 / 2,5 |
| `piece.4` | orange.700 | chữ thập | 4,4 / 3,4 / 2,5 |
| `piece.5` | blue.700 | hình vuông | 5,8 / 4,5 / 3,3 |
| `piece.6` | pink.700 | ngôi sao | 4,8 / 3,8 / 2,7 |

Cách vẽ ký hiệu, màu `color.piece.symbol`:

- **Vòng:** ba ký hiệu dọc nửa trước, nghiêng theo vòng. Vòng không có vệt bóng nhựa, vì dải màu chỉ rộng khoảng 8 dp và vệt bóng sẽ đè lên ký hiệu.
- **Bóng:** một ký hiệu ở giữa, luôn đứng thẳng dù bóng xoay, vì sọc nghiêng dễ lẫn vào sợi lưới. Vệt bóng nhựa nhỏ và nằm sát mép.

`test/symbols_test.dart` kiểm sáu ký hiệu khác nhau từng đôi khi bỏ màu, và kiểm đích có màu (bên dưới): màu của đích, ký hiệu trong huy hiệu trùng với ký hiệu trên bóng cùng màu, đích không màu vẫn trắng và không có huy hiệu.

Bể mặc định: Ring Toss dùng `piece.1`–`piece.5`, mỗi màu 2 vòng; Water Hoops dùng `piece.1`–`piece.4`, mỗi màu 2 bóng.

Ở đáy bể một số màu không đạt 3:1, vì vậy mọi vật đều có viền `color.piece.outline`. Viền đạt ít nhất 5,8 ở mọi độ sâu.

Cọc, vành rổ và lưới dùng `color.target` màu trắng, không dùng màu của vật, để không gợi ý rằng đích chỉ nhận một màu. Trắng trên nước chỉ đạt 1,1–2,0 nên cũng phải có viền này. Riêng lưới chỉ viền hai sợi biên và dây đáy: sợi trong để mảnh và không viền, nếu không sẽ che mất bóng.

**Đích có màu.** Trong bể có luật "đúng màu", đích chỉ nhận một màu thì mang màu đó: cọc tô thân và đế bằng màu của vật, rổ tô vành. Trên ảnh (cọc và vành), viền nhân cùng màu nên thành màu sẫm của đích; khi vẽ bằng mã, viền `color.piece.outline` giữ nguyên. Lưới không mang màu của vật. Đích nhận mọi màu vẫn trắng, kể cả khi đứng cạnh đích có màu.

Màu không đủ cho người mù màu, nên đích có màu treo thêm một **huy hiệu**: hình tròn cỡ quả bóng, tâm nằm dưới đế cọc, đáy lưới hoặc đáy ống heo một khoảng `badge.drop`. Dưới lưỡi câu thì khoảng đó tính từ chỗ thấp hơn tâm chỗ cong `hook.badgeDrop`, để huy hiệu không chạm lưỡi câu. Từ ngoài vào: viền `color.piece.outline`, vành trắng rộng `badge.rim`, nền màu của vật, và ký hiệu của màu đó với cùng cỡ như trên bóng. Vành trắng và việc không có vệt bóng nhựa giúp huy hiệu không bị nhìn nhầm thành một quả bóng nằm dưới rổ. Huy hiệu chỉ để nhìn: không va chạm, và vật trôi qua thì che nó.

**Trang trí trên vật và đích** (bộ trang trí, mục 3.6). Trên vật chỉ có mảng màu **sẫm hơn** màu vật (pha 24% đen), nằm dưới ký hiệu, nên ký hiệu trắng không bao giờ kém rõ đi. Không dùng họa tiết: khe giữa hai ký hiệu trên vòng chỉ rộng 6–8 dp, và một chấm hay ngôi sao ở đó sẽ bị đọc thành ký hiệu thứ tư. Mảng trên bóng xoay theo bóng. Chóp cọc và hai đầu vành rổ có một hình nhỏ, mang màu của đích và viền `color.piece.outline`; hình đó không được giống sáu ký hiệu ở trên, vì sẽ gợi ý rằng đích chỉ nhận một loại vật. Đế cọc, lưới và huy hiệu không trang trí. `test/symbols_test.dart` kiểm các điều này với mọi bộ, trừ việc hình trên đích không giống ký hiệu: phần đó duyệt bằng mắt.

Viền nằm bên trong kích thước vật lý, để vòng xếp chồng vẫn chạm nhau và lỗ vòng không bị hẹp.

**Đáy bể và vòi phun** (chung cho bốn món).

- Đáy: ảnh `assets/images/floor.png`, đồi cát hoạt hình vài tông kem phẳng, viền nâu tối ở mép trên, có hai vỏ sò và một sao biển ở đồi giữa, chỗ vòi phun không che. Game cắt ảnh theo `floorLine` đã bo góc; `test/game_test.dart` đo viền trong ảnh nằm sát mép đó. Vật lý vẫn giữ góc nhọn, nên vật trông hở khoảng 0,07 m ở đỉnh đồi và lún chừng ấy ở hai chỗ trũng. Khi ảnh chưa tải xong hoặc bị lỗi thì đáy là một màu `color.tank.floor`.
- Vòi phun: vẽ bằng mã, một ống ngắn có vành và lỗ, viền `color.piece.outline`, vệt sáng ở bên trái. Vòi không va chạm: vật trôi qua phía trước và che nó.

**Vòng và cọc** (Ring Toss). Hai thứ này là ảnh `assets/images/rings.png`; khi ảnh chưa tải xong hoặc bị lỗi thì vẽ bằng mã như các đoạn trên.

- Vòng: ảnh nhựa màu xám, nhân với màu của vật, xoay theo vòng, có viền sẵn trong ảnh. Nửa sau nằm sau cọc và nhân với màu sẫm hơn 22%, nửa trước nằm trước cọc. Dải trước để trơn một màu cho ba ký hiệu. Ký hiệu và mảng sẫm của bộ trang trí vẽ bằng mã.
- Cọc: ảnh nhựa trắng đầu tròn, có cổ và đế. Cọc chỉ nhận một màu thì nhân với màu đó. Thân, đế và lỗ vòng đúng cỡ vật lý (`test/symbols_test.dart` đo); cổ cọc cao hơn đế 0,1 m và không va chạm.

**Bóng và rổ** (Water Hoops). Hai thứ này là ảnh `assets/images/hoops.png`; khi ảnh chưa tải xong hoặc bị lỗi thì vẽ bằng mã như các đoạn trên. Với ảnh, lưới màu kem thay cho màu trắng và mọi sợi đều có viền.

- Bóng: ảnh màu xám, nhân với màu của vật, không xoay theo bóng để chỗ tối luôn ở dưới bên phải. Viền ngoài, ký hiệu, vệt bóng nhựa và mảng sẫm của bộ trang trí vẽ bằng mã.
- Vành: ảnh nhựa trắng, nửa sau nằm sau bóng, nửa trước nằm trước. Rổ chỉ nhận một màu thì vành nhân với màu đó.
- Lưới: dây thừng màu kem, có viền, mắt dài ở trên và ngắn dần xuống dưới. Đáy là một tấm dây thừng cuộn kín, nằm sau bóng, để thấy bóng nằm trên đáy. Bể "vành hẹp" có ảnh lưới riêng, chỉ hẹp ở miệng. Dây có thể che một phần ký hiệu của bóng đã vào rổ.

**Cá và lưỡi câu** (món Câu cá). Hai thứ này là ảnh `assets/images/fishing.png`, cùng kiểu với ống heo và xu.

- Cá: ảnh màu xám, nhân với màu của vật. Cá nằm trong thanh vật lý, chỉ mép đuôi lệch ra không quá 0,02 m (`test/symbols_test.dart` đo); viền dày 0,03 m có sẵn trong ảnh. Vây trên và vây dưới gần như đối xứng, để cá bơi ngửa vẫn thuận mắt. Ký hiệu vẽ bằng mã, luôn đứng thẳng. Đuôi sẫm và sọc sẫm của bộ trang trí là chính ảnh cá với màu sẫm hơn, nên không tràn ra ngoài thân; hai chấm sẫm vẽ bằng mã.
- Lưỡi câu: nhựa trắng có khoen, ngạnh và viền, to hơn lưỡi câu vẽ bằng mã 1,4 lần để dễ thấy. Tâm chỗ cong vẫn nằm đúng điểm cá cắn. Lưỡi câu không va chạm nên cỡ ảnh không đổi vật lý. Dây câu vẽ bằng mã, nối vào khoen.

Khi ảnh chưa tải xong hoặc bị lỗi thì vẽ bằng mã. Phần dưới đây tả bản vẽ bằng mã; các luật về dây câu lúc kéo cá, màu lưỡi câu và phao áp dụng cho cả hai. Cá là một thân bầu dục liền với vây đuôi tam giác, nằm trong thanh vật lý của nó, tô màu của vật và viền `color.piece.outline`. Giữa thân là ký hiệu của màu, cùng sáu ký hiệu ở trên, luôn đứng thẳng dù cá xoay, như trên bóng. Mắt là một chấm màu viền, không trắng, để trên cá chỉ có ký hiệu là trắng. Dây câu và lưỡi câu dùng `color.target` có viền như cọc; chỗ cong của lưỡi câu là nơi cá cắn. Trong lúc một con cá được kéo lên, dây của lưỡi câu đó nối thẳng từ nắp bể tới miệng cá và lưỡi câu không vẽ; cá đã treo có một đoạn dây ngắn riêng. Lưỡi câu cho một màu thì dây, lưỡi câu và phao mang màu đó, và có huy hiệu (mục 3.3); ảnh lưỡi câu được nhân với màu, như ảnh cọc. Bộ trang trí đặt hình của nó làm phao trên dây, phía trên lưỡi câu.

**Xu và ống heo** (món Thả xu). Hai thứ này là ảnh `assets/images/coins.png`: nét viền nâu tối, tô bóng mềm, cùng kiểu với icon app. Ảnh nằm đúng khung vật lý; mái và tường ống heo lệch không quá 0,05 m (`test/symbols_test.dart` đo).

- Ống heo: đầu heo nằm trong mái (tai cụp theo hai dốc, mắt, mõm hồng), khe viền vàng ở đỉnh mái, thân màu kem có cửa sổ trong suốt để thấy chồng xu. Trong cùng một ống heo, đầu heo che phần trên của xu thứ bảy và gần hết xu thứ tám, cả ký hiệu. Hình của bộ trang trí nằm ở đáy, dưới cửa sổ, để không che mặt heo.
- Xu: ảnh màu xám, mặt phẳng một màu, có rãnh quanh mặt và cạnh sẫm, nhân với màu của vật lúc vẽ, nên một ảnh dùng cho cả sáu màu. Viền ngoài, ký hiệu và mảng sẫm của bộ trang trí vẫn vẽ bằng mã.

Khi ảnh chưa tải xong hoặc bị lỗi thì vẽ bằng mã như sau. Xu được vẽ nghiêng về phía người nhìn, như cái vòng: một hình bầu dục quanh thanh vật lý của nó, rộng 0,72 và cao 0,40, viền `color.piece.outline`. Mặt xu tô màu của vật; dưới mặt là cạnh xu, sẫm hơn 22% như nửa sau của vòng. Giữa mặt là ký hiệu của màu, luôn đứng thẳng dù xu xoay, như trên bóng. Ống heo dùng `color.target` có viền như cọc: mái tô kín, thân là khung kính (tường và đáy dày `bank.wall`, bên trong phủ trắng 18% như vệt sáng trên kính) để thấy chồng xu đã vào. Khe là một vạch màu viền ở đỉnh mái. Xu đang rơi vào khe chỉ được vẽ phía trên đỉnh mái và bên trong ống heo, không vẽ ở hai bên mái. Ống heo cho một màu thì mái và khung mang màu đó, và có huy hiệu (mục 3.3); ảnh ống heo được nhân cả hình với màu, nên mõm, tai và khe thành sắc sẫm của màu đó. Bộ trang trí đặt hình của nó lên mặt mái.

### 3.4 Vỏ máy (skin)

Một skin là một bộ token. Mọi món dùng được mọi skin.

| Token | `sunny` | `bubblegum` | `mint` | `sky` | `grape` | `lime` | `tangerine` |
|---|---|---|---|---|---|---|---|
| `skin.case` | `#FFC93C` | `#FF7EA8` | `#7ED6C1` | `#8CC9FF` | `#B39DFF` | `#B4E24C` | `#FF9F5A` |
| `skin.button` | `#F2545B` | `#3D7DFF` | `#FF9F43` | `#FFE066` | `#FFD23F` | `#9B6BFF` | `#12A594` |
| `skin.button.rim` | `#A2383D` | `#28519E` | `#8A3209` | `#1F5A8C` | `#5B3FB8` | `#5B3FB8` | `#0B5A53` |
| Viền nút so với vỏ | 4,3 | 3,2 | 4,8 | 4,1 | 3,2 | 4,9 | 4,0 |
| Mực trên vỏ | 7,6 | 4,9 | 6,8 | 6,6 | 5,1 | 7,7 | 5,7 |
| Cách có | miễn phí, mặc định của Ring Toss | miễn phí, mặc định của Water Hoops | mở sau 10 ván | mở sau 50 ván (#85) | Pro | Pro | Pro |

Màu nút và màu vỏ không đủ tương phản với nhau (1,2–2,3), nên nút luôn có `skin.button.rim` bao quanh.

Hai vỏ đầu miễn phí vì hai món đầu cần hai màu mặc định khác nhau để kệ dễ nhìn. Món Câu cá mặc `sunny` như Ring Toss: chỉ có hai vỏ mặc định, và trên điện thoại hai món này đứng ở hai tầng khác nhau. Món Thả xu mặc `bubblegum` như Water Hoops, nên tầng dưới cũng có hai màu như tầng trên. Có 3 vỏ Pro, đủ mức tối thiểu của bản 1.0 (`product-spec.md`, mục 4.3).

**Hoa văn của vỏ.** Mỗi vỏ in một cặp hình của riêng nó, to và nhỏ xen kẽ, khi món dùng bộ trang trí `plain`; bộ khác thay hoa văn này (mục 3.6). Hình vẽ bằng mã ở `lib/theme/skin_prints.dart`, cùng luật màu với hoa văn của bộ. Trên màn chơi, hình nào chạm khung bể thì bỏ.

| `sunny` | `bubblegum` | `mint` | `sky` | `grape` | `lime` | `tangerine` |
|---|---|---|---|---|---|---|
| mặt trời, mây | kẹo gói, bong bóng | nhánh ba lá, một lá | khinh khí cầu, diều | chùm nho, quả nho | lát chanh, nửa lát | quả quýt, hoa |

**Khối nhựa.** Khung bể và mép vỏ thu nhỏ được chiếu từ góc trên bên trái, tấm dưới bể và vành quanh nút từ trên xuống. Các con số ở `MouldTokens`. Trên màn chơi và ảnh chia sẻ: khung nổi 5 dp quanh bể, có bóng; tấm sáng dưới bể, mờ dần xuống dưới; vành lõm quanh mỗi nút bơm. Bể cách mép trên 12 dp để đủ chỗ cho khung, nên bảng bơm thấp hơn 6 dp so với khi chưa có khung, và nút nhỏ đi khoảng 4% ở máy mà chiều cao bảng quyết định cỡ nút (mục 9.2). Chỉ khung bể có phần tối, vì cạnh nó không có chữ hay nút; hai phần kia chỉ sáng hơn vỏ. Vỏ thu nhỏ có mép sáng ở góc trên bên trái và tối ở góc dưới bên phải.

Skin mới phải đạt: mực trên vỏ ≥ 4,5 và viền nút so với vỏ ≥ 3, và có cặp hình riêng.

### 3.5 Nền bể (backdrop)

Nền phủ kín bể và nằm sau mọi thứ khác. Khi ảnh chưa tải xong hoặc bị lỗi thì thấy dải màu nước. Mọi món dùng được mọi nền đã mở.

| | `water` | `reef` | `pond` | `sunset` | `jellyfish` | `castle` |
|---|---|---|---|---|---|---|
| Tên | Nước | Rạn san hô | Hồ sen | Hoàng hôn | Sứa biển | Lâu đài cát |
| Hình | `art/tank-sea.png`: gợn sóng ở mặt nước, đồi xa và rong hai bên | `art/tank-reef.png`: tia sáng, rong và san hô | `art/tank-pond.png`: tia sáng, lá và hoa sen | `art/tank-sunset.png`: mặt trời mờ, vỏ sò và sao biển | `art/tank-jellyfish.png`: tông tím nhạt, ba con sứa, bọt và rong | `art/tank-castle.png`: tông vàng nhạt, tia sáng, lâu đài cát và xô |
| Viền vật, thấp nhất | 5,4 | 5,2 | 5,1 | 5,6 | 5,3 | 5,4 |
| Cách có | mặc định của mọi món | 3 ván xong | 16 sao | chuỗi 5 ngày | chuỗi 20 ngày (#85) | 100 ván xong (#85) |

Nền mới phải đạt: viền `color.piece.outline` ≥ 5 với **mọi điểm** của ảnh (`test/game_test.dart` đo trên file ảnh), và tác giả duyệt bằng mắt. Vì viền vật màu nâu tối nên nền luôn phải sáng; nền tối kiểu biển đêm không dùng được. Chỗ sáng nhất cũng không được gần trắng, để còn thấy bọt khí và sợi lưới màu trắng: trắng trên chỗ sáng nhất đạt khoảng 1,1 như ở mặt nước, và trên phần lớn ảnh từ 1,3. Màu vật có thể dưới 3 trên nền, như trên nước ở đáy bể, vì đã có viền và ký hiệu (mục 3.3).

Phong cách: mảng phẳng không viền, một tông màu, các lớp gần nhau về độ sáng, nửa trên gần như trống, chi tiết nằm ở một phần ba dưới. Ảnh tỉ lệ 2:3, bằng bể 6 × 9.

### 3.6 Bộ trang trí (decor)

Một bộ gồm hoa văn trên vỏ và nút bơm, mảng sẫm trên vật, và một hình trên đích. Mọi bộ ghép được với mọi vỏ, vì màu hoa văn tính từ màu vỏ. Tất cả vẽ bằng mã (`lib/theme/decors.dart`, phần trên vật và đích ở `TankGame`), kể cả phần nằm trên ảnh của món; riêng đuôi, sọc, bụng và lưng sẫm trên cá tô lại một phần ảnh cá.

| | `plain` | `dots` | `stars` | `candy` | `waves` | `crown` |
|---|---|---|---|---|---|---|
| Tên | Nguyên bản | Chấm bi | Sao đêm | Kẹo sọc | Sóng biển | Vương miện |
| Vỏ | hoa văn của vỏ (mục 3.4) | chấm tròn so le | sao năm cánh, xen sao bốn cánh nhỏ | sọc chéo | các dải sóng ngang | vương miện, xen viên ngọc nhỏ |
| Nút bơm | – | tám chấm quanh một chấm | một ngôi sao | xoáy kẹo | hai vòng gợn nước | một vương miện |
| Chóp cọc, đầu vành rổ, phao trên dây câu, đáy ống heo | – | bông hoa | trăng khuyết | trái tim | đuôi cá voi | vương miện |
| Vòng | – | mảng sẫm giữa các ký hiệu | dải sẫm dọc mép ngoài | hai đầu sẫm | dải sẫm dọc mép trong | dải sẫm mảnh dọc cả hai mép |
| Bóng | – | viền sẫm | hai chỏm sẫm | múi bóng biển | nửa sẫm dưới đường sóng | đai sẫm ngang |
| Cá | – | hai chấm sẫm, trước và sau ký hiệu | vây đuôi sẫm | hai sọc sẫm, trước và sau ký hiệu | bụng sẫm | lưng sẫm |
| Xu | – | hai chấm sẫm, hai bên ký hiệu | viền sẫm quanh mặt xu | hai sọc sẫm, hai bên ký hiệu | nửa dưới sẫm | vòng sẫm bên trong mép |
| Cách có | mặc định của mọi món | 25 ván xong | 32 sao | chuỗi 10 ngày | 250 ván xong (#85) | chuỗi 30 ngày (#85) |

Hoa văn trên vỏ và nút luôn **sáng hơn** nền của nó: pha 38% trắng trên vỏ, 34% trên nút. Nhờ vậy mực trên vỏ và viền nút so với vỏ chỉ tăng ở mọi vỏ, kể cả vỏ thêm sau này; pha đen 8% đã làm hỏng `bubblegum` (mực 4,15; viền 2,72) và `grape` (4,31; 2,73). `test/game_test.dart` đo từng điểm ảnh của bảng bơm với mọi vỏ và mọi bộ.

Trên màn chơi, hoa văn nằm quanh bể và ở bảng bơm, mờ dần trong 40 dp ở mép trên và mép dưới, vì thanh trên và vùng an toàn dưới đáy màn hình là nhựa trơn. Chữ vì vậy không nằm trên hoa văn. Bộ mới phải giữ các luật ở trên và được tác giả duyệt bằng mắt.

## 4. Chữ

| Token | Cỡ / dòng | Độ đậm | Dùng cho |
|---|---|---|---|
| `text.display` | 30 / 36 | 900 | tên app trên kệ |
| `text.title` | 24 / 30 | 800 | tiêu đề lớp kết quả, tiêu đề trang |
| `text.heading` | 18 / 24 | 800 | bộ đếm "2 / 3", tên mục cài đặt |
| `text.body` | 16 / 22 | 400 | nội dung |
| `text.label` | 14 / 18 | 700 | tên món trên kệ, chữ trên nút |
| `text.caption` | 12 / 16 | 400 | ghi chú; `color.ink.muted` trên wall và card, `color.ink` trên vỏ máy |

- Phông: phông hệ thống (Roboto trên Android, SF trên iOS). Lý do: không tốn dung lượng và có sẵn chữ Việt, Nhật.
- Số trong kết quả dùng chữ số đều chiều rộng (`FontFeature.tabularFigures`).
- Tôn trọng cỡ chữ hệ thống đến 1,3 lần; trên mức đó bố cục màn chơi giữ nguyên, các trang chữ thì cuộn.

## 5. Khoảng cách, bo góc, độ nổi

| Token | Giá trị (dp) | Dùng cho |
|---|---|---|
| `space.xs` | 4 | giữa biểu tượng và chữ |
| `space.sm` | 8 | trong một nhóm |
| `space.md` | 12 | giữa các nhóm nhỏ |
| `space.lg` | 16 | lề màn hình |
| `space.xl` | 24 | giữa các khối |
| `space.xxl` | 40 | giữa hai tầng kệ |
| `radius.sm` | 4 | ván kệ |
| `radius.md` | 14 | cửa sổ bể thu nhỏ, vỏ máy trong bảng chọn |
| `radius.clay` | 20 | thẻ, ô thử thách, thẻ gợi ý, thông báo ngắn |
| `radius.lg` | 24 | vỏ máy thu nhỏ, lớp kết quả, bảng chọn, tấm clay |
| `radius.full` | 999 | nút, nhãn |
| `shadow.sm` | đen 20%, mờ 6, lệch y 3 | vỏ máy trên kệ |
| `shadow.md` | đen 25%, mờ 8, lệch y 6 | ván kệ |
| `shadow.clay` | hai lớp: trắng 60%, mờ 6, lệch −2, −2; nâu 25%, mờ 10, lệch 4, 6 | mọi bề mặt clay |
| `shadow.claySheet` | nâu 25%, mờ 12, lệch y −3 | mép trên của bảng chọn |
| `touch.min` | 48 | cạnh nhỏ nhất của mọi vùng chạm |

### 5.1 Đất sét (clay)

Bề mặt của giao diện, vẽ bằng `clayDecoration` trong `lib/app/clay.dart`; các con số ở `ClayTokens`.

| Phần | Giá trị |
|---|---|
| Nền | dải màu chéo: góc trên trái pha 18% trắng → màu của bề mặt → góc dưới phải pha 5% đen |
| Viền | 3 dp, màu của bề mặt pha 45% trắng, nằm bên trong nên không chiếm chỗ |
| Bóng | `shadow.clay`, tắt khi đang nhấn |
| Khi nhấn | thu còn 96% bằng `motion.fast`, nhả thì nảy lại bằng `motion.pop`; giảm chuyển động thì về bằng `motion.fast`, không nảy |

- Thẻ gợi ý không có góc sáng, vì chữ trắng trên `color.success` pha trắng sẽ dưới 4,5.
- Viền clay không bao giờ là `color.action`: viền 3 dp màu đó nghĩa là "đang mặc" trong bảng chọn (mục 9.10).
- `BoxShadow` của Flutter không có bóng trong, nên phần lõm sáng là dải màu ở trên.
- **Thành phần có sẵn:** `ClayCard` (thẻ là một nút), `clayButton` (kiểu của nút), `ClayIconButton` (nút tròn), `ClayPanel` (tấm trắng `radius.lg` dưới một nhóm điều khiển), `clayAppBar` (thanh trên của trang). `ClayPanel` gộp các dòng chữ thành một mục cho trình đọc màn hình, nên mỗi dòng cần một `Semantics(container: true)`.

## 6. Kích thước trong bể

Đơn vị là mét của thế giới vật lý, không phải dp. Kích thước vật lý nằm ở `lib/game/tank_config.dart` và dùng chung với phần vẽ. Kích thước thuần hình ảnh (`tank.glassRadius`, `piece.outlineWidth`, `bubble.radius`, ký hiệu và vệt bóng trên vật, huy hiệu và hình trang trí của đích, chỗ bo của đáy và vòi phun) nằm ở `TankTokens`.

| Token | Giá trị | Ghi chú |
|---|---|---|
| `tank.size` | 6 × 9 | tỷ lệ 2:3, luôn giữ |
| `tank.glassRadius` | 0,35 | bo góc cửa sổ bể |
| `ring.halfWidth` / `ring.tube` | 0,44 / 0,11 | |
| `ball.radius` | 0,25 | |
| `peg.radius` / `peg.height` | 0,09 / 2,4 | đủ cho 10 vòng xếp chồng |
| `hoop.halfWidth` / `net.depth` | 0,52 / 1,8 | đủ cho 4 bóng |
| `fish.half` / `fish.radius` | 0,30 / 0,16 | thanh hai đầu tròn dài 0,92, dày 0,32; miệng ở mũi đầu trước |
| `fish.symbol` / `fish.eye` | 0,09 / 0,025 | nửa cỡ ký hiệu trên thân cá; bán kính mắt |
| `hook.bend` / `float.lift` / `float.decorTop` | 0,09 / 0,55 / 0,12 | bán kính chỗ cong của lưỡi câu; phao của bộ trang trí cao hơn lưỡi câu bấy nhiêu; nửa cỡ của phao |
| `ring.oval` | 0,34 | chiều cao hình bầu dục của vòng, giữa hai dải |
| `peg.footHalf` / `peg.footR` | 0,5 / 0,07 | nửa bề dài và nửa bề dày của đế cọc, chưa kể hai đầu tròn |
| `rim.thick` / `rim.height` | 0,12 / 0,42 | bề dày của vành và chiều cao cả hình bầu dục, trên ảnh |
| `net.width` / `net.height` | 1,133 / 1,883 | cỡ ảnh lưới |
| `netBase.width` / `netBase.height` / `netBase.drop` | 0,8 / 0,245 / 1,72 | cỡ tấm đáy lưới và khoảng cách từ vành xuống tâm nó |
| `hook.width` / `hook.height` | 0,403 / 0,638 | cỡ ảnh lưỡi câu |
| `hook.bendX` / `hook.bendY`, `hook.ringX` / `hook.ringY` | 0,213 / 0,451, 0,126 / 0,374 | tâm chỗ cong tính từ góc trên bên trái của ảnh; khoen ở bên trái và phía trên tâm đó |
| `coin.half` / `coin.radius` | 0,30 / 0,06 | thanh hai đầu tròn dài 0,72, dày 0,12: đồng xu nhìn nghiêng |
| `coin.face` / `coin.edge` / `coin.symbol` | 0,20 / 0,04 / 0,09 | nửa chiều cao hình bầu dục của xu; phần cạnh dưới mặt xu; nửa cỡ ký hiệu |
| `bank.halfWidth` / `roof.rise` / `bank.depth` / `bank.floor` | 0,45 / 0,4 / 1,7 / 0,32 | ống heo: nửa bề rộng, mái cao bấy nhiêu trên mép mái, từ đỉnh mái tới đáy; xu đầu tiên nằm cách đáy bấy nhiêu, đủ chỗ cho 8 xu |
| `bank.wall` / `slot.half` / `slot.depth` | 0,12 / 0,035 / 0,14 | bề dày tường kính; nửa bề rộng và chiều sâu của vạch khe |
| `roof.decorTop` / `roof.decorDrop` | 0,09 / 0,26 | nửa cỡ hình trang trí trên mặt mái và khoảng cách từ đỉnh mái xuống nó, khi ống heo vẽ bằng mã |
| `bank.decorTop` / `bank.decorDrop` | 0,07 / 1,6 | như trên, cho ảnh ống heo: hình nằm dưới cửa sổ |
| `hoop.narrowHalfWidth` | 0,46 | vành của bể có luật "vành hẹp"; đáy lưới giữ nguyên 0,38 |
| `piece.outlineWidth` | 0,035 | viền vật, tối thiểu 1,5 dp trên màn hình |
| `badge.drop` / `badge.rim` | 0,38 / 0,03 | huy hiệu của đích có màu (mục 3.3), bán kính bằng `ball.radius` |
| `hook.badgeDrop` | 0,1 | huy hiệu của lưỡi câu có màu treo thấp hơn từng này nữa (mục 3.3) |
| `peg.decorTop` / `rim.decorTop` | 0,17 / 0,12 | nửa cỡ hình trang trí trên chóp cọc và ở đầu vành rổ; chỉ để nhìn, không va chạm |
| `floor.round` | 0,55 | mỗi góc của đáy bo trên khoảng này sang mỗi bên, theo chiều ngang; chỉ để nhìn |
| `nozzle.pipeHalf` / `nozzle.lipHalf` / `nozzle.holeHalf` | 0,13 / 0,2 / 0,104 | nửa bề rộng của ống, vành và lỗ vòi; bọt khí sinh ra trong bề rộng của lỗ |
| `nozzle.top` / `nozzle.foot` / `nozzle.lipHeight` | 0,48 / 0,12 / 0,1 | độ cao của miệng và của chân vòi (chân nằm trong đáy); chiều cao của vành |
| `nozzle.tilt` | 0,32 | miệng vòi nhìn dẹt bấy nhiêu |
| `nozzle.glossX` / `nozzle.glossWidth` / `nozzle.glossGap` | 0,5 / 0,3 / 0,02 | vệt sáng trên ống và vành: lệch trái và bề rộng, tính theo nửa bề rộng của phần đó; cách hai đầu bấy nhiêu mét |
| `bubble.radius` | 0,04–0,13 | |
| `light.reach` / `hook.lightReach` / `shake.reach` | 0,14 / 0,28 / 0,07 | quầng sáng lan ra xa nhất bấy nhiêu từ mép đích, ở lưỡi câu thì từ giữa chỗ uốn; và đích lắc sang mỗi bên bấy nhiêu (mục 9.3) |

Bố cục màn chơi: bể chiếm phần trên, bảng bơm chiếm ít nhất 20% chiều cao và không dưới 130 dp.

## 7. Chuyển động

| Token | Giá trị | Dùng cho |
|---|---|---|
| `motion.fast` | 120 ms, easeOut | nút lún, biểu tượng đổi trạng thái (trừ nút đổ lại, mục 9.4) |
| `motion.base` | 220 ms, easeOutCubic | lớp kết quả và bảng chọn vỏ hiện ra, chuyển trang; quầng sáng sau đích thu lại, đều theo thời gian (mục 9.3) |
| `motion.slow` | 400 ms, easeInOut | món đồ được "cầm lên" từ kệ **(chưa làm)** |
| `motion.pop` | 300 ms, easeOutBack | thẻ gợi ý của hướng dẫn, thẻ luật của ván có sao, thẻ đầu ván của Thả xu, thẻ và nút clay nảy lại khi nhả; vật vừa chạm chỗ (mục 9.3); nhãn "Kỷ lục mới", huy chương và sao đạt được trên lớp kết quả (mục 9.5) |
| `motion.finale` | 800 ms | từ lúc vật cuối chạm chỗ tới lúc lớp kết quả hiện; bọt nổi khắp bể trong lúc đó |
| `motion.line` | 120 ms | từ một dòng của lớp kết quả tới dòng sau |
| `motion.shake` | 300 ms | đích lắc khi một vật suýt vào (mục 9.3) |

Khi hệ thống bật giảm chuyển động ("Remove animations" trên Android, "Reduce Motion" trên iOS) hoặc người dùng bật trong cài đặt: bỏ `motion.pop` và `motion.slow`, thay bằng mờ dần 120 ms (riêng vật chạm chỗ thì đứng yên, nhãn kỷ lục, huy chương và sao thì mờ lên cùng dòng của nó); giảm số bọt khí còn một nửa, kể cả bọt khi vật vào đích và khi xong ván; không rung lắc màn hình, đích không lắc khi một vật suýt vào. Các dòng của lớp kết quả vẫn mờ lên lần lượt, tiếng và rung giữ nguyên. Vật lý trong bể không đổi.

## 8. Rung và âm thanh

Mỗi tín hiệu có cả rung và tiếng, trừ `feedback.tap` chỉ có rung, `feedback.hit` và `feedback.nearMiss` chỉ có tiếng. Mọi tín hiệu phải dùng được khi tắt một trong hai.

| Token | Khi nào | Rung (độ mạnh trên thang 255) | Tiếng |
|---|---|---|---|
| `feedback.pump` | giữ bơm | nhẹ, 30–100 theo lực tia | tiếng bọt, âm lượng và cao độ theo lực; mỗi bơm một tiếng, lệch nhẹ về bên của nó |
| `feedback.pumpEmpty` | bơm hết hơi | một nhịp ngắn: 120, 30 ms | tiếng xì nhỏ |
| `feedback.score` | một vật được tính vừa chạm chỗ, trừ vật cuối; nhiều vật cùng lúc thì lần lượt, cách nhau 0,1 giây | vừa: 170, 40 ms | tiếng "tách" nhựa, cao dần theo phần ván đã xong, tối đa một quãng tám (`Sounds.scoreRise`); ở hướng dẫn thì giữ nguyên cao độ |
| `feedback.done` | xong ván, lúc vật cuối chạm chỗ | mạnh, hai nhịp: 255, 80 ms | giai điệu bốn nốt đi lên, dưới 1 giây |
| `feedback.hit` | vật chạm vật, hoặc vật chạm cọc, rổ hay nền bể | không, để không lẫn với rung bơm và nhịp ghi điểm | tiếng nhựa nhẹ khi vật chạm vật, trầm và rỗng hơn khi chạm cọc, rổ hay nền; to theo lực va, luôn nhỏ hơn tiếng ghi điểm |
| `feedback.nearMiss` | một vật suýt vào đích: rời đi sau ít nhất nửa thời gian phải giữ; cách nhau ít nhất 1 giây | không, vì thường xảy ra lúc đang giữ bơm. Tắt tiếng thì vẫn thấy đích lắc; tắt tiếng và giảm chuyển động thì còn quầng sáng thu lại (mục 9.3) | một giọt nước trượt xuống thấp, ngược với giai điệu đi lên khi xong ván; nhỏ hơn tiếng ghi điểm |
| `feedback.tap` | chạm nút giao diện (nút Back của hệ thống thì không) | rất nhẹ: 60, 15 ms | không |
| `feedback.locked` | chạm vào thứ bị khóa; mất một sao giữa ván có sao (mục 9.4) | hai nhịp nhẹ: 90, 20 ms | tiếng "cộc" |

Rung bơm dừng ở khoảng 40% sức motor để nhịp ghi điểm nổi lên được. Tác giả đã duyệt trên Xiaomi 13T (24/12/2026), chưa thử trên iPhone.

Không có nhạc nền. Máy ở chế độ im lặng thì tắt tiếng, rung vẫn chạy. Trong Dart, mỗi tín hiệu là một hàm của `Feedback` (`feedback.score()`); độ mạnh nằm ở `Haptics` trong `tokens.dart`.

## 9. Thành phần

### 9.1 Vỏ máy thu nhỏ trên kệ (`toyCase`)

| Thuộc tính | Chơi được | Đang nhấn |
|---|---|---|
| Kích thước | 128 × 176 | thu còn 96% |
| Nền | `skin.case` với hoa văn của bộ đang chọn (mục 3.6), cỡ 0,55 lần màn chơi | như chơi được |
| Bo góc / bóng | `radius.lg` / `shadow.sm` | bóng tắt |
| Cửa sổ bể | phần dưới của nền bể đang chọn (mục 3.5), dưới ảnh là dải màu nước; `radius.md`, biểu tượng `color.target` 46, viền `color.piece.outline` 2,5 dp | – |
| Hai nút bơm | `skin.button` 22 với hoa văn của bộ, viền `skin.button.rim` | – |
| Chạm | mở món | – |

Tên món và nút bảng màu nằm dưới ván kệ (mục 9.8). Trình đọc màn hình đọc tên món ở vỏ máy, rồi huy chương cao nhất nếu có (mục 9.8).

**Nút Tank Lab.** Nằm ở góc trên phía cuối dòng chữ của vỏ máy, nhô ra ngoài tới mép cột. Biểu tượng `science` 20 dp `color.ink` trên nền clay `color.surface.card` (mục 5.1), lề trong 6 dp, `radius.full`; vùng chạm `touch.min`. Chưa có Pro thì nền là `color.pro` và sau biểu tượng có chữ "Pro" như nhãn trong bảng chọn vỏ. Không có ổ khóa, như thẻ Pro (mục 9.12). Đặt trên vỏ máy vì hàng nút dưới ván kệ không còn chỗ ở màn 360 dp. Trình đọc màn hình đọc "Tank Lab, Ném vòng", thêm "Pro" khi chưa có Pro. Chạm thì mở màn Tank Lab (mục 9.17), hoặc trang Pro khi chưa có Pro.

### 9.2 Nút bơm (`pumpButton`)

Một vòm cao su trên đế nhựa, vẽ bằng mã; cả hai có viền `color.piece.outline`. Kích thước ở `PumpButtonTokens`, tính theo bán kính nút. Từ dưới lên: đế, bóng của vòm trên đế, vòm, hoa văn của bộ, vùng tối mềm ở góc dưới bên phải (đen, tối đa 40%), vệt sáng mềm ở góc trên bên trái.

| Thuộc tính | Nghỉ, đầy hơi | Đang giữ | Hết hơi, chưa nhả | Đang hồi |
|---|---|---|---|---|
| Vòm | `skin.button` với hoa văn của bộ (mục 3.6), nhô lên, có bóng trên đế | lún hết, không còn bóng | lún hết, không còn bóng | nhô dần theo lượng hơi |
| Bán kính | nút: nhỏ hơn giữa 36% chiều cao bảng và 17% chiều rộng màn hình; vòm 88%, đế 108% | như nghỉ | như nghỉ | như nghỉ |
| Đế | `skin.button.rim`, thấy được ở mọi phía của vòm | như nghỉ | như nghỉ | như nghỉ |
| Vệt sáng, chỗ đậm nhất | trắng 75% | trắng 25% | trắng 25% | 25–75% |
| Phản hồi | – | `feedback.pump` | `feedback.pumpEmpty` một lần | – |

Vùng chạm là cả nửa bảng bơm, không chỉ hình tròn. Trình đọc màn hình: nhãn "Bơm trái" và "Bơm phải". Trình đọc màn hình và điều khiển bằng giọng nói không giữ nút được, nên một lần kích hoạt sẽ giữ bơm đến khi hết hơi rồi tự nhả, tính là một lần bơm.

### 9.3 Bể (`tank`)

Thứ tự vẽ từ sau ra trước: nền bể (mục 3.5) → vòi phun → sàn (che chân vòi) → quầng sáng của đích → huy hiệu của đích có màu → tấm đáy lưới → nửa sau của vòng hoặc vành rổ → cọc hoặc bóng → nửa trước của vòng, lưới, vành rổ → bọt khí → vệt sáng trên kính (trắng 18%). Khung bể là viền đen 20%, dày 5 dp, bo `tank.glassRadius`, nằm trong khung nổi của vỏ (mục 3.4). Hoa văn trên vỏ (mục 3.6) nằm dưới khung bể. Mảng sẫm trên vật vẽ ngay sau màu vật, trước ký hiệu; hình trên đích vẽ ngay sau cọc hoặc sau nửa trước của vành rổ. Ở món Câu cá, giữa vòi và bọt khí là: huy hiệu, quầng sáng, dây và lưỡi câu cùng phao → cá đã treo dưới nắp → cá còn bơi, để cá còn bơi không bao giờ bị che. Ở món Thả xu, với từng ống heo: huy hiệu → quầng sáng → lớp kính → xu đã vào, từ dưới lên → tường, đáy, mái, vạch khe và hình trang trí; sau cùng là xu còn trong nước, để chúng không bao giờ bị che.

**Khi một vật đang ở đúng chỗ** mà chưa được tính, sau đích có một quầng `color.target.glow`, viền `color.piece.outline`. Quầng dày dần theo phần thời gian vật đã giữ được, nên nhận ra bằng hình và độ dày, không chỉ bằng màu:

- Cọc: quanh thân cọc. Rổ: quanh vành. Ống heo: dọc hai dốc mái. Cả ba lan ra tới 0,14 m.
- Lưỡi câu: một đĩa tròn sau chỗ uốn, lớn dần từ không tới bán kính 0,28 m.
- Vật được tính hoặc rời đi thì quầng thu lại, lâu nhất bằng `motion.base`. Lưỡi câu đã đi theo cá thì quầng mất ngay.
- Đích dành cho màu khác thì không sáng: vật vào đó là phá luật, không phải gần đúng. Ở bể giữ thăng bằng thì cọc nào cũng sáng, kể cả cọc đang nhiều vòng hơn.

**Khi một vật suýt vào**, đích lắc ngang ba nhịp, mỗi bên 0,07 m và nhỏ dần, trong `motion.shake`, cùng lúc với `feedback.nearMiss`. Vật đã nằm trên đích đứng yên, trừ xu trong ống heo lắc theo ống. Giảm chuyển động thì không lắc; quầng sáng và tiếng vẫn có. Ảnh chia sẻ không có quầng sáng và không lắc. Hướng dẫn cũng có cả hai.

**Khi một vật chạm chỗ**, cùng lúc với bộ đếm và `feedback.score` hoặc `feedback.done`:

- Vật bật từ 60% lên cỡ của nó theo `motion.pop`, quanh tâm của nó; cá thì quanh miệng, để dây câu không rời khỏi miệng.
- 14 bọt bung ra mọi phía quanh vật (bắt đầu cách tâm 0,35 m, để khung hình đầu không thành một đốm trắng), tại chỗ nó nằm lại: trên cọc, trong lưới, trong ống heo; cá thì ở dưới nắp.
- Là vật cuối thì thêm 120 bọt phụt từ sàn lên khắp bể trong `motion.finale`, rồi lớp kết quả mới hiện.

Trong bể không bao giờ có quá 160 bọt, bằng lúc giữ cả hai bơm: hết chỗ thì bọt cũ nhất nhường. Số bọt và tốc độ ở `TankTokens`. Vật đã vào đích trong ván mở lại hoặc hoàn tác không nảy. Ảnh chia sẻ không có bọt của hiệu ứng, và vật ở đúng cỡ. Ở hướng dẫn, vòng đầu tiên cũng nảy và có bọt, nhưng thẻ xong hiện ngay vì đó không phải vật cuối. `TankSim` không biết gì về hiệu ứng.

Bể có luật "vành hẹp" vẽ vành và miệng lưới của mọi rổ theo `hoop.narrowHalfWidth`, đúng với kích thước vật lý. Không có dấu hiệu nào khác trên rổ: vành hẹp hơn 12% và người chơi nhận ra bằng mắt. Chữ mô tả luật nằm trên thẻ luật (mục 9.15).

### 9.4 Thanh trên của màn chơi (`playBar`)

Cao 48 dp, nền là `skin.case`. Trái: nút về kệ. Giữa: bộ đếm `text.heading`; trình đọc màn hình đọc "2 trên 3" và tự đọc lại khi số đổi. Ở bể hằng ngày, trước bộ đếm có biểu tượng lịch 16 dp `color.ink`, cách `space.sm`; trình đọc màn hình đọc "Bể hôm nay". Ở Tank Lab, chỗ đó là biểu tượng `science`, đọc là "Tank Lab", và mũi tên có nhãn "Về Tank Lab". Ở bể đã qua, chỗ đó là biểu tượng `calendar_month`, đọc là ngày của bể, và mũi tên có nhãn "Về bể đã qua". Phải: nút đổ lại; trong 5 giây sau khi đổ lại, nút này thành nút hoàn tác (đổi biểu tượng và nhãn ngay, không có hiệu ứng). Không có hoàn tác khi ván cũ đã xong hoặc chưa bơm lần nào. Biểu tượng 24 dp màu `color.ink`, vùng chạm `touch.min`. Phần giữa tự thu nhỏ khi chữ rất lớn không đủ chỗ. Không có đồng hồ trong lúc chơi; số lần bơm không có ở Tank Lab.

**Chơi tự do.** Sau bộ đếm, cách `space.md`, là huy chương tốt nhất mà ván còn giữ được, rộng 20 dp, rồi cách `space.sm` là số lần bơm tới mốc của nó, "12 / 100", vẽ như ở ván thử thách bên dưới. Qua một mốc thì huy chương và số đổi sang mốc kế ngay; qua mốc đồng thì cả hai biến mất. Không có tiếng, không rung. Trình đọc màn hình tự đọc huy chương mới, "Huy chương bạc".

**Huy chương** (`MedalMark`) là một đĩa tròn có viền `color.ink`, một vòng mảnh màu trắng bên trong, hai đuôi dây đỏ, và số thứ hạng 1, 2 hoặc 3 (vàng, bạc, đồng) `color.ink`. Số thứ hạng cho biết đó là huy chương nào khi không thấy màu. Cao 1,3 lần chiều rộng; số không lớn theo cỡ chữ của hệ thống, vì nó là một phần của hình.

**Ván có sao: thử thách, bể hằng ngày và bể đã qua.** Sau bộ đếm, cách `space.md`, có thêm:

- **Ba sao** 16 dp `color.ink`: đặc là còn giữ được, rỗng là đã mất. Mất sao nào thì sao đó đổi thành rỗng ngay, kèm `feedback.locked`; trình đọc màn hình tự đọc số sao còn lại, "2 trên 3 sao". Ván chơi tiếp, không popup, bơm không bị khóa.
- **Số lần bơm** `text.label`, chữ số đều chiều rộng, sau biểu tượng ngón tay 16 dp để không lẫn với bộ đếm vật: "12 / 75". Số này đếm tới mốc 3 sao; qua mốc đó thì đếm tới giới hạn bơm nếu bể có luật đó; không còn sao nào phụ thuộc số lần bơm thì cả biểu tượng lẫn số biến mất. Trình đọc màn hình đọc "12 trên 75 lần bơm", và không tự đọc lại sau mỗi lần bơm.

Người chơi cần biết mình còn giữ được sao nào thì mới chơi theo luật được, nên các ván có sao hiện hai thứ này trong lúc chơi; Tank Lab thì không. Mũi tên ở ván thử thách có nhãn "Về màn chọn".

### 9.5 Lớp kết quả (`resultCard`)

Thẻ clay `color.surface.card` (mục 5.1), `radius.lg`, đứng giữa bể. Chỉ thẻ cao hơn bể, khi có nhiều dòng hoặc chữ lớn trên màn nhỏ, mới che một phần thanh trên và bảng bơm. Hiện bằng `motion.base`, sau vật cuối một khoảng `motion.finale`; ván đã được lưu từ lúc vật cuối chạm chỗ. Khoảng chờ tính theo khung hình của bể, nên rời app giữa chừng rồi quay lại vẫn thấy vật cuối chạm chỗ và bọt trước thẻ. Thẻ có đủ chiều cao, tiêu đề và các nút ngay từ đầu; các dòng dưới tiêu đề mờ lên lần lượt bằng `motion.base`, cách nhau `motion.line`. Nhãn "Kỷ lục mới", huy chương và sao đạt được nảy theo `motion.pop` lúc dòng của nó hiện; giảm chuyển động thì chỉ mờ lên cùng dòng. Trình đọc màn hình đọc được mọi dòng ngay, không phải chờ. Nội dung: tiêu đề `text.title`; một dòng thời gian và số lần bơm `text.body`; ở chơi tự do, một dòng huy chương của ván, gồm hình rộng 28 dp (mục 9.4) và tên `text.label` "Huy chương bạc", không có dòng này khi ván vượt mốc đồng; hai dòng kỷ lục `text.caption`, một cho thời gian và một cho số lần bơm, dòng nào vừa bị phá thì kèm nhãn "Kỷ lục mới" (chữ `color.surface.card` trên nền `color.success`, `radius.full`), riêng ván đầu tiên của mỗi món chỉ đặt kỷ lục, không có nhãn; ở bể hằng ngày, một dòng `text.label` "Chuỗi 5 ngày" dưới ba dòng sao; ở ván mở vỏ `mint` hoặc `sky`, một nền bể hoặc một bộ trang trí, thêm cho mỗi thứ một dòng `text.label` "Đã mở vỏ Bạc hà", "Đã mở nền Rạn san hô", "Đã mở trang trí Chấm bi" (không tự đổi thứ nào); ở bể hằng ngày xong lần đầu trong ngày, khi album chưa đủ, thêm dòng "Sticker mới: Sao biển" (mục 9.20); nút chính "Chơi lại" (`color.action`, chữ trắng); nút phụ "Về kệ". Khi chữ rất lớn không đủ chỗ thì các dòng dưới tiêu đề cuộn được, còn tiêu đề và các nút luôn nằm trong màn hình. Góc trên phía cuối dòng chữ là nút chia sẻ: nút tròn (mục 9.6) màu `color.surface.card.sky`, biểu tượng `share`, cách mép thẻ `space.sm`, nhãn "Chia sẻ"; tiêu đề chừa chỗ cho nút ở cả hai bên để vẫn nằm giữa. Bể phía sau vẫn nhìn thấy; không phủ nền tối.

Ở ván thử thách, bể hằng ngày và bể đã qua, ba dòng sao thay cho hai dòng kỷ lục. Nút phụ ở ván thử thách là "Về màn chọn", ở bể đã qua là "Về bể đã qua". Mỗi dòng gồm một sao 20 dp `color.ink`, đặc khi đạt và rỗng khi chưa; điều kiện `text.label`; ở cuối dòng là dấu tích `color.success` khi đạt, hoặc dấu nhân `color.ink.muted` khi chưa. Ba điều kiện là "Xong ván", câu luật của bài (mục 9.15), và "Giữ luật, trong 75 lần bơm". Trình đọc màn hình đọc mỗi dòng thành một câu, kết thúc bằng "Đạt" hoặc "Chưa đạt". Dòng thời gian và số lần bơm giữ nguyên.

Ở ván Tank Lab không có hai dòng kỷ lục và không có gì thay vào; nút phụ là "Về Tank Lab".

### 9.6 Nút giao diện (`button`)

| Thuộc tính | Chính | Phụ | Tắt |
|---|---|---|---|
| Nền | clay `color.action` (mục 5.1) | clay `color.surface.card.sky` | `color.ink.disabled` 20%, phẳng |
| Chữ | trắng, `text.label` | `color.action` | `color.ink.disabled` |
| Viền | viền clay | viền clay | không |
| Cao / bo | 48 / `radius.full` | 48 / `radius.full` | như trên |
| Đang nhấn | tối đi 3%, co lại và mất bóng | như nút chính | – |
| Focus bàn phím | viền `color.ink` | viền `color.ink` | – |

Tối thêm hơn 3% thì chữ của nút phụ xuống dưới 4,5. `OutlinedButton` cần `clipBehavior: Clip.none`, nếu không bóng bị cắt.

**Nút tròn** (`ClayIconButton`). Dùng ở ngoài món đồ: Back của các trang, lịch và bánh răng trên kệ, bảng màu, chia sẻ, cộng và trừ. Hình tròn 40 dp, nền `color.surface.card` hoặc `color.surface.card.sky` khi đứng trên nền trắng, biểu tượng 24 dp `color.ink`, vùng chạm `touch.min`. Thanh trên của màn chơi nằm trên vỏ máy nên giữ biểu tượng trơn (mục 9.4).

**Tab** (`Segments`). Ba lựa chọn cạnh nhau của bảng chọn và Tank Lab: nền `color.surface.card.sky`, chữ `color.ink`, viền và vạch ngăn như viền clay; tab đang chọn nền `color.action`, chữ trắng. `SegmentedButton` không vẽ được bóng clay.

**Công tắc.** Khi tắt: nền `color.surface.card.sky`, viền và núm `color.ink.muted`. Khi bật: `color.action`, núm trắng.

### 9.7 Ô quảng cáo banner (`adSlot`)

Chỉ có ở kệ, ghim ở đáy màn hình và rộng hết chiều ngang. Lớp kết quả không có banner: AdMob không cho banner nổi trên nội dung app. Banner có cỡ cố định 320 × 50 và nằm giữa ô. Ô luôn giữ sẵn chiều cao 50 dp cộng `space.sm` phía trên, cả khi quảng cáo chưa tải xong hoặc không tải được, để nội dung không nhảy. Cách mọi nút ít nhất `space.lg` để tránh bấm nhầm. Ô không tồn tại khi người dùng có Pro hoặc khi màn hẹp hơn 320 dp. Bảng chọn vỏ trượt lên che ô này.

### 9.8 Kệ (`shelf`)

Nền là ảnh `assets/images/wall.jpg` phủ kín màn hình (`cover`, kể cả sau ô banner), dưới ảnh là `color.surface.wall`; cài đặt và trang Pro giữ màu trơn. Mỗi tầng: một hàng vỏ máy đứng trên ván cao 28 dp, `radius.sm`, `shadow.md`, là ảnh `assets/images/shelf_board.jpg` lặp theo chiều ngang (ảnh đã ghép bản gốc với bản lật nên không thấy mối nối), dưới ảnh là `color.shelf.board`. Mỗi món chiếm một cột rộng tới 152 dp. Một tầng có bao nhiêu món là tùy chiều ngang, ít nhất hai: hai món mỗi tầng trên điện thoại, nên bốn món đứng thành hai tầng (Ring Toss và Water Hoops ở trên, Câu cá và Thả xu ở dưới); từ 488 dp thì tầng trên có ba món và Thả xu đứng giữa tầng dưới, từ 640 dp thì cả bốn đứng một tầng. Hai tầng cách nhau `space.xxl`, và tầng đầu cách dòng chữ phía trên `space.md`. Dưới ván, thẳng với từng món: tên món (`text.label`, `color.ink`), rồi cách `space.xs` là một dòng gồm nút "Hôm nay" và nút tròn bảng màu (mục 9.6) mở bảng chọn vỏ, nền và trang trí (mục 9.10), vùng chạm `touch.min`. Chữ lớn không đủ chỗ thì nút bảng màu xuống dòng. Món chỉ có chơi tự do (Câu cá và Thả xu) không có nút "Hôm nay" và không có nút Tank Lab trên vỏ máy.

Món đã có huy chương ở chơi tự do thì mang huy chương cao nhất (mục 9.4), rộng 36 dp, ở góc trên phía đầu dòng chữ của vỏ máy, đối diện nút Tank Lab: thấp hơn mép trên `space.xs` và nhô ra ngoài vỏ `space.sm`. Huy chương là một phần của vỏ máy: chạm vào phần nằm trên vỏ cũng mở món, và nó thu nhỏ cùng vỏ khi nhấn. Trình đọc màn hình đọc "Ném vòng, Huy chương vàng". Món chưa có huy chương thì để trống góc đó.

Nút "Hôm nay" mở bể hằng ngày của món. Đó là nút phụ (mục 9.6), lề ngang `space.sm`, có biểu tượng 16 dp trước chữ: lịch khi chưa xong, dấu tích `color.success` khi đã xong. Trình đọc màn hình đọc "Bể hôm nay, Ném vòng", thêm "đã xong" khi đã xong. Dòng `text.body` dưới tên app là "Chọn một món đồ chơi"; khi chuỗi ngày từ 1 thì là "Chuỗi 5 ngày". Chuỗi đứt thì câu cũ trở lại, không cảnh báo.

Dưới tầng cuối là thẻ "Thử thách" (mục 9.14), thẻ "Album sticker" (mục 9.20), rồi tới thẻ Pro (mục 9.12). Cả khối đặt giữa phần màn hình dưới dòng chữ đầu trang và phía trên ô banner (mục 9.7), và cuộn dọc khi không đủ chỗ. Dưới thẻ cuối có `space.lg` để bóng của nó không bị cắt. Hai tầng cùng hai thẻ đầu cao khoảng 760 dp, thêm thẻ Pro là 820 dp, nên trên phần lớn điện thoại khối này cuộn. Ở màn 360 × 640 lúc mở app chỉ thấy tầng trên và phần trên của hai vỏ máy tầng dưới; tên món, nút bảng màu của chúng và các thẻ nằm dưới màn hình, vuốt lên mới thấy. Máy đủ cao cho cả khối thì khối đứng giữa và không cuộn. Tác giả chọn cách này thay cho một hàng cuộn ngang (30/12/2026).

Bảng chọn vỏ không được che món đang đổi vỏ (mục 9.10). Vì vậy khi mở bảng của một món, kệ cuộn bằng `motion.base` cho vỏ máy của món đó lên sát mép trên của khối; món ở tầng dưới được thêm khoảng cuộn cho việc này trong lúc bảng mở. Đóng bảng thì kệ cuộn về đúng chỗ nó đứng trước khi mở. Trên máy đủ cao cho cả khối, khối vẫn đứng giữa trong lúc có thêm khoảng cuộn, nên không có gì giật lúc mở và đóng bảng. Món ở tầng trên đứng yên khi cả vỏ máy đang hiện; khi kệ đã cuộn quá nó thì nó được kéo xuống cho hiện đủ. Nút tròn bánh răng ở góc trên bên phải mở cài đặt; đối xứng ở góc trên bên trái là nút tròn lịch (`calendar_month`) mở kho bể đã qua (mục 9.18). Lời mời mua Pro là một thẻ nhỏ nằm trên kệ từ phiên thứ ba (mục 9.12), không phải popup.

Icon app là `art/icon-ring.png`; adaptive icon của Android đặt ảnh vào 72/108 dp giữa và kéo dài pixel mép ra viền. Màn khởi động là màu `color.surface.wall`, không có ảnh riêng. Ảnh và icon do `tool/make_images.dart` làm ra; nguồn và quyền dùng ở `docs/asset-licenses.md`.

### 9.9 Hướng dẫn (`tutorial`)

Màn chơi Ring Toss với 3 vòng `piece.1`–`piece.3`, trong vỏ, nền và bộ trang trí đang chọn của Ring Toss. Thanh trên có bốn chấm tiến độ ở giữa và nút chữ "Bỏ qua" ở cuối dòng (`text.label`, `color.ink`), không có nút về kệ, bộ đếm và nút đổ lại.

- **Chấm tiến độ:** mỗi bước một chấm 10 dp, bước đang làm 14 dp. Bước đã xong `color.success`, bước đang làm `color.action`, còn lại `color.surface.card`; viền `color.ink`.
- **Thẻ gợi ý:** một câu ngắn `text.heading` màu trắng trên nền clay `color.action` không có góc sáng (mục 5.1), `radius.clay`, nằm ở đầu bể và phía trên cọc cao nhất. Không nhận chạm. Hiện bằng `motion.pop`; khi giảm chuyển động thì mờ dần theo `motion.fast`. Trình đọc màn hình tự đọc câu mới. Thẻ luật (mục 9.15) dùng cùng thẻ này.
- **Lời khen:** xong mỗi bước trong ba bước đầu, thẻ đổi sang nền `color.success` kèm dấu tích trong 1 giây rồi mới sang bước sau.
- **Bàn tay:** bàn tay trắng viền `color.piece.outline` diễn động tác nhấn, hoặc nhả ở bước 2, lặp lại mỗi 2,2 giây trên nút bơm mà gợi ý đang nói tới. Chỉ hiện khi người chơi chưa làm theo.
- **Vòng hơi:** cung `color.action` quanh nút bơm đó, vơi và đầy theo hơi thật, trên nền vòng trắng; dưới 25% hơi thì chuyển `color.danger`. Bán kính 1,2 lần nút, dày 7 dp.
- **Dòng nước:** mũi tên `color.action` trong bể. Bước 1 đi lên từ vòi đang phun. Bước 3 chạy vòng theo chiều xoáy và mờ dần khi nước lặng.
- **Đường tới cọc:** ở bước 4, chuỗi chấm `color.action` đi từ vòng gần đích nhất, qua đỉnh cọc rồi xuống cọc; mọi cọc có viền sáng `color.target.glow` nhấp nháy.
- **Giảm chuyển động:** bàn tay, mũi tên, chuỗi chấm và viền sáng đứng yên. Vòng hơi vẫn chạy vì báo trạng thái thật.
- **Xong:** tiếng và rung `feedback.score`, rồi một thẻ cùng kiểu với `resultCard` nhưng không có số liệu, gồm nút chính "Chơi luôn" và nút phụ "Về kệ".

### 9.10 Bảng chọn vỏ, nền và trang trí (`skinSheet`)

Bảng trượt từ dưới lên bằng `motion.base`, nền `color.surface.card`, bo hai góc trên `radius.lg`, `shadow.claySheet`. Không phủ nền tối và không che vỏ máy trên kệ, vì món đổi vỏ ngay phía sau. Bảng cao theo nội dung và cuộn được khi chữ rất lớn. Dòng đầu là tên món `text.heading`; dòng dưới là ba thẻ "Vỏ", "Nền" và "Trang trí", rộng bằng bảng (kiểu tab của mục 9.6; chữ lớn tối đa 1,4 lần). Thẻ không có dấu tích: có nó thì ba tên không vừa màn 360 dp ở mọi ngôn ngữ, và nền đậm đã khác nền nhạt về độ sáng, không chỉ về màu. Tên món dài hoặc chữ lớn thì tên thu nhỏ cho vừa một dòng, để bảng không cao thêm. Bảng luôn mở ở thẻ "Vỏ". Trong thẻ đó là một hàng bảy vỏ, cuộn ngang khi mỗi vỏ không được ít nhất 92 dp (nhân theo cỡ chữ, để tên không bị ngắt giữa chữ): hàng để một số vỏ nguyên và nửa vỏ kế tiếp trong tầm nhìn, như 3,5 vỏ ở màn 360 dp khi hàng ở đầu, nửa vỏ đó báo là còn nữa, và vỏ đang dùng được cuộn vào giữa lúc mở bảng. Chuyển thẻ rồi quay lại thì hàng giữ nguyên chỗ cuộn. Hàng của thẻ "Nền" và "Trang trí" cuộn theo cùng cách. Không xếp hai hàng, vì bảng sẽ che món đồ trên kệ. Mỗi vỏ là một vỏ máy thu nhỏ 56 × 64, `radius.md`, với hai nút bơm, bên dưới là tên vỏ `text.label`. Vỏ ở thẻ này và ở trang Pro luôn trơn, để so màu cho dễ.

| Trạng thái | Thể hiện |
|---|---|
| Đang mặc | viền `color.action` 3 dp và dấu tích |
| Dùng được | không có dấu |
| `mint`, `sky` chưa mở | ổ khóa và số ván còn thiếu, `text.caption` |
| Vỏ Pro bị khóa | ổ khóa và nhãn "Pro" trên nền `color.pro` |
| Vỏ đang mượn | như vỏ dùng được, thêm dòng `text.caption` "Còn N giờ" dưới tên, làm tròn lên |

- Chạm vỏ dùng được thì đổi và lưu ngay, bảng vẫn mở. Đóng bằng cách kéo xuống, chạm ra ngoài hoặc nút Back.
- Chạm vỏ bị khóa thì `feedback.locked`. Với vỏ Pro, dưới hàng vỏ hiện thêm lời mời: một dòng `text.body` "Nho là vỏ Pro. Xem một quảng cáo để mượn 24 giờ.", rồi nút chính "Mở khóa bằng Pro" và nút phụ "Mượn 24 giờ" có biểu tượng video. Hai nút nằm cạnh nhau; chữ lớn không đủ chỗ thì nút phụ xuống dòng. Lề ngang của hai nút là `space.lg`, hẹp hơn nút thường, để chúng chung một dòng trên màn 360 dp ở mọi ngôn ngữ. Lời mời ở đó tới khi đóng bảng hoặc tới khi vỏ dùng được, và trình đọc màn hình tự đọc nó.
- Nút chính mở trang Pro (mục 9.11) đè lên bảng đang mở; mua xong quay lại là chọn được vỏ ngay.
- Nút phụ phát một quảng cáo có thưởng; xem tới lúc nhận thưởng thì món đang mở bảng mặc vỏ đó ngay, trong 24 giờ. Quảng cáo bắt đầu tải khi lời mời hiện ra.

**Thẻ "Nền".** Một hàng sáu nền; mỗi nền là một cửa sổ bể 56 × 64, `radius.md`, hiện phần dưới của ảnh, bên dưới là tên nền. Viền, dấu tích và ổ khóa như vỏ. Dưới nền bị khóa là phần còn thiếu, `text.caption`: "Còn 2 ván", "Còn 5 sao", "Còn 3 ngày liền". Chạm nền đã mở thì đổi và lưu ngay, cửa sổ bể trên kệ đổi theo; chạm nền bị khóa thì chỉ có `feedback.locked`.

**Thẻ "Trang trí".** Một hàng sáu bộ; mỗi bộ là một vỏ máy thu nhỏ như ở thẻ "Vỏ", mang màu vỏ món đang mặc và hoa văn của bộ (cỡ 0,42 lần màn chơi), bên dưới là tên bộ. Viền, dấu tích, ổ khóa, chữ còn thiếu và cách chạm như thẻ "Nền"; vỏ và nút của món trên kệ đổi theo ngay.

| Trạng thái nút mượn | Thể hiện |
|---|---|
| Sẵn sàng | biểu tượng video và "Mượn 24 giờ" |
| Đã bấm, quảng cáo còn tải hoặc đang phát | nút tắt (mục 9.6), vòng xoay 16 dp `color.ink.disabled` thay cho biểu tượng |
| Không có quảng cáo | dòng lời mời đổi thành "Hiện chưa có quảng cáo. Thử lại sau."; nút bấm lại được. Không dùng thông báo ngắn (mục 9.13) |
| Hết 3 lượt trong ngày | nút tắt, chữ "Hết lượt hôm nay" |

- Có lời mời thì bảng cao thêm 108 dp. Trên màn 360 × 640, khi kệ chưa có thẻ Pro (hai phiên đầu), bảng che phần dưới cùng của vỏ máy: 30 dp khi có thanh trạng thái 24 dp, 18 dp khi không có (đo trong widget test, tiếng Anh, 28/12/2026). Phần bị che nằm trong hàng hai nút bơm, không tới cửa sổ bể. Có thẻ Pro hoặc màn cao hơn thì không che. Khi chữ lớn (đo ở cỡ 1,4 trên màn 360 × 800), bảng có lời mời được phép che hai nút bơm của vỏ máy, không che cửa sổ bể. Thẻ "Trang trí" và thẻ "Nền" không có lời mời nên không che vỏ máy.
- "Còn N giờ" không tự chạy: số giờ được tính lại khi bảng vẽ lại, tức khi mở bảng, khi app trở lại foreground và khi dữ liệu đổi.
- Khóa luôn thể hiện bằng ổ khóa cộng chữ, không chỉ bằng độ mờ.

### 9.11 Trang Pro (`proPage`)

Nền `color.surface.wall`. Thanh trên như cài đặt: mũi tên Back và tiêu đề "Pro" `text.title`. Nội dung cuộn được khi chữ lớn, lề ngang `space.md` và lề dọc `space.sm`, hẹp hơn các trang khác để hai nút không ra khỏi màn hình. Từ trên xuống:

1. Một hàng vỏ Pro ở giữa, mỗi vỏ là một vỏ máy thu nhỏ 56 × 64 như trong bảng chọn vỏ; trình đọc màn hình đọc tên vỏ. Thêm vỏ Pro vào `Skin` thì nó tự hiện ở đây.
2. Trên một tấm clay (mục 5.1), lề trong `space.sm`: bốn dòng quyền lợi `text.body`, mỗi dòng một biểu tượng 24 dp `color.ink`: bỏ banner và quảng cáo toàn màn hình; mọi vỏ máy Pro, kể cả vỏ thêm sau; Tank Lab; bể hằng ngày đã qua. Các dòng cách nhau `space.sm`. Chỉ ghi quyền lợi đã có trong app, vì điều khoản viết "Pro mở những gì trang Pro trong app mô tả". Câu phải ngắn: ở cỡ chữ 1,4 trên màn 360 × 800, hai nút ở cuối trang vẫn phải thấy được mà không cuộn (`test/l10n_test.dart`).
3. Dòng "Mua một lần. Không phải gói thuê bao." `text.caption`, `color.ink.muted`.
4. Nút chính "Mua Pro · {giá}", rồi nút phụ "Khôi phục mua". Hai nút rộng hết chiều ngang. Giá là chuỗi cửa hàng trả về, tải lại mỗi lần mở trang.

Chỗ của nút mua đổi theo trạng thái:

| Trạng thái | Thể hiện |
|---|---|
| Đang tải giá | nút mua tắt (mục 9.6), bên trong là vòng xoay 16 dp `color.ink.disabled` và chữ "Đang tải giá" |
| Không tới được cửa hàng | một câu `text.body` và nút chính "Thử lại" |
| Đang chờ duyệt | một câu `text.body` phía trên nút mua, nút mua tắt |
| Đã có Pro | dấu tích `color.success` và "Bạn đã có Pro" `text.heading`; không còn nút mua và nút khôi phục |

- Nút "Khôi phục mua" có ở mọi trạng thái trừ "đã có Pro". Trong lúc một lần mua hoặc khôi phục đang chạy, cả hai nút tắt.
- Mua xong thì trang đổi tại chỗ sang "đã có Pro". Không thêm tiếng hay rung ngoài `feedback.tap`.
- Mua bị hủy: không hiện gì. Mua lỗi và kết quả khôi phục: thông báo ngắn (mục 9.13).
- Nút Back về nơi đã mở trang: cài đặt, bảng chọn vỏ, kho bể đã qua hoặc kệ.

Trong cài đặt, mục "Bỏ quảng cáo" mở trang này. Khi đã có Pro, mục đó đổi thành "Bạn đã có Pro" với dấu tích `color.success` thay cho mũi tên, và vẫn mở trang Pro. Mục "Khôi phục mua" ngay dưới luôn hiện và chạy khôi phục tại chỗ.

### 9.12 Thẻ Pro trên kệ (`proCard`)

Một dòng, nằm dưới thẻ "Album sticker" (mục 9.20), cách `space.md`, thẳng lề với ván kệ. Hiện khi `sessions` từ 3 trở lên và chưa có Pro. Nền clay `color.surface.card.lilac` (mục 5.1), `radius.clay`, cao ít nhất `touch.min` (chữ lớn xuống dòng thì thẻ cao thêm). Bên trong: nhãn "Pro" như trong bảng chọn vỏ, chữ `text.label` "Bỏ quảng cáo, thêm vỏ máy", mũi tên `color.ink`. Không hiện giá, không có nút đóng. Chạm thì `feedback.tap` và mở trang Pro. Trình đọc màn hình đọc cả thẻ là một nút.

### 9.13 Thông báo ngắn (`notice`)

SnackBar nổi trên đáy màn hình: nền `color.ink`, viền 3 dp `color.ink.muted`, `radius.clay`, chữ trắng `text.body`, hiện 4 giây, không có nút. Dùng cho mua lỗi và kết quả khôi phục mua, ở cả trang Pro lẫn cài đặt. Việc tự xảy ra khi người chơi không yêu cầu (Pro tự bật, tự tắt) thì không có thông báo.

### 9.14 Thử thách trên kệ và màn chọn (`challenges`)

**Thẻ trên kệ.** Cùng kiểu với `proCard` (mục 9.12) nhưng nền `color.surface.card.peach`, nằm ngay dưới tầng cuối của kệ và có từ lần mở app đầu tiên. Bên trong: biểu tượng sao 24 dp `color.ink`, chữ `text.label` "Thử thách", tổng số sao dạng "12 / 96", mũi tên. Trình đọc màn hình đọc cả thẻ là một nút, với số sao đọc thành "12 trên 96 sao".

**Màn chọn.** Nền `color.surface.wall`, thanh trên như cài đặt: mũi tên về kệ và tiêu đề "Thử thách" `text.title`. Trang cuộn được, lề `space.lg`, không có banner. Bốn nhóm theo món, cách nhau `space.xl`. Đầu nhóm là tên món `text.heading`, cuối dòng là một sao 16 dp và tổng số sao của nhóm, "8 / 24". Bên dưới là lưới 3 cột (tác giả chọn, 27/12/2026), khoảng cách `space.sm`. Mỗi món có 8 bài nên hàng cuối có 2 ô, chỗ trống ở bên phải.

Mỗi ô là một thẻ clay (mục 5.1), `radius.clay`, nền `color.surface.card.peach` ở nhóm Ném vòng, `color.surface.card.lilac` ở nhóm Bóng rổ nước, `color.surface.card.sky` ở nhóm Câu cá và `color.surface.card` ở nhóm Thả xu; từ trên xuống là số `text.heading`, biểu tượng của luật 24 dp, tên luật `text.caption`, và ba sao 16 dp, tất cả `color.ink`. Tên luật dài thì xuống dòng, và các ô trong một hàng cao bằng nhau. Không ô nào bị khóa, không có tên riêng. Chạm thì `feedback.tap` và vào ván ngay. Trình đọc màn hình đọc cả ô là một nút: "Thử thách 3, Ném vòng, Giữ thăng bằng, 2 trên 3 sao".

| Luật | Biểu tượng (`Icons`) | Tên trên ô và cho trình đọc màn hình |
|---|---|---|
| Đúng màu | `category` | Đúng màu |
| Giới hạn bơm | `touch_app` | Giới hạn lần bơm |
| Thăng bằng | `balance` | Giữ thăng bằng |
| Vành hẹp | `close_fullscreen` | Vành hẹp |

- Có tên luật vì chỉ có biểu tượng thì khó đoán (tác giả, 27/12/2026). Một từ của tên luật phải vừa ô ở màn 360 dp, khoảng 96 dp, để không bị gãy giữa chừng; `test/l10n_test.dart` kiểm điều này ở mọi ngôn ngữ, tới cỡ chữ 1,4.
- Luật đúng màu không dùng `palette`, vì trên kệ biểu tượng đó nghĩa là vỏ máy.
- Sao đạt và chưa đạt khác nhau bằng hình, đặc và rỗng, không bằng màu. Sao dùng `color.ink`, không dùng vàng: `color.gold.300` quá gần màu vỏ `sunny`.

### 9.15 Thẻ luật (`ruleCard`)

Ở đầu bể khi ván có sao bắt đầu (thử thách, bể hằng ngày, bể đã qua), cùng thẻ với thẻ gợi ý của hướng dẫn (mục 9.9): nền clay `color.action`, chữ trắng, không nhận chạm. Câu luật `text.heading`, dưới đó là mốc 3 sao `text.label`. Thẻ biến mất ở lần bơm đầu tiên và hiện lại khi đổ lại. Ván dở đã bơm rồi thì không có thẻ.

| Luật | Câu |
|---|---|
| Đúng màu | "Đưa mỗi vòng vào cọc cùng màu" / "Đưa mỗi bóng vào rổ cùng màu" / "Câu mỗi cá bằng lưỡi câu cùng màu" / "Thả mỗi xu vào ống heo cùng màu" |
| Giới hạn bơm | "Xong trong 115 lần bơm" |
| Thăng bằng | "Các cọc không lệch quá 1 vòng" (bể hằng ngày có ngày ba cọc) / "Các ống heo không lệch quá 1 xu" |
| Vành hẹp | "Vành hẹp: xong trong 70 lần bơm" |
| Dòng dưới, mọi bài | "★★★ trong 75 lần bơm"; trình đọc màn hình đọc ba ngôi sao thành "3 trên 3 sao" |

Câu đúng màu không nói tới đích không màu. Các bài `hoops.5`, `fishing.4`, `coins.5` và bể hằng ngày đúng màu của Bóng rổ nước, Câu cá, Thả xu có đích giữa không màu, nhận mọi vật.

Món Thả xu dùng cùng thẻ này để nói cách ghi điểm, vì hình trên bể không cho biết xu phải đứng: "Xu phải dựng đứng mới lọt khe", dòng dưới "Bơm xu lên: khi chìm xuống xu tự đứng" (xu nằm dưới đáy thì không tự đứng). Thẻ hiện ở đầu mỗi ván, ở mọi chế độ, cho tới lần bơm đầu, và không hiện nữa khi đã xong một ván chơi tự do hoặc một bể hằng ngày của món. Ở ván có sao, thẻ này nằm dưới thẻ luật, và hai thẻ có thể che ống heo cao nhất cho tới lần bơm đầu. Câu phải ngắn: ở chơi tự do, màn 360 × 640 với cỡ chữ thường, thẻ không được che khe của ống heo cao nhất (`test/l10n_test.dart` kiểm ở mọi ngôn ngữ). Với chữ lớn, thẻ có thể che khe đó cho tới lần bơm đầu.

### 9.16 Ảnh chia sẻ (`sharePicture`)

Ảnh dọc 1080 × 1920, bố cục trên khung 360 × 640 dp rồi phóng 3 lần, nên dùng chung các kiểu chữ của mục 4. Nền là `skin.case` của vỏ đang dùng. Chữ nằm giữa, `color.ink`, theo ngôn ngữ của người chơi; cỡ chữ không theo cài đặt của máy. Lề hai bên `space.lg`, chữ dài thì xuống dòng và món đồ thu nhỏ lại. Từ trên xuống:

| Dòng | Kiểu | Chơi tự do | Bể hằng ngày | Thử thách |
|---|---|---|---|---|
| Tên app | `text.display` | "Pocket Water Toys" | như bên | như bên |
| Tên món | `text.heading` | "Ném vòng", thêm "· Kỷ lục mới" nếu ván phá một kỷ lục | "Ném vòng · 27/12/2026" | "Ném vòng · Thử thách 3" |
| Dòng thêm | `text.label` | không có | "Chuỗi 5 ngày" | "Giữ thăng bằng · ★★☆" |
| Kết quả | `text.body` | "42,3 giây · 31 lần bơm" | như bên | như bên |

Ván Tank Lab có bố cục như chơi tự do, với dòng tên món là "Ném vòng · Tank Lab". Ván trên bể đã qua có bố cục như bể hằng ngày, nhưng không có dòng chuỗi ngày.

Dưới chữ là món đồ như trên màn hình (bể và hai nút bơm), to nhất có thể. Hoa văn của bộ trang trí (mục 3.6) phủ hết bề ngang ảnh phía sau món đồ và mờ dần ở trên và dưới; phần chữ giữ màu trơn. Dòng cuối là `pocketwatertoys.xocami.com`, `text.label`. Ngày viết đủ theo cách của ngôn ngữ, không viết "Hôm nay", vì ảnh còn được xem vào ngày khác. Sao là số sao của chính ván đó.

### 9.17 Màn Tank Lab (`tankLab`)

Nền `color.surface.wall`, thanh trên như cài đặt: mũi tên về kệ và tiêu đề "Tank Lab" `text.title`. Trang cuộn được, lề `space.lg`. Mỗi món một màn. Từ trên xuống:

1. Tên món `text.title`.
2. Trên một tấm clay (mục 5.1), lề trong `space.lg`, chung với hai dòng số lượng bên dưới: "Độ đặc của nước" `text.heading`, dưới đó là ba tab "Loãng", "Thường", "Đặc" (mục 9.6), rộng hết tấm.
3. Hai dòng `text.heading`: số vòng và số cọc, số bóng và số rổ, số cá và số lưỡi câu, hoặc số xu và số ống heo. Cuối dòng là nút trừ, con số, nút cộng: nút tròn (mục 9.6) màu `color.surface.card.sky`; ô số rộng ít nhất 40 dp để hai nút không xê dịch.
4. Nút chính "Chơi luôn", rộng hết chiều ngang.

- Mỗi lần chạm thì `feedback.tap` và lưu ngay; không có nút lưu.
- Nút tắt (`color.ink.disabled`) khi không bể hợp lệ nào có thêm hoặc bớt một thứ đó. Bớt còn 2 rổ thì số bóng tự về 4, thấy ngay trên cùng màn.
- Trình đọc màn hình đọc nút là "Bớt: Số vòng" và "Thêm: Số vòng", con số là "Số vòng: 10", và tự đọc lại khi số đổi.
- Không có hình xem trước: bể hiện ra khi chạm "Chơi luôn", và Back về lại đúng màn này.

### 9.18 Màn bể đã qua (`archive`)

Nền `color.surface.wall`, thanh trên như cài đặt: mũi tên về kệ và tiêu đề "Bể đã qua" `text.title`. Trang cuộn được. Một màn cho cả bốn món. Từ trên xuống:

1. Lịch một tháng của Material (`CalendarDatePicker`), rộng hết màn hình: ở màn 360 dp, mỗi ngày vừa đúng 48 dp. Vì vậy lịch nằm thẳng trên nền, không có tấm clay: lề của tấm sẽ làm ô ngày hẹp hơn 48 dp. Chữ `color.ink`, tên tháng `color.ink.muted`, ngày đang chọn nền `color.action`. Hôm nay có viền và không chọn được; ngày ngoài kho thì mờ. Ngày đã có sao thì dưới số ngày, sát đáy ô, có tổng số sao của bốn món, `text.caption` màu `color.ink` (trắng ở ngày đang chọn): "★5", nhiều nhất là 12. Hôm nay cũng có; riêng ngày 1 thì lịch chưa mở tới tháng mới. Ở ô có sao, số ngày nằm cao hơn một chút, và dòng sao không lớn quá 1,2 lần theo cỡ chữ của máy để không che số ngày. Trình đọc màn hình đọc thêm "5 trên 12 sao" sau ngày. Ngày chưa có sao thì không có gì. Lúc mở, ngày của ván dở gần nhất trong kho được chọn sẵn; không có thì là hôm qua.
2. Ngày đang chọn, viết đủ theo cách của ngôn ngữ, `text.heading`, ở giữa.
3. Bốn nút chính rộng hết chiều ngang, cách nhau `space.sm`, mỗi nút là tên một món, sau tên là ba sao 16 dp màu trắng của món đó trong ngày đang chọn, đặc là đã đạt; trình đọc màn hình đọc "2 trên 3 sao". Chưa có Pro thì sau ba sao có nhãn "Pro" như trong bảng chọn vỏ, và nút mở trang Pro. Món có ván dở của ngày khác, đã bơm ít nhất một lần, thì phía trên tên món trong nút có dòng `text.caption` màu trắng "Thay ván dở ngày 3 thg 2, 2027". Dòng này nằm trên để màn hình thấp không cắt mất riêng nó. Không hỏi bằng hộp thoại (mục 1, nguyên tắc 4).

- Chọn ngày thì `feedback.tap`. Từ ván hoặc từ trang Pro quay lại thì ngày đang chọn còn nguyên.
- Ở màn 360 × 640 và cỡ chữ thường, hai nút đầu nằm trong màn hình và nút thứ ba hé ra, báo rằng trang còn cuộn được; từ 360 × 800 thì thấy đủ bốn nút. Không xếp nút thành hai cột: tên món ở vài ngôn ngữ cùng ba sao và nhãn "Pro" không vừa nửa chiều ngang.
- Ván chơi từ kho được ghi sao cho ngày của bể, và số sao chỉ tăng. Ván đó không tính vào chuỗi ngày, và màn này không nói gì về việc đó.

### 9.19 Trang cài đặt (`settings`)

Nền `color.surface.wall`. Thanh trên (`clayAppBar`, dùng chung cho mọi trang): nút tròn Back (mục 9.6) và tiêu đề `text.title` ở giữa. Trang cuộn được, lề `space.lg`. Mọi mục nằm trên một tấm clay (mục 5.1), lề trong dọc `space.sm`: tên mục `text.heading`, cuối dòng là công tắc (mục 9.6), mũi tên hoặc dấu tích. Dưới tấm là số đo H1 và H6, `text.caption` `color.ink.muted`.

### 9.20 Album sticker (`album`)

**Thẻ trên kệ.** Cùng kiểu với thẻ "Thử thách" (mục 9.14), nằm ngay dưới nó, nền `color.surface.card.sky`, có từ lần mở app đầu tiên. Bên trong: biểu tượng cuốn sách 24 dp (`auto_stories`), chữ "Album sticker", số sticker dạng "5 / 24", mũi tên. Trình đọc màn hình đọc số đó thành "5 trên 24 sticker".

**Trang.** Nền `color.surface.wall`, thanh trên như cài đặt: mũi tên về kệ và tiêu đề "Album sticker" `text.title`. Trang cuộn được, lề `space.lg`, không có banner. Đầu trang là câu `text.body` nói cách có sticker, tới khi album đủ. Bên dưới là 24 sticker theo thứ tự mở, mỗi hàng nhiều sticker nhất có thể khi mỗi cái được ít nhất 96 dp (nhân theo cỡ chữ), và không ít hơn hai: 3 cột ở màn 360 dp. Không chạm được vào sticker.

| Trạng thái | Thể hiện |
|---|---|
| Đã có | ảnh, bên dưới là tên `text.label` |
| Chưa có | bóng hình của sticker màu `color.ink.disabled`, mờ 45%, ổ khóa 24 dp `color.ink` ở giữa; bên dưới là "Bể thứ 7" `text.caption` `color.ink.muted`: bể hằng ngày thứ mấy sẽ mở nó. Trình đọc màn hình đọc "Đang khóa, Bể thứ 7" |

**Ảnh.** `art/stickers/`, mỗi ảnh vuông, nền trong suốt. Phong cách: hình hoạt hình phẳng, viền nâu tối đều nét, tô bóng mềm một sáng một tối, và viền trắng dày quanh cả hình như sticker đã cắt. Không có chữ. Sticker mới theo đúng phong cách này và được tác giả duyệt bằng mắt.

## 10. Trợ năng

- Chữ thường đạt tương phản 4,5:1; biểu tượng và viền đạt 3:1. Các cặp đã đo ghi ở mục 3.
- **Ngoại lệ của clay:** viền và nền của nút phụ và tab không đạt 3:1 với nền phía sau (nền `sky` so với trắng 1,2, so với wall 1,0). Chữ hoặc biểu tượng bên trong, đạt mức ở trên, cho biết đó là nút; tab đang chọn khác hẳn bằng nền `color.action` (5,4 so với `sky`).
- Thẻ trên kệ, ô thử thách, vỏ máy và lựa chọn trong bảng chọn chưa nhận focus bàn phím.
- Mọi vùng chạm tối thiểu 48 dp.
- Không truyền thông tin chỉ bằng màu (ký hiệu trên vật, ổ khóa trên vỏ bị khóa, sao đặc và sao rỗng, số thứ hạng trên huy chương).
- Mọi nút có nhãn cho trình đọc màn hình, kể cả hai bơm (mục 9.2). Bộ đếm đọc thành "2 trên 3" (mục 9.4). `test/app_test.dart` kiểm nhãn và cỡ vùng chạm trên mọi màn.
- Có chế độ giảm chuyển động (mục 7) và tắt riêng âm thanh, rung.
- Chỉ có giao diện sáng. Chế độ tối không nằm trong bản 1.0.

## 11. Chỗ mã đang lệch

| Hiện tại trong mã | Theo tài liệu này |
|---|---|
| Chạm một món thì màn chơi mở bằng hiệu ứng chuyển trang mặc định | món được "cầm lên" từ kệ bằng `motion.slow` (mục 7) |
