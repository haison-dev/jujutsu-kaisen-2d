# Bàn giao · Yuji

- Đã vẽ lại 12 tư thế trong `characters/yuji/fighter.png`, các bộ phận trong `rig_parts.png` và 8 nhịp chạy. Đối chiếu với Gojo ở tỉ lệ chơi. Megumi dùng chung thân và bước chạy, có đầu và màu áo riêng.
- Khi sửa ảnh chạy, cập nhật `tools/run_art/yuji.png` rồi chạy `godot --headless --script res://tools/bake_yuji_run.gd` để dựng lại `characters/yuji/run_strip.png`. Vùng so màu tóc và mặt nằm trong `check_campus.gd`, hàm `check_run_art`.
- Phím **1 · Đấm áp sát** dùng tư thế lao tới, đấm thẳng và chú lực xanh trong `characters/yuji/yuji.gd` và `skill_fx.gd`. Sóng ở `world/campus.gd` chỉ hiện khi trúng. Biểu tượng nằm trong `world/hud_art/yuji_skills.png`. Tên gọi mô tả động tác trong game. Mã save `flash_cut`, vùng đánh và thời điểm gây sát thương được giữ để tương thích.
- Thử bằng `./play.ps1`, chọn Yuji, đến gần người rơm và nhấn **1**. Bài kiểm tra trong `check_campus.gd` có cả tình huống đánh trúng và hụt.
- Godot 4.5.1 đã qua bước import và cả bốn bộ kiểm thử headless ở [mục 09](../QUY-CHUAN-CODING.md#tests). Đã xem khung hình đứng, chạy và đấm trong Godot. Phiên Claude Code trong VS Code chưa kết nối được.
