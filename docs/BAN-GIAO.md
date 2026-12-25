# Bàn giao · Yuji

- Yuji dùng chung `characters/yuji/rig_parts.png` cho đứng, chạy, đấm, bốn kỹ năng và dư ảnh. Chỉnh kích thước tại `locomotion.tres`, nhịp chân tại `locomotion.gd`, tư thế đánh tại `combo_pose.gd` và `yuji.gd`. Megumi dùng chế độ `Appearance.SHEET` với `run_strip.png` và đầu riêng.
- Trong `check_campus.gd`, `check_yuji_skin` kiểm tra hai bước chân luân phiên, một bộ ảnh và kích thước 17 phần hình khi đổi tư thế. `check_shoes` và `check_locomotion` kiểm tra chân trụ ở 30/60/120 FPS. Chạy rồi bấm Space hoặc 1–4 để xem chuyển động.
- Phím **1 · Đấm áp sát** dùng tư thế lao tới, đấm thẳng và chú lực xanh trong `characters/yuji/yuji.gd` và `skill_fx.gd`. Sóng ở `world/campus.gd` chỉ hiện khi trúng. Biểu tượng nằm trong `world/hud_art/yuji_skills.png`. Tên gọi mô tả động tác trong game. Mã save `flash_cut`, vùng đánh và thời điểm gây sát thương được giữ để tương thích.
- Thử bằng `./play.ps1`, chọn Yuji, đến gần người rơm và nhấn **1**. Bài kiểm tra trong `check_campus.gd` có cả tình huống đánh trúng và hụt.
- Godot 4.5.1 đã qua bước import và cả bốn bộ kiểm thử headless ở [mục 09](../QUY-CHUAN-CODING.md#tests). Đã xem khung hình đứng, chạy và đấm trong Godot. Phiên Claude Code trong VS Code chưa kết nối được.
