# Bàn giao · Mốc MVP

**Mục lục** · [BG01 Bản hiện tại](#bg01) · [BG02 Chạy và kiểm thử](#bg02) · [BG03 Kế hoạch tiếp theo](#bg03) · [BG04 Quái theo bãi săn](#bg04)

<a id="bg01"></a>
## BG01 · Bản hiện tại

Người dùng đã xác nhận MVP đạt. Bản Windows x64 gần nhất được đóng gói từ `aa52470` với Godot 4.5.1.

- Sukuna tại Giao lộ Shibuya giơ ngón khi tụ Giải, kết ấn hai tay trong 1,5 giây rồi bung tay chém. [Khớp tay](../characters/enemies/story/layers/combat.gd) và [hiệu ứng](../characters/enemies/story/boss_fx.gd) tách tư thế tụ chiêu và mở Lãnh địa. [Tiếng hét](../characters/enemies/story/sukuna_cry.wav) theo âm lượng hiệu ứng, phát một lần lúc bắt đầu kết ấn. Godot headless đạt `tools/check_boss_domain.gd` với `-- --only=rules` và `-- --only=bosses`, `tools/check_regions.gd -- --only=saves` và `tools/check_boss_practice.gd`. Đã xem ảnh dựng CPU và nghe WAV riêng. Chưa thử trực tiếp. Nhật ký kiểm tra toàn dự án ở `.codex-attachments/trailer/verify-game.log`.

- Trailer gameplay 30 giây nằm tại `.codex-attachments/trailer/JJK-2D-Trailer-v2.mp4` trên máy dựng, ngoài Git. Godot chạy `director.gd` với `--fixed-fps 30 --quit-after 810 --write-movie .codex-attachments/trailer/clean.avi` ở 1920×1080. Từ thư mục trailer, chạy `node edit.cjs` rồi `./encode.ps1` với nhạc và ảnh kết đã lưu. Bản 2 chỉnh tay thủ thế của Sukuna, đưa hiệu ứng ra trước ngón tay, ẩn vòng chọn và vạch báo đòn riêng khi quay. Đã xem cận cảnh và đối chiếu nhịp chém với bản đầu. Dùng Hình nhân rơm vì khi quay chiêu Rừng Đinh của Nobara, Godot báo lỗi đa giác tại dòng 136 của `characters/nobara/forest.gd`.

- [Ba lớp chơi được](../characters/character_classes.gd) gồm Yuji, Megumi và Nobara. [Hồ sơ nhân vật](../world/accounts/local_accounts.gd) giữ tiến độ riêng theo ô. Ô Panda còn trong bản lưu cũ được đánh dấu ngừng hỗ trợ.
- [Màn đăng nhập](../world/ui/entrance/entrance.gd) có hộp thoại giữa màn hình. [Yuji](../characters/yuji/figure.gd) dùng bộ khớp cùng màu khi nghỉ, chạy và đánh. [Atlas NPC](../characters/npcs/) và [bộ dựng đối thủ](../characters/enemies/) đã được đồng bộ màu.
- Bản nguồn sau MVP đã nâng hàng tên và thêm [13 mẫu huy hiệu danh hiệu](../world/ui/title_badge.gd) với màu, dáng khung và họa tiết riêng. Cùng một mẫu hiện trên đầu nhân vật và trong Sưu tập. Đã kiểm tra cấu trúc, vẽ đủ 13 mẫu bằng Godot headless và thử Sưu tập cho cả ba lớp ở 720p và 1080p. Phần hiển thị trực tiếp còn cần xem trong cửa sổ game.
- [Sukuna](../characters/enemies/story/duel_boss.gd) xuất hiện giữa [Giao lộ Shibuya](../world/zones/crossing/encounter.tres) sau khi trả S17. Boss [chạy](../characters/enemies/story/layers/stride.gd) hình số 8 quanh (2112, 1313), dừng khi giao chiến rồi chạy tiếp khi mất mục tiêu. [Tranh chạy nguyên người](../characters/enemies/story/layers/source/run_sukuna/run_sukuna.png) được [tách thành 9 lớp](../characters/enemies/story/layers/source/cut_run_sukuna.gd) trong [atlas riêng](../characters/enemies/story/layers/run_sukuna.tres), dùng nhịp chạy Yuji. Godot headless `tools/check_boss_domain.gd -- --only=rules` kiểm tra chân trụ hai hướng, tuần tra 30/60/120 Hz và chuyển sang đấm. Đã xem các khung dựng CPU, chưa thử trực tiếp.
- [Sukuna, Todo, Toji, Hanami và Mahito](../characters/enemies/story/layers/motion.gd) có tỉ lệ khớp gần Yuji, thân hình lớn hơn. Trong phạm vi 240 đơn vị, [boss](../characters/enemies/forest_curse.gd) áp sát, khóa hướng đấm rồi đá. Tầm trúng đo từ tay và chân khi duỗi. Ở cự ly trên 285 đến 390, boss [báo điểm đến](../characters/enemies/story/blink_fx.gd) 0,32 giây, dịch chuyển rồi đấm sau 0,18 giây. Nghỉ 1,35 giây sau cú đấm và hồi dịch chuyển 6 giây kể từ lúc báo. Giữ chiêu xa và Lãnh địa. Godot headless đạt [kiểm tra boss](../tools/check_boss_domain.gd) với `-- --only=rules`, `-- --only=bosses` và [kiểm tra vùng](../tools/check_regions.gd) với `-- --only=saves`. Đã xem ảnh dựng CPU, chưa thử cảm giác chơi trực tiếp.
- [Tranh nghỉ của năm boss](../characters/enemies/story/layers/rest.png) theo dáng Yuji, tay thả tự nhiên, Toji hạ dao. [Bộ khớp](../characters/enemies/story/layers/motion.gd) tiếp quản khi di chuyển hoặc ra đòn. Đã đạt `--headless --script res://tools/check_regions.gd -- --only=saves` cho hai hướng, đế chân, điểm gắn đinh và lúc chuyển dáng.
- Theo yêu cầu mới, [giáp](../world/encounters/encounter_spawn.gd) giảm sát thương suốt trận. Đã bỏ bộ đếm phản công, ép giữ 1 HP và chờ sơ hở ở Todo, Hanami, Awasaka và Mahito, thay cho điều kiện trong storyboard cũ. [Kiểm tra đòn kết](../tools/check_openings.gd) chạy bằng Godot headless trên S07, S08, S14 và S18. Giữ các đợt quái và mục tiêu phụ.
- Năm boss dùng [bộ cận chiến](../characters/enemies/story/layers/combat.gd) gồm thủ thế, đấm, đá và dịch chuyển. Vai, khuỷu, cổ tay và chân chuyển động theo từng nhịp lấy đà, tiếp xúc và thu đòn. [Vệt đòn](../characters/enemies/story/melee_fx.gd) bám theo khớp. Tia tiếp xúc có thể xuất hiện cả khi giáp hoặc né theo chỉ số ngăn mất máu. Chỉ dùng dáng chạy khi di chuyển. [Bộ khớp chạy](../characters/enemies/story/layers/skins.gd) của Todo, Toji, Hanami và Mahito dùng các lớp có sẵn trong `parts.tres` theo chu kỳ bước Sukuna. Đã bỏ sáu hình chạy cố định khỏi mỗi atlas cận chiến. [Kiểm tra vùng](../tools/check_regions.gd) với `-- --only=saves` kiểm tám điểm trên tay chân, độ trượt chân trụ và hai hướng ở 30/60/120 Hz. Đóng gói [tranh gốc](../characters/enemies/story/layers/source/melee/) bằng Godot `--headless --script res://characters/enemies/story/layers/source/pack_melee.gd` rồi `--headless --import`.
- [Tay phía xa khi chạy](../characters/enemies/story/layers/source/melee/inner_arms.png) của Todo, Toji, Hanami và Mahito được vẽ từ phía lòng bàn tay. [Khớp](../characters/enemies/story/layers/skins.gd) theo vị trí vai, khuỷu và cổ tay từng ô. [Chuyển động chạy](../characters/enemies/story/layers/motion.gd) đưa nắm tay Todo ra trước cằm. Toji thu dao phía trên gối, mép quần neo vào thắt lưng để không nhô khi nâng đùi. Khi đóng gói lại, chạy các script `cut_<id>.gd` và [cut_inner_arms.gd](../characters/enemies/story/layers/source/cut_inner_arms.gd) rồi `tools/figure/pack.gd -- res://characters/enemies/story/layers/source/art res://characters/enemies/story/layers/parts` và nhập lại bằng Godot headless. Kiểm tra hai hướng bằng ảnh dựng CPU và `check_regions.gd -- --only=saves`. Chưa xem trong cửa sổ game.
- [Chiêu riêng](../characters/enemies/story/signature.gd) gồm Giải của Sukuna, Todo vỗ tay đổi phía rồi đấm, Toji lướt chém, Hanami gọi ba cụm rễ và Mahito biến tay thành lưỡi chém. [Lĩnh vực](../characters/enemies/story/domain_backdrop.gd) phủ toàn bản đồ, kích hoạt một lần mỗi trận khi boss còn tối đa 50% máu và đủ điều kiện giao chiến. Sukuna, Todo, Toji, Hanami và Mahito lần lượt gây 5, 1, 2, 4 và 2 nhịp sát thương. Ba lĩnh vực của Todo, Toji và Hanami là biến thể riêng cho game.
- [Thử Auto](../tools/check_regions.gd) với Megumi hồi đầy máu mỗi bước đã tới bước trả nhiệm vụ ở S07, S08, S14 và S18 sau 79, 123, 127 và 370 giây mô phỏng. Kiểm tra cấu trúc và chuyển động bằng Godot headless, chưa thử cảm giác chơi trực tiếp.
- [Jogo](../world/zones/jogo/curses.png) và [Đặc cấp Trại Eishu](../world/zones/eishu/finger_bearer/finger_idle_atlas.tres) có ô đứng nghỉ riêng với hai tay hạ tự nhiên. Đã đối chiếu ảnh dựng CPU ở 720p và 1080p, kiểm tra trận Eishu, Jogo và vị trí đinh Nobara bằng Godot headless.
- [Bản đồ thế giới](../world/map/region_atlas.gd) có bảy nền chi tiết vẽ theo kiểu mảng lớn của bản tổng quan. Địa danh nổi rõ trên nền địa hình giản lược. Màn Bảy vùng có tên, dải cấp và một chấm cho mỗi vùng. Bản đồ chi tiết vẽ đường giữa các mốc theo cổng thật và có thẻ NPC, cấp quái, Boss và Boss thế giới. Hình vùng và địa danh nhô lên khi rê chuột. [Kiểm tra giao diện vùng](../tools/verify_region_ui.gd) bao gồm đường nối, thu phóng, điểm bấm và dấu Sukuna sau khi trả S17, kể cả lúc hồi sinh.
- Tab **Lộ trình → Tokyo** dùng [nền mảng lớn mới](../world/regions/tokyo/terrain.png), giảm cụm cây dày quanh địa danh và đã bỏ logo góc trên bên trái. [Lớp đường và cầu](../world/map/trail.gd) bám tuyến Tokyo–Kawasaki theo điểm dừng của từng chặng. Godot headless đã kiểm tra giao diện bản đồ và đi qua cổng.
- [Rồng cưỡi](../characters/mounts/carriage.gd) dùng dáng chồm, đuôi vươn sau và mảng bóng theo mẫu nhân vật. [Nhịp bốn chân](../characters/mounts/dragon.gd) bám quãng đường trên mặt đất. Giày nhìn nghiêng đặt vào đai yên. Kiểm tra thú cưỡi đạt 15.120 khung cho ba lớp ở cả hai hướng. Đã xem bản dựng ở 720p và 1080p.
- 24 hình quái theo cách đổ bóng của nhân vật đã được gắn vào 501 điểm sinh, gồm Ruồi đầu S05 và Nguyền cá S15. [Các bộ hình](../characters/enemies/skins/) dùng bốn tư thế nguồn cho sáu ô chuyển động. [Danh sách bãi săn](#bg04) có hai loài riêng cho mỗi bãi. Kiểm tra tài nguyên headless đạt trên 31 khu và 33 cấu hình trận.
- [Storyboard chính](storyboard/JJK-Storyboard.json) dùng để tra cảnh S01–S19, nhiệm vụ và tuyến khu vực. [Kiến trúc](architecture.md) và [bản đồ mã](BAN-DO-MA.md) chỉ vị trí triển khai.
- **F5** và `./play.ps1` vào thẳng sân trường với Test Yuji trong bản debug. Nhân vật khách có save riêng. Dùng `./play.ps1 -Login` hoặc đăng xuất để thử luồng tài khoản và chọn lớp khác.
- [Bảng F10](../world/ui/dev_tester_panel.gd) đặt bản đồ và thao tác chiến đấu ở trên, sau đó tới cấp và Yên. Mở **Chỉnh tiềm năng** để sửa bốn thuộc tính. Từ lần mở bảng đầu tiên, tiến độ chỉ lưu trong bộ nhớ đến khi rời nhân vật.

<a id="bg02"></a>
## BG02 · Chạy và kiểm thử

- `./play.ps1 -Todo` mở [sân tập](../characters/enemies/story/todo_practice.gd) độc lập, không ghi hồ sơ. Tab hoặc 1–5 chọn Todo, Sukuna, Toji, Hanami, Mahito. WASD hoặc mũi tên chạy, Space đấm, K đá, E dịch chuyển đấm, F chiêu riêng, Q lĩnh vực, R đặt lại, Esc thoát. [Kiểm thử sân tập](../tools/check_boss_practice.gd) đã đạt bằng Godot headless với đấm đá hai hướng, trượt và trúng đòn, lĩnh vực từ xa, đặt lại và đổi boss. `tools/verify.ps1 -StructureOnly` đạt. Chưa kiểm tra trực tiếp trên GPU hoặc cảm giác điều khiển.

- Chạy từ dự án theo [README](../README.md#chạy-game) hoặc theo [hướng dẫn gói Windows](OPEN-TEST.md).
- Bản Windows đã qua nhập tài nguyên, đóng gói đủ 31 khu và khởi động Godot headless 720 khung. Các lần kiểm tra headless gần nhất đạt đăng nhập, khu an toàn, chuyển động và chiến đấu của Yuji, cùng các ca quái và boss. Phần hình ảnh của những thay đổi gần nhất đã được xem bằng ảnh dựng CPU.
- Dùng `powershell -NoProfile -ExecutionPolicy Bypass -File tools/verify.ps1` để kiểm thử hoặc thêm `-StructureOnly` để kiểm tra cấu trúc, tài liệu và diff.
- Ca Dev / Tester trong [check_campus.gd](../check_campus.gd) đã qua Godot headless với dịch chuyển, đánh lại S19, chỉnh chỉ số và xác nhận save giữ nguyên. Ca `check_curse_poses()` kiểm tra cả atlas cũ lẫn atlas sáu ô. Chạy lại `check_campus.gd` đạt. Giao diện và cảm giác chơi còn cần xem trong cửa sổ game.
- [Ca khởi động](../tools/check_entrance.gd) đã thử vào thẳng Test Yuji khi có và chưa có tài khoản, mở F10 và đối chiếu tệp nhân vật đã lưu.
- Bố cục F10 đã qua kiểm tra headless từ 960 × 540 đến 1920 × 1080, gồm chọn khu bằng chuột và bàn phím, mở phần tiềm năng và giữ giá trị đang nhập khi thu gọn.

<a id="bg03"></a>
## BG03 · Kế hoạch tiếp theo

[Kế hoạch sau MVP](KE-HOACH.md) ưu tiên chơi từ cấp 1 đến hết S04 bằng cả ba lớp và kiểm tra tải lại trước khi cân bằng S05–S19. Kế hoạch ghi tiêu chí qua từng giai đoạn tới bản chơi thử Windows và phần mở rộng đề xuất. Kiểm tra tài liệu bằng lệnh ở BG02 với `-StructureOnly`. Các đề xuất cũ nằm trong [ghi chú lưu trữ](luu-tru-mvp/GHI-CHU.md) và [nhật ký bàn giao cũ](BAN-GIAO-CU.md).

<a id="bg04"></a>
## BG04 · Quái theo bãi săn

| Cấp quái | Bãi săn | Quái thường |
| --- | --- | --- |
| 5 | Đền hoang | Mặt nạ đền, Nhện bùa |
| 20 | Dãy giam cũ | Khuyển mõm sắt, Kẻ bịt mắt |
| 25 | Cống ngầm Kawasaki | Ruồi đầu, Chú linh cống |
| 35 | Rừng giao lưu Kyoto | Nụ độc, Chú linh rừng |
| 45 | Bờ suối Yasohachi | Cóc vằn, Hình nhân nguyền |
| 45 | Hang dưới chân cầu | Dơi tím, Rết giáp lam |
| 55 | Làng biển Okinawa | Cua ẩn sĩ, Sư tử đá Shisa |
| 55 | Bãi đá Okinawa | Bạch tuộc vỏ ốc, Chú linh bãi đá |
| 65 | Lối ngầm Shibuya | Chú linh lối ngầm, Bọ lưỡi hái |
| 65 | Sân ga Shibuya | Hình nhân sân ga, Bướm màn đen |
| 75 | Đại lộ Shibuya | Chú linh đại lộ, Đốm lửa |
| 75 | Giao lộ Shibuya | Bóng giấy, Chú linh giao lộ |
