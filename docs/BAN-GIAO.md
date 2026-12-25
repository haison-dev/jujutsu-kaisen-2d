# Bàn giao · Yuji và Megumi

- Hiệu ứng Yuji 1–4 dùng 16 khung trong `characters/yuji/skill_bursts.png`. `skill_fx.gd` đặt điểm neo, `painted_skills.gd` kế thừa `yuji.gd` và vẽ điểm chạm lên `SkillForeground` trong `world/campus.tscn`. `energy_rim.gdshader` giữ viền sáng khi cường hóa. Giữ nguyên nhịp đánh, sát thương và hồi chiêu.
- `yuji.gd` dùng chung cách vẽ cho cả bốn chiêu, gộp tia và tái sử dụng chỉ số tam giác. So với `a3b952e`, 64 cặp ảnh ở hai hướng giống nhau từng pixel. Đo riêng `aura()` trên 300 khung, CPU trung vị giảm từ 0,097 xuống 0,044 ms/lần.
- `animation_validation_error()` trong `yuji.gd` đã bỏ tham chiếu `StrideSkin` để Claude dọn bộ chạy cũ. Giữ `SkillFX.release_echo()` cho nhịp hai chiêu 2. Thử trên người rơm với bản gộp 8 nhịp vật lý mỗi khung của Claude, Yuji vẽ một lần mỗi khung và đòn đánh trừ HP hai lần.
- `yuji.gd` gọi `rig.idle(clock, dt)` khi dừng chạy và khi cường hóa. Claude đã cập nhật `locomotion.gd` và `combo_pose.gd` cùng đợt bỏ `SHEET`, giữ hệ số `dt * 2.5` cho chuỗi đấm.
- Đã chạy Godot `--headless --script` với `check_campus.gd` và `tools/check_{travel,builds,entrance}.gd`, cả bốn đều đạt. Dùng `./play.ps1`, thử 1–4 trên người rơm để xem vệt lướt, đòn hai nhịp, Hắc Thiểm và lửa xanh.

- Âm thanh Yuji nằm ở `world/audio/`. `game_settings.gd` tách tiếng vung, va chạm, chú lực và bốn tiếng hô Nhật. `campus.gd` chỉ phát khi ra đòn hợp lệ. `combat_target.gd` báo `echo_landed` khi nhịp hai thực sự trừ HP. Thử Space và 1–4 trên người rơm. Chỉnh âm lượng ở mục Hiệu ứng.
- Đã kiểm tra `check_punch_audio`, `check_skill_audio`, cả bốn bộ headless và nghe bản trộn Godot. Nguồn [hiệu ứng](https://soundeffect-lab.info/sound/battle/) và [giọng 吉田史記](https://soundeffect-lab.info/sound/voice/game.html) của 効果音ラボ đã cắt và phối cho game. [Điều khoản](https://soundeffect-lab.info/agreement/) cho phép tích hợp trong game, cấm phát hành riêng bộ âm.

- Yuji dùng 16 khung trong `characters/yuji/fighter.png` với cùng tỉ lệ. Khung 0–3 là dáng đứng gốc, thủ và hai cú đấm. Khung 4–11 là tám nhịp chạy. Khung 12 là gồng, 13–15 là đấm móc. `animation_atlas.tres` đặt điểm neo chân. `painted_pose.gd` đặt điểm nắm đấm cho hiệu ứng. `yuji.gd` chọn tư thế theo thời gian đòn. Giữ 15 xương chạy ngầm, tránh để lộ mối ghép vai và chân. Megumi dùng bộ ảnh riêng.
- `check_campus.gd` kiểm tra từng khung, chiều cao, chân trụ, hai hướng và các nhịp ra đòn. Chạy rồi nhấn Space ba lần để xem đấm thẳng và đấm móc, dùng phím 1–4 để thử kỹ năng.
- Phím **1 · Đấm áp sát** dùng tư thế lao tới, đấm thẳng và chú lực xanh trong `characters/yuji/yuji.gd` và `skill_fx.gd`. Sóng ở `world/campus.gd` chỉ hiện khi trúng. Biểu tượng nằm trong `world/hud_art/yuji_skills.png`. Tên gọi mô tả động tác trong game. Mã save `flash_cut`, vùng đánh và thời điểm gây sát thương được giữ để tương thích.
- Thử bằng `./play.ps1`, chọn Yuji, đến gần người rơm và nhấn **1**. Bài kiểm tra trong `check_campus.gd` có cả tình huống đánh trúng và hụt.
- Godot 4.5.1 đã qua bước import và cả bốn bộ kiểm thử headless ở [mục 09](../QUY-CHUAN-CODING.md#tests). Đã xem khung hình đứng, chạy và đấm trong Godot.

## Megumi

- `characters/megumi/motion.gd` dùng 16 tư thế trong `poses.png`, neo chân theo `poses.tres`. Bốn hình chạy phủ tám nhịp theo quãng đường. Khi thay ảnh nguồn, chạy `tools/bake_megumi.gd` rồi import lại.
- Thử `./play.ps1 -Megumi` hoặc bấm F6 trong Rừng trúc. `check_megumi_motion` kiểm tra tỷ lệ, nhịp chân, ba đòn đánh, năm thế kết ấn và phản ứng trúng đòn.
