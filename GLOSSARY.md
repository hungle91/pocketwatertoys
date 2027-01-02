# Pocket Water Toys

Kệ đồ chơi nước cầm tay: người chơi bơm nước để đẩy vật vào đích.

## Language

### Món và bể

**Toy** (món):
Một món đồ chơi nước trên kệ, có cách chơi riêng. Hiện có Ring Toss, Water Hoops, Câu cá (Go Fishing) và Thả xu (Coin Drop). Câu cá và Thả xu mới có Mode Free.
_Avoid_: game, trò chơi, chế độ

**Tank** (bể):
Bố cục để chơi: các Target và các Piece của một Toy.
_Avoid_: màn, level

**Piece** (vật):
Thứ trôi trong nước và phải đưa vào đích: vòng, bóng, cá hoặc xu.
_Avoid_: item, object

**Target** (đích):
Nơi nhận Piece: cọc, rổ, lưỡi câu hoặc ống heo. Lưỡi câu là `Lure` trong mã, không phải `Hook`, để không lẫn với `Hoop`. Ống heo là `Bank`; khe của nó ở đỉnh mái.
_Avoid_: goal

### Chơi

**Round** (ván):
Một lần chơi trên một Tank, từ lúc bắt đầu đến khi xong hoặc bị đổ lại. Đổ lại là bỏ Round cũ và mở Round mới; hoàn tác thì chơi tiếp Round cũ.
_Avoid_: game, lượt

**Mode** (chế độ):
Nguồn của Tank trong một Round: Free, Daily, Challenge, Lab hoặc Archive.
_Avoid_: loại chơi

**Rule** (luật):
Ràng buộc thêm trên một Tank: đúng màu, giới hạn số Press, giữ thăng bằng các cọc, hoặc vành hẹp. Challenge và Tank Daily có một Rule chính và một mốc số Press (`RuledTank` trong mã); Tank Free và Tank Lab không có Rule. Rule chỉ chấm Round, không chặn người chơi. Riêng vành hẹp đổi chính Tank (vành của mọi rổ nhỏ lại) và không phá được.
_Avoid_: mode, biến thể

**Suýt vào** (near miss):
Một Piece rời Target sau khi đã ở đúng chỗ ít nhất nửa thời gian phải giữ để được tính. Target dành cho màu khác thì không có Suýt vào. Không đổi kết quả của Round.
_Avoid_: trượt, hụt, miss

**Đoạn cuối** (ending):
Phần của Round từ khi chỉ còn 2 Piece chưa được tính. Từ đó Piece dễ tới Target hoặc dễ được tính hơn, ở mọi Mode.
_Avoid_: màn cuối, endgame

**Phá luật** (break a rule):
Làm điều một Rule không cho: đưa Piece vào Target khác màu, bơm quá số Press cho phép, để các cọc lệch quá mức. Round đã phá luật vẫn chơi tiếp và vẫn xong được, nhưng không trở lại thành Round giữ luật.
_Avoid_: thua, thất bại, game over

**Challenge** (thử thách):
Một Tank cố định có một Rule chính và một mốc số Press (`goal` trong mã), chơi để lấy Star. Rule chính là vành hẹp thì Tank có thêm giới hạn số Press, vì vành hẹp không phá được. Mỗi Toy có một danh sách Challenge, gọi bằng số. Mọi Challenge mở từ đầu.
_Avoid_: màn, level, nhiệm vụ

**Star** (sao):
Kết quả của một Round trên một Challenge hoặc một Tank Daily (cả trong Archive), từ 1 đến 3: xong Round; không phá Rule; không phá Rule và số Press không vượt mốc. App giữ số Star cao nhất của từng Challenge và của Tank từng ngày, nên chơi lại không làm mất Star. Milestone chỉ đếm Star của Challenge. Giữa Round, đây là số Star mà Round đó còn đạt được.
_Avoid_: điểm, huy chương

**Medal** (huy chương):
Kết quả của một Round Free có số Press không vượt một trong ba mốc của Toy: vàng, bạc hoặc đồng. Vượt mốc đồng thì không có Medal. Medal cao nhất của một Toy suy ra từ Record số Press của nó. Giữa Round, đây là Medal tốt nhất mà Round đó còn đạt được.
_Avoid_: cúp, sao

**Tank Lab**:
Nơi người có Pro tự chỉnh một Tank cho từng Toy: độ đặc của nước, số Piece và số Target. Round trên Tank đó có Mode là Lab. Tên riêng, không dịch.
_Avoid_: trình tạo màn, level editor, sandbox

**Archive** (bể đã qua):
Tank Daily của những ngày trước hôm nay, dành cho người có Pro. Round trên Tank đó có Mode là Archive, được ghi Star cho ngày của Tank, và không tính vào Streak.
_Avoid_: lịch sử, chơi bù

**Pump** (bơm):
Một trong hai nút bơm, trái hoặc phải.

**Press** (lần bơm):
Một lần giữ một Pump rồi nhả. "Số lần bơm" là số Press trong một Round.
_Avoid_: pump (khi nói về số lần)

**Record** (kỷ lục):
Kết quả tốt nhất của một Toy trong một Mode. Daily không có Record, vì mỗi ngày một Tank khác; app giữ số Star cao nhất của từng ngày. Challenge cũng không có: app giữ số Star cao nhất thay cho Record. Lab cũng không có, vì người chơi đổi được Tank. Archive không có, như Daily. Thời gian tốt nhất và số Press tốt nhất là hai Record riêng, có thể đến từ hai Round khác nhau.
_Avoid_: high score, điểm cao

**Streak** (chuỗi ngày):
Số ngày liền nhau mà người chơi xong Tank Daily của ít nhất một Toy khi đó còn là Tank của hôm nay (qua nửa đêm giữa Round vẫn tính cho ngày của Tank). Chung cho cả app. Hôm nay chưa chơi thì Streak tính tới hôm qua vẫn còn.
_Avoid_: combo, chuỗi thắng

**Tutorial** (hướng dẫn):
Phần tập bơm với 3 Piece trên Ring Toss ở lần mở app đầu tiên, mở lại được từ cài đặt. Xong khi Piece đầu tiên vào Target. Không phải là một Round.
_Avoid_: onboarding, màn giới thiệu

### Người dùng

**Session** (phiên):
Một lần mở app, hoặc một lần quay lại sau khi app ở nền ít nhất 30 phút.
_Avoid_: visit, lượt mở

**Pro**:
Quyền mua một lần, thuộc về tài khoản cửa hàng (Apple hoặc Google) đã mua nó, không thuộc về máy hay bản cài. Cửa hàng thu hồi quyền thì app tắt Pro.
_Avoid_: premium, bản đầy đủ, VIP

### Giao diện

**Backdrop** (nền bể):
Hình phía sau nước của một Toy. Người chơi chọn riêng cho từng Toy; Backdrop đã mở dùng được cho mọi Toy. Không đổi Tank, Rule hay Record. Mặc định là cảnh biển, tên `water`.
_Avoid_: background, hình nền, phông

**Decor** (bộ trang trí):
Hoa văn trên vỏ, nút bơm và Piece, cùng một hình trên Target của một Toy, mở và chọn cả bộ. Người chơi chọn riêng cho từng Toy; Decor đã mở dùng được cho mọi Toy và ghép được với mọi Skin. Không đổi Tank, Rule hay Record. Mặc định là bộ nguyên bản, giữ hoa văn riêng của Skin.
_Avoid_: hoa văn (chỉ là một phần của bộ), pattern, theme, phụ kiện

**Milestone** (mốc mở khóa):
Điều kiện mở một Backdrop, một Decor hoặc một Skin mãi mãi: số Round đã xong, tổng Star của các Challenge, hoặc Streak dài nhất từng đạt. Khác với mốc số Press để có 3 Star.
_Avoid_: thành tựu, achievement, cấp độ

**Sticker**:
Một hình trong album, nhận được khi xong Tank Daily đúng ngày của nó. Tank thứ n mở Sticker thứ n, tính chung mọi Toy, theo thứ tự cố định. Không lưu riêng, suy ra từ các ngày đã xong. Archive không cho Sticker, và Sticker không mua được.
_Avoid_: huy hiệu, thẻ bài, phần thưởng ngẫu nhiên, coin

**Skin** (vỏ máy):
Bộ màu vỏ và nút của một món, cùng hoa văn riêng của vỏ. Skin nào cũng dùng được cho Toy nào.
_Avoid_: theme, case color

**Loan** (lượt mượn):
Quyền dùng một Skin Pro trong 24 giờ, cho mọi Toy. Mỗi lúc chỉ có một Loan. Hết hạn thì Toy trở lại Skin trước đó.
_Avoid_: rental, trial
