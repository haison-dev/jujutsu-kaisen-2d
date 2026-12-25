# Bàn giao · Yuji

- Đã vẽ lại 12 tư thế trong `characters/yuji/fighter.png`, các bộ phận trong `rig_parts.png` và 8 nhịp chạy. Đối chiếu với Gojo ở tỉ lệ chơi. Megumi dùng chung thân và bước chạy, có đầu và màu áo riêng.
- Khi sửa ảnh chạy, cập nhật `tools/run_art/yuji.png` rồi chạy `godot --headless --script res://tools/bake_yuji_run.gd` để dựng lại `characters/yuji/run_strip.png`. Vùng so màu tóc và mặt nằm trong `check_campus.gd`, hàm `check_run_art`.
- Godot 4.5.1 đã qua bước import và cả bốn bộ kiểm thử headless ở [mục 09](../QUY-CHUAN-CODING.md#tests). Đã xem khung hình đứng, chạy và đấm trong Godot. Phiên Claude Code trong VS Code chưa kết nối được.
