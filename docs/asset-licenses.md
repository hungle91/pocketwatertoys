# Nguồn ảnh và quyền dùng

Đọc ngày 26/12/2026, riêng FLUX đọc ngày 27/12/2026. Ảnh gốc ở `art/`. `tank-pond.png` và `tank-sunset.png` tạo bằng FLUX 3 trên máy phát triển (mục dưới); các ảnh khác trước đó tạo bằng [Asset House](https://assethouse.cloud) với model Nano Banana 3. `tool/make_images.dart` làm ra bản app đóng gói.

**Từ 28/12/2026 không dùng Asset House nữa.** Ảnh mới hoặc ảnh sửa chỉ tạo bằng skill `flux3-image` (FLUX 3 Image Klein, model chạy local đã cài trên máy phát triển), với mô tả (prompt) tiếng Anh thật chi tiết. Phần Asset House và Gemini dưới đây giữ lại vì các ảnh cũ vẫn nằm trong app.

| Nguồn | Điều liên quan |
|---|---|
| [Giấy phép Asset House](https://assethouse.cloud/license/), không ghi ngày hiệu lực | Miễn phí cho dự án cá nhân và thương mại. Không nhận quyền sở hữu ảnh tạo ra. Không bảo đảm ảnh là độc quyền, có bản quyền được hay không vướng quyền người khác. Phải theo điều khoản của nhà cung cấp và model đã dùng. Không cần ghi công |
| [Điều khoản bổ sung Gemini API](https://aistudio.google.com/docs/terms), hiệu lực 23/03/2026 | Google không nhận quyền sở hữu nội dung tạo ra và có thể tạo nội dung giống hay tương tự cho người khác. Không cấm và cũng không nói rõ là cho phép dùng thương mại. Người dùng chịu trách nhiệm về việc dùng nội dung |

Giả định: ảnh tạo qua khóa API của Google AI Studio. Nếu tạo qua công cụ khác (ví dụ Antigravity) thì điều khoản khác, chưa đọc.

Rủi ro: ảnh không chắc độc quyền, nên icon có thể khó đăng ký nhãn hiệu (#45).

## Ảnh tạo bằng FLUX 3

`art/tank-pond.png` và `art/tank-sunset.png` (#56) tạo ngày 27/12/2026 bằng [FLUX 3 Image Klein](https://huggingface.co/black-forest-labs/flux-3-image-klein), chạy trên máy phát triển qua `mflux`, seed 3, 8 bước: một bản nháp nhỏ, rồi vẽ lại từ bản nháp đó ở 1280 × 1920. Mô tả viết theo phong cách của `tank-reef.png`. Độ sáng của ảnh sau đó được ánh xạ sang một dải ba màu, để viền vật đạt tương phản và bọt khí trắng vẫn thấy được.

| Nguồn | Điều liên quan |
|---|---|
| [FLUX Kommunity License v1.0](https://huggingface.co/black-forest-labs/flux-3-image-klein/blob/main/LICENSE.md), không ghi ngày hiệu lực | Được dùng ảnh tạo ra cho mục đích thương mại khi tổng doanh thu mỗi năm (gồm cả bên liên kết) dưới 5 triệu USD; vượt mức đó thì phải mua giấy phép. Black Forest Labs không nhận quyền sở hữu ảnh, người dùng chịu trách nhiệm về ảnh. Yêu cầu ghi công chỉ áp dụng khi phân phối model, không áp dụng cho ảnh. Phải xem lại ảnh trước khi phát hành, và công bố là ảnh do AI tạo ở nơi pháp luật đòi hỏi. Không dùng tên hay logo của họ |

Trang giấy phép thương mại của họ (`bfl.ai/licensing`) mô tả các gói trả phí mà không nhắc tới ngưỡng doanh thu trên; ở đây dựa vào văn bản giấy phép. Chưa đọc chính sách sử dụng của họ. Đây không phải tư vấn pháp lý.

`art/tank-sea.png` (nền mặc định của bể) tạo ngày 31/12/2026, cùng cách, seed 3, 8 bước: bản nháp 832 × 1248 sửa từ hình mẫu phẳng vẽ bằng mã, rồi vẽ lại từ bản nháp đó ở 1280 × 1920. Mô tả yêu cầu: nước xanh nhạt gần như trống, hai lớp sóng ở mặt nước, ba lớp đồi mờ, rong bản to hai bên, vài tảng đá tròn, không viền, không san hô. Độ sáng sau đó được ánh xạ sang ba màu nước của game (`color.water.*`).

`art/coin-bank.png` và `art/coin.png` (món Thả xu) tạo ngày 30/12/2026, cũng bằng FLUX 3 Image Klein qua `mflux`, seed 2, 8 bước, ở 1024 × 1824 và 1024 × 640. Mỗi ảnh sửa từ một hình mẫu phẳng vẽ bằng mã đúng tỉ lệ khung vật lý, trên nền xanh lá; nền sau đó được tách thành trong suốt. Mô tả yêu cầu nét viền nâu tối, tô bóng mềm, sáng từ góc trên bên trái, và với ống heo: đầu heo hình tam giác màu kem, tai hồng cụp, mõm hồng, khe viền vàng, thân có cửa sổ trống. `tool/make_images.dart` ghép hai ảnh thành `assets/images/coins.png`.

`art/fish.png` và `art/fish-hook.png` (món Câu cá) tạo cùng ngày, cùng cách, seed 2, 8 bước, ở 1024 × 448 và 640 × 1024. Mô tả yêu cầu: cá đồ chơi thon màu xám nhìn ngang, đuôi chẻ, vây lưng và vây bụng thấp, mắt tròn sẫm; lưỡi câu nhựa trắng to bản có khoen và một ngạnh. Sau khi tách nền, một script chạy một lần (không lưu trong project) thu đuôi cá ngắn và thấp lại cho khớp thanh vật lý, làm viền cá dày 0,03 m vào trong và thêm viền 0,02 m quanh lưỡi câu. `tool/make_images.dart` ghép thành `assets/images/fishing.png`.

`art/ball.png` (seed 3), `art/hoop-rim.png` (seed 3), `art/hoop-net.png` (seed 2) và `art/hoop-base.png` (seed 1) của Water Hoops tạo cùng ngày, cùng cách, 8 bước, ở 896 × 896, 1024 × 432, 768 × 1312 và 1024 × 400. Mô tả yêu cầu: bóng nhựa xám trơn; vành nhựa trắng tròn nhìn hơi từ trên; lưới bóng rổ thật bằng dây thừng bện màu kem có nút thắt; tấm dây thừng cuộn kín, dùng thêm ảnh lưới làm mẫu. `tool/make_images.dart` bóp miệng lưới cho vành hẹp và ghép tất cả thành `assets/images/hoops.png`.

`art/ring.png` và `art/peg.png` (Ring Toss) tạo cùng ngày, cùng cách, seed 1, 8 bước, ở 1024 × 544 và 640 × 1312. Mô tả yêu cầu: vòng nhựa xám dày nhìn hơi từ trên, dải trước trơn; cọc nhựa trắng đầu tròn trên đế dẹt. Sau khi tách nền, script chạy một lần làm viền dày 0,03 m vào trong. `tool/make_images.dart` ghép thành `assets/images/rings.png`.

`art/tank-floor.png` (đáy bể, chung cho bốn món) tạo ngày 31/12/2026, cùng cách, seed 2, 8 bước, ở 2048 × 512, sửa từ hình mẫu phẳng vẽ bằng mã theo `floorLine` đã bo góc. Mô tả yêu cầu: cát hoạt hình màu kem vài tông phẳng, dải sáng ở đỉnh, viền nâu tối ở mép trên, vỏ sò hồng, sao biển cam và vỏ sò trắng có viền nâu, nền xanh lá. Một script chạy một lần tách nền xanh và nén từng cột cho mép ảnh khớp đường đáy. `tool/make_images.dart` thu nhỏ thành `assets/images/floor.png`; game cắt ảnh theo `floorLine` bo góc (`TankTokens.floorRound`); vật lý không đổi.

`art/tank-jellyfish.png` và `art/tank-castle.png` (nền mở theo mốc, #85) tạo ngày 02/01/2027, cùng cách, seed 2, 8 bước: bản nháp 640 × 960 không có ảnh mẫu, rồi vẽ lại từ bản nháp đó ở 1280 × 1920 với cùng mô tả. Mô tả yêu cầu: mảng phẳng không viền, một tông màu, các lớp gần nhau về độ sáng, hai phần ba trên gần như trống; một ảnh tím nhạt có ba con sứa tròn với xúc tu mượt không chéo nhau, bọt, hai gò và rong; một ảnh vàng nhạt có hai tia sáng, lâu đài cát ba tháp có cờ, hai cồn cát, xô và vỏ sò. Độ sáng sau đó được ánh xạ sang ba màu: `#B7AAE2`, `#D3C8F0`, `#EBE4FB`, và `#E3A84A`, `#F3CB74`, `#FBDF9C`.

`art/stickers/` (24 sticker của album, #85) tạo cùng ngày, cùng cách, 8 bước, ở 640 × 640, mỗi hình ba seed rồi chọn một. Không có ảnh mẫu, không dựa vào nhân vật hay nhãn hiệu có sẵn. Phần mô tả chung: sticker hoạt hình phẳng cho trò chơi, viền nâu tối đều nét quanh mọi mảng, tô bóng mềm một sáng một tối, một đốm bóng nhỏ, màu đồ chơi tươi, sáng từ trên bên trái; viền trắng dày đều quanh cả hình; nhìn thẳng, ở giữa, chiếm khoảng bốn phần năm khung vuông; nền một màu xanh lá phẳng; không chữ, không số. Mỗi hình thêm một đến hai câu tả vật, chất liệu, màu và tư thế.

| Seed | Sticker |
|---|---|
| 1 | starfish, shell, bucket, seahorse, turtle, umbrella, lighthouse, anchor, penguin, dolphin, popsicle, pearl, treasure |
| 2 | crab, sailboat, pufferfish, bottle |
| 3 | duck, fish, octopus, jellyfish, whale, submarine, island |

Một script chạy một lần (không lưu trong project) cắt theo mép ngoài của viền trắng, đặt vào khung vuông 512 × 512 trong suốt; ở `crab` nó còn tô trắng hai mẩu nền xanh nằm giữa càng và mắt, và ở `dolphin` bỏ giọt nước rời dưới bụng. `tool/make_images.dart` thu nhỏ thành `assets/images/stickers/`, 270 × 270, tổng khoảng 2 MB. Dung lượng bản release chưa đo lại.

## Dung lượng bản release khi thêm ảnh

| Bản | Trước | Sau | Thêm |
|---|---|---|---|
| APK Android (`app-release.apk`, byte) | 60.248.225 | 60.862.764 | khoảng 0,6 MB |
| `Runner.app` iOS, chưa ký (KB) | 28.508 | 29.892 | khoảng 1,4 MB |
