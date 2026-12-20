# Sakura Passage

Game hành động 2D pixel art với nhân vật Koharu, hệ xương 14 khớp và sân đấu tuyết.

## Chạy game

Mở `project.godot` bằng Godot 4.5.1 và nhấn **F5**. Scene chính là `world/pixel.tscn`. Mở `characters/koharu/demo.tscn` và nhấn **F6** để xem cận cảnh.

| Phím | Thao tác |
| --- | --- |
| WASD, phím mũi tên hoặc chuột trái | Di chuyển |
| J hoặc Enter | Đánh kiếm, nhấn liên tiếp để nối đòn |
| 1–4 hoặc K, L, U, I | Dùng kỹ năng |
| Space hoặc chuột phải | Đổi mức thu phóng |
| B | Hiện hoặc ẩn khung xương |
| F11 | Chuyển chế độ toàn màn hình |
| Esc | Thoát |

## Kiểm tra

Chạy trong thư mục dự án với Godot có trong PATH.

```sh
godot --headless --import
godot --headless --script res://check.gd
```

Trên Windows, `play.ps1 -GodotPath <đường-dẫn-tới-Godot.exe>` mở game ở chế độ toàn màn hình.
