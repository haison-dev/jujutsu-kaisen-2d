# Jujutsu Kaisen 2D

Game hành động pixel 2D với Yuji Itadori. Gặp Gojo và luyện tập ở Cao chuyên Tokyo, sau đó qua cổng đến Rừng trúc để đánh nguyền hồn và boss Quỷ Sừng Đỏ.

## Chạy game

Mở `project.godot` bằng Godot 4.5.1 và nhấn **F5**. Màn chơi chính là `world/campus.tscn`.

Trên Windows, chạy `./play.ps1 -GodotPath <đường-dẫn-tới-Godot.exe>` từ PowerShell để mở toàn màn hình.

| Điều khiển | Thao tác |
| --- | --- |
| WASD, phím mũi tên hoặc chuột trái | Di chuyển |
| F hoặc nhấp vào Gojo | Trò chuyện |
| Space | Đấm liên hoàn |
| 1–4 | Dùng kỹ năng |
| Q | Bật hoặc tắt tự đánh. Khi bật, nhân vật chờ mục tiêu hồi sinh rồi đánh tiếp |
| M | Mở hoặc đóng bản đồ |
| F11 | Chuyển chế độ toàn màn hình |
| Esc | Đóng giao diện, dừng tự đánh hoặc thoát game |

## Kiểm thử

Chạy từ thư mục dự án khi Godot đã có trong PATH.

```sh
godot --headless --import
godot --headless --script res://check_campus.gd
```
