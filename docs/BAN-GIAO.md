# Bàn giao · Yuji và Megumi

- [Quy chuẩn di chuyển · mục 14](../QUY-CHUAN-CODING.md#travel) áp dụng cho mọi khu thường. Nitta và Ijichi không đưa đi nhanh. Chỉ dịch chuyển qua NPC khi vào bản đồ riêng của phó bản hoặc hoạt động theo giờ sau này. Chưa triển khai hai loại hoạt động này.

- **P10 · Vùng cấp 1–19 và 20–29**. Mở `M → Thế giới`. Nút Tokyo hoặc Kawasaki phía trên đổi góc nhìn. Chọn địa điểm bên phải để đi bộ. Cầu nối Tokyo với vùng đất phía đông. Cấp chỉ là gợi ý, điều kiện vào ga vẫn là nhận thưởng Eishu. Dãy giam cũ ở Tokyo vẫn luyện đến cấp 30.
- `world/zones/zone.gd` khai báo vùng và cấp. `world/zones/kawasaki.tres` đặt ga trên bản đồ. `world/campus_map.gd` chia danh sách theo vùng. Đã chừa chỗ cho rạp phim, Cống ngầm và trường Satozakura. Chưa thêm ba địa điểm này, S05–S06 hay vùng cấp 30 trở lên. Import và 6 bộ mục 09 đạt. Đã xem cả ba góc bản đồ, thử khóa ga và vào ga dưới cấp 20 sau thưởng Eishu.

- **P09 · Đi bộ hai chiều** theo tuyến Cao chuyên Tokyo ↔ Trại Eishu ↔ Dãy giam cũ ↔ Phố ga Kawasaki. Từ trường, hai cổng dưới hàng người rơm đi Trại Eishu (trái) và Roppongi (phải). Đường núi ở mép trái sân. Chọn khu cuối bằng `M → Thế giới`. WASD, phím mũi tên hoặc Esc hủy lộ trình. Nhận nhiệm vụ từ Gojo cũng tự đi tới cổng Roppongi, Eishu hoặc Đường núi. Gục rồi về làng vẫn hồi sinh ngay ở trường.
- Sau khi nhận thưởng Eishu, cổng giữa song sắt mở sang khu 6. Đi ngang không có quái. Bấm “Đấu lại Trại Eishu” ở dòng thứ hai bảng nhiệm vụ để gọi lại quái và đánh Finger Bearer. Lộ trình chỉ tồn tại trong phiên chơi, không đổi cấu trúc save.
- `world/zones/campus.tres` đặt cổng theo nền. `campus_movement.gd` lấy hướng ra từ `at` tới `arrival`. `check_vertical_gates()` kiểm tra hai cổng dưới, cổng trên tại Eishu và Auto đánh cả sáu người rơm.
- `check_world_map_walks()` kiểm tra 28 lượt từ trường tới 7 khu đã mở bằng danh sách, tên, hình địa điểm và chặng “Đi tiếp”. Khi bấm, nhân vật phải giữ nguyên vị trí và mã khu. Mỗi chặng phải đi tới cổng rồi mới chuyển cảnh và xuất hiện đúng điểm bên kia. `check_story()` và `check_jogo()` kiểm tra đường đi sau khi nhận nhiệm vụ từ Gojo.
- Claude thử trên bản sao, 18 lượt khứ hồi giữa khu 6 và 7 đều đạt. Auto không tự qua cổng trong 120 phút với Megumi và 30 phút với Yuji. Megumi tới gần nhất 146 px, cổng kích hoạt dưới 91 px. Giữ quái cuối ở (2960, 1080). Thử lại nếu dời cổng phải hoặc tăng tầm lùi của Megumi.
- Xem `world/zones/gate.gd`, `catalog.gd`, `world/campus.gd`, `campus_map.gd` và `story_director.gd`. Đã qua import và cả 6 bộ mục 09 trên bản tách riêng, gồm `check_walking_route()` ở 30/60/120 Hz và `check_story()`. Đã xem bản đồ và đi qua các cổng bằng save thử.

- **Phố ga Kawasaki** (mã 7) mở cùng Dãy giam cũ sau khi nhận thưởng Eishu. Chạy `./play.ps1`, chọn `M → Thế giới → Phố ga Kawasaki`. Nhân vật đi qua cổng phải Dãy giam cũ. Cổng trái ở ga đưa về bãi săn. Trong ga không có quái, không nhận sát thương, Auto không chọn mục tiêu.
- Bấm bảng việc săn để nhận hoặc trả việc hạ 100 quái ở Dãy giam cũ (một lần, 2.310.000 EXP và 160 Yên). Máy tiếp tế dùng giao dịch của Maki. Nanami chỉ xuất hiện sau S04. Hai dịch vụ của Nitta và Mei Mei hiện dùng vật thể tương tác, chưa có sprite hai người. Mẫu trong `.codex-attachments/mau-kawasaki` lấy trên web, chỉ để tham khảo. Chưa có S18A để chuyển Nanami sang sổ tay.
- Tệp chính gồm `world/zones/kawasaki.tres`, `world/zone_npc.gd`, `world/station_panel.gd`, `world/detention_hunt.tres` và `world/shrine_quests.gd`. Đã qua import và 6 bộ mục 09. Xem `check_station()` và `tools/check_safe_zone.gd` để kiểm tra cổng, điều kiện mở, giao dịch, nạp lại và chống nhận thưởng lặp. Đã xem bản đồ, cảnh ga và các menu với save thử.

- **Dãy giam cũ** mở sau khi nhận thưởng Eishu. Từ trường đi theo `M → Thế giới → Dãy giam cũ`, dùng Q bật Auto và F6 đổi nhân vật. Cấp gợi ý 15–30. Cổng trái quay lại Eishu. Khu 6 dùng `world/zones/detention_wing.tres` và `world/detention_wing.tres`, 12 quái cấp 20 hồi riêng sau 24 giây, có Tinh anh, không có boss. S05, S06 và Cống ngầm chưa làm.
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
