# Bàn giao · phần cũ

Lưu trữ, tra theo từ khóa. Việc hiện tại ở [BAN-GIAO.md](BAN-GIAO.md).

## Yuji · 30/12/2026

- [Liên Hoàn Quyền](../.codex-attachments/tam-ky-nang/yuji/live-6.mp4) và [Hắc Thiểm Liên Kích](../.codex-attachments/tam-ky-nang/yuji/live-8.mp4) luân phiên [thế đấm ô 3 và 2](../characters/yuji/moves.gd). Ô 6 xòe năm tia xanh ở cú cuối. Ô 8 dồn [vòm điện đỏ đen](../characters/yuji/charged_fx.gd) qua bốn nhịp, chỉ lan ở 1,32 giây.
- [Phá Địa Quyền](../.codex-attachments/tam-ky-nang/yuji/live-7.mp4) dùng cú đấm ô 2. Điện từ nắm tay, [nứt đất và đá bật](../characters/yuji/skill_fx.gd) tại tâm trúng lúc 0,34 giây.
- Đạt `check_yuji_fx.gd` hai hướng 30/60/120 Hz khi bật ô 4, `check_stand.gd`, `check_eight_skills.gd -- --class=brawler` và `check_structure.gd`. Clip ghép CPU. [Thời gian gửi lệnh vẽ](../.codex-attachments/tam-ky-nang/yuji/reuseCPU.log) chưa bao gồm GPU.

**29/12/2026** · Nhân viên trực tiếp phụ trách dịch vụ tại [trường](../.codex-attachments/npc-services/preview-0.png), [Phố ga Kawasaki](../.codex-attachments/npc-services/preview-7.png) và năm khu an toàn. Xem [cách đi và kiểm thử](BAN-GIAO-CU.md#khu-giao-vien).

## Kế hoạch ngày 28/12/2026

### Kỹ năng và Sưu tập · 29/12/2026

- Bấm **K** để xem Đánh thường cấp 1–10 trước tám chiêu. [Bảng Kỹ năng](../world/ui/campus_lesson_panel.gd) so sánh sát thương và tốc đánh cấp kế theo [luật thành thục](../world/progression/campus_lessons.gd). Đạt `check_basic_attack.gd` và `check_basic_attack_panel.gd` cho bốn lớp, kể cả cấp tối đa.
- Đạt cấp 40 và nhận thưởng S09, gặp Ijichi đổi 40 mảnh để học Lãnh địa. [Ô 8 mặc định](../world/combat/skill_bar.gd) của Yuji, Nobara và Panda trở về chiêu lớn đã học khi Lãnh địa đang mở hoặc hồi. Đồng hồ riêng dưới chân dung. Sân Ga Ký Ức là tên game đặt cho Yuji. Vạn Đinh Cộng Hưởng của Nobara và Tam Hồn Đồng Tâm của Panda là thiết kế riêng của game.
- Đạt `check_player_domain.gd` với `-- --only=rules` và `-- --only=classes`, `check_skill_bar.gd`, `check_dungeon_panel.gd`. [Yuji](../tools/check_yuji_domain.gd), [Nobara](../tools/check_nobara_domain_fx.gd) và Panda giữ ấn đúng 1,20 giây qua luồng di chuyển thật. Đã kiểm sáu nhịp và đổi khu. Dáng tay Yuji là bản diễn giải của game.
- Bấm **C → Sưu tập** để [xem thử, mua, dùng, tháo hoặc ẩn](../world/ui/inventory/wardrobe_panel.gd) năm thú cưỡi và sáu ngoại trang. Có 13 danh hiệu theo thành tích. Thú cưỡi tăng tốc ngoài giao tranh khi đang hiện. Đạt `check_wardrobe.gd` và `check_wardrobe_panel.gd`, gồm giá, nhận danh hiệu, lỗi lưu và tải lại.
- Chạy `godot --headless --audio-driver Dummy --script res://tools/<tên bài thử>` theo [mục 09](../QUY-CHUAN-CODING.md#tests). Các bảng đã thử ở 720p và 1080p. Chưa duyệt hình trên cửa sổ game.

### Tự uống thuốc · 29/12/2026

- [Cài đặt mới](../world/settings/game_settings.gd) dùng thuốc khi bật Auto và HP còn tối đa 50% hoặc CE còn tối đa 30%. Giữ ngưỡng cũ đã lưu, kể cả 0 để tắt. Godot 4.5.1 `--headless --audio-driver Dummy` đạt [check_gameplay_settings](../check_campus.gd) và [ca kiểm tra ngưỡng và ba bản lưu cũ](../.codex-attachments/npc-services/check-potions.gd). Đã thử 55/110 HP và 30/100 CE, thứ tự ưu tiên, hồi chung và lỗi lưu.

### Đối thủ S06, S09, S12, S14 · 29/12/2026

- [Quái và boss dùng chung chuyển động](../characters/enemies/enemy_motion.gd) thở hai nhịp trong 1,35 giây. Khi trúng đòn, vai giật theo 0,10 giây chớp đỏ, hai chân giữ vị trí. Đạt [check_enemy_motion.gd](../tools/check_enemy_motion.gd) và `check_new_boss_art.gd` ở 30/60/120 Hz. Boss tách khớp riêng giữ chuyển động cũ.
- [Đợt đánh](../world/encounters/encounter_spawn.gd) chia máu boss theo `health_share`. [Cảnh xen](../world/story/story_director.gd) ở đợt cuối. [S06](../world/zones/satozakura/s06.tres) có [sáu dáng Moon Dregs](../characters/enemies/skins/moon_dregs.png) từ mẫu người dùng, loại 2, giữ hai xúc tu WARD.
- [Nguồn vẽ](../characters/enemies/story/paint/source/) tạo sáu dáng riêng cho từng đối thủ. Giữ mã trận và dùng tạo hình nguyên bản cho [bọ cạp sứ](../characters/enemies/skins/eso.png) và [cóc ngọc](../characters/enemies/skins/kechizu.png) S09, [châu chấu bốn tay](../characters/enemies/skins/grasshopper.png) S12, [bọ giáp đảo](../characters/enemies/skins/awasaka.png) và [chuồn chuồn đỏ](../characters/enemies/skins/choso.png) S14. Chạy lại `check_new_boss_art.gd` và `check_structure.gd` đạt đủ sáu bộ hình, hai xúc tu và ba tần số sau khi nhập hình.
- Đạt Godot 4.5.1 `--headless --audio-driver Dummy --script res://tools/check_new_boss_art.gd` ở 30/60/120 Hz, `check_regions.gd -- --only=` lần lượt `saves`, `brawler`, `summoner`, `caster`, `guardian`, `check_dungeons.gd -- --only=rules`, `check_structure.gd`. Chưa chạy lại Auto không bù máu.

### Nobara · 30/12/2026

- [Loạt đinh](../.codex-attachments/tam-ky-nang/nobara/live-1.mp4), [Trâm](../.codex-attachments/tam-ky-nang/nobara/live-2.mp4) và [Cộng Hưởng](../.codex-attachments/tam-ky-nang/nobara/live-3.mp4) tách mảnh sáng lớn [ra sau người](../characters/nobara/fx.gd), giữ đinh và lóe nhỏ phía trước. Trâm nhận cả số đinh nhổ từ Rừng Đinh. Đã thử cùng hào quang và đối chiếu sát thương khi tắt hình.
- [Ô 8 Cộng Hưởng Liên Kết](../.codex-attachments/tam-ky-nang/nobara/live-8.mp4) đóng búa vào đinh trên búp bê rơm lúc 0,50 giây, sợi hồng tỏa tới từng đích rồi hóa gai. Đã thử mục tiêu di chuyển, ngoài tầm và chưa có đinh.
- [Ô 7 Rừng Đinh trên Đại lộ Shibuya](../.codex-attachments/tam-ky-nang/nobara/live-7.mp4) dùng lại [cú nện của ô 5](../characters/nobara/moves.gd) và chạm nền lúc 0,36 giây. [Mười lăm đinh thép](../characters/nobara/forest.gd) cắm vào nền vỡ, lóe theo năm đợt trong bán kính 230. Đạt kiểm tra chân trụ, quay đi, địch ra ngoài, Trâm rút đinh, đổi khu và ngắt đòn. [Bản chậm](../.codex-attachments/tam-ky-nang/nobara/live-7-slow.mp4) dựng CPU từ 165 khung, hai mục tiêu, ẩn HUD và tắt hào quang.
- [Đo CPU](../.codex-attachments/tam-ky-nang/nobara/profile-field.log) khi bật hào quang, lệnh vẽ hai lớp ô 7 và 8 cùng lúc trung bình 3,12 ms/khung trong 65 mẫu với ba đích. Chưa đo GPU.
- [Ô 6 Hắc Thiểm · Búa](../.codex-attachments/tam-ky-nang/nobara/live-6.mp4) bật nhảy từ 0,12 giây, búa chạm ngực ở 0,46 và trở về chỗ cũ lúc 0,95. [Tia sét đỏ đen](../characters/nobara/crystals.gd) xòe sau lưng và thu theo đường lao. Đạt hai hướng 30/60/120 Hz khi bật ô 4, giữ đinh và chỉ đánh một người.
- [Ô 5 Búa Chấn](../.codex-attachments/tam-ky-nang/nobara/live-5.mp4) giữ [đường vung búa](../characters/nobara/techniques.gd) từ 0,20 giây, nện nền lúc 0,30 giây. [Đá bật theo sóng đẩy](../characters/nobara/crystals.gd) và đinh lóe tại từng điểm trúng. Đạt thử hai hướng 30/60/120 Hz với ô 4.
- [Xem tám ô và Lãnh địa](../.codex-attachments/tam-ky-nang/nobara/xem.html) dựng CPU. [Sàn, hình nhân](../characters/nobara/domain_fx.gd) và tia lớn cùng tầng −2, sau nền và trước báo đòn boss. Godot 4.5.1 `--headless --audio-driver Dummy` đạt `check_nobara_fx.gd`, `check_nobara_domain_fx.gd`, [54 lượt chạy sang đánh và kết ấn](../tools/check_nobara_motion.gd) ở hai hướng 30/60/120 Hz có hào quang, `check_eight_skills.gd -- --class=caster` và `check_structure.gd`.
- [Đinh găm trên quái](../characters/nobara/nails.gd) có đầu dẹt, thân thép và lóe ở chân đinh. [Điểm cắm](../characters/nobara/pin_anchor.gd) theo vai, lưng và phản lực. [Kiểm tra](../tools/check_nobara_pins.gd) đạt 6.132 điểm trên hình quái với 1–3 đinh, hai hướng và thử thêm năm boss có khớp. [Ảnh cận](../.codex-attachments/tam-ky-nang/nobara/before-after.png) · [Clip so sánh chậm](../.codex-attachments/tam-ky-nang/nobara/compare-pins.mp4).

### Megumi · 29/12/2026

- [Ô 6 Mãn Tượng](../.codex-attachments/tam-ky-nang/megumi/megumi-6.gif) dùng [chín mảnh](../characters/megumi/elephant_pose.gd), hạ tay ở 0,40 giây, bám mục tiêu đến 0,60 rồi ghìm chân. [Nước](../characters/megumi/max_elephant.gd) ra từ vòi, sóng và bọt theo điểm trúng. Dựng lại bằng `source/cut_elephant.gd` rồi `tools/figure/pack.gd -- res://characters/megumi/source/art/elephant res://characters/megumi/elephant`. Đã thử khi bật ô 4. CPU cập nhật dáng và ánh sáng 1,0–4,4 ms cả lượt, chưa đo GPU.
- [Ô 5 Thoát Thố](../.codex-attachments/tam-ky-nang/megumi/megumi-5.gif) dùng [dáng riêng](../characters/megumi/moves.gd) ở giây 0,20. Tại 0,30, [đàn thỏ](../characters/megumi/rabbit_escape.gd) bật khỏi bóng, đổi tai và chân qua bốn dáng. Hai bóng nhỏ theo chân tới khi hết né. Vẽ lại bằng [source/rabbits.gd](../characters/megumi/source/rabbits.gd).
- Đạt Godot 4.5.1 `--headless --audio-driver Dummy --script res://tools/check_megumi_fx.gd` hai hướng ở 30/60/120 Hz, `check_stand.gd`, `check_eight_skills.gd -- --class=summoner`, `check_structure.gd` và các ca chuyển động trong `check_campus.gd`. GIF CPU so dáng đứng và thức thần. Chưa xem hiệu ứng trong cửa sổ game.

### Hình ngoại trang và danh hiệu · 29/12/2026

- [Tám rương chú cụ](../world/ui/inventory/chests/) theo mốc cấp 10–80 dùng mã `chest_1` tới `chest_8`. Đã xem [ảnh ở 32, 44 và 64 px](../.codex-attachments/mau-ngoai-trang/chest-preview.png). [Túi](../world/ui/inventory/campus_bag.gd) hiện nút Mở rương, phần thưởng, Mở tiếp và lý do chặn. Đạt `check_chests.gd`, [check_chest_panel.gd](../tools/check_chest_panel.gd) và `check_builds.gd`, gồm lỗi lưu, hết ô, trang bị hiếm và tải lại.
- [Sáu áo và 13 biểu tượng danh hiệu](../world/ui/inventory/wardrobe/) dùng chung tên mã với kho đồ. Gọi [CharacterPreview.outfit(rig, id)](../world/ui/character_preview.gd) với nhân vật hoặc hình xem trước. Truyền chuỗi rỗng để cởi hoặc ẩn. [Vải](../characters/figure/outfit.gdshaderinc) theo thân và hai tay, giữ đai, mũ, chân, vũ khí và chỉ số gốc.
- Godot 4.5.1 `--headless --audio-driver Dummy` đạt [check_outfits.gd](../tools/check_outfits.gd), `check_stand.gd` và `check_structure.gd`. Đã xem ảnh dựng bằng CPU của bốn lớp khi [đứng](../.codex-attachments/mau-ngoai-trang/stand.png), [chạy](../.codex-attachments/mau-ngoai-trang/run.png), [ra đòn](../.codex-attachments/mau-ngoai-trang/attack.png). Chưa mở cửa sổ game. Nối kho đồ và HUD ở phần riêng.

### Yuji · 29/12/2026

- [So sánh tám ô bằng CPU](../.codex-attachments/tam-ky-nang/yuji/comparison.png). Đã tăng ánh sáng và tia phía sau cho ô 1–3, 5–7. Vệt đá theo giày, chỉ lóe trên địch có trong danh sách trúng. `check_yuji_fx.gd` đạt cả ca hủy đá khi bật ô 4. [Đo lệnh vẽ cả tám chiêu với ô 4](../.codex-attachments/tam-ky-nang/yuji/cpu.log) trong Godot ngầm, trung vị lớp sau 0,09–0,82 ms và lớp trước tối đa 0,09 ms. Có đỉnh 8,36 ms ở phân vị 95 khi chạy nhiều bài thử, chưa đo GPU.
- [Ô 8 Hắc Thiểm Liên Kích](../.codex-attachments/tam-ky-nang/yuji/yuji-8.gif) hạ thấp người, đấm chéo, móc lên rồi dồn vai vào đòn cuối ở 1,32 giây. [Tia đen viền đỏ](../characters/yuji/charged_fx.gd) dày dần quanh tay. Đã thử cùng hào quang ô 4, chỉ lan một lần ở nhịp cuối khi có địch ở gần. [Bản xem trước bằng CPU](../.codex-attachments/tam-ky-nang/yuji/skill-8.png).
- [Ô 7 Phá Địa Quyền](../.codex-attachments/tam-ky-nang/yuji/yuji-7.gif) giơ tay đến 0,24 giây, nện đất lúc 0,34 giây và đứng lại lúc 0,84 giây. [Vết nứt và đá bật](../characters/yuji/skill_fx.gd) từ nắm đấm tới rìa vùng quanh mục tiêu, theo bán kính gốc 260 hoặc nhánh mở rộng.
- [Ô 6 Liên Hoàn Quyền](../.codex-attachments/tam-ky-nang/yuji/yuji-6.gif) đổi tay năm lần, hạ thấp hai đòn giữa rồi móc lên. [Khớp tay](../characters/yuji/moves.gd) dẫn vệt xanh. [Điểm lóe](../characters/yuji/painted_skills.gd) theo mục tiêu trúng, ẩn khi hụt, chuyển khu, hủy hoặc gục.
- Đạt Godot 4.5.1 `--headless --audio-driver Dummy --script res://tools/check_yuji_fx.gd`, `check_stand.gd` hai hướng ở 30/60/120 Hz, `check_eight_skills.gd -- --class=brawler`, `check_structure.gd` và các ca chuyển động trong `check_campus.gd`. GIF so khớp và dáng đứng bằng CPU, chưa xem hiệu ứng trong cửa sổ game.

### Phản công boss · 29/12/2026

- [Todo](../world/zones/kyoto_woods/s07.tres) cần ba lần phản công trong ba sơ hở riêng. Hanami ở S08 và Mahito ở S18 còn 1 HP cho tới khi [đòn kết trúng lúc lộ sơ hở](../characters/enemies/forest_curse.gd). Mahito đang dùng nhịp chung 2,5 giây, chưa yêu cầu riêng Hắc Thiểm như storyboard.
- Godot 4.5.1 `--headless --audio-driver Dummy` đạt [check_openings.gd](../tools/check_openings.gd), `tools/check_boss_domain.gd -- --only=bosses` và toàn bộ [check_regions.gd](../tools/check_regions.gd). Đã thử đòn nhiều lần, đấu lại và tuyến S05–S19 của Yuji, Megumi. Ca dọn đợt quân mô phỏng từng sơ hở. Auto của mỗi lớp thử sáu chương S06, S09, S12, S14, S17, S19.

### Bản đồ · 29/12/2026

- Bản đồ thế giới chỉ người giao việc, nơi trả thưởng để mở khu tiếp theo và bãi săn còn cho kinh nghiệm nếu thiếu cấp. [Kiểm tra hướng dẫn từng chương](../tools/verify_region_ui.gd) đạt bốn lớp. Đã đo [1.770 nhãn](../.codex-attachments/tam-ky-nang/yuji/map-guidance.gd) ở mỗi cỡ 720p và 1080p cùng các ca bấm đi bộ, cổng và thu phóng. Lần chạy lại toàn bộ `verify_region_ui.gd` vướng `check_art` do S09 chưa có `characters/enemies/skins/eso.tres`.
- [Khu hiện tại và Lộ trình](../world/map/campus_map.gd) dùng chung [khung bản đồ thế giới](../world/map/atlas_panel.gd), [thanh thu phóng và vùng bấm](../world/map/region_atlas.gd). Bấm bản đồ nhỏ để xem khu và các nút đi tới mục tiêu hoặc cổng ở hàng dưới. Nhấn M để xem thế giới và Esc để đóng.
- Godot 4.5.1 `--headless --audio-driver Dummy --script res://tools/verify_region_ui.gd` đạt cả bốn lớp. Đã thử kéo, thu phóng, chuyển thẻ ở 720p và 1080p, đo 2.905 nhãn khung mỗi độ phân giải tại 31 khu. Các ca bấm sàn, quái, cổng, mốc đi bộ trong `check_campus.gd` và `check_structure.gd` đạt. Chưa xem trong cửa sổ game.

### Kiểm thử học chiêu và Auto · 29/12/2026

- Đã chạy ngầm ba ca [học kỹ năng, nạp save cũ và Auto sân tập](../check_campus.gd) với Godot 4.5.1 `--headless --audio-driver Dummy`. Cả ba đạt khi kiểm tra cả cấp nhân vật, giữ bốn ô mới chưa học ở save cũ và đặt lại hồi chiêu ô 4 trước khi chạy Auto.

### Panda · 29/12/2026

- **Ô 8 Tam Lõi Hợp Kích** đánh tay gần lúc 0,34 giây, chuyển sang tay xa lúc 0,74 giây và húc sừng lúc 1,18 giây. Ba bóng lõi dùng hình tại chỗ. Ánh khiên thu về ngực theo kết quả nhịp cuối. Đã thử cả ngắt giữa chuỗi và dùng lại.
- **Ô 7 Địa Chấn** nện hai tay lúc 0,42 giây. Dư chấn lúc 0,82 giây nối 11 vết nứt của vòng đầu, bán kính gốc tăng từ 240 lên 340. Đã kiểm tra cả mục tiêu chỉ trúng vòng ngoài và chạy thêm `check_classes.gd -- --only=moves` đạt.
- **Ô 6 Húc Sừng** lấy đà tới 0,12 giây, húc lúc 0,34 giây và đứng lại lúc 0,82 giây. Cặp sừng xoay theo cằm, vệt vàng kéo từ điểm xuất phát. Bài thử kiểm tra chân hãm, hướng, quái di chuyển và hai mục tiêu trên đường lao.

- **Ô 5 Thủ Thế** khoanh tay lúc 0,28 giây, giữ chân trụ và trở lại dáng nghỉ lúc 0,70 giây. Viền vai và cổ tay theo giảm sát thương trong bốn giây. [Bộ dựng hình](../characters/figure/fight_moves.gd) cho phép Panda đổi thứ tự tay mà không đổi dáng nghỉ.
- Đạt Godot 4.5.1 `--headless --audio-driver Dummy --script res://tools/check_panda_fx.gd`, `check_stand.gd` hai hướng ở 30/60/120 Hz, `check_eight_skills.gd -- --class=guardian`, `check_structure.gd` và các ca chuyển động trong `check_campus.gd`. GIF so dáng nghỉ và khớp bằng CPU. Chưa xem hiệu ứng trong cửa sổ game.

### Thi diệt quái · 29/12/2026

- [Cơ chế chơi đơn](../world/activities/activities.gd) có lượt 5 phút, tám dải cấp, chuỗi hạ quái, mốc thưởng theo ngày và kỷ lục riêng. [Bảng Hoạt động](../world/ui/activity_panel.gd) báo cần mở Phố ga Kawasaki và nhận thưởng S04. Chưa nối nút vào thi. Chiến bang hội và Chiến cá nhân vẫn đóng.
- `godot --headless --audio-driver Dummy --script res://tools/check_activities.gd -- --only=rules` đạt, gồm lưu cũ, chốt điểm, lỗi lưu, gục và trở về đúng chỗ. Kiểm tra ba thẻ trước và sau S04 ở 720p và 1080p đạt. Còn trường hợp hiếm chưa tính điểm nếu quái vừa hồi đã bị hạ trước lần cập nhật tiếp theo. Xem [API và bước tích hợp](../.codex-attachments/tam-ky-nang/THI-DIET-QUAI-API.md).

### Đồng hồ hiệu lực · 29/12/2026

- Bật chiêu 4 và dùng ấn để xem biểu tượng kèm thời gian dưới [HUD nhân vật](../world/ui/campus_hud.gd). Rê chuột để xem tên. Khi hết hiệu lực, biểu tượng tự ẩn và ô chiêu hiện số hồi còn lại. [Ô dùng nhanh](../world/ui/campus_shortcuts.gd) vẫn đếm hồi thuốc. Đã bỏ vòng tiến độ.
- `godot --headless --audio-driver Dummy --script res://tools/check_skill_bar.gd` đạt cả bốn lớp ở 720p và 1080p, gồm đổi phím, hiệu lực và hồi chiêu, năm hiệu ứng đồng thời, vị trí so với nhiệm vụ và nút. Chưa xem trong cửa sổ game.

### Hào quang chiêu 4 · 29/12/2026

- [Chiêu 4](../world/combat/combat_profile.gd) của bốn lớp duy trì 60 giây rồi mới bắt đầu [hồi 50–60 giây](../world/combat/campus_combat.gd) tùy cấp kỹ năng và chỉ số giảm hồi. Hiệu ứng bỏ qua hồi chiêu không áp dụng cho ô 4. Chí mạng chỉ rút ngắn thời gian hồi của ô này sau khi hào quang tắt. Đổi khu giữ cả hai [đồng hồ](../world/combat/skill_bar.gd).
- [Hào quang](../characters/figure/energy_aura.gd) cao hơn 36% khi duy trì, ôm hai bên người, nối trên đầu và có dải sáng vòng qua trước chân. [Ngọn lửa](../characters/figure/energy_aura.gdshader) thay đổi theo lớp. Yuji có tia điện xanh, Megumi có bóng đen cuộn xanh ngọc, Nobara có tinh thể hồng đỏ, Panda có sóng vàng.
- Đã đạt `godot --headless --audio-driver Dummy --script res://tools/check_skill_bar.gd` ở 720p và 1080p, `check_eight_skills.gd` (Auto 130 giây mỗi lớp), `check_builds.gd`, `check_structure.gd` và các ca hồi chiêu, hào quang, Megumi, bảng kỹ năng, thành thục và sát thương trong `check_campus.gd`. Chưa thử lại các trận boss dài với nhịp hồi mới.
- [GIF thử](../.codex-attachments/aura-four/aura-tall.gif) dựng bằng WebGL từ shader và khung nhân vật. Khung đầu khớp sau 1,35 và 2,70 giây. Chưa mở cửa sổ game hoặc đo FPS.

### Dáng đá và chạy của Yuji · 29/12/2026

- [Mãn Tự Cước ô 5](../characters/yuji/moves.gd) dùng [tranh nghiêng riêng](../characters/yuji/source/kick.png) cắt thành chín mảnh bằng `cut_kick.gd`. Chân gần đá chếch 18,4°, chân xa trụ, một tay thủ cằm và một tay thu về hông. Chạm lúc 0,24 giây, về đứng lúc 0,60 giây, bán kính 215. Ô 6–8 còn dùng động tác tạm.
- [Dáng chạy](../characters/yuji/run_pose.gd) hạ gót sau của Yuji để thấy cẳng chân. Giữ nhịp tiếp đất, tốc độ và dáng chạy ba lớp còn lại. Yuji và Megumi giữ [tỉ lệ thân, tay và chân đã duyệt](../characters/yuji/skins.gd).
- Đã đạt `godot --headless --audio-driver Dummy --script res://tools/check_stand.gd`, `check_structure.gd`, `check_eight_skills.gd` và các ca tài nguyên, di chuyển tám hướng, combo, kỹ năng, trúng đòn trong `check_campus.gd`. Đã đối chiếu 31 khung đá với bản duyệt. Chưa chạy trọn bộ hồi quy. Chỉ thử ngầm đến khi người dùng yêu cầu mở game.

### Tám ô kỹ năng

- [Thanh kỹ năng](../world/combat/skill_bar.gd) dùng chung điều kiện mở, năng lượng, hồi chiêu và cách kích hoạt cho bốn lớp. Ô 5–8 của Megumi lần lượt là Thỏ, Voi, nghi thức và lãnh địa. Có thể bấm ô hoặc đổi phím trong Cài đặt.
- Godot 4.5.1 chạy ngầm đạt `godot --headless --audio-driver Dummy --script res://tools/check_eight_skills.gd` cho bốn lớp, `tools/check_skill_bar.gd`, `tools/check_stand.gd`, `tools/check_structure.gd` và `check_combat_profile()` trong `check_campus.gd`. Một số chiêu mới còn dùng động tác tạm. Chưa kiểm tra trong cửa sổ game.

### Dáng đứng nghỉ của bốn lớp

- [Dáng đứng ba phần tư](../characters/figure/stand.gd) của cả bốn lớp dùng chung chu kỳ 1,35 giây, nhún mỗi 0,675 giây. Mỗi lớp giữ biên độ riêng và hai bàn chân đứng yên. Nhịp mới đã qua `tools/check_stand.gd` và các ca chuyển động của Yuji, Megumi trong `check_campus.gd` chạy ngầm. [GIF thử trên máy](../.codex-attachments/idle-stand/yuji-side/four-idle-135.gif) có 45 khung. Bốn tranh gốc ở [source](../characters/figure/source/) dùng chung một atlas 33 mảnh. Panda cao khoảng 103% Yuji. Màn chọn lớp, bảng nhân vật và hồn hồi sinh dùng cùng tạo hình.
- Thử chạy rồi thả phím, đánh khi đứng hoặc đang chạy và chờ nhân vật thu về. Godot 4.5.1 chạy ngầm đạt `godot --headless --audio-driver Dummy --script res://tools/check_stand.gd` ở hai hướng, 30/60/120 Hz, cùng `check_campus.gd` và ba bài `check_classes`, `check_entrance`, `check_structure` trong `tools/`. Chưa mở cửa sổ game. Các đòn mới vẫn đang làm riêng.

### Trang bị khi thử Auto với boss

- [Bài thử Auto](../tools/check_boss_domain.gd) mặc đồ cửa hàng theo cấp. Chạy `godot --headless --audio-driver Dummy --script res://tools/check_boss_domain.gd -- --only=auto-bosses`, thêm `--bare` để đối chứng khi không mặc đồ và không cộng điểm. Claude chạy đạt cả `--only=auto` và `--only=auto-bosses` với bốn lớp mặc đồ trên bản chép từ `e8aad44`.

### Luật phó bản và điểm hạ boss

- Sáu [phó bản](../world/dungeons/dungeons.gd) dùng chung 30 phút cho hai ải quái và một ải boss. Khi boss còn sống, sau 5 giây kể từ lúc sạch quái ải 1, cả nhóm hồi sinh với 110% máu. Mỗi lần sau tăng thêm 10% máu gốc, tối đa 500%. Hạ boss nhận 10, 15, 20, 25, 30 hoặc 40 điểm theo dải cấp. [Đổi thưởng](../world/dungeons/point_shop.gd) hoàn lại cả điểm và vật phẩm khi lưu lỗi.
- Godot 4.5.1 chạy ngầm đạt `tools/check_dungeons.gd -- --only=rules` và `tools/check_boss_domain.gd -- --only=bosses`. Claude đo Auto trên bản chép từ `e8aad44` thắng 24/24 lượt có bù máu và 11/12 lượt không bù máu. Yuji cấp 75 thua khi tắt tự uống thuốc.

### Ijichi · Phó bản cá nhân và đổi điểm

- Bấm [Ijichi](../world/ui/dungeon_panel.gd). **Cá nhân** chọn sẵn dải cấp. Hai ải quái và một ải boss dùng chung 30 phút. Khi boss còn sống, HUD hiện số lần quái ải đầu hồi sinh và mức tăng HP. Hạ boss rồi chọn **Đổi điểm** để chọn món và số lượng theo [bảng giá](../world/dungeons/point_shop.gd). **Tổ đội** chưa mở.
- Godot 4.5.1 đã qua `godot --headless --audio-driver Dummy --script res://tools/check_dungeon_panel.gd` ở 720p và 1080p. Đã bấm năm thẻ, kiểm tra chữ trên HUD, thiếu điểm, lỗi lưu, nạp lại, chuyển ải, hết giờ, trả điểm một lần và về trường. Chưa xem trong cửa sổ game.

### Ám Ế Đình Viên và giải đấu sức mạnh

- [Boss giải PvE](../world/campus.gd) không rơi đồ ở nửa máu hoặc khi bị hạ. Đã chạy ngầm [check_tournament_loot()](../check_campus.gd) với Godot 4.5.1, kiểm tra cả ba trận cấp 45, Yên và mảnh Lãnh địa cuối giải, đồ rơi từ boss phó bản thường và Rừng trúc.
- Đạt cấp 40 và nhận thưởng S09. Bấm Ijichi, thắng phó bản đúng cấp hoặc giải PvE để nhận 8 mảnh mỗi lượt, tích tối đa 40 theo nhân vật. Giải đấu có ba trận trong tám phút, trừ một lượt duy nhất trong ngày khi vào. Bốn lớp được tích mảnh. Riêng Megumi đổi 40 mảnh ở thẻ **Lãnh địa** để học vĩnh viễn.
- Chạm **ô 8** của Megumi trong khu chiến đấu. Khi chưa học, ô này hiển thị điều kiện và số mảnh. Tốn 50 chú lực, kết ấn 1,2 giây, mở 12 giây với sáu nhịp sát thương, hồi 180 giây. Auto dùng khi có boss hoặc ít nhất năm địch trong tầm. [Tiến độ](../world/progression/player_domain.gd) · [Điều phối](../world/ui/dungeon_panel.gd) · [Chiến đấu](../characters/megumi/forest_farm.gd) · [Hiệu ứng](../characters/megumi/domain_fx.gd).
- Đã qua `godot --headless --audio-driver Dummy --script res://tools/check_player_domain.gd -- --only=rules`, `check_campus.gd`, hai nhóm luật và boss trong `check_boss_domain.gd`, cùng luật phó bản. Đã kiểm tra 720p và 1080p, save cũ, lỗi lưu, thoát trận, đổi khu và hồi chiêu. Chưa mở cửa sổ game. Đã tách kiểm thử khỏi phần cửa hàng điểm và quái hồi sinh đang làm song song.
- **Cân bằng giải PvE** tại `934f2ea`. [Dải 60](../world/dungeons/tournament_60.tres) dùng cấp 61. [Dải 70](../world/dungeons/tournament_70.tres) dùng cấp 70, bỏ giáp nên không hiện “Lộ sơ hở”. Giữ ba trận, 480 giây và thưởng. Claude đo Panda Auto cấp 63 và 73 qua giải trong 385 và 381 giây, trước đó đều hết giờ. Chạy lại bằng `godot --headless --audio-driver Dummy --script res://tools/check_player_domain.gd -- --only=guardian`.

### Phím mở bảng

- **B/I** mở Túi đồ, **C** mở Nhân vật, **K** mở Kỹ năng. Bấm lại để đóng, đổi trực tiếp giữa Túi đồ và Nhân vật. [Phím đã gán](../world/settings/campus_bindings.gd) giữ nguyên trừ B, C, K. Thuốc CE mặc định dùng **G**, HP dùng **H**.
- Godot 4.5.1 chạy ngầm đạt [check_panel_keys(), check_bindings(), check_binding_panel() và check_npc_services()](../check_campus.gd) trên bản tách riêng trước khi ghép tám ô. Đã thử phím cũ trùng, G đang dùng, gán lại, lỗi lưu, chặn khi xem bảng khác hoặc nói chuyện.
- [Tám ô](../world/settings/campus_bindings.gd) dùng 1–8, đánh thường riêng. Giữ vị trí bốn chiêu và phím vật phẩm cũ. Ma Hư La ở ô 7 của Megumi. Chạy lại ngầm đạt ba bài phím và [check_player_domain_ui()](../check_campus.gd) ở 720p và 1080p với chạm ô 8 và đổi sang phím Z. Các chiêu thiếu dữ liệu chiến đấu vẫn khóa.

<a id="khu-giao-vien"></a>
### Khu giáo viên và dịch vụ vùng

- Nhận thưởng S04 từ Gojo để mở Phố ga Kawasaki. Chọn [Hoạt động](../world/ui/activity_panel.gd) → tên hoạt động → **Đến gặp giáo viên**. Nhân vật đi qua từng cổng đến Mori Ren, Fujii Kaede hoặc Ono Gaku. Bấm từ xa để đi tới đúng người và mở hội thoại.
- [Sáu nhân viên](../characters/npcs/field_staff.png) dùng [hình gốc mới](../.codex-attachments/npc-services/PROMPT.md). Kudo Aya giao việc săn, Arai Chiyo bán đồ, Ijichi lo phó bản. Sau S13, Takeda Ryo và Kudo nhận báo cáo và giữ hồ sơ. Arai thay Maki sau S16. Takeda giữ sổ tay của Nanami từ S18. Giữ mã dịch vụ cũ trong [từng vùng](../characters/npcs/haven_staff.gd).
- Godot 4.5.1 chạy ngầm đạt [kiểm tra hình, hướng, lối đi, khóa S04, bấm gần và xa, phó bản](../check_campus.gd), `tools/check_regions.gd -- --only=saves`, `tools/check_dungeons.gd -- --only=rules`, `tools/verify_region_ui.gd` cho bốn lớp và `tools/check_structure.gd`. Ảnh mẫu dựng từ dữ liệu vị trí, chưa mở game.

### Pha boss và Cẩm nang trang bị

- `443f7c3` nâng [tầm mở pha của boss](../characters/enemies/forest_curse.gd) từ 495 lên 560 để theo kịp Nobara. Giữ tầm sát thương và thời gian báo đòn. Claude đã chạy `check_boss_domain.gd -- --only=bosses` trên cây chính, `check_classes.gd` và `check_kiting.gd` trên bản chép. Chưa thử lại Auto ở sáu phó bản với tầm mới.
- `ef3e071` tách [Gear.possible_pieces()](../world/equipment/hunt_equipment.gd) cho [Cẩm nang](../world/ui/handbook_catalog.gd) và hàm rơi đồ cùng tra theo lớp, ô và độ hiếm. Claude đối chiếu 200 lần rơi mỗi tổ hợp và chạy đạt `check_gear_progression.gd`.
- Đã chạy `godot --headless --audio-driver Dummy --script res://tools/check_skill_bar.gd` ở 720p và 1080p trên bản tách riêng UI. Bốn lớp đều qua kiểm thử tám ô bằng phím và chạm, chuyển bản lưu cũ, mở Cẩm nang mà không đổi lượt rơi đồ, đối chiếu trang bị theo độ hiếm và trở lại đúng trang đồ rơi của boss.

### Sát thương lan của bốn lớp

- [Hắc Thiểm và Kích Chấn Chưởng](../world/combat/campus_combat.gd) lan 35% tới ba địch, Cộng Hưởng 25% tới hai địch, mỗi cú cắn Ngọc Khuyển 20% tới một địch. Xem tỉ lệ trong bảng Kỹ năng. [Hiệu ứng](../characters/figure/splash_fx.gd) chỉ hiện khi trúng địch phụ.
- Đã qua `godot --headless --audio-driver Dummy --script res://tools/check_area_skills.gd` và `check_splash_fx()`. Đã kiểm tra nhánh đòn phụ của Panda, mục tiêu ghim đinh, cú cắn thật và xóa hiệu ứng khi đổi khu. Chưa xem hình trong cửa sổ.
- Đã cập nhật [bài thử Cộng Hưởng](../tools/check_classes.gd) để đo hai mục tiêu gần, một mục tiêu xa và số đinh còn lại. Tổng hợp các lượt chạy ngầm đạt 20/20 bài [mục 09](../QUY-CHUAN-CODING.md#tests). Phép đo thời gian giải đấu ở trên chạy riêng.

### Ánh sáng sáu khu

- [Bộ chỉnh màu nền](../world/zones/campus_grade.gdshader) nhận `floor_light` từ từng khu. Bù sáng vùng tối và giảm độ rực dọc lối đi, giữ nguyên tranh nguồn. Khi Jogo mở Lãnh địa, lớp chỉnh màu tạm tắt.
- Godot 4.5.1 với `--headless --audio-driver Dummy` đã qua `check_zones()`, `check_station()`, `check_jogo()` trong [check_campus.gd](../check_campus.gd) và `tools/verify_region_ui.gd`. Đã thử hồi sinh, đấu lại và về trường. Chưa xem hình trong cửa sổ game theo yêu cầu.

### Đã xong · Nhịp chuyển động bốn lớp

- [Dáng nghỉ](../characters/yuji/moves.gd) từ 4,8 còn 3 giây mỗi vòng. [Nhịp bước](../characters/yuji/run_pose.gd) nhanh hơn 11% theo cùng quãng đường. [Hào quang chiêu 4](../characters/figure/energy_aura.gd) tăng từ 12 lên 18 khung lửa mỗi giây, đồng bộ hai lớp lửa và viền sáng. Giữ tốc độ di chuyển, nhịp đánh, thời lượng và hồi chiêu.
- Chạy `./play.ps1`, đứng yên, chạy ngang hoặc chéo, thả phím rồi dùng chiêu 4. Godot 4.5.1 `--headless --import` và [18 lượt mục 09](../QUY-CHUAN-CODING.md#tests) đạt. Đã kiểm tra tám hướng ở 30/60/120 Hz, [hào quang bốn lớp](../.codex-attachments/motion-pace/aura2.png) và [lúc tắt](../.codex-attachments/motion-pace/aura5.png). So sánh Yuji với `d2b6030` ở [tốc độ thật](../.codex-attachments/motion-pace/truoc-va-sau.mp4) và [nửa tốc độ](../.codex-attachments/motion-pace/cham.mp4).

### Đã xong · Máu boss và sát thương cấp 1–80

- [Bảng cân bằng](../world/progression/build_rules.tres) và [công thức](../world/combat/campus_combat.gd) áp dụng cho mục tiêu có cấp. [22 trận](../.codex-attachments/combat-balance/mau-boss-1-80.csv) từ 100.000 HP ở Sân phong ấn tới 25 triệu HP của Sukuna. Save giữ HP còn lại và mốc thưởng 10.000 sát thương. Cọc tập và vật thể nhiệm vụ giữ nguyên.
- [Sát thương trung bình mỗi đòn thường](../.codex-attachments/combat-balance/don-thuong.csv) trong ba nhịp đầu lên boss đồng cấp, chưa buff, loại chí mạng và đòn phụ. Cấp 1 không đồ đạt 642–647. Cấp 80, tiềm năng đánh boss, sáu món Thần thoại +15 và ngọc cấp 10 đạt 36.431–39.677. Sát thương thực phụ thuộc nhịp đánh, dòng phụ và thủ mục tiêu. Chí mạng và kỹ năng có thể vượt 40.000. [Hút máu](../world/combat/campus_combat.gd) quy đổi riêng.
- Chạy `./play.ps1`, thử Auto ở Rừng trúc rồi qua Sân phong ấn. Sau S17, chọn Sukuna ở Giao lộ để xem [số HP và sát thương](../.codex-attachments/combat-balance/live-1920.jpg). Đã xem ở 720p và 1080p, kiểm tra 80 cấp × 4 lớp và [320 ca EXP](../.codex-attachments/combat-balance/hp.gd).
- Godot 4.5.1 `--headless --import` và [18 lượt mục 09](../QUY-CHUAN-CODING.md#tests) đạt, 0 ERROR. Với [đồ cửa hàng](../tools/combat_loadout.gd), Panda cấp 73 qua phó bản cuối trong [249–292 giây](../.codex-attachments/combat-balance/recheck.log), sát giới hạn 300 giây. Bài đo tốc độ bù đầy HP. Nhân vật không mặc đồ và chưa cộng điểm có thể hết giờ ở các ải cuối.

### Đã xong · Độ mờ HUD ở sân trường

- [Bảng nhiệm vụ và tổ đội](../world/ui/campus_quest_panel.gd) hiện 18% khi che người chơi, 50% khi chỉ che NPC và 100% khi rê chuột hoặc không che ai. Bấm vào hàng có NPC phía sau vẫn chọn NPC.
- `./play.ps1` vào sân trường, đi ngang hàng NPC, rê chuột, đổi thẻ và thu gọn từng bảng. `godot --headless --script res://check_campus.gd` chứa `check_panel_opacity()` ở 720p và 1080p. Đã chạy riêng ca này và `check_school_services()`, cả hai đạt. [Ảnh trong game](../.codex-attachments/campus-hud-opacity/quest-50-720.png).

### Đã xong · Hiệu ứng kỹ năng và pha đặc biệt của boss

- [Tên chiêu boss](../world/combat/combat_target.gd) dịch sang trái vừa đủ tránh [bản đồ nhỏ](../world/ui/campus_hud.gd). Mở pha Sukuna ở Giao lộ rồi thu gọn bản đồ để kiểm tra. Đã xem [720p](../.codex-attachments/boss-label/title-1280-open.jpg) và [1080p](../.codex-attachments/boss-label/title-1920-open.jpg). `check_boss_title()` trong [check_campus.gd](../check_campus.gd) thử cả hai trạng thái.
- Claude đã xác nhận hiệu ứng biến mất khi trận bị đóng ở `1042521`. Với GTX 1650 Max-Q và giới hạn FPS tắt, pha Sukuna đạt trung bình 101 FPS ở 720p và 107 FPS ở 1080p trong một lượt đo. Chưa đo riêng chi phí từng hiệu ứng.
- [Cơ chế](../characters/enemies/story/boss_domain.gd) và [hiệu ứng](../characters/enemies/story/boss_fx.gd) dùng chung thời điểm báo đòn và gây sát thương. Ở 50% HP, mỗi boss có một lượt mở pha. Sukuna và Mahito mở Lãnh địa. Todo đổi chỗ rồi đánh một nhịp, Toji dùng chú cụ hai nhịp, Hanami làm rễ trồi bốn đợt. Ba pha này là thiết kế riêng của game.
- [Hiệu ứng boss](../characters/enemies/story/boss_fx.gd) bỏ vòng hitbox và nền tô kín. Đòn nhắm thẳng tụ ở tay hoặc chú cụ, chạm điểm đã chốt rồi bung AOE. [ForestCurse](../characters/enemies/forest_curse.gd) tách lớp dưới chân và trước nhân vật. Giữ nguyên mục tiêu, bán kính, sát thương và thời điểm trúng.
- [Vệt sáng chỉ hướng](../characters/enemies/enemy_fx.gd) hiện khi gồng rồi tắt lúc ra đòn. Đòn đập đổi hướng khi boss đổi mục tiêu. [Đặc cấp Eishu](../world/zones/eishu/finger_bearer/finger_bearer_skills.gd) khóa 3 hoặc 5 hướng Liên xạ. Chú lực đạn của Đặc cấp và Hỏa trùng của [Jogo](../world/zones/jogo/trial_fx.gd) bám mục tiêu tới lúc phóng. [Clip tám tình huống](../.codex-attachments/boss-aim/aim.mp4) có cả né đòn đập và Phun trào.
- Chạy `./play.ps1`. Sau khi trả S17, chọn Sukuna ở Giao lộ Shibuya và đánh xuống 50% HP. Di chuyển khi boss tụ lực, lùi xa để tránh các nhịp chém. Todo, Hanami, Toji và Mahito lần lượt ở S07, S08, S11 và S18. [Clip năm boss](../.codex-attachments/boss-aim/five.mp4) dùng dữ liệu thử, phóng gần để xem chiêu.
- Godot 4.5.1 đạt import và 18 lượt ở [mục 09](../QUY-CHUAN-CODING.md#tests), gồm [check_boss_shots()](../check_campus.gd) và hai nhóm `--only=rules`, `--only=bosses` trong [check_boss_domain.gd](../tools/check_boss_domain.gd). Đã kiểm tra vẽ lại khi đổi mục tiêu sang thức thần và dọn hiệu ứng khi thua phó bản Mahito, Hanami. Sau hồi sinh tại chỗ, đòn đập tiếp tục gồng vào điểm cũ khi hết 2 giây bảo hộ. Pha đặc biệt bị hủy. Auto chưa tự né pha này.
- **Đề xuất cho người chơi** · Mở ở cấp 40 sau khi trả S09, làm mẫu Ám Ế Đình Viên của Megumi. Thắng phó bản đơn để nhận 8 mảnh mỗi lượt, đủ 40 mảnh thì đổi kỹ năng. Giải đấu sức mạnh PvE cũng thưởng cùng loại mảnh, người chơi có thể kết hợp hai đường kiếm. Đây là hướng thiết kế đang chờ duyệt.

## Kết quả kiểm thử

- Claude xác nhận 17/17 bài đạt. 16 bài đạt ở `a2e5e57`. Sau khi cố định khung nhìn `check_shrine()` ở 1920×1080 để tránh bấm trúng Shoko, `check_campus.gd` đạt ở `c4f26bc` trong 179 giây, mã thoát 0, không có ERROR hay Assertion failed. Hai bản dùng cùng mã game.

## Chuyển động của năm boss

- [Clip so sánh](../.codex-attachments/npc-hd/boss-layers.mp4) đặt Sukuna, Todo, Toji, Hanami và Mahito cạnh nhau. [Cảnh Sukuna tung chiêu](../.codex-attachments/npc-hd/corner-layer-hit.png) chụp trong game với dữ liệu thử sau S17. Dùng `./play.ps1` để vào game.
- [Chuyển động](../characters/enemies/story/layers/motion.gd) gồm thở, bước luân phiên, đánh thường và tung chiêu theo nhịp giao chiến cũ. Để cắt lại, trong `characters/enemies/story/layers/` chạy từng `source/cut_*.gd` bằng Godot từ gốc dự án, rồi chạy `tools/figure/pack.gd` với hai đối số `source/art` và `parts` theo đường dẫn đầy đủ từ `res://characters/enemies/story/layers/`. Chỉ lưu atlas và mã cắt vào Git.
- Claude xác nhận `a52d78d` đạt cả 30 ca chân trụ ở 30, 60, 120 FPS với ngưỡng 0,05 px. Sát thương và thời điểm trúng của năm boss khớp bản trước khi tách lớp. `check_regions` phần lưu, Yuji và Megumi, `check_classes` phần luật và động tác, `check_structure` và `check_panda_fx` đều không có ERROR.
- Đã cắt lại [viền vai Todo, lưng Sukuna và nếp quần Toji](../.codex-attachments/npc-hd/edges.png) trong `layers/source/`, đóng gói, import và xem ảnh phóng lớn. Claude xác nhận ba chỗ đã sửa ở `a2e5e57`. Còn một nét mảnh ở hông sau Sukuna khi phóng lớn.

## Megumi · Đòn gối, đá và kiểm thử

- [Chuyển động](../characters/megumi/motion.gd) và [sân tập](../characters/megumi/practice.gd) dùng chung cho game. Tầm bước hình của đòn gối đổi từ 112 sang 167 px. Bóng, vòng dưới chân và hai lớp hào quang theo cổ chân trụ khi nhấc chân. Giữ nguyên vị trí chiến đấu, sát thương và thời điểm trúng.
- [check_campus.gd](../check_campus.gd) nạp cảnh trước các script dùng chung từ `fabde8b`. Đặt lại `yard.elapsed` trước mỗi hướng để đo nhịp thở từ cùng một pha. Claude đã chạy trọn bài trên bản sao `5cc0067` có hai thay đổi này, không có ERROR.
- Trên main, kiểm tra cú pháp đạt. Đã xem [ảnh cách quái 150 px](../.codex-attachments/npc-hd/corrected.png) khi bật và tắt hào quang. Claude đã xác nhận `check_campus`, `check_classes`, `check_kiting` đạt ở `10beafc` và xem bóng cả hai hướng. Dùng `./play.ps1 -Megumi` để thử combo ở sân tập.

## Đối thủ cốt truyện và Giao lộ Shibuya

- Chạy `./play.ps1`. Ở S07, thua Todo thì đấu lại tại chỗ, không tốn bùa. `StoryDirector.enter()` trả HP cũ nếu bỏ trận tập. Claude đã xác nhận Yuji và Megumi rời trận sau khi thua, quay lại vào thẳng Todo ở `43204cd`. Todo không rơi đồ. S08 phá hai gốc rễ rồi cầm chân Hanami. S11 đấu Toji trong hồi ức. Các chương đã xong có thể đấu lại. Hai phó bản tương ứng cũng dùng Hanami và Toji. Đã tăng kích thước Mahito. Xem [bốn boss](../.codex-attachments/npc-hd/four-boss.png) và [hiệu ứng](../characters/enemies/story/duel_boss.gd).
- [Sukuna ở góc trên bên phải](../.codex-attachments/npc-hd/corner.png), tách khỏi đường săn. Auto và thức thần Megumi bỏ qua khi tìm mục tiêu, kể cả khi hết quái thường. Bấm chọn Sukuna trước rồi bật Auto để chủ động đấu. Đòn đánh lan vẫn có thể trúng boss. Khi đồng hồ máy bị chỉnh lùi, bộ đếm đang chạy không tăng, khi nạp lại tối đa 20 phút.
- Sau khi trả S17, bấm dòng Sukuna ở Trạm chỉ huy rồi tại Giao lộ Shibuya. Boss 15 ngón cấp 75 lấy HP từ [bảng cân bằng](../world/progression/build_rules.tres) khi xuất hiện mới. Trận lưu dở giữ nguyên số HP còn lại tới lần hồi tiếp theo. Mốc thử 10.000 sát thương tự thưởng 10.000 Yên một lần. Hạ boss mới bắt đầu đếm 20 phút thực. [Tiến độ](../world/story/sukuna_hunt.gd) riêng từng nhân vật, giữ máu và hạn hồi qua đổi khu hoặc thoát game. Save cũ không cần khóa `sukuna`.
- Claude xác nhận `d1fecf3` đạt bảy ca save thật và `check_regions.gd -- --only=saves`, 0 ERROR. Save thiếu mục Sukuna hoặc HP = -1 vào trận đầy máu. Save ghi 40.000 HP và 0 sát thương vẫn giữ 40.000 tới lần hồi kế tiếp. Hạn hồi và thưởng một lần đều đúng.
- Ở cấp 80 với bộ đồ tối đa đã thử, Yuji, Megumi, Nobara và Panda bật Auto [đấu riêng Sukuna 25 triệu HP](../.codex-attachments/combat-balance/solo.log) lần lượt mất 45,6 / 54 / 33,4 / 92,6 giây. Cả bốn [qua phó bản 70–80](../.codex-attachments/combat-balance/survive.log) trong 52–85 giây. Hai phép đo này chỉ dùng hồi máu trong game.

## Chạy thẳng bằng W hoặc S

- [Dáng chạy chung](../characters/yuji/run_pose.gd) của bốn lớp giữ sải chân như chạy chéo khi đi lên hoặc xuống. Chân trụ bám theo hướng đi thật. Giữ nguyên hướng mặt gần nhất, tốc độ và đường di chuyển.
- Chạy `./play.ps1 -Megumi`, giữ W hoặc S rồi nhấn và nhả A/D. Đã kiểm tra cú pháp và xem [clip so sánh cục bộ](../.codex-attachments/megumi-restyle/vertical.mp4). Claude đo cả bốn lớp ở sáu thời điểm chuyển giữa W/S và chạy chéo. Hướng mặt đúng, độ trượt chân trụ tối đa 0,000122. Đã xem từng khung của Yuji, ba lớp còn lại mới đo bằng số.

## Megumi dùng bộ hình đã duyệt

- Chạy `./play.ps1` rồi chọn Triệu hồi sư hoặc dùng `./play.ps1 -Megumi` cho sân tập. [Chuyển động](../characters/megumi/motion.gd) và [các đòn](../characters/megumi/moves.gd) dùng 52 mảnh từ [sáu tranh](../characters/megumi/source/). Hình dùng chung khi chọn lớp, mở túi, ra sân, gục và hồi sinh. Đã thay chân dung và bỏ hai bộ khung pixel cũ. Bước tới khi đánh chỉ dịch hình, không đổi vị trí chiến đấu.
- Khi cần đóng gói lại, chạy sáu lệnh cắt `cut_*.gd` trong thư mục nguồn theo [mục 15](QUY-CHUAN-VE.md#figure-art). Dùng `tools/figure/pack.gd` rồi import. `cut_guard.gd` xuất cả chân dung. Đo bằng `tools/figure/measure.gd -- megumi`. Thân và chân ngang dáng chạy, đầu lệch tối đa khoảng 3%. Diện tích nắm tay và giày ở một số góc lệch trên 15% khi đo theo màu, giữ hình đã duyệt.
- Đã kiểm tra cú pháp, import, đóng gói lại trùng ảnh, xem màn chọn lớp, túi đồ, sân trường và [clip sân tập cục bộ](../.codex-attachments/megumi-restyle/practice.mp4). Claude xác nhận HUD, túi đồ, bảng nhân vật và chọn lớp ở 720p và 1080p, cùng nghi thức và Auto. Ở khu 28 với một mục tiêu và bỏ giới hạn FPS, Megumi đạt trung bình 162–186 FPS ở 1080p và 222–241 ở 720p.

## Ping và FPS

- Chạy `./play.ps1` rồi vào sân trường. Góc dưới trái [HUD](../world/ui/campus_hud.gd) hiển thị FPS và ping mỗi giây. Game hiện chạy cục bộ nên hiện **PING —**. Chỉ đọc độ trễ khi có kết nối máy khách ENet.
- Đã xem ảnh 1080p. Claude xác nhận `check_campus.gd` đạt, ô không chạm thanh EXP ở 720p, 4:3 và màn siêu rộng, ẩn khi mở bảng. Chưa thử ping với máy chủ ENet thật.

## Đục tối đa sáu lỗ mỗi món

- Chạy `./play.ps1` rồi vào **Cường hóa → Đục lỗ / Khảm**. Xem [quy tắc](storyboard/character-classes.md#c07). Claude xác nhận cả 5 bài liên quan đạt trên `de1d6d3`. Save `7e96f21` giữ ngọc cũ ở cả sáu phẩm, đục tiếp đủ sáu lỗ và lưu lại được. Trượt mất đúng phí, bấm đúp không trừ thêm.
- Ở cấp 80, khảm đủ ngọc cao nhất tăng công 37–42% so với không ngọc trên Yuji và Megumi. Chưa đo ảnh hưởng tới độ khó boss. Thần thoại có sẵn ba lỗ nên chi phí trung bình để đủ sáu lỗ thấp hơn Sử thi.

## Hình toàn thân khi tạo và chọn nhân vật

- [Màn chọn lớp](../world/ui/entrance/class_preview.gd) và túi đồ dùng chung [dáng nghỉ theo lớp](../world/ui/character_preview.gd). Đã thay ảnh tròn ở giữa bằng mô hình toàn thân của Nobara và Panda. Giữ ảnh nhỏ trong danh sách.
- Chạy `./play.ps1`, đăng nhập, chọn nhân vật đã lưu hoặc ô trống. Claude xác nhận `tools/check_entrance.gd` và `tools/check_classes.gd` đạt trên `3fd4b31`. Màn tạo dựng đủ bốn lớp ở 720p và 1080p. Màn chọn nhân vật đã lưu mới kiểm tra tự động.

## Cường hóa một lượt và ×5

- Chạy `./play.ps1`, mở **Cường hóa** hoặc từ **Túi đồ → chọn trang bị → Cường hóa → Xem trước / Cường hóa ×5**. [Cửa sổ](../world/ui/inventory/campus_forge.gd) có lọc đồ đang mặc, thẻ tẩy dòng và đục lỗ / khảm. [Bảng so sánh](../world/ui/inventory/forge_preview.gd) hiển thị chỉ số, xác suất và phí cho hai lựa chọn.
- [Gói ×5](../world/equipment/hunt_economy.gd) tính đủ Yên và đá năm lượt theo cấp ban đầu. Xác suất thành công là `1 − (1 − p)⁵`. Trúng ít nhất một lần thì tăng đúng một cấp, trượt cả năm giữ cấp. Lưu một lần, hoàn tác nếu lỗi. Giữ trần +15 và định dạng lưu cũ.
- Claude xác nhận cả 5 bài liên quan đạt trên `8d27a12`. Đã thử bốn lớp từ +0 tới +14, thiếu tài nguyên, hoàn tác khi ghi lỗi và thao tác cửa sổ ở 720p, 1080p. Từ +0 tới +2, một lượt đã chắc chắn thành công, ×5 vẫn thu đủ năm lượt.

## Bản chính · bốn nhân vật và trang bị theo lớp

- Đã gộp `thu/ngam-ban-nobara` đến `f6ab993b8c91` vào `main`. Mở `./play.ps1` ở gốc dự án. Nếu PowerShell chặn tệp, dùng `powershell.exe -NoProfile -ExecutionPolicy Bypass -File .\play.ps1` cho lần mở đó. [Màn tạo nhân vật](../world/ui/entrance/entrance.gd) có Yuji, Megumi, Nobara và Panda. Mỗi tài khoản vẫn có ba ô lưu.
- [Nobara](../characters/nobara/motion.gd) vừa di chuyển vừa bắn đinh bằng Space. Panda có bốn chiêu và hiệu ứng Lõi Khỉ đột màu vàng. [Hào quang chiêu 4](../characters/figure/energy_aura.gd) bao quanh cả bốn lớp. Đã sửa thứ tự vẽ của Megumi và lỗi shader khi chạy headless.
- **Cửa hàng → Trang bị** chọn sẵn lớp và khoảng cấp. [36 bộ](../world/equipment/shop_sets.gd) gồm 216 món, dùng [72 hình](../world/ui/art/shop_gear.png) theo lớp, ô và phẩm. Phẩm đổi ở cấp 10 và 30. [Bảng nhân vật](../world/ui/inventory/campus_character_panel.gd) và [hồn hồi sinh](../characters/yuji/respawn_effect.gd) dùng đúng hình Nobara và Panda. Đã ẩn đinh và vòng đỏ lúc hồn nhập lại.
- [Nhẫn](../world/equipment/hunt_equipment.gd) từ Sử thi trở lên của Yuji và Panda cộng công thể thuật, kể cả nhẫn đã lưu. Save không phân biệt nguồn rơi. Giữ nguyên ngọc, cường hóa và dòng phụ đã có. Chỉ đổi cách chọn dòng phụ khi mua mới. Tránh dùng bản cũ `25938eb` với save có đồ mới vì bản đó không đọc được mã món.
- Godot 4.5.1 nhập tài nguyên trên `main` không báo lỗi. Đã mở toàn màn hình từ thư mục gốc, cửa sổ vào Cao chuyên Tokyo và phản hồi. Claude báo `3fa15a3` đạt 17/17 bài, `01721ce` đã kiểm tra giao dịch 216 món và ảnh ở 720p, 1080p. Ảnh đối chiếu nằm tại `.codex-attachments/gear-portraits/` trong bản làm việc gốc.
- Claude đã xác minh nhẫn cũ, 216 món và [cân bằng](../tools/check_gear_progression.gd) ở +0, +7, +15. Cả bốn lớp đều có công và thủ của bộ cửa hàng thấp hơn trung bình 60 bộ Sử thi boss cùng bậc. Tỉ trọng sát thương chú thuật của Nobara và Panda tạm lấy 80% và 20%.
- Claude xác nhận `5f5fc2f` đạt 17/17 bài, không có dòng ERROR. Sau khi sửa [ra đòn lúc hồn đang nhập lại](../world/combat/class_arts.gd) ở `c6fb7c2`, [check_classes](../tools/check_classes.gd) đạt. Nobara và Panda hiện thân ngay khi đánh thường hoặc dùng chiêu 1, 4 sau hồi sinh. Chưa thử riêng chiêu 2, 3.
- Khi bỏ giới hạn 120 FPS, bật hào quang và có một quái, Claude đo thấp nhất 148 FPS ở 1080p và 156 FPS ở 720p trước khi thay hình Megumi. Chưa đo lúc đông quái. Tên quái và tên nhân vật có thể chồng nhau khi đứng sát.

## Tên game và thư mục lưu

- Tên hiển thị là **Jujutsu Kaisen 2D**. Trong [project.godot](../project.godot), giữ `config/use_custom_user_dir=true` và `config/custom_user_dir_name="Godot/app_userdata/Sakura Passage"` để `user://` tiếp tục trỏ tới tài khoản và nhân vật cũ.
- Godot 4.5.1 chạy ẩn trên cả hai nhánh. Đã đối chiếu đường dẫn trước và sau khi đổi tên, ba tệp trong `accounts` giữ nguyên nội dung. Chạy `--headless --script res://tools/check_entrance.gd` và `--headless --script res://tools/check_travel.gd` đều đạt.

## Cấu trúc theo khu và nhân vật

- Tra [31 khu và các thư mục](architecture.md#folders). Tệp riêng của khu nằm trong `world/zones/<khu>/`, tệp nhân vật ở `characters/<tên>/`, tranh gốc và lệnh cắt trong `source/`. Đổi đường dẫn cùng UID, giữ mã khu, lớp và định dạng save.

## Tranh chiến đấu của ba nhân vật

- 27/12/2026 · Đã vẽ 15 tranh liền toàn thân theo mục 15 trong [Megumi](../characters/megumi/source/), [Nobara](../characters/nobara/source/) và Panda. Mỗi nhân vật có thế thủ, ba đòn chính và vận lực. Các thư mục có `.gdignore` để game không nạp trực tiếp tranh nền xanh.
- Godot 4.5.1 nhập dự án thành công. Chạy `--windowed --script res://tools/figure/preview_combat_board.gd` từ gốc dự án để xuất lại [bảng 15 dáng](../tools/figure/preview_combat_board.gd). Đã xem ảnh xuất và đối chiếu đủ 15 tệp với bản thử.

## Trang bị cấp 1–80 và đục lỗ

- 27/12/2026 · Sáu ô trang bị có sáu phẩm, tối đa năm dòng phụ, tăng theo cấp nguồn từ 1 tới 80. Xem [bảng phẩm và ngọc](storyboard/character-classes.md#c07), [chỉ số](../world/equipment/equipment_affixes.tres) và [cơ chế](../world/equipment/hunt_equipment.gd). Bộ cũ giữ dòng đã có. Chưa thêm hiệu ứng đồng bộ khi mặc đủ bộ.
- Mở **Túi đồ → chọn trang bị → Đục lỗ / Khảm ngọc** hoặc vào Cường hóa. Chọn dấu +, xem phí và tỉ lệ rồi xác nhận. Mọi phẩm tối đa 6 lỗ tính cả lỗ sẵn có. Tỉ lệ mở lỗ 1–6 là 100%, 90%, 75%, 60%, 40%, 25%. Phí tăng theo số lỗ tự đục. Trượt chỉ mất phí, lưu lỗi hoàn tác. [Giao diện](../world/ui/inventory/campus_gem_panel.gd), [giá](../world/equipment/gem_rules.tres), [giao dịch](../world/equipment/hunt_economy.gd). Lưu thêm `gear_drilled` theo từng món. Phân giải hàng loạt giữ món đã đục.
- [Mục 09](../QUY-CHUAN-CODING.md#tests) đạt 12/12 bộ sau khi sửa bài cửa hàng và chạy riêng lại đăng nhập. Bản ghép đã đối chiếu với dự án, 157 mục trong `check_campus.gd`. [Bài mới](../tools/check_gear_progression.gd) đạt 9 phần, gồm lưu cũ, hoàn tác, tỉ lệ rơi và mô phỏng 60 bộ mỗi phẩm. Đã thử Godot có hình, ảnh và số liệu trên MSI ở `.codex-attachments/gear-80/Trang-bi.html`. Chạy `./play.ps1` để mở game.

## Ký hiệu nhiệm vụ và mục tiêu trên bản đồ

- 27/12/2026 · [Bản đồ M](../world/map/region_atlas.gd) đánh dấu việc phụ và sáu việc săn, hiện cấp còn thiếu lúc nhận việc. Nhãn BOSS chỉ địa điểm, chấm xanh là boss đang sống tại khu hiện tại. Phó bản ẩn các việc ngoài trận. [Bản đồ khu](../world/map/campus_map.gd) tách dấu vết, lối thoát, nạn nhân và vật cản, cập nhật chú giải theo đợt.
- Chạy [mục 09](../QUY-CHUAN-CODING.md#tests), đạt 11/11 bộ. Chạy lại [verify_region_ui](../tools/verify_region_ui.gd) sau khi chỉnh nhãn, đạt 21 mục. Ảnh thử bảy vùng trong `.codex-attachments/roster-20261227/classes/`. Khu ở xa không có dữ liệu sinh tồn theo thời gian thực.

## Mua hàng trực tiếp từ HUD

- 27/12/2026 · Bấm **Cửa hàng** ở mọi khu, chọn ô, kiểm tra tổng tiền rồi bấm **Mua**. Bốn thẻ lọc, tối đa 99 thuốc hoặc bùa mỗi lượt. Trang bị bán riêng theo lớp và bậc cấp. **Trang bị ngay** chọn đúng món vừa mua nếu đủ cấp. Bán đồ, đổi ấn và nhiệm vụ phụ vẫn cần đến điểm giao dịch.
- [Khung cửa hàng](../world/ui/inventory/campus_shop.gd) · [Lưới và chi tiết](../world/ui/inventory/shop_catalog.gd) · [Túi đồ](../world/ui/inventory/campus_bag.gd) · [Giao dịch](../world/equipment/hunt_economy.gd). `CampusGame.buy(id, quantity)` lưu theo nhân vật và hoàn tác khi ghi lỗi. Giữ nguyên định dạng save.
- Chạy [mục 09](../QUY-CHUAN-CODING.md#tests) bằng Godot 4.5.1. Đạt 11/11 bộ, gồm 156 mục trong `check_campus.gd` và [kiểm thử giao dịch](../tools/check_shop_trade.gd) ở 31 khu, phó bản, hai lớp và ba nhân vật. Đã kiểm tra cửa sổ thật với save thử. Ảnh ở `.codex-attachments/roster-20261227/shop/Cua-hang.html`. Chạy `./play.ps1` để vào game.

## Bản đồ chi tiết bảy vùng

- 27/12/2026 · Godot 4.5.1 nhập tài nguyên và chạy đạt 10/10 bộ mục 09, gồm 155 mục trong `check_campus.gd`. [Kiểm thử giao diện](../tools/verify_region_ui.gd) kiểm tra cả hai lớp, 31 khu, 24 đường nội vùng, 12 chiều liên vùng, thanh thu phóng, thẻ, NPC và boss theo chương. Đã xem bảy vùng, nhiệm vụ và nhân vật mới trong cửa sổ game. `git diff --cached --check` đạt.
- **M** mở thẳng bản đồ vùng hiện tại. Chọn một trong bảy thẻ bên phải hoặc bấm **Bảy vùng** rồi chọn đảo. Kéo thanh thu phóng bên trái hoặc cuộn chuột. **Vị trí của tôi** và **Tìm nhiệm vụ** chỉ định vị. Bấm mốc để đi bộ. **Lộ trình** giữ sơ đồ Tokyo–Kawasaki cũ. Bấm minimap vẫn mở bản đồ khu.
- [Điều khiển](../world/map/campus_map.gd) · [Dữ liệu bản đồ](../world/map/region_atlas.gd) · [Khung và ký hiệu](../world/map/atlas_panel.gd). Nhãn NPC theo tiến độ. BOSS đánh dấu địa điểm, gồm cả trận mô phỏng và đấu lại. Giữ nguyên save và cơ chế đi bộ. Ảnh cùng album `Ban-do.html` ở `.codex-attachments/roster-20261227/map-hub/`.

## Tuyến chơi đến cấp 80

- 27/12/2026 · Godot 4.5.1 nhập tài nguyên và chạy đạt 10/10 bộ headless mục 09, gồm 154 mục trong `check_campus.gd`, `tools/check_regions.gd`, `tools/check_dungeons.gd` và `tools/verify_region_ui.gd`. Đã chạy lại `check_regions.gd` sau khi bổ sung ca kiểm tra. `git diff --cached --check` đạt. Mô hình 27 quái/phút, chỉ tính EXP săn quái đúng bãi, ước tính 71,43 ngày liên tục tới cấp 80.
- [Cách chơi](../README.md#từ-kawasaki-đến-shibuya) · Nhận thưởng S04 từ Gojo rồi gặp Nanami cấp 20 ở Phố ga. **M → Bảy vùng → Tìm nhiệm vụ** định vị khu. Bấm tên để đi, bấm bản đồ nhỏ để xem khu hiện tại. [31 khu](../world/zones/catalog.gd) gồm 22 nền mới và 10 bãi mới có 24 quái thường mỗi bãi. Từ cấp 40 mỗi vùng có hai bãi. Không đổi bảng EXP.
- [S05](../world/story/s05/) và [S06–S19](../world/zones/) dùng [tiến độ](../world/story/main_story.gd), [diễn biến](../world/story/story_director.gd) và [hướng dẫn](../world/story/region_guide.gd). Bản lưu đã trả S04 mở tiếp S05. Từ lúc nhận S18, Takeda Ryo giữ sổ tay của Nanami ở Phố ga, vẫn đọc được hai trang chiến thuật.
- Sau trận S13 và S16, [sân trường](../world/campus.gd) thay Gojo bằng Bảng liên lạc và Maki bằng Tủ tiếp tế, kể cả lúc chờ nhận thưởng. Dùng tiến độ có sẵn trong bản lưu. Đã kiểm tra cả hai lớp mở bài học, đổi ấn và nhận thưởng phụ qua giao diện.
- [Sáu phó bản](../world/dungeons/dungeons.gd) từ cấp 20, ba lượt mỗi dải mỗi ngày cho từng nhân vật. Vào ở Ijichi. Nhân viên tại từng khu giao việc trực tiếp. [Hình trận](../characters/enemies/skins/) gồm Mahito theo mẫu đã gửi và các vật thể cần phá. Một số trận dùng quái sẵn có, các nhân vật khác xuất hiện qua lời kể.
- Kiểm tra hai lớp ở mọi ngưỡng cấp bằng cách cộng gộp EXP và đánh đòn cuối, lưu cấp 80 rồi tải lại. Ba ô cùng tài khoản giữ độc lập cuối S19, một dấu S05 và chưa tập. Đã xem ảnh màu và xám trên 22 nền. Thử Auto ở cấp 23, 33, 43, 53, 63, 73 với chiêu cấp 5, 40 Thể lực, còn lại Sức mạnh hoặc Tinh thần. Không đồ thắng 9/12 lượt, có đồ tối đa bậc 3 cường hóa +4 thắng 12/12. Mỗi trường hợp chỉ một lượt. Chưa thử nhiều người hay treo toàn bộ 1–80 theo thời gian thật.
- Ảnh và nhật ký thử ở `.codex-attachments/roster-20261227/`. Công cụ riêng `auto80.gd` có một lần báo signal 11 khi thoát sau 10 bãi của Triệu hồi sư. Chạy lại ngắn hơn bằng `stable80.gd` nạp sẵn cảnh đã thoát bình thường.

## Chọn nhân vật sau khi đăng nhập

- [Bảng kỹ năng](../world/ui/campus_lesson_panel.gd), HUD, bảng gán và nhiệm vụ đọc `combat.profile`. Hai cột cấp dùng `combat.strength()`, hiển thị sát thương thức thần thay cho % tăng thêm. Godot 4.5.1 nhập tài nguyên, 10/10 bộ mục 09 và `git diff --check` đạt. Trong 155 mục của `check_campus.gd`, `check_skill_preview()` thử cả hai lớp ở cấp 1, 2 và 10 sau khi đổi phím.
- Thử Auto Võ đấu sư không đồ và chưa cộng điểm, đủ chiêu cấp 1, mỗi bãi một lượt đến khi gục. Kính Đình Quyền và Hắc Thiểm lần lượt tăng 5 và 3 điểm thành thục ở Rừng trúc, 8 và 6 ở cả Cống ngầm Kawasaki và Đại lộ Shibuya. Chưa tái hiện tình trạng cả hai chiêu không tăng. Giữ nguyên Auto.

- Chạy `./play.ps1` hoặc F5, đăng nhập rồi chọn nhân vật hoặc ô trống. **Cài đặt → Lưu và đăng xuất** để vào lại bằng nhân vật khác. F6 đã bỏ. Chỉ bản phát triển mới có tùy chọn `./play.ps1 -Login:$false`.
- [Tài khoản](../world/accounts/local_accounts.gd) có ba ô trên máy, tên riêng dài 2–16 ký tự. Ô đầu giữ save cũ. Mỗi ô có tiến độ và thiết lập riêng. [Màn chọn](../world/ui/entrance/entrance.gd) gán tên, lớp và đường dẫn trước khi khởi tạo sân trường. [Mã lớp](../characters/character_classes.gd) xác định kỹ năng, bài tập, trang bị và chiến đấu. Triệu hồi sư luyện Cóc rồi Nue, giữ lớp khi qua cổng và hồi sinh.
- [Kiểm tra đăng nhập](../tools/check_entrance.gd) thử đủ ba ô, từ chối tên trùng và ô thứ tư, kiểm tra tiền và phím sau khi vào lại. Ảnh thử ở `.codex-attachments/roster-20261227/`.
- 27/12/2026 · Godot 4.5.1 nhập tài nguyên và cả 7 bộ mục 09 đạt, 151 mục OK trong `check_campus.gd`. Đã chạy lại `check_accounts()` với save chưa học chiêu và lớp sai. Đã xem danh sách, màn tạo, kỹ năng và cài đặt trong game. Tài khoản chỉ hoạt động trên máy này.

## Đã xong · Sân phong ấn

- [Rừng trúc](../world/zones/forest/zone.tres) có thêm cổng phải sang [Sân phong ấn](../world/zones/bamboo_boss/zone.tres), nơi chỉ có Quỷ Sừng Đỏ. Cổng trái về trường và cổng dưới sang Đền hoang giữ nguyên. Sân là khu phụ mã 8, dùng chung mốc Rừng trúc trên bản đồ thế giới. Xem [quy chuẩn](../QUY-CHUAN-CODING.md#travel).
- Chạy `./play.ps1`, vào rừng và bấm bản đồ nhỏ → **Tới Sân phong ấn** hoặc bấm dòng [nhiệm vụ](../world/ui/campus_quest_panel.gd). Chọn cổng sẽ dừng Auto. Nhấn Q để đánh tiếp trong sân.
- [Bộ đếm](../world/encounters/campus_encounters.gd) dùng chung `hunt` cho rừng và sân. Lượt đầu cần hạ quái tại 12 điểm khác nhau và hạ boss theo thứ tự bất kỳ. Giữ tiến độ khi về trường hoặc hồi sinh trong phiên. Không lưu lượt dở dang sau khi thoát. Phần thưởng, EXP và định dạng save giữ nguyên.
- [Di chuyển](../world/movement/campus_movement.gd) tìm [đường vòng](../world/movement/ground_collision.gd) khi quái chặn lối. Nếu bị vây kín, cần chờ mở lối hoặc đánh. Claude đo Yuji và Megumi khi bị đuổi, trước sửa kẹt 58/316 lượt, sau sửa 0/426. Yuji cấp 1 hoàn thành 6/6 lượt ở 30, 60 và 120 Hz, cả khi có và chưa học đủ chiêu, mất 31–42 giây, không gục. Chưa thử tổ đội.
- 27/12/2026 · Godot 4.5.1 import và cả 7 bộ [mục 09](../QUY-CHUAN-CODING.md#tests) đạt, `check_campus.gd` chạy nguyên khối đạt 149 mục. Đã xem [nền](../world/zones/bamboo_boss/background.png) ở 200%, màu và ảnh xám. Đã thử giao diện 1280 × 720, hai thứ tự hạ quái, hồi sinh về trường, tải lại và chỉ nhận thưởng một lần.
- Công cụ riêng `solo-clear.gd` và `trials.gd` đôi khi báo signal 11 lúc thoát sau khi in kết quả. Chưa rõ nguyên nhân. Bản `solo-tick.gd` thoát bình thường. `trials-preload.gd` nạp sẵn cảnh và giải phóng trước khi thoát, đạt 17/17 đường trong cả 3 lần chạy. Ảnh và nhật ký ở `.codex-attachments/bamboo-boss-20261227/`.

## Rừng trúc · Mở rộng bãi săn

- Người dùng đã duyệt màu [Cao chuyên Tokyo](../world/zones/campus/background.png). [Nền Rừng trúc](../world/zones/forest/background.png) giữ miếu, lối đá và suối. [Khu](../world/zones/forest/zone.tres) tăng 20% mỗi chiều lên 4224 × 2563. Camera giữ cỡ nhân vật. Bản đồ và giới hạn di chuyển dùng kích thước từng khu.
- [Bãi săn](../world/zones/forest/encounter.tres) có 12 cụm từ 2 đến 4 con, tổng cộng 18 Chú linh nhảy và 18 Chú linh bò. Game vẫn chơi đơn.
- Chạy `./play.ps1`, đi cổng phải ở trường, bấm bản đồ nhỏ để xem phân bố quái và Q thử Auto. Phím M mở bản đồ thế giới. Đã soi nền 200% và so Yuji với chú linh ở ba vùng sáng, tối và đậm màu nhất, cả ảnh màu lẫn ảnh xám. Mặt sân trong game có độ rực trung bình 0,19 và độ sáng trung vị 0,55. Ảnh JPEG nhẹ để gửi điện thoại trong `.codex-attachments/bamboo-review-20261227/`.
- 27/12/2026 · [Bản đồ nhỏ](../world/ui/campus_hud.gd) mở khu hiện tại, kể cả khi bấm dấu NPC, cổng hoặc quái. Chọn điểm đi bộ trong bản đồ khu. [Phím M](../world/map/campus_map.gd) mở thế giới từ HUD hoặc từ bản đồ khu, bấm lại để đóng. Godot 4.5.1 nhập tài nguyên và chạy đạt cả 7 bộ mục 09. `check_map_shortcuts()` kiểm tra Tokyo, Phố ga Kawasaki và Rừng trúc.
- Quái thường hồi sau 4 giây, boss sau 8 giây. Mô phỏng 60 giây với mỗi người hạ 1 con mỗi 1,5 giây, dùng bộ đếm hồi sinh thật của game. Đủ 200/200 lượt cho 5 người và 480/480 cho 12 người, có lúc 0 quái thường còn sống. Chưa tính thời gian di chuyển, tranh mục tiêu hoặc tải mạng.
- 27/12/2026 · Godot 4.5.1 nhập tài nguyên và chạy đạt cả 7 bộ kiểm thử. Đã thử cổng hai chiều, bản đồ nhỏ, Auto và 4 ca thoát vây có hoặc không có đồ rơi và chiêu lướt. Đứng ở lối vào 60 giây không mất máu. Công cụ chụp thử từng lỗi khi thoát, lần chạy cuối chụp đủ và thoát bình thường.
- Giữ EXP mỗi quái. Mức tăng 25–45% khi chơi đơn mà Claude đo trước đây là khi tăng mật độ từ 12 lên 36 quái. Ảnh hưởng riêng của việc tách boss được đo dưới đây.

### EXP khi tách Quỷ Sừng Đỏ

Claude đo trên bản sao ngày 27/12/2026. Mỗi ô là nghìn EXP/phút, trung bình 2 lượt Auto solo, mỗi lượt 4 phút trong game, đã học đủ chiêu. Hai cột cuối đo trên bản thử tách boss, trước khi sửa đường đi.

| Nhân vật | Rừng còn boss | Rừng tách boss | Sân phong ấn |
|---|---:|---:|---:|
| Yuji cấp 1 | 125 | 129 | 130 (gục 5 lần) |
| Yuji cấp 5 | 176 | 168 | 135 (gục 2 lần) |
| Yuji cấp 10 | 206 | 198 | 155 (gục 1 lần) |
| Megumi cấp 5 | 126 | 126¹ | 69 |
| Megumi cấp 10 | 125 | 125 | 93 |

¹ Phép đo cũ trước khi cố định lớp nhân vật. Khi đó Megumi chuyển về Yuji nếu gục. Bảng bỏ qua Megumi cấp 1 vì lý do này. Một trong hai lượt cấp 5 ở rừng tách boss cũng đã chuyển nhân vật nên số đo đó chỉ để tham khảo. Megumi không gục hay kẹt trong sân boss.

Giữ nguyên EXP. Với Yuji, tốc độ trong rừng thay đổi dưới 5% ở ba cấp đã đo. Ở cấp 5 và 10, Yuji kiếm EXP nhanh hơn trong rừng so với sân boss. Chưa đo tổ đội hoặc người mới chưa học đủ chiêu.

### Sáu nền đã chỉnh ánh sáng

- Bảng dưới đo ảnh nguồn trước khi áp dụng ánh sáng trong game. Tư liệu tham khảo gồm [ga Kawasaki](https://commons.wikimedia.org/wiki/File:JRE_Kawasaki-STA_East_Exit_Plaza.jpg), [Roppongi](https://www.gotokyo.org/en/destinations/southern-tokyo/roppongi/index.html) và [đường lên đền](https://www.mlit.go.jp/tagengo-db/en/R1-01216.html).

| Khu | Ảnh nền trong `world/` | Độ rực trung bình | Độ sáng trung vị |
|---|---|---:|---:|
| Đường núi | `jogo/road.png` | 0,65 | 0,17 |
| Dãy giam cũ | `detention_wing.png` | 0,50 | 0,36 |
| Trại Eishu | `eishu.png` | 0,46 | 0,36 |
| Đền hoang | `abandoned_shrine.png` | 0,41 | 0,34 |
| Phố ga Kawasaki | `kawasaki.png` | 0,41 | 0,38 |
| Roppongi | `roppongi.png` | 0,39 | 0,43 |

## Đã xong · Gán kỹ năng và vật phẩm

- Chạy `./play.ps1`, chọn một kỹ năng đã học hoặc thuốc HP, CE, ấn trong Túi đồ. Bấm **Gán** để chọn ô hoặc kéo thẳng biểu tượng vào ô. **Đổi phím** nhận chữ hoặc số còn dùng được, phím trùng đổi chỗ. Esc hủy. Megumi dùng chung phím, giữ thứ tự chiêu riêng.
- [Bảng Gán](../world/ui/campus_binding_panel.gd) và [cấu hình](../world/settings/campus_bindings.gd) lưu riêng theo nhân vật trong `*_settings.cfg`. Đã kiểm tra Godot 4.5.1, import và cả 7 bộ mục 09 đạt. Thử riêng `check_bindings()` và `check_binding_panel()` trên bản chỉ có thay đổi này. Đã xem cả hai bảng ở 1280 × 720 và mở bảng Gán kỹ năng toàn màn hình.

## Đã xong · HUD và thành thục kỹ năng

- [HUD](../world/ui/campus_hud.gd) và các cửa sổ dùng chung [khung giao diện](../world/ui/hud_look.gd), chữ Fira Sans Condensed và icon kỹ năng cũ. Mở Kỹ năng, Cửa hàng, Túi đồ và Nhân vật từ dải nút góc phải. Cửa hàng cho xem từ xa, mua khi ở gần người bán.
- Nhận bài tập của Gojo, bấm **Kỹ năng → Học** khi có chấm đỏ, dùng phím 1 đánh người rơm rồi học Hắc Thiểm. Chiêu chưa học bị khóa cả khi bật Auto. Mỗi lần dùng chiêu trúng quái được 1 điểm thành thục. Người rơm không tính điểm. Chú lực tính khi bật lúc giao chiến hoặc Auto ngoài sân tập. Chọn nhánh từ cấp 5, tối đa cấp 10.
- [Quy tắc học](../world/progression/campus_lessons.gd) dùng `mastery_steps` trong [growth.tres](../world/progression/growth.tres). [Save v6](../world/accounts/hunt_save.gd) ghi cấp và thành thục, chuyển hai định dạng cũ một lần, giữ cấp đã học và quy đổi điểm dư. Xem [kiến trúc](architecture.md).
- Ngày 27/12/2026, Codex chạy Godot 4.5.1 import và 7 bộ [mục 09](../QUY-CHUAN-CODING.md#tests) đều đạt. Đã thử tự động với tài khoản riêng từ đăng ký đến học, đánh người rơm và đăng nhập lại. Ảnh 720p và 1080p ở `.codex-attachments/hud-review-20261227/`. Claude đã chạy `check_window.gd` đạt. Chưa chơi tay từ tài khoản mới.
- Mở lại bằng `./play.ps1` sau khi kết thúc phiên đang chơi. Bản đồ nhỏ có thể che tên boss sát mép phải và phần đầu Maki ở sân trường. Có thể bấm mũi tên thu gọn bản đồ.

## Đã xong · Bộ sáu dáng Yuji lấy dáng chạy làm chuẩn (`9077466`)

- Trong trận, màn chọn lớp và bảng Nhân vật dùng chung [Figure](../characters/yuji/figure.gd). `skins.gd` căn tỉ lệ theo dáng chạy, `moves.gd` và `run_pose.gd` điều khiển chuyển động. [Bộ dựng hình](../characters/figure/) uốn các mảnh trong `parts.png` trên GPU. Đã thay bộ cũ cả khi hồi sinh và bật hào quang.
- Khi sửa hình, dùng [sáu tranh gốc và lệnh cắt](../characters/yuji/source/) theo [mục 15](QUY-CHUAN-VE.md#figure-art). Đã cắt lại 50 mảnh và đóng gói, `parts.png` và `parts.tres` khớp từng byte. Không dùng bản nháp trong `.codex-attachments/` hay đưa thư mục `art/` vào Git.
- Sau khi dọn bản nháp, Claude chạy lại Godot 4.5.1 import, 138 mục trong `check_campus.gd`, 6 bộ trong `tools/` theo [mục 09](../QUY-CHUAN-CODING.md#tests) và `git diff --check`, tất cả đều đạt.
- Codex kiểm tra 8 hướng ở 30/60/120 Hz, chân trụ trượt tối đa 0,000122 đơn vị game. Đã xem 28 khung ở hai hướng tại 1920 × 1080 bằng save thử.
- `check_window.gd` đạt mọi kích thước. Khi thoát, Godot cảnh báo còn 6 `AudioStreamPlayer` do bài thử tạo `GameSettings` nhưng không gọi `setup()`. Chưa chơi thử bằng tay. Chạy `./play.ps1`, dùng WASD, dừng giữa bước, giữ Space gần người rơm và thử phím 1–4.

## NPC tại trường và Kawasaki

- Đã thay hình Gojo, Maki, Ijichi và Nanami bằng nét liền, dùng [hai atlas NPC](../characters/npcs/). Bấm Shoko để hồi đầy HP và CE miễn phí. Bấm Yaga hoặc tủ hồ sơ sau S13 để đọc lại bốn trang mỗi chương đã trả. Xem [dịch vụ](../world/ui/station_panel.gd).
- `world/ui/campus_hud.gd` dời nhãn xuống dưới chân khi vướng cụm nút góc phải. Chạy `./play.ps1`, bấm Ijichi ở Cao chuyên Tokyo hoặc Nanami ở Phố ga Kawasaki sau thưởng S04 từ xa để thử tự đi và mở đúng bảng.
- Claude xác nhận hồi HP, CE và lật hồ sơ đúng. [Hồ sơ Yaga](../.codex-attachments/npc-hd/archive-jogo.png) đánh số từ S02 theo storyboard. [Bảng nhiệm vụ và tổ đội](../.codex-attachments/npc-hd/shoko-left-quest.png) ở trường giữ nguyên vị trí, mờ khi che người, hiện rõ khi rê chuột. Bấm vào NPC sau phần danh sách để tiếp cận. Claude kiểm tra 2.205 điểm bấm qua bảng ở 720p và 1080p đều đạt. Khi chỉ che NPC, chữ còn hơi mờ tới khi rê chuột.

## Nguồn âm thanh

[Hiệu ứng](https://soundeffect-lab.info/sound/battle/) và [giọng 吉田史記](https://soundeffect-lab.info/sound/voice/game.html) của 効果音ラボ đã cắt và phối cho game. [Điều khoản](https://soundeffect-lab.info/agreement/) cho phép tích hợp trong game, cấm phát hành riêng bộ âm.

## Nhật ký bàn giao trước mốc MVP

Các ghi chú dưới đây phản ánh những lần kiểm tra tại thời điểm thực hiện. [Các đề xuất và việc từng để lại](luu-tru-mvp/GHI-CHU.md) đã được lưu riêng.

**Quy trình Codex** · [29 tác vụ](PHAN-CONG-AI.md) đã đối chiếu với 5 [cấu hình subagent Codex](../.codex/agents/). Vẽ dùng Astra xhigh. `tools/verify.ps1 -StructureOnly` đạt kiểm tra cấu trúc và tài liệu. Cấu hình cũ được lưu ở bản `dedd720`.

**Yuji** · [Dáng nghỉ dùng các mảnh có khớp](../characters/yuji/figure.gd) và [chân dung](../world/ui/campus_icons.png) dựng từ bộ đó. [Ảnh CPU](../.codex-attachments/three-class-runtime/yuji-1080.png). Cùng bộ màu với [atlas đánh, chạy](../characters/yuji/parts.png). Chưa thử GPU hay chơi tay.

**Ba lớp và đăng nhập** · [Yuji, Megumi và Nobara](../characters/character_classes.gd) là ba lớp chơi được. Các ô Panda trong hồ sơ cũ được giữ ở trạng thái ngừng hỗ trợ. Danh mục hoạt động lọc đồ riêng Panda. [Màn đăng nhập](../world/ui/entrance/entrance.gd) có hộp tím rượu, viền hổ phách và nút đỏ ấm ở giữa nền dịu màu. Ca headless `check_entrance` kiểm đăng nhập, đăng ký và vị trí hộp ở 720p, 768p, 1080p và màn hình rộng. Chưa thử GPU hay chơi tay.

**Nguồn màu Megumi và Nobara** · [Megumi](../characters/megumi/source/) và [Nobara](../characters/nobara/source/) có 14 tranh nguồn mới, tính cả hai dáng đứng trong `characters/figure/source/`. Cắt và ghép lại 128 mảnh khớp alpha và vị trí atlas. [Kiểm tra ảnh dựng CPU](../.codex-attachments/class-source-navy/phai-1080.png). Atlas chơi dùng bộ màu đã duyệt.

**Màu NPC và đối thủ** · Tô lại [12 NPC](../characters/npcs/), 152 khung quái, boss và [các bộ boss có khớp](../characters/enemies/story/layers/) theo màu từng đối tượng. Các vùng atlas và độ trong khớp gốc. Đã dọn ảnh so màu cũ và các bộ hình NPC thay thế. Headless đạt `check_enemy_motion`, `check_s05`, `check_new_boss_art` và `check_forms`. Chưa thử GPU hay chơi tay.

**Xe đạp** · [Chân nhìn nghiêng](../characters/mounts/hound_legs.gd) tì lên [hai bàn đạp](../characters/mounts/carriage.gd) ở cả hai hướng. Đạt `godot --headless --script res://tools/check_mount_art.gd` với 20.160 khung và `verify.ps1 -StructureOnly`. Đã xem [ảnh CPU](../.codex-attachments/mau-thu-cuoi/xe-dap/truoc-sau.png), chưa thử GPU hay chơi tay.

**MVP RC2** · Đồ boss ở S06, S12 và S17 còn trên đất sau hồi kết. Cẩm nang và Hoạt động tự đóng khi hiện bảng hồi sinh hoặc trang truyện. Thi diệt quái, giải đấu và phó bản có nhãn riêng, với một nút **Trở về** khi thua và giữ nguyên số bùa. [Luồng hồi kết](../world/campus.gd), [bảng lượt chơi](../world/ui/dungeon_panel.gd), [bảng hồi sinh](../world/ui/campus_revival_panel.gd).

Chạy `powershell -NoProfile -ExecutionPolicy Bypass -File tools/verify.ps1` hoặc thêm `-StructureOnly` để kiểm tra nhanh. Godot headless đạt [hồi kết và hồi sinh](../tools/check_regions.gd) với `-- --only=endings` và [thao tác bảng lượt chơi](../tools/check_dungeon_panel.gd) ở 720p, 1080p. Chưa xem hình trên GPU hoặc thử cảm giác chơi bằng tay.

**Ngọc Khuyển đen và hồ sơ lỗi** · [Sưu tập](../world/progression/wardrobe.gd) mở thú cưỡi cấp 20 sau Eishu, giá 7.000 Yên, tăng 20% tốc độ. [Bộ vẽ](../characters/mounts/hound.gd) có tám dáng chạy và một dáng đứng. [Màn hình chọn nhân vật](../world/ui/entrance/entrance.gd) giữ nguyên tệp lỗi và cho chọn ô khác. Bản sạch chạy `powershell -NoProfile -ExecutionPolicy Bypass -File tools/verify.ps1` đạt 52/52, gồm `check_entrance`, `check_wardrobe` và `check_mount_art` với 20.160 khung. Đã xem [ảnh CPU](../.codex-attachments/mau-thu-cuoi/ngoc-khuyen/mvp/ngoc-khuyen-mobile.jpg), chưa thử GPU và cảm giác chơi.

**Thi diệt quái** · Sau Rừng trúc và khi đã mở Phố ga Kawasaki, vào [Hoạt động](../world/ui/activity_panel.gd) để gặp Mori Ren, chọn **Thi diệt quái → Vào thi**. Hai mục cần mạng vẫn đóng. `godot --headless --script res://tools/check_skill_bar.gd` đạt 720p và 1080p, gồm sai giáo viên, khóa khu, lỗi lưu và hoàn lượt khi rời trước khi hạ quái. Chưa xem cửa sổ thật.

**Nhân vật thử** · Trong bản debug, đăng nhập rồi bấm Yuji, Megumi hoặc Nobara ở mục **Nhân vật test**. [Màn hình chọn](../world/ui/entrance/entrance.gd) mở nhân vật cấp 80, đủ kỹ năng, Lãnh địa và khu vực. [Hồ sơ thử](../world/accounts/test_characters.gd) có tệp lưu riêng. Tài khoản có bốn ô nhân vật thường. Chạy `powershell -NoProfile -ExecutionPolicy Bypass -File tools/verify.ps1`. Đã chạy ngầm và đạt [bài thử nhân vật](../tools/check_test_characters.gd), `check_entrance` và `verify_region_ui`. Chưa xem giao diện trên cửa sổ thật hoặc thử cảm giác chơi bằng tay.

**Vẽ lại ngoại trang** · [Gojo và Sukuna](../characters/figure/form.gd) nay dùng chính tay, chân và khớp của Yuji, Megumi trong mọi đòn. [Bộ vẽ](../characters/figure/source/cut_forms.gd) chỉ đổi màu vải, giày, cúc, rồi gắn đầu và cổ áo từ tranh gốc. Dáng đứng là nguyên tranh gốc, không cắt. Bộ 16 mảnh cũ đã xóa vì vỡ khớp khi chạy và đánh. Khe dưới mũ, tay áo nát ở thế thủ và hông rách khi đá của Yuji đã sửa trong ngoại trang; hình Yuji gốc vẫn còn các lỗi này. Xem [đủ các đòn và chuyển động](../.codex-attachments/mau-ngoai-trang/bien-hinh/v20/xem.html), [cách vẽ](NGOAI-TRANG.md#cach-ve). [Thử khớp](../tools/check_forms.gd) và [thử trong cảnh](../tools/check_form_field.gd) đạt. Ảnh dựng CPU, chưa kiểm GPU.

**Dáng Gojo** · Người dùng chọn tỉ lệ dáng đứng làm chuẩn. Dáng đứng đã kéo cao khoảng 7%. Dáng chạy v29 ráp từ bốn tranh của Codex, mỗi chân đi qua bảy tranh trong một vòng, cùng nhịp với Yuji và cùng màu với dáng đứng. Khớp ở [gojo_run.gd](../characters/figure/gojo_run.gd), bước chân ở [gojo_stride.gd](../characters/figure/gojo_stride.gd). Xem [ảnh động](../.codex-attachments/mau-ngoai-trang/bien-hinh/v29/gojo-chay.gif). `check_forms`, `check_form_field`, `check_stand` đạt. Người dùng đã duyệt tạm v29; chưa duyệt hình cuối. Đòn đánh của Gojo vẫn dùng khung của lớp, Sukuna giữ bản v24.

**Ngoại trang biến hình** · [Kế hoạch cũ](luu-tru-mvp/NGOAI-TRANG.md) và [bản xem trên máy](../.codex-attachments/mau-ngoai-trang/bien-hinh/v20/xem.html). Đã thử với vật phẩm tạm. Còn luật mua, mặc, lưu theo lớp và cộng chỉ số.

**So sánh ngoại trang** · [Sưu tập](../world/ui/inventory/wardrobe_panel.gd) và Túi lọc mẫu theo lớp, bỏ lựa chọn cũ khi đổi lớp và đọc `tier`, `bonuses` từ [danh mục](../world/progression/wardrobe.gd). [Kiểm tra giao diện](../tools/check_wardrobe_panel.gd) đạt bốn lớp ở 720p và 1080p, gồm ô trống, hai bộ thử, so sánh sáu dòng và cảnh báo EXP ở cấp tối đa. Sáu bộ cũ vẫn chỉ đổi hình. Hai bộ mới chưa có trong danh mục.

**Megumi ô 6** · [Mãn Tượng](../.codex-attachments/tam-ky-nang/megumi/live-6.mp4) cắt chín mảnh tại cùng mép cổng. Voi đáp ở 0,60 giây sau mục tiêu và dấu báo đòn. `check_megumi_fx.gd` đạt hai hướng 30/60/120 Hz có ô 4. [Chín clip Megumi](../.codex-attachments/tam-ky-nang/megumi/xem.html) và [chín clip Yuji](../.codex-attachments/tam-ky-nang/yuji/xem.html) dựng bằng CPU. Đã giải mã đủ tệp, chưa duyệt trên GPU.

**Megumi ô 5** · [Thoát Thố](../.codex-attachments/tam-ky-nang/megumi/live-5.mp4) thả 16 thỏ qua hai cổng nhỏ, giữ nhịp né ở 0,30 giây. `check_megumi_fx.gd` kiểm cả hai hướng, hai nhánh và hủy chiêu.

**Megumi ô 3** · [Nue](../.codex-attachments/tam-ky-nang/megumi/live-3.mp4) đập cánh ra khỏi cổng trước khi phóng sét ở 0,28 giây, trúng ở 0,60 giây. Cánh ở sau người để không che mặt khi đánh gần, kể cả khi bật ô 4. `check_megumi_gate.gd` kiểm cả Cóc, Nue, Ngọc Khuyển và Ma Hư La hai hướng 30/60/120 Hz.

**Megumi ô 2** · [Cóc](../.codex-attachments/tam-ky-nang/megumi/live-2.mp4) nhảy qua cổng riêng, phóng lưỡi sau khi lộ miệng. Kiểm hai phía 30/60/120 Hz ở mốc 0,18 giây, có ô 4 và quay về theo người chơi.

**Megumi ô 8** · [Ám Ế Đình Viên](../.codex-attachments/tam-ky-nang/megumi/live-8.mp4) giữ ấn 1,20 giây, hai bờ nước dâng theo sáu nhịp. Sàn nằm trên nền và dưới dấu báo đòn boss. Kiểm bằng `check_megumi_fx.gd` hai hướng 30/60/120 Hz với ô 4. Clip CPU 13,4 giây, màu nước và ánh sáng mô phỏng.

**Yuji ô 5** · [Vòng đá](../.codex-attachments/tam-ky-nang/yuji/live-5.mp4) thuôn hai đầu và giảm sáng trên giày. Giữ dáng đá sẵn có. Đã thử từ di chuyển sang đá ở hai phía 30/60/120 Hz. [Ô 4](../.codex-attachments/tam-ky-nang/yuji/live-4.mp4) giữ hào quang gốc.

**Yuji ô 3** · [Hắc Thiểm](../.codex-attachments/tam-ky-nang/yuji/live-3.mp4) giữ rõ nắm đấm giữa lõi đỏ đen. Đã xem bản dựng CPU hai hướng và kiểm 30/60/120 Hz.

**Yuji ô 2** · [Hai nhịp](../.codex-attachments/tam-ky-nang/yuji/live-2.mp4) tách xung trễ khỏi bàn tay. Đã xem bản dựng CPU hai hướng và kiểm 30/60/120 Hz.

**Yuji ô 1** · [Cú lao](../.codex-attachments/tam-ky-nang/yuji/live-1.mp4) có ba đuôi điện thuôn, điểm chạm sau tay. Kiểm hai hướng bằng bản dựng CPU và chạy đầu chiêu ở 30/60/120 Hz.

**Megumi ô 7** · [Ma Hư La](../characters/megumi/mahoraga.gd) đi qua cổng dựng đứng, cắt cả bánh xe theo mép cổng. `check_megumi_gate.gd` đạt hai hướng 30/60/120 Hz khi bật ô 4, chém ở 1 giây và dọn khi gục. [Bản CPU](../.codex-attachments/tam-ky-nang/megumi/live-7.mp4) và [chậm ×3](../.codex-attachments/tam-ky-nang/megumi/live-7-slow.mp4) trên nền game, shader mô phỏng, chưa đo GPU.

**Megumi ô 1 · 30/12/2026.** [Song Khuyển](../.codex-attachments/tam-ky-nang/megumi/live-1.mp4) chạy qua hai [cổng bóng](../characters/megumi/shadow_gate.gd) lệch nhau. Mép trước che phần thân chưa sang, ánh sáng theo bước chạy. Đạt `check_megumi_gate.gd` hai hướng 30/60/120 Hz, từ chạy, bật ô 4, ngắt và đổi khu. [Bản chậm](../.codex-attachments/tam-ky-nang/megumi/live-1-slow.mp4) ghép CPU, chưa kiểm GPU.
