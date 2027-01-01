# Jujutsu Kaisen 2D

Game hành động pixel 2D. Hoàn thành bài tập ở Cao chuyên Tokyo rồi nói chuyện với Gojo để đi Roppongi, trại cải tạo Eishu và đường núi. Người chơi tự chiến đấu. Đồng đội xuất hiện trong lời kể.

[Tra cứu 31 khu, nhân vật và các thư mục dùng chung](docs/architecture.md#folders) · [Quy chuẩn và kiểm thử](QUY-CHUAN-CODING.md#tests)

[Bàn giao MVP](docs/BAN-GIAO.md) · [Kế hoạch sau MVP](docs/KE-HOACH.md)

## Storyboard

[Thiết kế nhân vật và bộ kỹ năng Megumi](docs/storyboard/character-classes.md)

[Mở sơ đồ tương tác](docs/storyboard/JJK-Storyboard.html) · [Đọc bản PDF](docs/storyboard/JJK-Storyboard.pdf) · [Tra dữ liệu thiết kế](docs/storyboard/JJK-Storyboard.json) · [Bảng âm thanh](docs/storyboard/JJK-Audio.csv)

Trang 1–2 là sơ đồ hai mùa, trang 3–5 là khu an toàn và NPC, trang 6–24 là các phân cảnh S01–S19. Trang 25–30 dành cho bản đồ, âm thanh, kiểm thử và nguồn ảnh. Bản HTML có phần [nghe thử](docs/storyboard/JJK-Storyboard.html#music).

Các mục đề xuất mô tả hướng phát triển. Khi đối chiếu tính năng đã chạy được, xem mã nguồn và hướng dẫn bên dưới. Thư mục `docs/storyboard` có `.gdignore` để Godot bỏ qua tài liệu khi nhập tài nguyên.

## Chạy game

Mở `project.godot` bằng Godot 4.5.1 và nhấn **F5**, hoặc chạy `./play.ps1` trên Windows. Bản debug vào thẳng sân trường với **Test Yuji**. Nhấn **F10** để mở bảng kiểm thử.

Dùng `./play.ps1 -Login` hoặc **Cài đặt → Lưu và đăng xuất** để mở màn đăng nhập. Bản release bắt đầu ở màn này. Nếu cài Godot ở vị trí khác, truyền `-GodotPath <đường-dẫn-tới-Godot.exe>` cho PowerShell.

1. Chọn **Đăng ký** để tạo tài khoản trên máy. Dùng mật khẩu riêng cho bản thử, dài tối thiểu 8 ký tự.
2. Đăng nhập rồi chọn một ô trống. Chọn **Võ đấu sư**, **Triệu hồi sư** hoặc **Thuật sư**, nhập tên riêng từ 2 đến 16 ký tự và bấm **Tạo và vào game**.
3. Mỗi tài khoản có tối đa bốn nhân vật. Mỗi nhân vật giữ nguyên lớp và có tiến độ, trang bị, phím tắt riêng trong `user://accounts/`. Nhân vật cũ ở ô đầu. Bản lưu `user://hunt.cfg` vẫn được giữ riêng.
4. Chọn **Cài đặt → Lưu và đăng xuất**, đăng nhập lại rồi chọn nhân vật khác hoặc tạo nhân vật mới.

Trong bản debug, sau khi đăng nhập, chọn Yuji, Megumi hoặc Nobara ở mục **Nhân vật test** để vào sân trường ở cấp 80. Mỗi nhân vật thử đã mở kỹ năng, Lãnh địa và các khu vực, có tệp lưu riêng và không chiếm ô nhân vật của tài khoản.

| Điều khiển | Thao tác |
| --- | --- |
| WASD, phím mũi tên hoặc chuột trái | Di chuyển |
| Bấm Gojo | Chọn bài tập, nhiệm vụ, nhận thưởng hoặc Học kỹ năng. Bấm × trong bảng học để quay lại danh sách |
| Nv. Chính | Bấm từng dòng để tìm mục tiêu. Lăn chuột hoặc bấm thanh cuộn để xem thêm. Bấm cuộn giấy hoặc mũi tên đôi để thu gọn và mở lại |
| Nv. Ngày, Tổ đội, Bang hội | Các mục này hiện ghi “Chưa mở”. Khung Tổ đội và Bang hội thu gọn độc lập với nhiệm vụ |
| Bấm Maki | Chọn Mua hàng, Đổi ấn chú cụ hoặc Nhiệm vụ phụ sau khi dọn Rừng trúc |
| Cuộn giấy dưới EXP | Xem tiến độ. Bấm dấu trừ để thu gọn và dấu cộng để mở lại |
| H / C hoặc nhấp vào bình thuốc | Hồi HP / CE. Hai loại thuốc có chung thời gian hồi 3 giây |
| I hoặc biểu tượng chân dung | Xem nhân vật, chỉ số và túi đồ. I hoặc Esc đóng túi |
| Túi đồ | Mở tab Tất cả. Khi đứng gần Maki, chọn thuốc HP, thuốc CE hoặc Mảnh nguyền và bấm Bán để bán từng món |
| Biểu tượng quầy hàng | Mua trực tiếp ở mọi khu. Chọn ô hàng, xem tổng tiền rồi bấm Mua |
| Space | Đấm liên hoàn |
| Tab hoặc nút tâm ngắm ở góc dưới phải | Chọn người rơm hoặc quái còn sống gần nhất trong màn hình. Bấm tiếp để đổi mục tiêu theo thứ tự từ gần đến xa |
| 1–4 | Dùng kỹ năng |
| Q hoặc nút Auto | Bật hoặc tắt tự đánh. Khi bật, nhân vật chờ mục tiêu hồi sinh rồi đánh tiếp |
| Cài đặt | Chỉnh tiếng bấm và đòn đánh, nhạc nền, toàn màn hình hoặc kích thước cửa sổ |
| Thiết lập | Kéo bán kính Auto, đặt ngưỡng dùng thuốc HP và CE, chọn nhặt Yên, trang bị và nguyên liệu |
| Bấm bản đồ nhỏ | Xem khu đang đứng, bấm một điểm để đi bộ |
| M | Mở hoặc đóng bản đồ thế giới |
| F11 | Chuyển chế độ toàn màn hình |
| Esc | Đóng giao diện, dừng tự đánh hoặc bỏ chọn mục tiêu. Khi không còn thao tác cần hủy, Esc thoát game |

Khi bấm NPC từ xa, nhân vật tự đi tới gần rồi mở danh sách. Bấm chức năng muốn dùng hoặc bấm × để đóng.

Bấm **Kỹ năng** ở góc phải để học chiêu, không tốn điểm. Đấm áp sát mở khi nhận bài tập của Gojo, Hắc Thiểm mở sau khi đánh trúng người rơm bằng Đấm áp sát, Kính Đình Quyền mở khi xong bài tập và Chú lực mở khi dọn sạch Rừng trúc. Chấm đỏ trên nút báo có chiêu học được. Chiêu chưa học có hình ổ khóa và không dùng được, kể cả khi tự đánh.

Mỗi lần chiêu đánh trúng quái, chiêu đó tăng 1 điểm thành thục. Chú lực tăng điểm khi bật trong lúc giao chiến. Đầy thanh thì chiêu tự lên cấp, tối đa cấp 10. Đánh người rơm không tính điểm. Từ cấp 5, chọn một trong hai nhánh cho mỗi chiêu.

Maki đứng bên phải Gojo tại Cao chuyên Tokyo. Đổi 8 Mảnh nguyền lấy **Ấn Du Vân** (+5 Công) hoặc 5 Mảnh nguyền lấy **Ấn Kính chú lực** (+3 Phòng thủ). Mở Túi đồ, chọn ấn và bấm Dùng. Mỗi ấn kéo dài 5 phút theo giờ thực, kể cả khi thoát game. Chỉ dùng được một ấn tại một thời điểm. Hai loại ấn và hiệu ứng là thiết kế riêng của game.

Mũi tên vàng và vòng tròn trên bản đồ nhỏ đánh dấu mục tiêu. Tab không tự bật chế độ đánh tự động. Đòn cận chiến và Đấm áp sát ưu tiên mục tiêu đã chọn nếu trong tầm. Khi đang tự đánh, Tab đổi mục tiêu đang truy đuổi.

## Nhiệm vụ chính

Sau bài tập, gặp Gojo và chọn **Đến Roppongi**. Hạ chú linh trong ma-nơ-canh rồi đánh bật tay chú linh bắt con tin. Xem diễn biến bằng cách nhấn Enter, Space hoặc bấm nút trong khung truyện. Về trường qua cổng trái, nhận 1.039.518 EXP và 100 Yên tại Gojo, sau đó nói chuyện lần nữa để đi Eishu.

Tại **trại cải tạo Eishu**, tìm người sống sót bằng cách hạ chú linh cấp thấp. Khi Finger Bearer xuất hiện, đánh trúng nó và ở gần tổng cộng 14 giây để cầm chân. Thanh vàng trên đầu boss hiển thị thời gian còn lại. Chạy ngang ra khỏi đường ngắm Liên xạ và ra ngoài vòng Sóng xung kích. Sau 7 giây, số tia tăng từ ba lên năm. Trở về gặp Gojo nhận 1.629.730 EXP và 150 Yên.

Sau khi nhận thưởng Eishu, bấm Gojo và chọn **Đến đường núi** để bắt đầu **S04 · Bài học về lãnh địa**. Nếu đã nhận thưởng trong bản cũ, người chơi có thể nhận bài tập ngay. Trên đường núi, hạ chú linh tro và hỏa trùng, phá hai nguồn chú lực, sau đó đấu với Jogo trong mô phỏng. Dùng Tab để đổi mục tiêu hoặc bấm dòng nhiệm vụ để đi tới mục tiêu. Các kỹ năng, bình thuốc và Auto hoạt động như ở các khu khác.

Khi Jogo còn tối đa 55% HP, hắn kết ấn sau đòn hiện tại. Tiếp tục di chuyển khi lãnh địa mở và rời khỏi các vòng báo đá lửa trước khi chúng khép lại. Nếu thua, chọn **Thử lại** để bắt đầu từ đường núi mà không tốn bùa. Rời khu khi chưa thắng cũng đặt lại bài tập. Sau khi thắng, về trường qua cổng trái và gặp Gojo nhận **2.602.817 EXP và 200 Yên** một lần. Chọn **Đấu lại Jogo** để luyện thêm. Mô phỏng không tính hạ boss thật và không rơi đồ.

Các bản đồ đã mở có thể vào lại từ bản đồ thế giới ở trường, kể cả Eishu. Mỗi lần nhận thưởng chính tuyến đều lưu cả phần thưởng và mốc mới. Save cũ chưa có `main_story` giữ kết quả tập luyện, túi đồ, cấp độ và nhiệm vụ phụ. Thời gian cầm chân được tính lại khi vào lại trại.

Dữ liệu nhiệm vụ nằm trong `world/zones/roppongi/mission.tres`, `world/zones/eishu/mission.tres` và `world/zones/jogo/mission.tres`. Mốc truyện nằm trong `world/story/main_story.gd`, xử lý diễn biến ở `world/story/story_director.gd`. Chỉnh thời gian, sát thương và tầm đánh của Finger Bearer ở `world/zones/eishu/finger_bearer/finger_bearer.tres`. Kỹ năng của Jogo và hiệu ứng nằm trong `world/zones/jogo/trial.gd` và `world/zones/jogo/trial_fx.gd`.

## Từ Kawasaki đến Shibuya

Nhận thưởng S04 từ Gojo rồi tới Phố ga Kawasaki. Ở cấp 20, nói chuyện với Nanami để nhận S05. Tại rạp phim, tới ghế bị xô lệch và cửa thoát hiểm. Xuống cống, bảo vệ nạn nhân, phá hai cụm chú lực rồi đi tới cầu thang. Bấm dòng **Nv. Chính** để tìm đường. Nhận thưởng ở nơi đã giao việc.

| Cấp gợi ý | Vùng | Chương | Bãi săn thường sau khi mở |
|---|---|---|---|
| 1–19 | Tokyo | S01–S04 | Rừng trúc, Đền hoang, Dãy giam cũ |
| 20–29 | Kawasaki | S05–S06 | Cống ngầm Kawasaki |
| 30–39 | Kyoto | S07–S08 | Rừng giao lưu Kyoto |
| 40–49 | Cầu Yasohachi | S09 | Bờ suối Yasohachi, Hang dưới chân cầu |
| 50–59 | Okinawa | S10–S11 | Làng biển Okinawa, Bãi đá Okinawa |
| 60–69 | Ngoại vi Shibuya | S12–S15 | Lối ngầm Shibuya, Sân ga Shibuya |
| 70–80 | Trung tâm Shibuya | S16–S19 | Đại lộ Shibuya, Giao lộ Shibuya |

Nhấn **M** để mở bản đồ vùng đang đứng. Bấm thẻ bên phải để xem vùng khác hoặc chọn **Bảy vùng** rồi bấm một đảo. **Vị trí của tôi** đưa bản đồ về chỗ nhân vật. **Tìm nhiệm vụ** chỉ nơi nhận, làm hoặc trả nhiệm vụ chính. Đổi vùng, xem nhiệm vụ và dùng thanh thu phóng bên trái đều giữ nguyên đích đi. Bạn cũng có thể cuộn chuột để phóng to và kéo bản đồ để xem xung quanh.

Rê chuột lên mốc để xem ảnh, NPC, tên boss hoặc điều kiện mở. Nhãn **BOSS** chỉ nơi có trận đấu, kể cả mô phỏng hoặc đấu lại. Bấm mốc đã mở để đi bộ. Chọn **Lộ trình** để xem sơ đồ đường đi Tokyo–Kawasaki. Bấm bản đồ nhỏ hoặc **Khu hiện tại** để xem NPC và mục tiêu trong khu. Nhấn **M** lần nữa khi đang xem bản đồ thế giới hoặc **Esc** để đóng.

Khi chênh quá 10 cấp với quái ở bãi săn, bấm **Gợi ý bãi săn** dưới bản đồ nhỏ. Mỗi vùng từ Kawasaki có nơi nhận nhiệm vụ, bảng việc săn, máy tiếp tế và bảng phó bản. Khi gục, có thể về khu an toàn trong vùng.

Sau trận S13, bấm **Bảng liên lạc** tại chỗ Gojo để học kỹ năng, trả việc ở đền hoặc đấu lại Jogo. Sau trận S16, **Tủ tiếp tế** thay Maki ở vị trí cũ. Bạn vẫn có thể mua đồ, đổi ấn, nhận và trả nhiệm vụ phụ tại đây. Để bán đồ, đứng gần tủ rồi mở Túi đồ.

Sau khi trả S17, có thể săn Sukuna ở **Giao lộ Shibuya**. Khi mặt đất hiện dải đỏ, bước sang bên trước khi nhát chém tới. Ở nửa máu, Sukuna mở **Phục Ma Ngự Trù Tử**. Chạy khỏi vòng chém rồi áp sát lại khi hắn thu thế.

**Gợi ý khi mới tới Cống ngầm** · Ở cấp 25, thử cộng 40 điểm Thể lực để mở hồi máu. Dùng 32 điểm còn lại cho Sức mạnh nếu chơi Võ đấu sư hoặc Tinh thần nếu chơi Triệu hồi sư. Trong lần thử Auto 10 phút với chiêu cấp 1 và không trang bị, cả hai lớp đều trụ được với cách chia này.

## Khu phụ

Bấm **cổng đông** ở sân trường để đi Rừng trúc. Hạ quái ở 12 điểm khác nhau trong rừng và đánh boss ở **Sân phong ấn** qua cổng bên phải. Hai mục tiêu có thể làm theo thứ tự bất kỳ. Tiến độ dở dang giữ trong phiên chơi.

**Cổng tây** đi Đền hoang mở sau khi dọn Rừng trúc và chọn **Phụ · Nhận việc ở đền** tại Gojo. Có thể gặp Maki nhận thêm nhiệm vụ trước khi đến đền. Bấm cổng hoặc chọn Đền hoang trên bản đồ để tự đi tới cổng. Đi về qua cổng bên trái trong đền sẽ đưa bạn về phía tây sân trường. Hai khu phụ độc lập với Roppongi và Eishu.

| Người giao | Mục tiêu tại Đền hoang | Thưởng một lần | Cấu hình |
| --- | --- | --- | --- |
| Gojo | Hạ Bách Túc Nguyền | 1.299.398 EXP và 120 Yên | `world/zones/shrine/shrine_guardian.tres` |
| Maki | Hạ 3 quái thường sau khi nhận nhiệm vụ | 612.727 EXP và 80 Yên | `world/zones/shrine/shrine_patrol.tres` |

`world/zones/shrine/encounter.tres` chứa các điểm xuất hiện và thời gian hồi sinh. `world/story/shrine_quests.gd` quản lý tiến độ theo ID cố định. Save cũ thiếu `shrine_quests` sẽ giữ kết quả Rừng trúc và bắt đầu Đền hoang ở trạng thái chưa nhận nhiệm vụ.

Mỗi đòn trúng, kể cả đòn trễ, có 5% cơ hội chí mạng và gây sát thương gấp đôi. Số đỏ là HP thực mất, số vàng là HP mất do chí mạng. EXP màu xanh lá hiện trên đầu nhân vật và gộp các đòn liên tiếp trong 0,6 giây.

Mỗi đòn nhận EXP theo lượng HP thực sự trừ được chia cho HP tối đa của mục tiêu. Mức cơ bản cho cả thanh máu quái thường cấp L là **3.000 + 600 × (L − 1) EXP**. Boss cấp tương ứng cho gấp 5. Mỗi cấp quái cao hơn người chơi cộng 5%, tối đa 50%. Đánh quái thấp hơn tối đa 10 cấp vẫn nhận mức cơ bản. Lệch trên 10 cấp theo cả hai hướng vẫn gây sát thương nhưng nhận 0 EXP.

| Khu | Cấp quái | Cấp boss |
|---|---:|---:|
| Rừng trúc | 1 | — |
| Sân phong ấn | — | 5 |
| Đền hoang | 5 | 10 |
| Roppongi | 10 | 15 |
| Eishu | 15 | 20 |
| Đường núi | 20 | 25 |

Ví dụ, nhân vật cấp 5 đánh mất nửa máu quái cấp 15 nhận **8.550 EXP**. Đòn kết liễu chỉ tính lượng HP còn lại. Người rơm và nguồn chú lực không cho EXP sát thương. Thưởng nhiệm vụ được tính riêng. EXP lẻ và EXP dư được giữ đến khi đạt cấp tối đa 80.

Mỗi lần lên cấp nhận **3 điểm tiềm năng**. Mở **Nhân vật → Tiềm năng**, bấm **+** hoặc **−** để xem trước, rồi chọn **Xác nhận** để lưu. **Hủy** chỉ bỏ các thay đổi chưa lưu. Mỗi điểm Sức mạnh tăng 1 Công, Thể lực tăng 8 HP tối đa, Nhanh nhẹn tăng 2 đơn vị tốc độ di chuyển và Tinh thần tăng 5 CE tối đa. Tăng giới hạn HP hoặc CE bằng điểm không hồi ngay lượng đã mất.

Save cũ nhận bù điểm cho các cấp đã qua, tính từ cấp 2. Các mức EXP, điểm và chỉ số được cấu hình trong [growth.tres](world/progression/growth.tres).

Ở Rừng trúc và Đền hoang, cứ sau 5–10 phút chơi tại bản đồ, một quái thường có thể hồi sinh thành **Tinh anh**. Tối đa một tinh anh còn sống. Mỗi lần hạ tinh anh hoặc boss có 0,2% cơ hội rơi trang bị đỏ nếu còn món phù hợp. Yên rơi theo cấp bản đồ. [Xem bảng tỉ lệ](docs/architecture.md).

Khi máu quái xuống còn một nửa và khi hạ quái, bạn có cơ hội nhận Yên, mảnh nguyền, đá và trang bị. Đi lại gần để nhặt. Bật **Q** để nhân vật tự nhặt rồi đánh tiếp mục tiêu cũ nếu còn sống. Đồ chưa nhặt sẽ biến mất sau 45 giây chơi hoặc khi rời khu vực.

Bên trái bản đồ nhỏ, hàng đầu gồm **Kỹ năng, Cửa hàng, Túi đồ, Nhân vật**. Hàng dưới gồm **Cường hóa, Thiết lập, Cài đặt**. Bấm Kỹ năng ở bất kỳ khu nào để xem danh sách dọc, điểm còn lại, CE và hồi chiêu. Bấm Nâng khi đủ điều kiện và điểm. Hai bình thuốc bên trái kỹ năng 4 hiện số lượng và thời gian hồi chung. Mỗi giao dịch tự lưu vào hồ sơ nhân vật hiện tại.

Trong **Cửa hàng**, chọn **Tất cả**, **Trang bị**, **Vật phẩm** hoặc **Đặc biệt**. Thuốc và bùa hồi sinh mua được từ 1 đến 99 món mỗi lượt. **Tối đa** tính theo số Yên đang có. Sáu món trang bị cơ bản có giá 60, 120 hoặc 240 Yên. Sau khi mua, bấm **Trang bị ngay** nếu đủ cấp hoặc vào **Túi đồ** để xem món vừa mua. Bán đồ và đổi ấn vẫn cần đến điểm giao dịch.

Bấm **Áp dụng** để lưu tùy chọn riêng cho tài khoản. Esc hoặc Hủy bỏ thay đổi. Auto lấy chỗ bật làm tâm. Kéo hết sang phải để chọn toàn bản đồ. Mặc định Auto nhặt mọi loại đồ và không tự dùng thuốc. Kéo ngưỡng HP hoặc CE lên để tự dùng thuốc khi chỉ số bằng hoặc thấp hơn ngưỡng. HP được ưu tiên, hai thuốc hồi chung 3 giây. Khi tắt Auto, đi qua đồ vẫn nhặt được mọi loại và thuốc chỉ dùng theo thao tác của bạn.

Khi hết HP, nhân vật hóa thành hồn ma trên bia mộ. Trận đấu tạm dừng và tự đánh tắt. Chọn **Về làng** để trở về Cao chuyên Tokyo miễn phí hoặc **Hồi sinh tại chỗ** để dùng 1 **Bùa hồi sinh** và tiếp tục trận đánh với lượng HP còn lại của quái. Cả hai lựa chọn đều hồi đầy HP cho nhân vật và bảo vệ trong 2 giây. Maki bán bùa với giá 100 Yên mỗi lá. Bùa xếp chồng trong túi và chỉ dùng được khi gục.

Hành trang có 32 ô và một băng tay tập luyện. Mỗi trang bị chiếm một ô kể cả khi đang mặc. Các vật phẩm cùng loại xếp chung một ô. Maki bán **Túi mở rộng** với giá 200 Yên. Mỗi lần mua mở ngay 8 ô vĩnh viễn. Cuộn trong lưới hoặc bấm thanh cuộn để đến những hàng phía dưới. Số Yên nằm ở đầu bảng.

Hành trang luôn hiển thị nhân vật ở tư thế chờ cùng sáu ô Đầu, Thân, Chân, Tay, Bùa và Nhẫn ở bên trái. Hai thẻ bên phải chuyển giữa **Vật phẩm** và **Nhân vật**, giữ nguyên bộ lọc và hàng đang xem.

Biểu tượng **Túi đồ** hoặc phím **I** mở thẻ **Vật phẩm**. Bấm **Sắp xếp** để xem trang bị theo độ hiếm giảm dần, sau đó đến các vật phẩm khác theo số lượng giảm dần. Bấm **Thứ tự gốc** để trở lại thứ tự trong bản lưu.

Biểu tượng **Nhân vật** mở thẳng bảng chỉ số để xem EXP, HP, CE và chỉ số cộng thêm. Rê chuột lên vật phẩm để xem thông tin. Bấm vào vật phẩm hoặc trang bị đang mặc để mở menu thao tác.

**Ngoại trang**, **Thú cưỡi** và **Danh hiệu** chỉ xuất hiện dưới nhân vật và không chiếm chỗ trong lưới túi.

Bấm biểu tượng mắt cạnh mỗi ô để ẩn hoặc hiện riêng từng mục. Mắt gạch chéo nghĩa là đã ẩn. Tùy chọn được lưu kể cả khi ô đang trống, không tháo đồ hay đổi chỉ số. Bấm vào ô để xem chi tiết.

Trong **Trang bị**, chọn **Đã có** để xem đồ trong túi hoặc **Danh mục** để tra cứu các món. Chọn nghề có chữ **(bạn)** để lọc đồ mặc được và chọn thêm độ hiếm nếu cần. Bộ lọc giữ cả đồ dùng chung. Biểu tượng khóa đánh dấu món chưa sở hữu hoặc khác nghề. Bản hiện tại chơi bằng Võ đấu sư, vẫn dùng được 12 món cũ. Đồ riêng theo nghề có thể lọc trong Danh mục.

Viền ô và tên trong khung thông tin cho biết độ hiếm. Từ Thường đến Thần thoại, cấp mặc lần lượt là 1, 2, 3, 5, 7, 9 và số ô khảm là 0, 0, 1, 1, 2, 3. Các ô hiện để trống, chưa có thao tác gắn ngọc. Ngón tay Sukuna dùng lại mã lưu của Ấn chú nguyệt thực. Trang bị đang mặc từ bản cũ vẫn hoạt động. Sau khi tháo, cần đủ cấp để mặc lại.

Rê chuột lên biểu tượng để xem chi tiết hoặc bấm để ghim. Chọn **Mặc** để thay món cùng ô, **Tháo** để bỏ hiệu ứng hoặc **Dùng** để uống thuốc. Bấm ô trống để bỏ ghim. Dấu tích xanh cho biết món đang mặc. Trận đấu và hồi chiêu tạm dừng khi túi mở.

Mở **Cường hóa** từ HUD, chọn trang bị và xem trước chỉ số, tỉ lệ, số Yên và đá cần dùng. Bấm **Cường hóa** để thử tăng một cấp. Trong túi đồ vẫn có thể dùng nút **Đập**. Quái thường ở Rừng trúc có 30% cơ hội rơi 1 đá khi bị hạ, boss rơi 3 đá. Mỗi lần thử tiêu hao đủ chi phí, kể cả khi hụt. Đồ không bị hạ cấp hoặc mất đi. Cấp tối đa là +15.

Viền sáng theo cấp cường hóa. Từ +1 đến +3 là xanh lá, +4 đến +7 xanh dương, +8 đến +11 vàng, +12 đến +14 vàng cam và +15 đỏ. Độ hiếm của món đồ giữ nguyên.

## Phó bản

Đến Ijichi gần cổng đông hoặc bảng phó bản ở khu an toàn. Mỗi nhân vật có ba lượt mỗi ngày cho từng dải cấp. Cần đúng cấp và đã mở khu an toàn tương ứng. Vào trận trừ một lượt ngay. Hạ ba đợt trong năm phút, nhặt đồ rồi trở về trong 30 giây. Khi đang đấu, bấm **Rời phó bản** rồi xác nhận trong ba giây để rút lui.

## Kiểm thử

Chạy từ thư mục dự án khi Godot đã có trong PATH.

```sh
godot --headless --import
godot --headless --script res://check_campus.gd
godot --headless --script res://tools/check_travel.gd
godot --headless --script res://tools/check_builds.gd
godot --headless --script res://tools/check_entrance.gd
godot --headless --script res://tools/check_detention.gd
godot --headless --script res://tools/check_safe_zone.gd
godot --headless --script res://tools/check_s05.gd
godot --headless --script res://tools/check_regions.gd
godot --headless --script res://tools/check_dungeons.gd
godot --headless --script res://tools/verify_region_ui.gd
godot --headless --script res://tools/check_shop_trade.gd
```
