# Bàn giao

**Quy trình Codex** · [29 tác vụ](PHAN-CONG-AI.md) đã đối chiếu với 5 [cấu hình subagent Codex](../.codex/agents/). Vẽ dùng Astra xhigh. `tools/verify.ps1 -StructureOnly` đạt kiểm tra cấu trúc và tài liệu. Cấu hình cũ được lưu ở bản `dedd720`.

**Màu Yuji** · Tô theo dáng nghỉ trên [atlas đánh, chạy](../characters/yuji/parts.png) và [atlas đứng, cưỡi](../characters/figure/stand_parts.png). [Dựng màu sau đóng gói](../.codex-attachments/yuji-palette/GHI-CHU.md), [ảnh CPU trước và sau](../.codex-attachments/yuji-palette/truoc-sau.png). Godot `--headless` đạt `check_stand`, `check_yuji_fx`, `check_yuji_domain`, `check_forms`, `check_outfits` và `check_mount_art`. `verify.ps1` vướng lỗi có sẵn trong [check_picture_sets](../check_campus.gd#L967), ép `Sprite2D` thành `MeshInstance2D`. Chưa thử GPU hay chơi tay.

**Xe đạp** · [Chân nhìn nghiêng](../characters/mounts/hound_legs.gd) tì lên [hai bàn đạp](../characters/mounts/carriage.gd) ở cả hai hướng. Đạt `godot --headless --script res://tools/check_mount_art.gd` với 20.160 khung và `verify.ps1 -StructureOnly`. Đã xem [ảnh CPU](../.codex-attachments/mau-thu-cuoi/xe-dap/truoc-sau.png), chưa thử GPU hay chơi tay.

**MVP RC2** · Đồ boss ở S06, S12 và S17 còn trên đất sau hồi kết. Cẩm nang và Hoạt động tự đóng khi hiện bảng hồi sinh hoặc trang truyện. Thi diệt quái, giải đấu và phó bản có nhãn riêng, với một nút **Trở về** khi thua và giữ nguyên số bùa. [Luồng hồi kết](../world/campus.gd), [bảng lượt chơi](../world/ui/dungeon_panel.gd), [bảng hồi sinh](../world/ui/campus_revival_panel.gd).

Chạy `powershell -NoProfile -ExecutionPolicy Bypass -File tools/verify.ps1` hoặc thêm `-StructureOnly` để kiểm tra nhanh. Godot headless đạt [hồi kết và hồi sinh](../tools/check_regions.gd) với `-- --only=endings` và [thao tác bảng lượt chơi](../tools/check_dungeon_panel.gd) ở 720p, 1080p. Chưa xem hình trên GPU hoặc thử cảm giác chơi bằng tay.

**Ngọc Khuyển đen và hồ sơ lỗi** · [Sưu tập](../world/progression/wardrobe.gd) mở thú cưỡi cấp 20 sau Eishu, giá 7.000 Yên, tăng 20% tốc độ. [Bộ vẽ](../characters/mounts/hound.gd) có tám dáng chạy và một dáng đứng. [Màn hình chọn nhân vật](../world/ui/entrance/entrance.gd) giữ nguyên tệp lỗi và cho chọn ô khác. Bản sạch chạy `powershell -NoProfile -ExecutionPolicy Bypass -File tools/verify.ps1` đạt 52/52, gồm `check_entrance`, `check_wardrobe` và `check_mount_art` với 20.160 khung. Đã xem [ảnh CPU](../.codex-attachments/mau-thu-cuoi/ngoc-khuyen/mvp/ngoc-khuyen-mobile.jpg), chưa thử GPU và cảm giác chơi.

**Thi diệt quái** · Sau Rừng trúc và khi đã mở Phố ga Kawasaki, vào [Hoạt động](../world/ui/activity_panel.gd) để gặp Mori Ren, chọn **Thi diệt quái → Vào thi**. Hai mục cần mạng vẫn đóng. `godot --headless --script res://tools/check_skill_bar.gd` đạt 720p và 1080p, gồm sai giáo viên, khóa khu, lỗi lưu và hoàn lượt khi rời trước khi hạ quái. Chưa xem cửa sổ thật.

**Nhân vật thử** · Trong bản debug, đăng nhập rồi bấm Yuji, Megumi, Nobara hoặc Panda ở mục **Nhân vật test**. [Màn hình chọn](../world/ui/entrance/entrance.gd) mở nhân vật cấp 80, đủ kỹ năng, Lãnh địa và khu vực. [Hồ sơ thử](../world/accounts/test_characters.gd) có tệp lưu riêng. Tài khoản có bốn ô nhân vật thường. Chạy `powershell -NoProfile -ExecutionPolicy Bypass -File tools/verify.ps1`. Đã chạy ngầm và đạt [bài thử nhân vật](../tools/check_test_characters.gd), `check_entrance` và `verify_region_ui`. Chưa xem giao diện trên cửa sổ thật hoặc thử cảm giác chơi bằng tay.

**Vẽ lại ngoại trang** · [Gojo và Sukuna](../characters/figure/form.gd) nay dùng chính tay, chân và khớp của Yuji, Megumi trong mọi đòn. [Bộ vẽ](../characters/figure/source/cut_forms.gd) chỉ đổi màu vải, giày, cúc, rồi gắn đầu và cổ áo từ tranh gốc. Dáng đứng là nguyên tranh gốc, không cắt. Bộ 16 mảnh cũ đã xóa vì vỡ khớp khi chạy và đánh. Khe dưới mũ, tay áo nát ở thế thủ và hông rách khi đá của Yuji đã sửa trong ngoại trang; hình Yuji gốc vẫn còn các lỗi này. Xem [đủ các đòn và chuyển động](../.codex-attachments/mau-ngoai-trang/bien-hinh/v20/xem.html), [cách vẽ](NGOAI-TRANG.md#cach-ve). [Thử khớp](../tools/check_forms.gd) và [thử trong cảnh](../tools/check_form_field.gd) đạt. Ảnh dựng CPU, chưa kiểm GPU.

**Dáng Gojo** · Người dùng chọn tỉ lệ dáng đứng làm chuẩn. Dáng đứng đã kéo cao khoảng 7%. Dáng chạy v29 ráp từ bốn tranh của Codex, mỗi chân đi qua bảy tranh trong một vòng, cùng nhịp với Yuji và cùng màu với dáng đứng. Khớp ở [gojo_run.gd](../characters/figure/gojo_run.gd), bước chân ở [gojo_stride.gd](../characters/figure/gojo_stride.gd). Xem [ảnh động](../.codex-attachments/mau-ngoai-trang/bien-hinh/v29/gojo-chay.gif). `check_forms`, `check_form_field`, `check_stand` đạt. Người dùng đã duyệt tạm v29; chưa duyệt hình cuối. Đòn đánh của Gojo vẫn dùng khung của lớp, Sukuna giữ bản v24.

**Ngoại trang biến hình** · [Kế hoạch](NGOAI-TRANG.md) và [bản xem trên máy](../.codex-attachments/mau-ngoai-trang/bien-hinh/v20/xem.html). Đã thử với vật phẩm tạm. Còn luật mua, mặc, lưu theo lớp và cộng chỉ số.

**So sánh ngoại trang** · [Sưu tập](../world/ui/inventory/wardrobe_panel.gd) và Túi lọc mẫu theo lớp, bỏ lựa chọn cũ khi đổi lớp và đọc `tier`, `bonuses` từ [danh mục](../world/progression/wardrobe.gd). [Kiểm tra giao diện](../tools/check_wardrobe_panel.gd) đạt bốn lớp ở 720p và 1080p, gồm ô trống, hai bộ thử, so sánh sáu dòng và cảnh báo EXP ở cấp tối đa. Sáu bộ cũ vẫn chỉ đổi hình. Hai bộ mới chưa có trong danh mục.

**Megumi ô 6** · [Mãn Tượng](../.codex-attachments/tam-ky-nang/megumi/live-6.mp4) cắt chín mảnh tại cùng mép cổng. Voi đáp ở 0,60 giây sau mục tiêu và dấu báo đòn. `check_megumi_fx.gd` đạt hai hướng 30/60/120 Hz có ô 4. [Chín clip Megumi](../.codex-attachments/tam-ky-nang/megumi/xem.html) và [chín clip Yuji](../.codex-attachments/tam-ky-nang/yuji/xem.html) dựng bằng CPU. Đã giải mã đủ tệp, chưa duyệt trên GPU.

**Megumi ô 5** · [Thoát Thố](../.codex-attachments/tam-ky-nang/megumi/live-5.mp4) thả 16 thỏ qua hai cổng nhỏ, giữ nhịp né ở 0,30 giây. `check_megumi_fx.gd` kiểm cả hai hướng, hai nhánh và hủy chiêu.

**Megumi ô 3** · [Nue](../.codex-attachments/tam-ky-nang/megumi/live-3.mp4) đập cánh ra khỏi cổng trước khi phóng sét ở 0,28 giây, trúng ở 0,60 giây. Cánh ở sau người để không che mặt khi đánh gần, kể cả khi bật ô 4. `check_megumi_gate.gd` kiểm cả Cóc, Nue, Ngọc Khuyển và Ma Hư La hai hướng 30/60/120 Hz.

**Megumi ô 2** · [Cóc](../.codex-attachments/tam-ky-nang/megumi/live-2.mp4) nhảy qua cổng riêng, phóng lưỡi sau khi lộ miệng. Kiểm hai phía 30/60/120 Hz ở mốc 0,18 giây, có ô 4 và quay về theo người chơi.

**Megumi ô 8** · [Ám Ế Đình Viên](../.codex-attachments/tam-ky-nang/megumi/live-8.mp4) giữ ấn 1,20 giây, hai bờ nước dâng theo sáu nhịp. Sàn nằm trên nền và dưới dấu báo đòn boss. Kiểm bằng `check_megumi_fx.gd` hai hướng 30/60/120 Hz với ô 4. Clip CPU 13,4 giây, màu nước và ánh sáng mô phỏng.

**Panda · 30/12/2026.** [Tám kỹ năng và Lãnh địa](../.codex-attachments/tam-ky-nang/panda/xem.html) có ba tốc độ xem. Giữ dáng và hào quang ô 4. [Lửa và sóng vàng](../characters/panda/attack_light.gd) đi theo đòn đánh. [Tam Lõi Hợp Kích](../characters/panda/fx.gd) đổi màu qua ba nhịp, vệt xanh rộng nằm sau mặt. [Sàn và ba bóng lõi](../characters/panda/domain_fx.gd) hiện trên nền, dưới cảnh báo boss.

Đạt `check_panda_fx`, `check_panda_domain_fx`, `check_eight_skills -- --class=guardian` và `check_structure` khi chạy Godot ngầm. Đã thử hai hướng 30/60/120 Hz, từ chạy sang đánh, bật và tắt ô 4. Bản dựng CPU có mục tiêu, 769 khung kiểm khớp, chưa đo GPU.

**Yuji ô 5** · [Vòng đá](../.codex-attachments/tam-ky-nang/yuji/live-5.mp4) thuôn hai đầu và giảm sáng trên giày. Giữ dáng đá sẵn có. Đã thử từ di chuyển sang đá ở hai phía 30/60/120 Hz. [Ô 4](../.codex-attachments/tam-ky-nang/yuji/live-4.mp4) giữ hào quang gốc.

**Yuji ô 3** · [Hắc Thiểm](../.codex-attachments/tam-ky-nang/yuji/live-3.mp4) giữ rõ nắm đấm giữa lõi đỏ đen. Đã xem bản dựng CPU hai hướng và kiểm 30/60/120 Hz.

**Yuji ô 2** · [Hai nhịp](../.codex-attachments/tam-ky-nang/yuji/live-2.mp4) tách xung trễ khỏi bàn tay. Đã xem bản dựng CPU hai hướng và kiểm 30/60/120 Hz.

**Yuji ô 1** · [Cú lao](../.codex-attachments/tam-ky-nang/yuji/live-1.mp4) có ba đuôi điện thuôn, điểm chạm sau tay. Kiểm hai hướng bằng bản dựng CPU và chạy đầu chiêu ở 30/60/120 Hz.

**Megumi ô 7** · [Ma Hư La](../characters/megumi/mahoraga.gd) đi qua cổng dựng đứng, cắt cả bánh xe theo mép cổng. `check_megumi_gate.gd` đạt hai hướng 30/60/120 Hz khi bật ô 4, chém ở 1 giây và dọn khi gục. [Bản CPU](../.codex-attachments/tam-ky-nang/megumi/live-7.mp4) và [chậm ×3](../.codex-attachments/tam-ky-nang/megumi/live-7-slow.mp4) trên nền game, shader mô phỏng, chưa đo GPU.

**Megumi ô 1 · 30/12/2026.** [Song Khuyển](../.codex-attachments/tam-ky-nang/megumi/live-1.mp4) chạy qua hai [cổng bóng](../characters/megumi/shadow_gate.gd) lệch nhau. Mép trước che phần thân chưa sang, ánh sáng theo bước chạy. Đạt `check_megumi_gate.gd` hai hướng 30/60/120 Hz, từ chạy, bật ô 4, ngắt và đổi khu. [Bản chậm](../.codex-attachments/tam-ky-nang/megumi/live-1-slow.mp4) ghép CPU, chưa kiểm GPU.

**[Thức tỉnh sức mạnh bốn lớp](THUC-TINH.md)** đã duyệt thiết kế ở cấp 40, 60 và 80. Chưa triển khai trong bản chơi. Giữ thứ tự ưu tiên hiện tại.

## Phát triển sau · Khắc chế Lãnh địa

**Chưa triển khai.**

- Khi boss mở Lãnh địa, người chơi có thể dùng ô 8 để đối kháng. Trong vùng chồng lấn, hai bên tranh chấp và vô hiệu hóa hiệu ứng tất trúng của nhau. Lãnh địa tinh luyện hơn sẽ áp đảo.
- Giản dị Lãnh địa là cách phòng thủ riêng, chặn tất trúng nhưng người chơi vẫn phải né đòn thường. Gây đủ sát thương lên người thi triển có thể phá kết giới.
- Gợi ý hình ảnh gồm hai mép kết giới va nhau, vùng giao thoa đổi màu và vết nứt khi phòng thủ vỡ. Giữ rõ dấu báo đòn, báo khi boss mở, khi tranh chấp và khi tất trúng bị vô hiệu.
- Thử Yuji, Megumi, Nobara và Panda với boss ở trong, ngoài và khi đi qua vùng giao thoa. Kiểm hai bên ngang sức, chênh lệch độ tinh luyện, né đòn thường khi đang phòng thủ, phá kết giới và dọn hiệu ứng khi gục hoặc đổi khu.

## Yuji · 30/12/2026

- [Liên Hoàn Quyền](../.codex-attachments/tam-ky-nang/yuji/live-6.mp4) và [Hắc Thiểm Liên Kích](../.codex-attachments/tam-ky-nang/yuji/live-8.mp4) luân phiên [thế đấm ô 3 và 2](../characters/yuji/moves.gd). Ô 6 xòe năm tia xanh ở cú cuối. Ô 8 dồn [vòm điện đỏ đen](../characters/yuji/charged_fx.gd) qua bốn nhịp, chỉ lan ở 1,32 giây.
- [Phá Địa Quyền](../.codex-attachments/tam-ky-nang/yuji/live-7.mp4) dùng cú đấm ô 2. Điện từ nắm tay, [nứt đất và đá bật](../characters/yuji/skill_fx.gd) tại tâm trúng lúc 0,34 giây.
- Đạt `check_yuji_fx.gd` hai hướng 30/60/120 Hz khi bật ô 4, `check_stand.gd`, `check_eight_skills.gd -- --class=brawler` và `check_structure.gd`. Clip ghép CPU. [Thời gian gửi lệnh vẽ](../.codex-attachments/tam-ky-nang/yuji/reuseCPU.log) chưa bao gồm GPU.

## Tạm dừng cuối ngày 29/12/2026

**Việc cần làm phiên sau**

1. **Động tác và hiệu ứng kỹ năng của bốn lớp, làm Yuji trước.** Với các ô 5–8, giữ động tác riêng đã tốt hoặc chọn bất kỳ động tác phù hợp từ ô 1–4 của lớp đó. Không cần ghép theo thứ tự hay vẽ thêm động tác và bộ tranh mới. Chỉ vẽ thêm hiệu ứng riêng cho từng chiêu.
   - Giữ nguyên nhịp trúng, thời lượng, tầm đánh và sát thương. Xem từng khung khi tắt hiệu ứng để phát hiện đứt khớp. Sau đó xem trong cảnh có quái, lấy hào quang ô 4 làm chuẩn độ nổi bật và giữ rõ dáng nhân vật.
   - Chưa ghép `check_picture_sets`. Khi ghép, cho phép dùng lại bộ tranh hợp lệ. Không bắt buộc `flurry`, `smash` và `black_chain` có atlas riêng.
2. **Ngoại trang biến hình toàn bộ và tăng chỉ số.** Ví dụ, Yuji trang bị ngoại trang Gojo sẽ trông như Gojo và vẫn dùng bộ kỹ năng của Yuji. Chưa chốt chỉ số nào tăng và mức tăng.

**Thú cưỡi** cần có liên hệ rõ ràng với thế giới anime *Jujutsu Kaisen*. Rà lại năm mẫu hiện có theo yêu cầu này.

**Trạng thái khi tạm dừng**

- `d7d806c` đã qua nhập sạch, `check_structure.gd` và `check_mount_art.gd` với 16.800 khung trên đúng bản commit. `e57f228` đã thêm phản lực khi quái trúng đòn.
- Giữ cả các tệp ngoài Git trong `.codex-attachments/`, đặc biệt bộ khớp đang dùng cho [cảnh thử CPU Yuji ô 7](../.codex-attachments/tam-ky-nang/yuji/yuji-7-arena.gif) và [cảnh thử Rừng Đinh](../.codex-attachments/tam-ky-nang/nobara/rung-dinh.mp4). Chưa đo kết xuất GPU.
- [Bản thử Yuji 7b mới nhất](../.codex-attachments/tam-ky-nang/yuji/yuji-7b-arena.gif) chưa duyệt hoặc ghép. Đọc [ghi chú bộ khớp](../.codex-attachments/tam-ky-nang/yuji/candidate/NOTES.txt), giữ `windup.png`, `smash.png` và ba tệp cắt trong `characters/yuji/source/`.
- Phiên sau rà và chốt riêng các thay đổi còn trên cây gồm nhãn Thi diệt quái, Rừng Đinh của Nobara và hiệu ứng Panda, Megumi. Bản nháp hình nhân cho quái thường chưa nối vào game và chưa đưa lên git.

## Việc còn lại

- **Hình đối thủ** · Một số chương dùng lại quái trong game. Đối chiếu mẫu trước khi thêm atlas riêng theo `world/encounters/encounter_spawn.gd`.
- **Cân bằng Megumi** · Ở Dãy giam cũ, Megumi hạ quái chậm hơn Yuji khoảng 15% dù dự kiến treo máy nhanh nhất. Đo lại bằng `godot --headless --script res://tools/check_detention.gd -- --measure=20`, thêm `--megumi` để đổi nhân vật.
- **Hiệu ứng Yuji** · Chưa đo riêng lần tải hiệu ứng đầu tiên.

## Phần cũ hơn

Các chức năng đã xong ở những phiên trước nằm ở [BAN-GIAO-CU.md](BAN-GIAO-CU.md). Chỉ tìm theo từ khóa khi cần, không đọc cả tệp. Khi tệp này gần 16 KB, chuyển mục cũ nhất sang đó.
