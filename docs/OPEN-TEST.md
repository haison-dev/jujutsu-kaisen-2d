# Hướng dẫn chơi thử · Jujutsu Kaisen 2D

## Mở game trên Windows x64

1. Giải nén toàn bộ gói ZIP vào một thư mục. Giữ tệp `JujutsuKaisen2D.pck` cạnh `JujutsuKaisen2D.exe`, rồi mở `JujutsuKaisen2D.exe`.
2. Chọn **Đăng ký**, nhập tên đăng nhập dài 3–24 ký tự (bắt đầu bằng chữ, dùng a–z, số, dấu gạch dưới hoặc gạch ngang) và mật khẩu riêng cho bản thử dài ít nhất 8 ký tự. Sau đó đăng nhập.
3. Chọn một ô trống, chọn lớp, nhập tên nhân vật và bấm **Tạo và vào game**. Tài khoản và tiến độ được lưu trên máy. Có thể dùng tài khoản thử mới để giữ riêng tiến độ đang chơi.

Tạo nhân vật mới để chơi từ cấp 1 trong bản phát hành. Mục **Nhân vật test** chỉ xuất hiện ở bản debug sau khi đăng nhập. Yuji, Megumi, Nobara và Panda ở mục này có cấp 80, đủ kỹ năng và Lãnh địa, mở sẵn các khu vực và dùng bản lưu riêng.

Bản thử chưa ký số. Có thể đối chiếu mã SHA-256 của gói ZIP với mã đi kèm khi nhận gói.

## Lượt chơi đầu

1. Dùng **WASD**, phím mũi tên hoặc chuột trái để đi. Bấm **Gojo** và nhận bài tập. Nếu đứng xa, nhân vật tự đi đến gần NPC.
2. Dùng **Tab** để chọn người rơm, **Space** để đánh thường và các phím số để dùng kỹ năng đã học. Bấm **Kỹ năng** khi có chấm đỏ. Bấm dòng trong **Nv. Chính** để tìm mục tiêu tiếp theo.
3. Sau bài tập, bấm Gojo để xem hướng đi Roppongi. Thử nhấn **M** mở bản đồ, bấm một mốc đã mở để đi bộ qua cổng.
4. Chọn **Cài đặt → Lưu và đăng xuất**, đăng nhập lại và kiểm tra nhân vật, trang bị và mốc nhiệm vụ vừa đạt.

## Báo lỗi

Ghi tên gói ZIP, phiên bản Windows, độ phân giải, chế độ cửa sổ hoặc toàn màn hình, tên lớp, cấp độ, khu vực và nhiệm vụ đang làm. Liệt kê thao tác từ lúc bắt đầu đến khi gặp lỗi, kết quả mong đợi, kết quả thực tế và số lần lặp lại. Nếu có thể, kèm ảnh, đoạn quay hoặc tệp `%APPDATA%\Godot\app_userdata\Sakura Passage\logs\godot.log`. Bỏ thông tin tài khoản và mật khẩu khỏi nội dung gửi. Các hồ sơ nằm trong thư mục `accounts` bên cạnh `logs`.

## Dựng lại gói Windows x64

Dùng bản sao nguồn ở đúng commit trên tệp kê khai của gói. Dùng Godot 4.5.1 và template export `4.5.1.stable` cùng phiên bản. Trên máy phát triển, các tệp `windows_release_x86_64.exe` và `windows_debug_x86_64.exe` có trong `D:\CODE\Tools\SakuraAndroid\template.tpz`, dưới thư mục `templates/`. Có thể đặt chúng trong thư mục template của Godot hoặc chỉ trực tiếp đường dẫn trong mục **Custom Template** của cấu hình export.

Dùng cấu hình **Windows x64** trong [export_presets.cfg](../export_presets.cfg). Cấu hình đóng gói mọi tài nguyên dùng lúc chơi, kể cả các khu được tải động, rồi bỏ tài liệu, công cụ kiểm thử và nguồn vẽ.

Từ thư mục gốc của bản sao, đặt `$godot` là đường dẫn tới bản Godot console và `$output` là thư mục đầu ra đã tạo bên ngoài cây nguồn.

```powershell
& $godot --headless --path . --import
if ($LASTEXITCODE -ne 0) { throw 'Godot import failed' }
& $godot --headless --path . --export-release 'Windows x64' (Join-Path $output 'JujutsuKaisen2D.exe')
if ($LASTEXITCODE -ne 0) { throw 'Windows export failed' }
```

Dùng `--export-debug` và một thư mục đầu ra riêng khi cần bản thử nhân vật cấp 80. Kiểm tra khởi động headless từ thư mục đầu ra bằng chính tệp `.exe`; giữ nhật ký và kiểm tra tệp `.pck` đã được nạp. Gói ZIP chứa `.exe`, `.pck`, hướng dẫn, tệp kê khai và thông báo nguồn cho Godot, phông Fira Sans Condensed và âm thanh từ Sound Effect Lab.
