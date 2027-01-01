# Bàn giao · Mốc MVP

**Mục lục** · [BG01 Bản hiện tại](#bg01) · [BG02 Chạy và kiểm thử](#bg02) · [BG03 Kế hoạch tiếp theo](#bg03)

<a id="bg01"></a>
## BG01 · Bản hiện tại

Người dùng đã xác nhận MVP đạt. Bản Windows x64 gần nhất được đóng gói từ `aa52470` với Godot 4.5.1.

- [Ba lớp chơi được](../characters/character_classes.gd) gồm Yuji, Megumi và Nobara. [Hồ sơ nhân vật](../world/accounts/local_accounts.gd) giữ tiến độ riêng theo ô. Ô Panda còn trong bản lưu cũ được đánh dấu ngừng hỗ trợ.
- [Màn đăng nhập](../world/ui/entrance/entrance.gd) có hộp thoại giữa màn hình. [Yuji](../characters/yuji/figure.gd) dùng bộ khớp cùng màu khi nghỉ, chạy và đánh. [Atlas NPC](../characters/npcs/) và [bộ dựng đối thủ](../characters/enemies/) đã được đồng bộ màu.
- [Storyboard chính](storyboard/JJK-Storyboard.json) dùng để tra cảnh S01–S19, nhiệm vụ và tuyến khu vực. [Kiến trúc](architecture.md) và [bản đồ mã](BAN-DO-MA.md) chỉ vị trí triển khai.

<a id="bg02"></a>
## BG02 · Chạy và kiểm thử

- Chạy từ dự án theo [README](../README.md#chạy-game) hoặc theo [hướng dẫn gói Windows](OPEN-TEST.md).
- Bản Windows đã qua nhập tài nguyên, đóng gói đủ 31 khu và khởi động Godot headless 720 khung. Các lần kiểm tra headless gần nhất đạt đăng nhập, khu an toàn, chuyển động và chiến đấu của Yuji, cùng các ca quái và boss. Phần hình ảnh của những thay đổi gần nhất đã được xem bằng ảnh dựng CPU.
- Dùng `powershell -NoProfile -ExecutionPolicy Bypass -File tools/verify.ps1` để kiểm thử hoặc thêm `-StructureOnly` để kiểm tra cấu trúc, tài liệu và diff.

<a id="bg03"></a>
## BG03 · Kế hoạch tiếp theo

[Kế hoạch sau MVP](KE-HOACH.md) đang chờ mục tiêu mới. Các đề xuất và vấn đề ghi nhận trước đây nằm trong [ghi chú lưu trữ](luu-tru-mvp/GHI-CHU.md). Chi tiết các đợt triển khai và lần kiểm thử trước nằm trong [nhật ký bàn giao cũ](BAN-GIAO-CU.md).
