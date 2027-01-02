# Pocket Water Toys — Product Spec

Cập nhật: 02/01/2027. Đây là nguồn sự thật về **sản phẩm**: làm gì, cho ai, theo thứ tự nào.
Kiến trúc nằm ở `system-design.md`. Giao diện và token nằm ở `design-system.md`.

Tài liệu này rút từ báo cáo nghiên cứu `APK_FEATURE_ANALYSIS.md` (phân tích 3 APK đối thủ và thị trường, 24/12/2026). Báo cáo đó nằm ngoài thư mục project và không được cập nhật nữa; khi hai bên khác nhau thì theo tài liệu này.

## 1. Sản phẩm

Một kệ nhỏ gồm vài món đồ chơi nước cầm tay kiểu thập niên 90: bấm nút bơm, nước đẩy vòng, bóng, cá và xu, người chơi canh cho chúng vào cọc, rổ, lưỡi câu hoặc ống heo. Chơi offline, không đồng hồ, không thua.

| | |
|---|---|
| Tên | Pocket Water Toys (tên cuối cùng, tác giả chốt 30/12/2026; đã giữ trên App Store Connect) |
| App ID | `com.xocami.pocketwatertoys` (Android và iOS). Không đổi được sau khi phát hành |
| Nền tảng | Android và iOS, ra mắt cùng lúc |
| Người dùng | Từ 13 tuổi: người lớn hoài niệm, người tìm đồ chơi thư giãn ngắn |
| Thị trường | Toàn cầu, 9 ngôn ngữ lúc ra mắt: en, es, pt-BR, id, vi, ja, fr, de, ko |
| Giá | Miễn phí có quảng cáo nhẹ; Pro mua một lần 3,99 USD |

## 2. Quyết định của tác giả (không tự đổi)

1. Chỉ phát hành khi xong mọi phase. MVP là mốc nội bộ.
2. Ra mắt cả Android và iOS.
3. Người dùng từ 13 tuổi trở lên.
4. Giá Pro giữ 3,99 USD.
5. Ván xong khi móc hết vòng hoặc vào hết bóng.
6. Tác giả tự đánh giá cảm giác nước trên project này. Không cần so với app đối thủ và không cần chờ thử trên máy thật mới làm tiếp.
7. Công nghệ: Flutter + Flame + Forge2D. Chỉ xét Unity nếu Flutter không đủ mượt.

Phase 5 (mục 7) có các đề xuất đụng tới quyết định ở mục này, mục 4.2, 4.4 và 8. Chúng chưa đổi gì: các quyết định ở đây còn nguyên cho tới khi tác giả quyết từng issue.

## 3. Định vị

- **Lý do để tải:** món vòng nước, vì đó là thứ người dùng đang tìm trên store.
- **Lý do để quay lại:** bể mới mỗi ngày cho cả bốn món. Trong 4 đối thủ trực tiếp, chưa app nào nhắc tới tính năng này.
- **Phần bổ trợ:** kệ nhiều món. Đây không còn là điểm riêng (xem mục 10).
- **Phải làm tốt hơn đối thủ:** cảm giác bơm.

Trang store dẫn bằng Ring Toss: phần phụ của tiêu đề, ảnh đầu tiên và video. Ảnh thứ hai mới cho thấy cả kệ.

## 4. Tính năng

### 4.1 Cốt lõi

- Hai nút bơm. Giữ càng lâu lực càng mạnh; bơm hết hơi thì phải nhả để hồi; bấm bên đối diện để dập dòng nước.
- Món 1: Ring Toss. Món 2: Water Hoops. Món 3: Câu cá (tên tiếng Anh là Go Fishing, #42). Món 4: Thả xu (tên tiếng Anh là Coin Drop, #43). Cả bốn món đều có chơi tự do, bể hằng ngày, thử thách, Tank Lab và bể đã qua (#86).
- Chơi tự do, không giờ. Đổ lại từ đầu hoặc về kệ bất cứ lúc nào. Đổ lại có hiệu lực ngay, kèm nút hoàn tác trong 5 giây.

### 4.2 Trải nghiệm thiết yếu

- Hướng dẫn tương tác với 3 vật trên Ring Toss ở lần mở đầu tiên, bỏ qua được. Không tính là một ván. Không có màn giới thiệu.
  - Bốn bước, chuyển theo việc người chơi thật sự làm: giữ bơm tới khi hết hơi; nhả cho đầy lại; bấm bên kia để dập dòng xoáy; đưa một vòng vào cọc. Bơm không bao giờ bị khóa.
  - Xong ngay khi vòng đầu tiên lên cọc, kể cả khi chưa qua hết các bước. Không bắt móc đủ 3: người chơi giả lập bấm ngẫu nhiên móc vòng đầu ở giây 39 nhưng cần 243 giây để đủ 3 (trung vị của 60 lần); người thật chưa đo.
  - Tính là đã xem khi làm xong hoặc bỏ qua. App bị tắt giữa chừng thì lần sau hiện lại từ đầu.
- Âm thanh và rung, tắt riêng từng thứ.
- Tự lưu ván đang dở của từng món, riêng cho chơi tự do, bể hằng ngày, từng thử thách, Tank Lab và kho bể đã qua. App bị tắt giữa ván thì lần mở sau vào thẳng ván đó; tắt khi đang ở kệ, hoặc ván dở là bể "Hôm nay" của một ngày trước, thì vào kệ.
- Vùng chạm rộng, không phân biệt chỉ bằng màu, có chế độ giảm chuyển động.
- Huy chương ở chơi tự do: mỗi món có ba mốc số lần bơm, vàng, bạc và đồng (mục 5). Trong ván, thanh trên đếm số lần bơm tới mốc còn giữ được. Dùng số lần bơm, không dùng đồng hồ. Tụt mốc giữa ván thì không có tiếng, không rung, và ván chơi tiếp như thường.
- Bể hằng ngày có một luật và ba sao (#84), khác với chơi tự do. Mỗi ngày mỗi món rút một luật trong các luật của thử thách: đúng màu, giới hạn lần bơm, thăng bằng (Ring Toss và Thả xu) hoặc vành hẹp (Water Hoops). App giữ số sao cao nhất của từng ngày; chơi lại không làm mất sao. Sao này không tính vào các mốc mở nền và trang trí: những mốc đó chỉ đếm sao của thử thách.
- Bổ trợ: kỷ lục cá nhân, và chuỗi ngày chơi bể hằng ngày. Xong ván là giữ được chuỗi, kể cả khi chỉ có một sao. Chuỗi chung cho mọi món: xong bể của một món là ngày đó được tính. Lỡ một ngày thì đếm lại từ đầu; không nhắc nhở, không có cách cứu chuỗi.

### 4.3 Miễn phí và Pro

| Miễn phí | Pro (3,99 USD, mua một lần) |
|---|---|
| Cả bốn món, chơi không giới hạn | Bỏ banner và interstitial |
| Bể hằng ngày của hôm nay | Kho bể hằng ngày đã qua |
| Thử thách | Tank Lab: chỉnh độ đặc của nước, số vật và số đích |
| 2 vỏ máy mặc định, 2 vỏ mở sau 10 và 50 ván xong, tính chung mọi món | Mọi vỏ máy Pro, kể cả vỏ thêm sau này (ít nhất 3 vỏ ở bản 1.0) |
| 6 nền bể: cảnh biển có sẵn, năm nền mở theo mốc (3 và 100 ván xong, 16 sao, chuỗi 5 và 20 ngày) | Không có nền riêng, và Pro không mở sớm nền nào |
| 6 bộ trang trí cho vỏ, nút bơm, vật và đích: bộ nguyên bản có sẵn, giữ hoa văn riêng của vỏ, năm bộ mở theo mốc (25 và 250 ván xong, 32 sao, chuỗi 10 và 30 ngày). Ghép được với mọi vỏ | Không có bộ riêng, và Pro không mở sớm bộ nào |
| Album 24 sticker: mỗi bể hằng ngày xong đúng ngày của nó mở sticker tiếp theo, tính chung mọi món, nên một ngày mở được nhiều nhất 4 sticker | Không có sticker riêng. Bể đã qua không cho sticker, nên sticker không mua được |
| Mượn một vỏ Pro 24 giờ bằng cách xem quảng cáo, dùng được cho mọi món. Hết hạn giữa ván thì giữ vỏ tới khi về kệ, rồi trả lại vỏ trước đó | |

Các mốc và thứ tự sticker đã mở cho ai thì không lấy lại: từ bản 1.0 không tăng con số của một mốc, không đổi thứ tự và không bỏ sticker nào; chỉ được thêm.

Pro được giới thiệu ở năm chỗ: chạm vào vỏ bị khóa, mục "Bỏ quảng cáo" trong cài đặt, một thẻ nhỏ trên kệ từ phiên thứ ba, nút Tank Lab trên mỗi món, các nút chơi của kho bể đã qua. Không dùng popup chặn màn hình.

Luật quảng cáo (vị trí, tần suất) nằm ở `system-design.md`, mục 6.1.

### 4.4 Không làm

| Không làm | Lý do |
|---|---|
| Đồng hồ mặc định, xem quảng cáo để thêm giờ | Người dùng của đối thủ phàn nàn; trái với mục tiêu thư giãn |
| Coin, shop nhiều tầng | Tăng popup, làm Pro khó hiểu |
| Quảng cáo khi mở app, lúc bắt đầu ván hoặc trong lúc chơi | Vi phạm chính sách Play và là phàn nàn 1 sao của đối thủ |
| Tài khoản, đồng bộ đám mây, bảng xếp hạng, mạng xã hội | Chi phí không tương xứng |
| Subscription | Không có dịch vụ liên tục |
| Nghiêng máy | Làm đổi cảm giác nước và phải tách đôi mọi kỷ lục; xét lại sau 1.0 |
| Món "sắp có" trên kệ | Hứa điều chưa chắc làm (H2); cửa hàng có thể từ chối nội dung giữ chỗ |
| Mô hình 3D, giao diện tối | Tăng công sức, không cần cho 1.0 |

## 5. Luật chơi

Các con số là điểm khởi đầu, được chỉnh khi chơi thử. Một ván đủ vật nhắm 2–4 phút; nếu lê thê thì giảm số vật, theo đánh giá của tác giả. Người chơi giả lập bấm bơm ngẫu nhiên xong Ring Toss trong khoảng 310 giây, Water Hoops 110, Câu cá 180 và Thả xu 190 (trung vị của 1000 ván, 01/01/2027); người thật chưa đo.

Hai vật cuối của một ván được giúp, ở mọi chế độ, trừ ở đích làm phá luật (#82): Câu cá và Thả xu chỉ phải giữ nửa thời gian và được tính từ xa hơn một chút; ở Ring Toss và Water Hoops, nước đẩy nhẹ một vật đang ở ngay trên đích về phía đích. Nhờ vậy vật cuối chiếm 19–24% thời gian của một ván với người chơi giả lập, thay vì 34–41%; tác giả đặt đích là nhiều nhất 25%. Chi tiết ở `docs/system-design.md` mục 4.1.

| | Ring Toss | Water Hoops | Câu cá | Thả xu |
|---|---|---|---|---|
| Vật và đích | 10 vòng, 2 cọc | 8 bóng, 3 rổ có lưới ở ba độ cao | 6 cá, 3 lưỡi câu treo trên dây ở ba độ cao | 8 xu, 3 ống heo ở ba độ cao, đứng giữa hai vòi nước |
| Được tính khi | Vòng nằm phẳng và lọt xuống cọc | Bóng qua vành từ trên xuống và nằm trong lưới 0,5 giây | Miệng cá ở sát một lưỡi câu trống (cách dưới 0,35) trong 0,5 giây | Xu dựng đứng (nghiêng dưới 26°) và đầu dưới của nó ở sát khe trên nóc ống heo (cách dưới 0,3) trong 0,25 giây |
| Sau khi tính | Vòng ở yên trên cọc | Bóng ở yên trong lưới | Cá được kéo lên và treo yên dưới nắp bể, mỗi con một chỗ. Lưỡi câu trống trở lại khi cá của nó tới nơi | Xu rơi vào ống heo và nằm yên, chồng lên các xu vào trước |
| Kỹ năng chính | Canh lúc vòng nằm phẳng | Bơm nhẹ và đúng lúc; bơm mạnh thì bóng bay quá rổ | Bơm vừa đủ để miệng cá dừng ở lưỡi câu. Nước lặng thì cá tự dựng đầu lên; dòng nước lệch làm nó xoay | Thả cho xu rơi dựng đứng đúng nóc ống heo. Nước lặng thì xu tự dựng đứng; dòng nước lệch làm nó lật. Xu nằm ngang trượt khỏi mái dốc |
| Tránh bị kẹt | Mỗi cọc đủ chỗ cho cả 10 vòng | Mỗi rổ chứa 4 bóng, tổng 12 chỗ cho 8 bóng | Trong bể không có vật cản nào ngoài đáy: dây và lưỡi câu không chặn cá, cá đã câu không cản cá còn bơi. Một lưỡi câu nhận lần lượt mọi con cá | Ống heo là khối đặc và khe không phải lỗ thật, nên không xu nào kẹt trong khe. Xu đã vào không cản xu khác, và mỗi ống heo đủ chỗ cho cả 8 xu |
| Ván xong | Móc đủ 10 vòng | Vào đủ 8 bóng | Câu đủ 6 cá | Vào đủ 8 xu |
| Kết quả | Thời gian, chỉ hiện sau ván, và số lần bơm | Như Ring Toss | Như Ring Toss | Như Ring Toss |
| Huy chương ở chơi tự do: nhiều nhất bao nhiêu lần bơm | Vàng 100, bạc 130, đồng 200 | Vàng 45, bạc 60, đồng 95 | Vàng 55, bạc 75, đồng 115 | Vàng 50, bạc 70, đồng 100 |
| Luật cho thử thách và bể hằng ngày | Đúng màu, giới hạn lần bơm, giữ thăng bằng các cọc | Đúng màu, giới hạn lần bơm, vành hẹp | Đúng màu, giới hạn lần bơm | Đúng màu, giới hạn lần bơm, giữ thăng bằng các ống heo |

Các mốc huy chương là số khởi đầu từ người chơi giả lập (`docs/system-design.md` mục 4.10); tác giả chỉnh sau khi chơi. Ván vượt mốc đồng thì không có huy chương.

Có 32 thử thách, mỗi món 8, mở hết từ đầu và xếp từ dễ đến khó. Mỗi thử thách có một luật chính (vành hẹp đi kèm giới hạn lần bơm) và ba sao cộng dồn:

| Sao | Điều kiện |
|---|---|
| 1 | Xong ván, kể cả khi đã phá luật |
| 2 | Xong mà không phá luật |
| 3 | Không phá luật và số lần bơm không vượt mốc của thử thách |

Bể hằng ngày chấm sao theo đúng ba điều kiện này. Mốc bơm của nó là một công thức từ số vật và luật, nên giống nhau trên mọi máy và tính được khi không có mạng:

| Bể hằng ngày | Ring Toss | Water Hoops | Câu cá | Thả xu |
|---|---|---|---|---|
| Đúng màu | 4 vòng: 60; 6 vòng: 70 | 4 bóng: 30; 6 bóng: 40. Hai rổ bên có màu, rổ giữa nhận mọi bóng | 4 cá: 40; 6 cá: 50. Hai lưỡi câu bên có màu, lưỡi câu giữa nhận mọi cá | 4 xu: 40; 6 xu: 50. Hai ống heo bên có màu, ống heo giữa nhận mọi xu |
| Giới hạn lần bơm | 6–10 vòng: 70–90, giới hạn 115–150 | 5–8 bóng: 30–45, giới hạn 50–75 | 4–6 cá: 40–50, giới hạn 65–85 | 5–8 xu: 45–60, giới hạn 75–100 |
| Thăng bằng, lệch nhiều nhất 2 vật | 6–10 vòng: 70–90 | – | – | 6–8 xu: 50–60 |
| Vành hẹp | – | 4–6 bóng: 35–45, giới hạn 60–75 | – | – |

Các mốc là số khởi đầu từ người chơi giả lập (`docs/system-design.md` mục 4.3); tác giả chỉnh sau khi chơi, trước bản 1.0.

Về kệ giữa ván thì ván được lưu và không hiện quảng cáo.

## 6. Màn hình

| Màn | Nội dung |
|---|---|
| Kệ | Các món đứng trên kệ, chạm để chơi. Trên điện thoại kệ có hai tầng: Ring Toss và Water Hoops ở tầng trên, Câu cá và Thả xu ở tầng dưới; màn hình rộng hơn thì tầng trên có ba món, rồi cả bốn. Hai tầng cùng các thẻ bên dưới cao hơn màn hình của phần lớn điện thoại, nên kệ cuộn dọc: trên máy nhỏ, các nút của hai món tầng dưới và các thẻ nằm dưới màn hình lúc mở app. Mỗi món có nút "Hôm nay", nút bảng màu và nút Tank Lab. Món đã có huy chương thì mang huy chương cao nhất của nó ở góc vỏ máy. Thẻ "Thử thách" với tổng số sao và thẻ "Album sticker" với số sticker nằm dưới các món, có từ lần mở app đầu tiên. Nút bánh răng ở góc mở cài đặt, nút lịch ở góc bên kia mở kho bể đã qua. Là màn chính; không có menu riêng |
| Chơi | Món đồ chiếm cả màn hình, hai nút bơm, nút về kệ, nút đổ lại. Ở chơi tự do, thanh trên có huy chương còn giữ được và số lần bơm |
| Kết quả | Lớp phủ trên màn chơi: kết quả ván này, huy chương của ván ở chơi tự do, kỷ lục, nhãn "Kỷ lục mới"; chơi lại, về kệ, chia sẻ. Nút chia sẻ tạo một ảnh có tên app, món, thời gian và số lần bơm rồi mở bảng chia sẻ của máy. Kỷ lục không hiện ở chỗ nào khác; kệ chỉ hiện huy chương suy ra từ nó. Bể hằng ngày không có kỷ lục, vì mỗi ngày một bể khác; thay vào đó là ba sao như thử thách, chuỗi ngày và sticker vừa mở. Tank Lab cũng không có kỷ lục, và nút phụ về màn chỉnh. Bể đã qua cũng không có kỷ lục; thay vào đó là ba sao, và nút phụ về lịch. Thử thách cũng không có kỷ lục; thay vào đó là ba sao, mỗi sao một dòng điều kiện, và nút phụ về màn chọn. Không có nút "Bài tiếp", vì nó đặt quảng cáo ngay trước lúc bắt đầu ván |
| Vỏ máy, nền bể và trang trí | Một bảng với ba thẻ "Vỏ", "Nền" và "Trang trí", mở bằng nút bảng màu nhỏ dưới mỗi món trên kệ. Mỗi món chọn riêng |
| Bể hằng ngày | Không có màn riêng: nút "Hôm nay" dưới mỗi món trên kệ mở thẳng ván, và có dấu tích khi đã xong. Đầu ván có thẻ ghi luật và mốc 3 sao; thanh trên có số sao còn giữ được và số lần bơm, như thử thách. Chơi lại không giới hạn trong ngày |
| Bể đã qua | Mở bằng nút lịch trên kệ. Một lịch để chọn ngày, từ 01/01/2027 tới hôm qua, và một nút chơi cho mỗi món. Dưới số của mỗi ngày là tổng số sao của mọi món, kể cả hôm nay; trên nút của mỗi món là số sao của ngày đang chọn. Ai cũng xem được lịch; người chưa có Pro thấy nhãn "Pro" trên các nút và được dẫn tới trang Pro. Ván được ghi sao cho ngày của bể, nhưng không có kỷ lục và không tính vào chuỗi ngày, vì không có cách cứu chuỗi và Pro không mở sớm nền hay bộ trang trí nào; vẫn được tính vào số ván đã xong |
| Album sticker | Mở bằng thẻ "Album sticker" trên kệ. 24 sticker theo thứ tự cố định: bể hằng ngày thứ n xong đúng ngày mở sticker thứ n, không may rủi. Sticker chưa mở hiện bóng hình và số thứ tự của bể sẽ mở nó. Chỉ để xem: không đổi, không bán, không phải tiền trong game |
| Thử thách | Mở bằng thẻ "Thử thách" trên kệ. 32 ô xếp theo món; mỗi ô có số, biểu tượng và tên của luật, và số sao cao nhất đã đạt. Không khóa ô nào. Chạm ô là vào ván, chơi tiếp ván dở nếu có. Đầu ván có thẻ ghi luật và mốc 3 sao; thanh trên có số sao còn giữ được và số lần bơm |
| Tank Lab | Vào bằng nút ở góc mỗi món trên kệ, chỉ cho Pro; người chưa mua thấy nhãn "Pro" trên nút và được dẫn tới trang Pro. Mỗi món một bể: nước loãng, thường hoặc đặc; 3–10 vòng và 1–3 cọc, 3–8 bóng và 2–3 rổ (2 rổ thì nhiều nhất 4 bóng), 3–6 cá và 1–3 lưỡi câu, hoặc 3–8 xu và 1–3 ống heo. Vị trí đích có sẵn, không tự đặt. App nhớ bể đã chỉnh. Ván không có kỷ lục, vì bể thay đổi, nhưng được tính vào số ván đã xong |
| Cài đặt | Một trang: âm thanh, rung, giảm chuyển động; xem lại hướng dẫn; bỏ quảng cáo, khôi phục mua; công tắc số liệu sử dụng, mở lại form đồng ý, chính sách riêng tư. Không có chọn ngôn ngữ (theo hệ thống) và không có xóa dữ liệu |
| Pro | Một trang, một giá, nút khôi phục mua |

Màn hình dọc. Điều hướng một tầng: nút Back luôn về kệ. Năm ngoại lệ: hướng dẫn mở từ cài đặt thì Back về cài đặt; trang Pro thì Back về nơi đã mở nó (cài đặt, bảng chọn vỏ, kho bể đã qua hoặc kệ); ván thử thách thì Back về màn chọn thử thách; ván Tank Lab thì Back về màn chỉnh; ván trên bể đã qua thì Back về lịch.

## 7. Lộ trình

Mọi phase làm xong trước khi phát hành, nên điều kiện chuyển phase dựa trên thử nội bộ.

| Phase | Việc | Xong khi |
|---|---|---|
| **0. Kiểm chứng** | Prototype: bơm nước, 3 vòng, 1 rổ với 3 bóng, hình kệ | **Đã có prototype**, chạy trên emulator Android. Còn lại: xem bảng dưới |
| **1. MVP nội bộ** | Đủ 10 vòng và 8 bóng với 3 rổ; kệ và vỏ máy; hướng dẫn; âm thanh, rung; cài đặt; tự lưu; token giao diện; 6 ngôn ngữ; quảng cáo có giới hạn và form đồng ý; mua Pro và khôi phục; đo sự kiện; kỷ lục; chạy trên cả hai nền tảng | Chơi hết ván ở cả hai món, không lỗi chặn, trên ít nhất một iPhone và một máy Android thật |
| **2. Giữ chân** | Bể hằng ngày theo giờ máy người dùng, 12–20 thử thách, ảnh chia sẻ kết quả, nền bể và bộ trang trí mở theo mốc | Bể hằng ngày đúng ở nhiều múi giờ; mọi thử thách hoàn thành được. **Đạt (28/12/2026, #36)** |
| **3. Kiếm tiền** | Tank Lab, kho bể đã qua, thêm vỏ Pro, giá theo từng nước | Mua, khôi phục, hoàn tiền và form đồng ý chạy đúng trên cả hai store |
| **4. Mở rộng** | Món 3, Câu cá, và món 4, Thả xu: tác giả quyết định làm (#42 và #43, 30/12/2026). Thêm ngôn ngữ | Bản ứng viên phát hành ổn định |
| **5. Hấp dẫn và giữ chân** | Đề xuất ngày 01/01/2027, chưa duyệt (#79): làm vòng chơi đã tay hơn, thêm lý do quay lại, thêm cách lan đi, và đo chỗ người chơi bỏ | Tác giả đã quyết từng issue (làm, hoãn sau 1.0 hoặc `wontfix`), và các mục được chọn đã xong |
| **Phát hành 1.0** | Mục 9 | Cả hai store duyệt |
| **Sau phát hành** | Đo H3, H4, H5; áp dụng điểm dừng ở mục 8 | – |

Thứ tự làm Phase 1:

1. **Đã xong (24/12/2026).** Tác giả chơi thử trên Xiaomi 13T và quyết giữ 10 vòng, 8 bóng. Đủ 10 vòng, 8 bóng, 3 rổ. Làm trước vì rủi ro lớn nhất là chơi với đủ số vật có còn vui và mượt không.
2. **Đã xong mã (24/12/2026).** Token giao diện và file `.arb`. Bản dịch es, pt-BR, id, ja chờ người bản ngữ xem lại.
3. **Đã xong mã (24/12/2026).** Lưu dữ liệu và tự lưu ván. Đã thử tắt app giữa ván rồi mở lại trên iOS Simulator và emulator Android; máy thật chờ lần thử cuối Phase 1.
4. Cài đặt, âm thanh, rung. **Âm thanh và rung đã xong (24/12/2026)**, tác giả duyệt trên Xiaomi 13T; iPhone kiểm ở lần thử cuối phase. **Màn cài đặt đã xong mã (24/12/2026)** với âm thanh, rung, giảm chuyển động; mục xem lại hướng dẫn có từ #20; mục bỏ quảng cáo và khôi phục mua có từ #27; mục "Lựa chọn quyền riêng tư" có từ #26, chỉ hiện ở vùng cần đồng ý; công tắc số liệu sử dụng có từ #28; chính sách riêng tư do #46 thêm vào.
5. Lớp kết quả, hướng dẫn, vỏ máy. **Lớp kết quả và kỷ lục đã xong mã (24/12/2026)**, đã xem trên iOS Simulator. **Hoàn tác đổ lại đã xong mã (25/12/2026).** **Hướng dẫn đã xong mã (25/12/2026)**, tác giả duyệt trên Xiaomi 13T. **Vỏ máy đã xong mã (25/12/2026)**, đã xem trên iOS Simulator; nút mở trang Pro có từ #27, nút mượn vỏ có từ #26. Phase 1 có 4 vỏ, `grape` là vỏ Pro duy nhất. **Trợ năng đã xong mã (25/12/2026)**: ký hiệu trên vật, nhãn cho trình đọc màn hình, giảm chuyển động theo hệ thống. Tác giả duyệt ký hiệu trên Xiaomi 13T; chưa thử TalkBack, VoiceOver và Reduce Motion trên máy thật.
6. Quảng cáo, Pro, đo sự kiện. Đăng ký Apple Developer và Google Play Console khi bắt đầu bước này; trước đó dùng ID quảng cáo thử của AdMob. **Pro đã xong mã (25/12/2026)**: mua và khôi phục `pro_lifetime`, trang Pro, thẻ trên kệ từ phiên thứ ba, bộ đếm phiên. Luật có test với cửa hàng giả. Đã thử trên iOS Simulator với `Pro.storekit` (26/12/2026): mua, hủy, chờ duyệt, hoàn tiền, khôi phục đều đúng. Phần gọi plugin (`PhoneBilling`) chưa chạy với Google Play và chưa chạy với App Store thật; mua thật trên hai store chờ lần thử cuối phase (#29). **Quảng cáo đã xong mã (26/12/2026)**: form đồng ý UMP khi kệ hiện lần đầu, banner chỉ ở kệ, interstitial có giới hạn khi rời lớp kết quả, quảng cáo có thưởng để mượn vỏ Pro 24 giờ, mục mở lại form trong cài đặt. Luật có test với SDK giả. Đã thử bản debug với quảng cáo thử của Google trên iOS Simulator và emulator Android; quảng cáo thật, máy thật và tiếng sau quảng cáo chờ lần thử cuối phase (#29). **Đo sự kiện đã xong mã (26/12/2026)**: sáu sự kiện, chỉ gửi khi có đồng ý, công tắc số liệu sử dụng trong cài đặt. Luật có test với SDK giả; đã đọc log Firebase trên iOS Simulator và emulator Android. DebugView và máy thật chờ lần thử cuối phase (#29).

Thứ tự làm Phase 2:

1. **Đã xong mã (26/12/2026).** `TankConfig` thay `Toy` trong lõi vật lý, và lõi chuyển vào `lib/game/` (#30). Làm trước lần thử cuối của Phase 1 (#29) vì không đổi vật lý: bảy ván bơm ngẫu nhiên cho cùng mã băm trước và sau trên máy phát triển. Ván dở lưu từ bản trước bị bỏ một lần. Đã chạy bản debug trên iOS Simulator; chưa chạy trên máy thật.
2. **Đã xong mã (27/12/2026).** Ba rổ của bể Free của Water Hoops dời chỗ (#62), vì một bóng có thể kẹt giữa hai lưới và ván không xong được. Trên bể mới, người chơi giả lập xong cả 100 ván, với thời gian trung vị như bể cũ (177 giây). Làm trước bể hằng ngày (#31), vì bể Free phải qua cùng phần kiểm hợp lệ. Ván dở của bể cũ bị bỏ một lần. Tác giả chơi thử bể mới trên Xiaomi 13T và duyệt (27/12/2026); chưa thử trên iPhone.
3. **Đã xong mã (27/12/2026).** Bộ sinh bể hằng ngày và phần kiểm hợp lệ của bể (#31). Mỗi ngày mỗi món có một bể, giống nhau trên mọi máy, đổi lúc nửa đêm theo giờ máy người dùng. Người chơi giả lập xong bể của cả 10 năm đầu (2027–2036) ở cả hai món. Lần chạy đầu tìm ra hai kiểu bể Ring Toss làm kẹt vòng (hai cọc ngang tầm cách nhau dưới 2,2; cọc ở x 1,7 hoặc 4,3), và phần kiểm hợp lệ đã chặn cả hai. Chưa có người thật chơi các bể này.
4. **Đã xong mã (27/12/2026).** Lối vào bể hằng ngày từ kệ, dấu tích, chuỗi ngày và sự kiện `daily_done` (#32). Ván dở lưu từ bản trước bị bỏ một lần. Đã chạy bản debug trên iOS Simulator: mở bể hôm nay, app mở lại đúng ván, lớp kết quả và kệ hiện chuỗi ngày. Tác giả báo trên máy thật bể đổi đúng lúc nửa đêm ở ít nhất 3 múi giờ (#36, 28/12/2026).
5. **Đã xong mã (27/12/2026).** Luật của bể cho thử thách (#33), chỉ trong lõi `lib/game/`: đích có màu, giới hạn số lần bơm, thăng bằng hai cọc, vành hẹp. Ba luật đầu chỉ chấm: phá luật thì `TankSim.broken` bật, ván vẫn chơi tới xong. Bể không luật giữ nguyên: bảy ván bơm ngẫu nhiên và mười năm bể hằng ngày cho cùng mã băm, và ván dở không bị bỏ. Đích có màu được vẽ bằng màu của vật kèm huy hiệu ký hiệu. Tác giả chơi thử một bể 4 vòng 2 màu trên Xiaomi 13T và quyết định giữ đúng màu là luật chỉ chấm, vì lái được vòng vào đúng cọc. Vành hẹp có nửa vành 0,46 (miệng 0,80). Số đo cho thấy rổ hẹp ở giữa bể (x 2,8–3,2) làm kẹt bóng thứ tư, nên bể vành hẹp không được đặt rổ ở đó; với luật này người chơi giả lập xong cả 6400 ván. Giới hạn bơm, thăng bằng và vành hẹp đã được chơi qua 16 thử thách ở #36.
6. **Đã xong mã (27/12/2026).** Danh sách 16 thử thách và luật tính sao (#34), chỉ trong lõi `lib/game/`. Người chơi giả lập xong mọi thử thách, và mỗi thử thách có một chuỗi bơm mẫu đạt 3 sao mà test phát lại. Các mốc bơm là số khởi đầu từ mô phỏng; tác giả chỉnh sau khi chơi. Tác giả báo cả 16 bài hoàn thành được trên máy thật (#36, 28/12/2026).
7. **Đã xong (28/12/2026).** Màn thử thách (#67): thẻ trên kệ, màn chọn, thẻ luật, sao và số lần bơm trên thanh, lớp kết quả ba sao, lưu sao và ván dở của từng thử thách. Rời lớp kết quả về màn chọn cũng có thể có interstitial, theo cùng luật tần suất. Dòng số đo H1/H6 chuyển từ kệ xuống cuối trang cài đặt. Đã xem bản debug trên iOS Simulator bằng tiếng Việt. Tác giả báo cả 16 bài hoàn thành được trên máy thật (#36).
8. **Đã xong (27/12/2026).** Ảnh chia sẻ kết quả (#35): nút trên lớp kết quả ở cả ba chế độ, ảnh dọc 1080 × 1920, sự kiện `share`. Đã thử bản debug trên iOS Simulator (cả "Lưu hình ảnh") và emulator Android. Tác giả duyệt ảnh mẫu của cả ba chế độ và chia sẻ được ảnh từ bản release trên Xiaomi 13T. Trên iPhone thật, tác giả chia sẻ được ảnh và "Lưu hình ảnh" lưu được vào Photos (#36, 28/12/2026).
9. **Đã xong (28/12/2026).** Tác giả đã duyệt ba ảnh nền và báo H6 đạt với bản release trên Xiaomi 13T. Nền bể (#56): bốn nền, ba nền mở theo mốc, chọn riêng từng món trong bảng chọn vỏ. Cách mở khóa theo mốc (`lib/app/milestones.dart`) dùng chung với vỏ `mint` và bộ trang trí (#57). Đã xem bản debug trên iOS Simulator bằng tiếng Việt. iPhone thật chưa đo.
10. **Đã xong (28/12/2026).** Tác giả đã duyệt cả ba bộ và báo H6 đạt với bản release trên Xiaomi 13T. Bộ trang trí cho vỏ, nút bơm, vật và đích (#57): bốn bộ, ba bộ mở theo mốc, chọn riêng từng món ở thẻ thứ ba của bảng chọn, ghép được với mọi vỏ. Vẽ bằng mã, không thêm ảnh. Vật lý không đổi: mã băm của bảy ván bơm ngẫu nhiên giữ nguyên. Đã xem bản debug trên iOS Simulator. iPhone thật chưa đo.

Thứ tự làm Phase 3:

1. **Đã xong mã (30/12/2026).** Tank Lab (#37): nút trên mỗi món ở kệ, màn chỉnh nước, số vật, số cọc hoặc rổ, một dòng quyền lợi trên trang Pro. Người chơi giả lập xong cả 96 bể, 20 ván mỗi bể. Bể cũ không đổi: mã băm của bảy ván bơm ngẫu nhiên giữ nguyên. Đã xem bản debug trên iOS Simulator bằng tiếng Việt. Chờ tác giả: cảm giác của nước loãng và nước đặc trên máy thật (hai số ở đầu `lib/game/tank_config.dart`).
2. **Đã xong mã (30/12/2026).** Kho bể hằng ngày đã qua (#38): nút lịch trên kệ, màn lịch cho cả hai món, một dòng quyền lợi trên trang Pro. Dùng lại bộ sinh bể hằng ngày, không lưu thêm gì ngoài ván dở. Đã xem bản debug trên iOS Simulator bằng tiếng Việt với cửa hàng giả. Chưa thử trên máy thật.
3. **Đã xong mã (30/12/2026).** Thêm hai vỏ Pro, `lime` và `tangerine` (#39), đủ 3 vỏ Pro. Bảng chọn vỏ cuộn ngang. Tác giả đã duyệt màu (30/12/2026).

Thứ tự làm Phase 4:

1. **Đã xong mã (30/12/2026).** Món 3, Câu cá (#42), lúc đó mới có chơi tự do: 6 cá và 3 lưỡi câu, món thứ ba trên kệ, kỷ lục, tự lưu ván dở, vỏ, nền, trang trí và ảnh chia sẻ. Người chơi giả lập xong cả 100 ván trên bể tự do (trung vị 317 giây, lâu nhất 907), và cả 600 ván trên 200 bể có ba lưỡi câu đặt ngẫu nhiên. Vật lý của hai món cũ không đổi: mã băm của bảy ván bơm ngẫu nhiên và của mười năm bể hằng ngày giữ nguyên. Bể hằng ngày, thử thách, Tank Lab và bể đã qua của món này có từ #86. Kệ có thêm tầng thứ hai cho món này (tác giả quyết định, 30/12/2026), nên trên máy nhỏ nút bảng màu của Câu cá, thẻ "Thử thách" và thẻ Pro nằm dưới màn hình và kệ phải cuộn dọc mới tới. Đã xem bản debug trên iOS Simulator bằng tiếng Anh: kệ hai tầng, cuộn tới hai thẻ, bảng chọn vỏ của Câu cá, và một ván câu được một con cá. Cá và lưỡi câu đổi sang ảnh, tác giả đã duyệt (30/12/2026). Bóng và rổ của Water Hoops cũng đổi sang ảnh, tác giả đã duyệt (30/12/2026). Vòng và cọc của Ring Toss cũng đổi sang ảnh, tác giả đã duyệt (30/12/2026). Chờ tác giả: cảm giác của con cá và kệ hai tầng trên máy thật.
2. **Đã xong mã (30/12/2026).** Món 4, Thả xu (#43), lúc đó mới có chơi tự do: 8 xu và 3 ống heo, món thứ tư trên kệ (cạnh Câu cá ở tầng dưới), kỷ lục, tự lưu ván dở, vỏ, nền, trang trí và ảnh chia sẻ. Người chơi giả lập xong cả 400 ván trên bể tự do (trung vị 261 giây, lâu nhất 767), và cả 100 ván trên mỗi cách trong năm cách đặt ống heo khác. Vật lý của ba món cũ không đổi: mã băm của chín ván bơm ngẫu nhiên và của mười năm bể hằng ngày giữ nguyên. Bể hằng ngày, thử thách, Tank Lab và bể đã qua của món này có từ #86. Đã xem bản debug trên iOS Simulator bằng tiếng Anh: kệ bốn món và một ván có một xu vào ống heo. Ống heo và xu đổi sang ảnh, tác giả đã duyệt (30/12/2026). Chờ tác giả: cảm giác của đồng xu và kệ bốn món trên máy thật.
3. **Đã xong mã (30/12/2026).** Thêm tiếng Pháp, Đức và Hàn (#44). Bố cục không tràn ở 360 dp, tới cỡ chữ 2,0 ở các màn có test cỡ đó. Chưa xem trên máy; bản dịch chưa có người bản ngữ xem lại.

Phase 5, đề xuất (01/01/2027). #80 đã xong (01/01/2027): tác giả duyệt trên Xiaomi 13T và báo H6 đạt với bản release, không kèm con số. #81 đã xong (01/01/2027): tác giả duyệt trên máy thật, H6 chưa đo lại với quầng sáng. #82 đã xong (01/01/2027): tác giả chọn giúp hai vật cuối và giữ số vật, không làm chế độ "Nhanh", rồi duyệt trên máy thật; H6 chưa đo lại. #83 đã xong mã (01/01/2027): huy chương theo số lần bơm ở chơi tự do, không lưu thêm dữ liệu; đã xem bằng ảnh vẽ trên máy Mac, chờ tác giả chơi và chỉnh các mốc. #84 đã xong mã (02/01/2027): bể hằng ngày có luật và ba sao, lịch hiện sao của từng ngày; người chơi giả lập xong bể của cả mười năm và tìm được đường đạt ba sao trên mọi bể; chờ tác giả chơi và chỉnh các mốc. #85 đã xong mã (02/01/2027): năm mốc xa hơn (50, 100, 250 ván; chuỗi 20, 30 ngày) với một vỏ, hai nền và hai bộ trang trí mới, và album 24 sticker; tác giả chọn để mốc sao mới cho #87 và đã duyệt mọi hình từ ảnh xem trước (02/01/2027); chưa xem trên máy thật. #86 đã xong mã (02/01/2027): Câu cá và Thả xu có bể hằng ngày, 8 thử thách mỗi món, Tank Lab và bể đã qua, chỉ dùng các luật đã có; người chơi giả lập xong bể của cả mười năm, mọi thử thách và mọi bể Tank Lab mới, và tìm được đường đạt ba sao trên mọi bể hằng ngày; bể hằng ngày của hai món đầu và vật lý không đổi; chờ tác giả chơi và chỉnh các mốc. Chưa mục nào khác được duyệt hay bắt đầu. Theo quyết định 1, mục nào tác giả nhận vào trước 1.0 thì bản 1.0 chờ mục đó.

Lý do, từ mã và từ người chơi giả lập bấm bơm ngẫu nhiên (30 ván mỗi món trên bể tự do, trung vị giây mà vật thứ n vào đích, trước #82; người thật chưa đo):

| Món | Giây vào đích của từng vật | Vật cuối chiếm |
|---|---|---|
| Ring Toss | 21, 33, 62, 82, 110, 130, 168, 198, 269, 361 | 25% ván |
| Water Hoops | 16, 23, 29, 35, 41, 66, 106, 185 | 43% ván |
| Câu cá | 25, 45, 88, 137, 197, 257 | 23% ván |
| Thả xu | 21, 31, 47, 57, 104, 135, 179, 271 | 34% ván |

- Ván kết thúc ở đoạn chậm nhất.
- Một vật vào đích chỉ có một tiếng và một nhịp rung; trên màn hình không có gì xảy ra (trước #80).
- Mốc cao nhất là 25 ván, 32 sao và chuỗi 10 ngày; sau đó không còn gì để mở (trước #85).
- Bể hằng ngày chỉ khác vị trí đích và số vật, và phần thưởng là một dấu tích (trước #84).
- Không có số đo nào về chỗ người chơi bỏ ván.

Các issue, xếp theo thứ tự đề nghị làm:

| Nhóm | Issue | Việc | Đụng quyết định đã chốt |
|---|---|---|---|
| Vòng chơi | #80 | Hiệu ứng khi một vật vào đích và khi xong ván | – |
| | #81 | Phản hồi khi một vật suýt vào đích | – |
| | #82 | Rút ngắn đoạn cuối của ván: giúp hai vật cuối tới đích và được tính | – (vẫn giữ 10 vòng và 8 bóng) |
| | #83 | Huy chương theo số lần bơm ở chơi tự do | – |
| Quay lại | #84 | Bể hằng ngày có luật và ba sao | – |
| | #85 | Mốc dài hơn và bộ sưu tập | – |
| | #86 | Câu cá và Thả xu: bể hằng ngày, thử thách, Tank Lab và bể đã qua | – |
| | #87 | Luật mới cho bể và thêm thử thách, tổng khoảng 48 | – |
| | #88 | Cứu chuỗi ngày | Mục 4.2: không có cách cứu chuỗi |
| | #89 | Thông báo nhắc bể hôm nay | Mục 4.2: không nhắc nhở |
| Lan đi | #90 | Chia sẻ kết quả bể hằng ngày bằng một dòng chữ | – |
| | #91 | Thách bạn bằng một đường link | – |
| | #92 | Đoạn phim ngắn của khoảnh khắc vào đích (tìm hiểu trước) | – |
| | #93 | Xin đánh giá trong app | Mục 4.3: không dùng popup chặn màn hình (cần xác nhận) |
| | #94 | Bảng xếp hạng cho bể hằng ngày qua Game Center và Play Games | Mục 4.4: không làm bảng xếp hạng |
| | #95 | Chạy quảng cáo nhỏ ở một hoặc hai nước để đo D1 và D7 | Quyết định 1; mục 8: không mua người dùng |
| Đo | #96 | Đo chỗ người chơi bỏ ván và trải nghiệm đầu tiên | – |
| | #97 | Cho 5–8 người chơi thử và ghi lại | H1 đã bỏ qua (#9) |

Máy thật: Xiaomi 13T (thử hằng ngày) và iPhone 14 Pro Max (không có sẵn thường xuyên). iPhone được thử hai lần; giữa hai lần dùng iOS Simulator:

- Sau bước 1: cảm giác nước và H6.
- Cuối Phase 1: chơi hết ván, rung, âm thanh, mua và khôi phục Pro.

Việc còn lại của Phase 0:

| Việc | Trạng thái |
|---|---|
| Build và chạy trên iOS | Đã chạy bản debug trên iOS Simulator (24/12/2026). Trên iPhone thật đã thử chia sẻ ảnh kết quả (#36, 28/12/2026). Tác giả báo bản release cài và mở được trên iPhone 14 Pro Max, chơi hết một ván Ring Toss và một ván Water Hoops không crash (#7, 30/12/2026) |
| H6: đo độ mượt trên máy thật | Xiaomi 13T đạt (24/12/2026): 100% của 27.655 khung hình trong 16,7 ms, chậm nhất 21 ms. Chưa đo trên iPhone 14 Pro Max. Tác giả quyết định bỏ qua lần đo này (#8, 30/12/2026) |
| H1: người chơi thử | Bỏ qua, không có kết quả (#9, 30/12/2026); tác giả tự đánh giá cảm giác nước |
| H2: video so sánh hai cách giới thiệu | Bỏ qua, không có kết quả (#10, 30/12/2026) |

## 8. Giả thuyết và điểm dừng

| Mã | Giả thuyết | Cách thử | Ngưỡng | Trạng thái |
|---|---|---|---|---|
| H1 | Cảm giác bơm khiến người ta muốn chơi lại | Tác giả và người quen chơi prototype | 60% tự chơi thêm | Bỏ qua, không có kết quả (tác giả quyết định, #9, 30/12/2026) |
| H2 | "Kệ đồ chơi nước" hút hơn "game vòng nước" | 5 video cho mỗi cách giới thiệu | Thời gian xem của nhóm kệ cao hơn 20% | Bỏ qua, không có kết quả (tác giả quyết định, #10, 30/12/2026) |
| H3 | Người dùng chơi cả món thứ hai | Đo sau phát hành | 40% trong 3 phiên đầu | – |
| H4 | Người dùng chịu trả 3,99 USD | Đo sau phát hành | 0,5% lượt cài | – |
| H5 | Bể hằng ngày tăng D7 | Đo sau phát hành | D7 cao hơn 1 điểm phần trăm | – |
| H6 | Flutter đủ mượt | Bản release, 5 phút. Phase 1: Xiaomi 13T và iPhone 14 Pro Max. Trước phát hành: máy Android giá rẻ của người thử kín | 95% khung hình trong 16,7 ms, kể cả trên màn hình trên 60 Hz | Đạt một phần: Xiaomi 13T đạt; iPhone 14 Pro Max không đo (tác giả bỏ qua, #8, 30/12/2026); máy Android giá rẻ chưa đo |

- Nếu H2 không đạt: vẫn làm app, giới thiệu là game vòng nước, giữ 2 món, bỏ món 3 và 4.
- H2 bị bỏ qua nên không đạt cũng không trượt. Tác giả quyết định vẫn làm món 3, Câu cá, trước bản 1.0 (#42, 30/12/2026): miễn phí như hai món đầu. Tác giả cũng quyết định làm món 4, Thả xu, trước bản 1.0 (#43, 30/12/2026), cũng miễn phí.
- Nếu H6 không đạt: giảm hiệu ứng trước, rồi mới xét Unity.

Kỳ vọng doanh thu là ước tính, chưa kiểm chứng: 0,02–0,14 USD mỗi lượt cài. App vòng nước trên một năm tuổi có trung vị khoảng 1.500 lượt cài mỗi năm, tương đương 26–212 USD. Vì vậy không mua người dùng; lượt cài đến từ tìm kiếm trên store, video ngắn và trang store đã dịch.

Điểm dừng 90 ngày sau phát hành, tính cả hai store:

| Kết quả | Hành động |
|---|---|
| Dưới 1.000 lượt cài | Ngừng thêm nội dung, chỉ sửa lỗi và cập nhật bắt buộc |
| 1.000–10.000, D1 từ 25% | Tiếp tục; tập trung vào trang store và video |
| 1.000–10.000, D1 dưới 25% | Sửa trải nghiệm đầu tiên trước khi thêm nội dung |
| Trên 10.000 | Đầu tư thêm món và thử giá |

## 9. Điều kiện phát hành

- Android: tài khoản Play cá nhân mới nên phải thử nghiệm kín với ít nhất 12 người trong 14 ngày liên tục. Tác giả thuê người thử; nên tuyển 15–20 người, và họ cần chơi thật, gửi nhận xét. Target API 36.
- iOS: tài khoản Apple Developer (99 USD mỗi năm), đăng ký Small Business Program để phí cửa hàng còn 15%, thử qua TestFlight.
- Trang chính sách riêng tư ở `https://pocketwatertoys.xocami.com/privacy/` (đã dựng trong `website/`, chưa đưa lên mạng) và file `app-ads.txt`.
- Khai Data safety (Play) và App Privacy (Apple) đúng với AdMob và Firebase Analytics.
- Khai nhóm tuổi 13–15, 16–17 và 18+. Hình ảnh trong app và trên store không nhắm tới trẻ nhỏ.
- Đã xong (30/12/2026): tra nhãn hiệu cho tên app (mục 10) và tạo app trên App Store Connect để giữ tên (Apple ID 6853943426, SKU `pocketwatertoys`, ngôn ngữ chính English (U.S.)).
- Bản dịch es, pt-BR, id, ja, fr, de, ko được người bản ngữ xem lại; tác giả duyệt vi và en.
- Trang store: tiêu đề, mô tả và chữ trong ảnh cho cả 9 ngôn ngữ.

Chính sách riêng tư và điều khoản ở `docs/legal/`, tác giả đã duyệt câu chữ (25/12/2026); còn các điểm cần hỏi luật sư. Tài liệu cần viết khi tới bước này, chưa cần bây giờ: nội dung trang store, bảng khai dữ liệu.

## 10. Đối thủ trực tiếp

Dữ liệu ngày 24/12/2026, theo mô tả trên store, chưa chơi thử. Cả 4 app đều ra từ tháng 9/2026 và gần như chưa có người dùng.

| App | Store | Nội dung | Kiếm tiền |
|---|---|---|---|
| Retro Pocket Toys | App Store | 4 món nước, có vòng và bóng rổ; giữ nút để tăng lực | Không quảng cáo; mở hết 2,99 USD |
| Pocket Toys: Retro Tilt Games | Cả hai | Kệ 9 món, 2 món nước | Không quảng cáo; mở hết 2,99 USD |
| Aqualo: Pocket Water Games | Google Play | 3 món nước, có bóng rổ | Miễn phí, không quảng cáo |
| AquaRing: Pocket Arcade | Google Play | Vòng nước và mê cung bi | Không thấy quảng cáo hay IAP |

Ngách vòng nước đơn lẻ rất đông: 33 app trên Google Play, 26 app ra trong năm 2026.

Tên Pocket Water Toys chưa bị trùng chính xác trên các store đã tra, nhưng có nhiều tên gần giống (PocketWater, Pocket Toys, Retro Pocket Toys, Pocket Water Rings, Pocket Water Zen). Phương án thêm một từ riêng ở trước tên đã được cân nhắc; tác giả giữ tên Pocket Water Toys (30/12/2026).

Tra nhãn hiệu ngày 30/12/2026, chỉ tra phần chữ, không phải ý kiến pháp lý:

- USPTO, nhãn còn sống, nhóm 9, 28, 41, câu `CM:("pocket water" OR "pocket toys" OR "water toys") AND LD:true AND IC:(009 OR 028 OR 041)`: 3 kết quả (WATER TOYS cho thiết bị sân chơi, BLUE WATER TOYS cho ván chèo, WILD DOGS WATER TOYS cho đồ chơi chó), không nhãn nào chứa "Pocket".
- TMview, "pocket water", mọi nhóm: 27 kết quả. Ở nhóm 9, 28, 41 chỉ có ＷＡＴＥＲ ＰＯＣＫＥＴ (Nhật, nhóm 9, còn hiệu lực, chủ đơn 丸隆株式会社, chưa xem danh mục hàng hóa), POCKETWATER FLY FISHING và POCKETWATERS (Mỹ, đã hết hiệu lực).
- TMview, "pocket toy", nhóm 9, 28, 41: 25 kết quả, gần nhất là POCKET PLAY TOYS (EU và Anh, Smyths Toys, có nhóm 28), POCKETOY (Trung Quốc, nhóm 28 và 41) và TOYPOCKET (Mỹ nhóm 28; đơn ở Anh).

## 11. Rủi ro chính

| Rủi ro | Cách giảm |
|---|---|
| Không ai tìm thấy app | Dẫn bằng Ring Toss trên store; video ngắn; dịch trang store |
| Làm xong mọi phase mới biết thị trường phản ứng | Video H2 đã bỏ qua (#10) nên không còn tín hiệu sớm này; không thêm phạm vi ngoài tài liệu này |
| Cảm giác nước không đủ đã tay | Chỉnh hằng số ở đầu `lib/game/tank_sim.dart` trên máy thật trước khi làm nội dung |
| Flutter không đủ mượt | Đo H6 sớm nhất có thể |
| Đối thủ rẻ hơn và không quảng cáo | Bản miễn phí chơi không giới hạn; Pro có nhiều nội dung hơn |
| Vi phạm chính sách quảng cáo hoặc khai dữ liệu sai | Theo đúng `system-design.md` mục 6 |
