# Bàn giao · Yuji và Megumi

## S05 · Đã kiểm thử cơ chế, chưa tích hợp vào game

- `world/s05/`, `hunt_progress.gd`, `hunt_save.gd` và bộ tạo đợt quái hỗ trợ điều tra sau Jogo, bảo vệ nạn nhân, phá hai cụm, thử lại và nhận thưởng một lần. Save cũ không cần khóa `s05`.
- Godot 4.5.1 chạy `--headless --import` và 7 bộ mục 09 đạt. `check_entrance.gd` cảnh báo ObjectDB khi thoát lần đầu, chạy lại không lặp cảnh báo này. `./play.ps1` mở được nhân vật cũ.
- `--headless --script tools/check_s05.gd` dùng khu tạm. Auto cấp 22, không trang bị, không chiêu 3 phá xong hai cụm sau 16,4 giây với Yuji và 69 giây với Megumi, chưa tính đi tới cầu thang. Chưa chỉnh cân bằng.
- Tiếp theo cần gắn rạp phim (8), cống (9), cổng, NPC, HUD, thử lại và đổi Megumi vào game. Giữ dấu vết, mục tiêu và cầu thang trong `walk_y`. Xem [kiến trúc](architecture.md) và [kế hoạch](storyboard/s05-s06-plan.md#p03).

## Đã xong · Dáng nghỉ, chạy và chiến đấu của Yuji

- `characters/yuji/idle.tscn` và `guard_skin.gd` giữ dáng nghỉ 4,8 giây. `action_skin.gd` dùng chung `idle.png`, gắn lưới vào 15 xương chạy và đánh. `locomotion.gd` nội suy tám tư thế tay, nhún khi tiếp đất và hãm khi dừng. `combo_pose.gd`, `painted_pose.gd` và `yuji.gd` điều khiển đòn, dư ảnh và điểm hiệu ứng. Không đổi tốc độ, tầm, sát thương hay mốc trúng.
- `Locomotion.match_guard()` nối đầu và hai cổ tay theo nhịp nghỉ khi chạy, dừng, lấy đà và thu tay. Đòn tại chỗ dùng lưới chân theo hình nghỉ, xoay quanh mũi giày sau. Dáng chạy cần hai chân tách riêng để bắt chéo.
- Chạy `./play.ps1`, dùng WASD rồi thả phím, đánh người rơm bằng Space và phím 1–4. Xem `.codex-attachments/yuji-smooth/Yuji-15-xuong.mp4` (so khung xương, chạy và đánh chậm) và `Yuji-trong-game.mp4` (save riêng, 60 FPS).
- Godot 4.5.1 import và 6 bộ [mục 09](../QUY-CHUAN-CODING.md#tests) đạt. `check_guard_transition()` trong `check_campus.gd` đo đầu và cổ tay khi bắt đầu đấm ở 48 thời điểm, hai hướng, lệch dưới 0,001 đơn vị. Đã thử 8 hướng chạy ở 30/60/120 FPS, 32 pha dừng, combo và kỹ năng.

## Đã xong · Nanami và Ijichi

- Chỉnh tỉ lệ đầu, vai, chân và nét pixel ở `characters/campus_npcs.png` (ô Ijichi) và `characters/nanami.png`. Hai atlas `.tres` cùng tỉ lệ 0,244. Gojo và Maki giữ nguyên từng pixel. Nanami dùng Nearest, không mipmap. Bảng việc và máy tiếp tế giữ lọc cũ trong `world/campus.gd`.
- `world/campus_hud.gd` dời nhãn xuống dưới chân khi vướng cụm nút góc phải. Chạy `./play.ps1`, bấm Ijichi ở Cao chuyên Tokyo hoặc Nanami ở Phố ga Kawasaki sau thưởng S04 từ xa để thử tự đi và mở đúng bảng.
- Codex tự kiểm tra bằng save riêng. Godot 4.5.1 import và 6 bộ [mục 09](../QUY-CHUAN-CODING.md#tests) đạt. Xem `check_npc_art()` và `check_distant_npc_click()` trong `check_campus.gd`. Đã so hai hướng ở 1280 × 720, chân lệch bóng dưới 4 đơn vị. Ảnh trên máy ở `.codex-attachments/npc-review/compare-hud.png` và `compare-clean.png`.

## Đã hoàn thành

- [Bản phác thảo đảo Tokyo](storyboard/tokyo-island/index.html) lưu bố cục cũ gồm 6 địa điểm và 5 chặng để so sánh cách vẽ đường. Đã kiểm tra cú pháp JavaScript, đường dẫn tài nguyên và 4 ảnh PNG đi kèm. Khi sửa tuyến trong game, xem [P09](storyboard/s05-s06-plan.md#p09) và `world/zones/`.

- **Chiến đấu khi mở giao diện**. Auto, hồi chiêu, dùng thuốc tự động và quái vẫn hoạt động khi xem bản đồ, túi đồ, cửa hàng hoặc cài đặt. Phím đi và đánh tay bị chặn khi xem bảng. Hồi sinh và cảnh truyện được ưu tiên hiển thị. Xem `world/campus.gd`, `world/campus_hud.gd` và `check_live_combat_with_panels()` trong `check_campus.gd`. Import và 6 bộ mục 09 đều đạt.

- **Thanh EXP** ở giữa cạnh dưới chỉ hiển thị phần trăm trên một thanh 312 × 20. Xem `world/campus_hud.gd` và `world/hud_art/exp_*.svg`. Giữ nguyên công thức và số EXP trong bảng nhân vật. `check_hud_art()` kiểm tra kích thước, căn giữa, cách hiển thị đầu cấp, sát lên cấp và cấp tối đa. Đã xem sáu mức EXP ở 1280 × 720. Import và 6 bộ mục 09 đạt.

- [Quy chuẩn di chuyển · mục 14](../QUY-CHUAN-CODING.md#travel) áp dụng cho mọi khu thường. Nitta và Ijichi không đưa đi nhanh. Chỉ dịch chuyển qua NPC khi vào bản đồ riêng của phó bản hoặc hoạt động theo giờ sau này. Chưa triển khai hai loại hoạt động này.

- **P09 · Một tuyến đi bộ hai chiều**. Trường chỉ có cổng phải. Mở `M → Thế giới` và chọn đích. Cao chuyên Tokyo ↔ Rừng trúc ↔ Đền hoang ↔ Roppongi ↔ Trại Eishu ↔ Dãy giam cũ ↔ Đường núi ↔ Phố ga Kawasaki. Khu giữa có hai cổng, khu cuối có một. WASD, phím mũi tên hoặc Esc hủy lộ trình. Gục rồi về làng vẫn về thẳng trường.
- Giữ mã khu và save. Đền cho qua khi đã mở Roppongi hoặc nhận việc đền. Gojo vẫn giao việc phụ sau khi dọn rừng. Dãy giam cũ mở sau thưởng Eishu, ga mở sau thưởng S04. Đi ngang ba khu cốt truyện đã nhận thưởng không gặp quái. Chọn “Đấu lại” trên bảng nhiệm vụ để bắt đầu trận.
- `world/zones/*.tres` và `catalog.gd` đặt cổng theo thứ tự `menu_row` và kiểm tra giới hạn. `world/campus_map.gd` vẽ đường theo cổng về. `world/campus.gd` xử lý mở khu, đi bộ, Auto và đấu lại. `world/ground_collision.gd` xử lý đường vòng sau NPC sát mép sân.
- [Tuyến đã kiểm thử](storyboard/s05-s06-plan.md#p09) ở `a50d782` đạt import và 6 bộ mục 09. Codex đã xem bản đồ, cổng và biển tên, thử 28 lượt bấm bản đồ, khứ hồi 30/60/120 Hz, 56 cặp khu và 12 lượt Auto đấu lại Eishu sát cổng.
- Claude kiểm tra độc lập trên cây làm việc và commit. Không kẹt trong 588 lượt tới cổng, 13 trạng thái save cũ đi được tới mọi khu đã mở. Auto không qua cổng ở cả 6 khu có quái. Cấp 1–10 đi tới Roppongi không gục trong 30 lượt. Hủy đường đi, hồi sinh, đấu lại và rời Đường núi giữa trận đều đạt.

- **P10 · Vùng cấp 1–19 và 20–29**. Hai nút Tokyo và Kawasaki chỉ đổi góc nhìn. Cấp vùng là gợi ý. Dãy giam cũ thuộc Tokyo, luyện tới cấp 30. Đã có cơ chế S05. Còn tích hợp rạp phim, Cống ngầm và làm trường Satozakura, S06, vùng cấp 30 trở lên.
- **Phố ga Kawasaki** (mã 7) là khu an toàn. Từ ga, cổng trái về Đường núi. Bảng việc săn dẫn về Dãy giam cũ qua Đường núi.
- Bấm bảng việc săn để nhận hoặc trả việc hạ 100 quái ở Dãy giam cũ (một lần, 2.310.000 EXP và 160 Yên). Máy tiếp tế dùng giao dịch của Maki. Nanami chỉ xuất hiện sau S04. Hai dịch vụ của Nitta và Mei Mei hiện dùng vật thể tương tác, chưa có sprite hai người. Mẫu trong `.codex-attachments/mau-kawasaki` lấy trên web, chỉ để tham khảo. Chưa có S18A để chuyển Nanami sang sổ tay.
- Tệp chính gồm `world/zones/kawasaki.tres`, `world/zone_npc.gd`, `world/station_panel.gd`, `world/detention_hunt.tres` và `world/shrine_quests.gd`. Đã qua import và 6 bộ mục 09. Xem `check_station()` và `tools/check_safe_zone.gd` để kiểm tra cổng, điều kiện mở, giao dịch, nạp lại và chống nhận thưởng lặp. Đã xem bản đồ, cảnh ga và các menu với save thử.

- **Dãy giam cũ** mở sau khi nhận thưởng Eishu. Từ trường đi theo `M → Thế giới → Dãy giam cũ`, dùng Q bật Auto và F6 đổi nhân vật. Cấp gợi ý 15–30. Cổng trái quay lại Eishu. Khu 6 dùng `world/zones/detention_wing.tres` và `world/detention_wing.tres`, 12 quái cấp 20 hồi riêng sau 24 giây, có Tinh anh, không có boss.
- Claude đo Auto 10 phút mỗi lượt, không trang bị, cả hai dùng phân bổ treo máy của Yuji. Ở cấp 15/20/25/30, Yuji đạt 27,0/27,2/27,5/27,4 quái mỗi phút (486/392/396/395 nghìn EXP mỗi phút), Megumi đạt 22,5/23,3/23,1/23,4 (406/336/333/337 nghìn EXP mỗi phút). Không gục trong 16 lượt, gồm 8 lượt đo thêm ở cấp 15.
- Giữ hồi sinh 24 giây. Yuji đạt mục tiêu 27 quái mỗi phút. Cấp 15 lên 30 ước tính mất 21 giờ với Yuji và 25 giờ với Megumi. Khi cân bằng lớp nhân vật, xem lại vì Megumi đang hạ quái chậm hơn khoảng 15% dù dự kiến treo máy nhanh nhất.
- Kiểm tra độc lập trên `48dfbe0` đạt cả 6 bộ mục 09. Đo lại cấp 20 trong 10 phút bằng `godot --headless --script res://tools/check_detention.gd -- --measure=20`, thêm `--megumi` để đổi nhân vật. Yuji đạt 27,9 quái/phút, Megumi đạt 22,0, cả hai không gục.

- Thanh EXP dưới HUD dùng `world/campus_hud.gd` và `world/hud_art/exp_{frame,fill}.svg`. Mỗi vạch là 10%. `check_hud_art` thử 0%, dưới 0,1%, 3,3%, 99,9% và cấp tối đa. Bốn bộ kiểm thử mục 09 đạt. Đã xem sân trường và Rừng trúc, thử cả cửa sổ 960 × 540. Chạy `./play.ps1` để xem.

- Khi vẽ mới hoặc vẽ lại, áp dụng [mục 13 · Chuẩn chất lượng Yuji](../QUY-CHUAN-CODING.md#yuji-art). Kiểm tra cả chuyển động sau khi kích hoạt chiêu. Hào quang chỉ co giãn ảnh tĩnh chưa đạt.
- Yuji và Megumi tự áp sát và bám mục tiêu đến lúc đánh trúng. Nếu không có mục tiêu hợp lệ, đòn tấn công không khởi động, không tốn CE và không vào hồi chiêu. Chiêu 4 tự cường hóa vẫn dùng được. Xem `world/campus_strike.gd`, `world/campus_combat.gd`, `characters/megumi/practice.gd` và `forest_farm.gd`.
- Thử `./play.ps1`, đứng cách người rơm vài bước rồi dùng Space hoặc 1–3. Thử lại ở chỗ trống và kiểm tra CE. `check_sure_hits` kiểm tra cả mục tiêu di chuyển và hủy áp sát. `SkillFX.release_echo()` vẽ nhịp hai chiêu 2 của Yuji.
- Godot 4.5.1 đã qua import và bốn bộ kiểm thử headless theo [mục 09](../QUY-CHUAN-CODING.md#tests). Chưa đo riêng lần tải hiệu ứng đầu tiên.
- `world/campus.gd` gom các nhịp vật lý và gọi `advance(dt)` trong `_process()`. HUD thường cập nhật ở 30 Hz. Số sát thương vẽ mỗi khung trên lớp riêng. `check_slow_frames` kiểm tra nhịp vẽ khi máy chậm.

- Hiệu ứng Yuji 1–4 dùng 16 khung trong `characters/yuji/skill_bursts.png`. `skill_fx.gd` đặt điểm neo, `painted_skills.gd` kế thừa `yuji.gd` và vẽ điểm chạm lên `SkillForeground` trong `world/campus.tscn`. `energy_rim.gdshader` giữ viền sáng khi cường hóa. Giữ nguyên nhịp đánh, sát thương và hồi chiêu.
- `yuji.gd` dùng chung cách vẽ cho cả bốn chiêu, gộp tia và tái sử dụng chỉ số tam giác. So với `a3b952e`, 64 cặp ảnh ở hai hướng giống nhau từng pixel. Đo riêng `aura()` trên 300 khung, CPU trung vị giảm từ 0,097 xuống 0,044 ms/lần.
- `locomotion.gd` chỉ dùng hình vẽ liền. `yuji.gd` và `combo_pose.gd` gọi `idle()` với hai tham số. Đã dọn bộ chạy cũ, ảnh tay và shader áo ghép rời. Kiểm tra bằng `check_locomotion` và `check_megumi_motion`.

- Âm thanh Yuji nằm ở `world/audio/`. `game_settings.gd` tách tiếng vung, va chạm, chú lực và bốn tiếng hô Nhật. `campus.gd` chỉ phát khi ra đòn hợp lệ. `combat_target.gd` báo `echo_landed` khi nhịp hai thực sự trừ HP. Thử Space và 1–4 trên người rơm. Chỉnh âm lượng ở mục Hiệu ứng.
- Đã kiểm tra `check_punch_audio`, `check_skill_audio`, cả bốn bộ headless và nghe bản trộn Godot. Nguồn [hiệu ứng](https://soundeffect-lab.info/sound/battle/) và [giọng 吉田史記](https://soundeffect-lab.info/sound/voice/game.html) của 効果音ラボ đã cắt và phối cho game. [Điều khoản](https://soundeffect-lab.info/agreement/) cho phép tích hợp trong game, cấm phát hành riêng bộ âm.

- Yuji dùng 16 khung trong `characters/yuji/fighter.png` với cùng tỉ lệ. Khung 0–3 là dáng đứng gốc, thủ và hai cú đấm. Khung 4–11 là tám nhịp chạy. Khung 12 là gồng, 13–15 là đấm móc. `animation_atlas.tres` đặt điểm neo chân. `painted_pose.gd` đặt điểm nắm đấm cho hiệu ứng. `yuji.gd` chọn tư thế theo thời gian đòn. Giữ 15 xương chạy ngầm, tránh để lộ mối ghép vai và chân. Megumi dùng bộ ảnh riêng.
- `check_campus.gd` kiểm tra từng khung, chiều cao, chân trụ, hai hướng và các nhịp ra đòn. Chạy rồi nhấn Space ba lần để xem đấm thẳng và đấm móc, dùng phím 1–4 để thử kỹ năng.
- Phím **1 · Đấm áp sát** dùng tư thế lao tới, đấm thẳng và chú lực xanh trong `characters/yuji/yuji.gd` và `skill_fx.gd`. Sóng ở `world/campus.gd` chỉ hiện khi trúng. Biểu tượng nằm trong `world/hud_art/yuji_skills.png`. Tên gọi mô tả động tác trong game. Mã save `flash_cut`, vùng đánh và thời điểm gây sát thương được giữ để tương thích.

## Megumi

- Phím **4** dùng tám khung trong `shadow_aura.png`, nối bằng `shadow_aura.gdshader`. `practice.gd` giữ chân lửa tại vị trí Megumi và làm mờ cả viền sáng lúc hết 60 giây. `shadow_fx.gd` vẽ tia bay lệch nhịp. Không đổi CE hoặc sát thương.
- Bốn bộ kiểm thử ở mục 09 đã đạt. Đã xem trong Godot khi chạy, đảo hướng, đấm và gọi Nue. `check_megumi_practice` kiểm tra thời gian và vị trí ở 30/60/120 FPS, hết hiệu lực và đặt lại. Clip cục bộ `%TEMP%/yuji-render-2537/Megumi-aura.mp4` tua tới 0,5 giây cuối.
- `characters/megumi/mahoraga.gd` cho Ma Hư La quay theo hướng chạy sau 8 px đổi chiều, quay về mục tiêu sau khi dừng 0,15 giây hoặc khi giơ đao và chém. `check_summon_follow` thử cả hai hướng ở 30/60/120 Hz.
- `forest_farm.gd` bắt đầu áp sát ngay khi giữ Space. `practice.gd` bỏ bước tính va chạm lúc đứng yên. `check_sure_hits` và `check_megumi_practice` thử giữ Space từ 600 px và thả S ở 30/60/120 FPS.
- `shadow_fx.gd` dùng `shadow_bursts.png` và `toad_splash.png` cho vết vuốt, nước khi Cóc trói, sét tím của Nue và đường chém của Ma Hư La. Thử phím 1–5, nhấn R để đặt lại sân tập. `check_summon_motion` kiểm tra khung và điểm neo.
- `characters/megumi/motion.gd` dùng tám tư thế chạy trong `run.png`, căn chân và nhịp bật bằng `run.tres`. Đứng, đấm, kết ấn và trúng đòn dùng `poses.tres`. Chỉ chạy `tools/bake_megumi.gd` khi thay ảnh gốc của `poses.png`.
- Thử `./play.ps1 -Megumi` hoặc F6 ở Rừng trúc. Chạy ngang, dọc, chéo rồi quay đầu và đấm. `check_megumi_motion` và `check_megumi_facing` kiểm tra khung chạy, hướng quay và chuyển về tư thế thủ.
