# Bàn giao

## Hình trong túi đồ và khi hồi sinh · thu/ngam-ban-nobara

- [Bảng nhân vật](../world/ui/inventory/campus_character_panel.gd) tạo riêng dáng nghỉ của Nobara và Panda cho cả hai thẻ. [Hiệu ứng hồi sinh](../characters/yuji/respawn_effect.gd) dùng đầu và điểm nối cổ của dáng thủ tương ứng. Ẩn đinh và vòng đỏ của Nobara trong lúc hồn nhập lại. Không đổi điều kiện hồi sinh hay dữ liệu lưu.
- Đã xem ảnh Godot 4.5.1 ở 1080p. Ảnh ghép `.codex-attachments/gear-portraits/actors.png` ở bản chính. Chờ Claude kiểm tra ở 720p, cả hai hướng nhìn, hồi sinh tại chỗ và về nhà, nhất là lúc đổi từ hồn sang người. Xem `tools/check_classes.gd` và `check_campus.gd`.

## Nhẫn và cân bằng cửa hàng · thu/ngam-ban-nobara

- **Save dùng chung với main**. Claude xác nhận `main` tại `25938eb` không đọc được save đã mua bộ mới (lỗi 30, hiện cấp 1 và 0 Yên, chặn ghi). Mở lại bằng nhánh thử để thấy tiến độ. Dùng save riêng khi thử. Cần cảnh báo lỗi đọc trên bản chính trước khi chuyển nhánh với save thật.
- [Nhẫn](../world/equipment/hunt_equipment.gd) từ Sử thi trở lên của Yuji và Panda, kể cả đang mặc, đổi sang công thể thuật theo yêu cầu. Save không phân biệt nguồn rơi. Giữ nguyên nhẫn cấp phẩm thấp, dòng đã lưu, ngọc và mức cường hóa. [Cửa hàng](../world/equipment/shop_sets.gd) phân lại dòng phụ cho lần mua mới, nhắc khi công cơ bản bằng băng tay được tặng.
- Đã xem [thông tin món](../world/ui/inventory/campus_item_tooltip.gd) trong Godot 4.5.1. Nhẫn ngọc bích Sử thi cấp 40 của Yuji và Megumi lần lượt hiện +10,9 công thể thuật và công chú thuật. Ảnh ở `.codex-attachments/gear-portraits/rings.png` của bản chính. Chờ Claude chạy [check_gear_progression](../tools/check_gear_progression.gd), so công và sức chịu đòn cả bộ với trung bình 60 bộ Sử thi cùng cấp, +0 và +15, chưa tẩy hay gắn ngọc. Tỉ trọng sát thương chú thuật của Nobara và Panda là giả định 80% và 20%.

## Hình trang bị cửa hàng · nhánh thử thu/ngam-ban-nobara

- [72 hình](../world/ui/art/shop_gear.png) cho Yuji, Megumi, Nobara và Panda. Mỗi lớp có sáu ô ở ba phẩm, đổi hình tại cấp 10 và 30. [Tên món](../world/equipment/shop_sets.gd) khớp hình, gồm búa và bù nhìn của Nobara. [HUD](../world/ui/hud_art.gd) dùng chung hình trong cửa hàng, túi và bảng nhân vật. Giữ mã đồ, chỉ số, giá, đồ boss và save cũ.
- Đã import và xem cửa hàng trong Godot 4.5.1 ở 1080p. Xem ảnh ghép `.codex-attachments/gear-portraits/all.png` ở bản chính. Chờ Claude chạy `check_hud_art()` trong `check_campus.gd` và kiểm tra hiển thị sau khi mua, mặc, cường hóa, tải lại save và ở 720p.

## Cửa hàng theo lớp và bậc cấp · nhánh thử thu/ngam-ban-nobara

- Vào **Cửa hàng → Trang bị** hoặc **Xem bộ theo cấp**. [Danh mục](../world/ui/inventory/shop_catalog.gd) chọn sẵn bậc của nhân vật. Có thể xem trước bậc cao hơn. [Giao dịch](../world/equipment/hunt_economy.gd) kiểm tra lại lớp và cấp tối thiểu.
- [Bảng bộ đồ](../world/equipment/shop_sets.gd) có 4 lớp × 9 bậc × 6 ô. Cấp 1–9 bán phẩm Thường, 10–29 bán Không phổ biến và 30–80 bán Hiếm. Dòng phụ cố định theo lớp, giá gốc 60/120/240 Yên nhân thứ tự bậc từ 1 đến 9. Giữ đồ cũ và bảng rơi boss từ Sử thi. Không cộng thưởng khi mặc đủ bộ.
- Đã mở Godot 4.5.1, xuất ảnh bốn lớp ở 1080p trong `.codex-attachments/shop-sets/` của bản chính. Chờ Claude kiểm thử bản sao commit theo mục 09, chú ý `check_remote_shop()`, `tools/check_shop_trade.gd` và `tools/check_gear_progression.gd`.

## Hào quang bao quanh nhân vật · 3fa15a3

- Sau phản hồi về `7e96f21`, shader đọc hai khung trực tiếp trong `fragment()` để tránh lỗi sampler khi chạy headless. [Megumi](../characters/megumi/practice.gd) vẽ dải sáng ngay sau nhân vật ở cùng độ sâu, kể cả lúc kết ấn. Khi gục, [forest_farm.gd](../characters/megumi/forest_farm.gd) ẩn cả hai lớp.
- Đã xem ảnh Godot 4.5.1 ở 1080p khi đứng, khi quái đứng lệch (40, 34) và khi dùng chiêu 1 tại `.codex-attachments/aura-wrap/depth.png` của bản chính. Dải sáng đúng lớp. Tên quái và tên nhân vật còn chồng nhau khi đứng sát. Claude báo `3fa15a3` đạt 17/17 bài, hết lỗi sampler. Chưa đo FPS và chưa xem liên tục.
- Đã sửa phần hình hồi sinh của Panda và Nobara ở đầu tài liệu, chờ kiểm thử lại trên commit mới.

- Trên nhánh `thu/ngam-ban-nobara`, [energy_aura.gd](../characters/figure/energy_aura.gd) thêm lớp sáng phía trước chân. [Shader](../characters/figure/energy_aura.gdshader) nối hai bên lửa qua đầu. Giữ bảng màu và thời gian cường hóa. Đã xuất ảnh xem trước tại `.codex-attachments/aura-wrap/aura2.png` ở thư mục gốc bản chính.
- Claude Code kiểm thử trên bản sao riêng của commit, dùng save tạm và chạy đủ bộ theo mục 09 cùng các ca hình ảnh ở mục 13. Xem cả bốn nhân vật khi đứng, chạy, đổi hướng, ra đòn, hồi sinh và hết chiêu. Chú ý lớp trước chân ở tư thế triệu hồi của Megumi, độ rõ của tên, mặt và nắm tay, cùng màu vàng của Panda. Báo kết quả và ca chưa kiểm tra. Kết quả kiểm thử bên dưới thuộc phiên bản trước.

## Hào quang chiêu 4 · nhánh thử thu/ngam-ban-nobara

- [Bảng màu](../characters/figure/energy_aura.gd) áp dụng cho lửa, ánh hắt và viền nhân vật. Panda vàng, Nobara hồng đỏ, Yuji xanh lam, Megumi xanh ngọc. [Shader](../characters/figure/energy_aura.gdshader) dùng tám khung lửa của dự án, neo dưới chân, sáng mạnh lúc bật và mờ dần khi hết chiêu.
- Godot 4.5.1 đạt 16 bộ [mục 09](../QUY-CHUAN-CODING.md#tests) và bài Nobara `--checks-only`. `check_campus.gd` đạt 160 mục, gồm `check_aura_palette()`. Đã xem ở 1080p từ lúc bật đến lúc tắt, hơn hai vòng lửa mỗi nhân vật và Panda đánh quái di chuyển. Chờ duyệt hình trước khi đưa vào bản chính.

## Tên game và thư mục lưu

- Tên hiển thị là **Jujutsu Kaisen 2D**. Trong [project.godot](../project.godot), giữ `config/use_custom_user_dir=true` và `config/custom_user_dir_name="Godot/app_userdata/Sakura Passage"` để `user://` tiếp tục trỏ tới tài khoản và nhân vật cũ.
- Godot 4.5.1 chạy ẩn trên cả hai nhánh. Đã đối chiếu đường dẫn trước và sau khi đổi tên, ba tệp trong `accounts` giữ nguyên nội dung. Chạy `--headless --script res://tools/check_entrance.gd` và `--headless --script res://tools/check_travel.gd` đều đạt. Chưa xem tiêu đề cửa sổ trực tiếp.

## Panda · nhánh thử thu/ngam-ban-nobara

- [Chuyển động](../characters/panda/motion.gd) ghép từ bộ tranh đã có của dự án tại `classes/merge80`. [Hiệu ứng](../characters/panda/fx.gd) theo đòn trúng, bán kính Đập đất, lượng khiên, tín hiệu dư chấn và thời gian cường hóa. Tách phần đinh của Nobara về thư mục nhân vật. Giữ nguyên chỉ số, nhịp chiêu và save.
- [Vệt đánh và sóng xung kích](../characters/panda/impact.gd) dùng nét vuốt nhọn, lõi trắng và quầng màu theo ảnh tham khảo Vũ Trụ Đại Chiến. Lao húc kéo vệt xanh sau vai, Đập đất lan theo bán kính thật, Kích Chấn Chưởng xuyên mục tiêu, Lõi Khỉ đột tỏa hào quang vàng. Giữ icon, nhịp đánh và sát thương.
- Godot 4.5.1 nhập tài nguyên và đạt 16 bộ [mục 09](../QUY-CHUAN-CODING.md#tests) cùng bài Nobara `--checks-only`. Kiểm tra riêng bằng `--headless --script res://tools/check_panda_fx.gd`.
- Đã xem cả hai hướng với hai quái đứng yên và năm quái di chuyển. Ba lượt 373 khung ở 1080p tắt VSync trên GTX 1650 Max-Q đạt trung bình 88–95 FPS mỗi lượt. Khi quái chen sát, số sát thương vẫn chồng nhau. Chưa đưa vào bản chính.

## Cấu trúc theo khu và nhân vật

- Tra [31 khu và các thư mục](architecture.md#folders). Tệp riêng của khu nằm trong `world/zones/<khu>/`, tệp nhân vật ở `characters/<tên>/`, tranh gốc và lệnh cắt trong `source/`. Đổi đường dẫn cùng UID, giữ mã khu, lớp và định dạng save.
- Chạy Godot 4.5.1 theo [mục 09](../QUY-CHUAN-CODING.md#tests). Đã nhập lại từ thư mục sạch, kiểm tra liên kết, UID và tệp nhị phân. [Kiểm tra cấu trúc](../tools/check_structure.gd) bắt được tệp đặt nhầm ở gốc `world/`. Nhánh thử đạt 15/15 bộ. Đã so 768 khung hiệu ứng Nobara với bản cũ, trùng từng byte.
- [Bài Auto](../tools/check_classes.gd) đặt riêng hạt giống của chiến đấu, rơi đồ, trang bị và tinh anh. Chưa thay cân bằng. Thử thêm Panda ở S17 với các hạt 1, 2, 3 và 11 cho kết quả giống nhau trước và sau khi chuyển tệp. Hạt 11 vẫn gục bốn lần sau 292 giây ở cả hai bản. Tái hiện bằng `auto_stage(class_id, 11)` trong `check_chapter`.

## Nobara vừa chạy vừa phóng đinh

- Đã chạy đủ 14 bộ mục 09. Sau khi sửa khai báo kiểu mục tiêu của Trâm, chạy lại các bộ di chuyển qua khu, trang bị, cửa hàng, lớp, chạy bắn và vùng. Tất cả đạt, gồm cả chạy bắn ở 30/60/120 Hz. Chưa đo FPS khi đông người.

- [Hiệu ứng Nobara](../characters/nobara/fx.gd) và [nét vẽ](../characters/nobara/brush.gd) dùng vị trí búa, hình nhân và điểm trúng. Loạt đinh vẽ đường bay tới từng quái rồi giữ điểm trúng thật khi đòn chạm. Trâm nổ theo số đinh và lóe nhỏ khi dính lan, Cộng Hưởng nối hình nhân với mục tiêu, Hình nhân rơm có đinh vàng bay quanh khi còn cường hóa. HUD xóa tia sáng khi tải lại khu. Giữ nguyên sát thương, tốc đánh và di chuyển.
- [Quay thử](../tools/preview_nobara_fx.gd) theo [mục 09](../QUY-CHUAN-CODING.md#tests) đạt 768 khung ở cả hai hướng, mỗi lượt lần lượt trúng 3, 3, 1, 0 quái. Đã thử 9 quái, Loạt đinh trúng 5 và Mưa đinh trúng 8. Kiểm tra riêng sát thương lan, ngắt chiêu, tải lại cùng khu và so HP, số đinh khi gắn hoặc tháo hiệu ứng ở 30/60/120 Hz.

- Trong thư mục của nhánh thử, dùng `./play.ps1 -Nobara -GodotPath D:/CODE/Tools/Godot-4.5.1/Godot_v4.5.1-stable_win64.exe`. [Cảnh thử](../characters/nobara/kite_preview.gd) đặt Nobara ở Đại lộ Shibuya với một quái tập đánh nhiều HP và thư mục lưu riêng. Vẫn chờ duyệt hình trước khi đưa vào bản chính.
- Giữ hoặc nhấn liên tục Space khi di chuyển bằng WASD, phím mũi tên hoặc chuột. Tốc chạy và nhịp combo giữ nguyên. Chỉ đòn thường được vừa chạy vừa đánh. Trong tầm 520 ưu tiên mục tiêu đã chọn. Khi chạy ra xa, đinh đã phóng vẫn trúng, không tự đổi đường để đuổi. Nhả rồi bấm lại khi đứng yên để tiếp cận. [Nhận phím và di chuyển](../world/campus.gd), [chọn mục tiêu](../world/combat/class_arts.gd), [chân chạy và thân ngắm](../characters/nobara/motion.gd), [đường bay](../characters/nobara/nails.gd).
- Bài [check_kiting.gd](../tools/check_kiting.gd) đạt ở 30/60/120 Hz, kể cả bấm sớm 0,2 giây, đổi hướng, mất mục tiêu, qua cổng và mở túi. [Lệnh kiểm tra](../QUY-CHUAN-CODING.md#tests). Đã quay Godot bằng sự kiện phím và chuột mô phỏng. Trong 8 giây dùng WASD, tốc thấp nhất khi ném là 449,998 so với 450 đơn vị/giây. Hai điểm bấm chuột sau đó đều tới đúng đích. Đạt 14 bộ của mục 09 và đã mở cửa sổ thử trên MSI.

## Nhánh thử riêng cho Nobara

- Nhánh cục bộ `thu/ngam-ban-nobara` dùng phần khung bốn lớp đã thử trong `classes/merge80` để có hồ sơ, dữ liệu và các đòn của Nobara. Cơ chế dùng chung của hai lớp thử nằm trong [class_arts.gd](../world/combat/class_arts.gd), ca kiểm tra ở [check_classes.gd](../tools/check_classes.gd). Đã chạy cả ba phần của bộ này với bản chạy bắn. Hình nhân vật mới chưa được duyệt và chưa có trong `main`.

## Tranh chiến đấu của ba nhân vật

- 27/12/2026 · Đã vẽ 15 tranh liền toàn thân theo mục 15 trong [Megumi](../characters/megumi/source/), [Nobara](../characters/nobara/source/) và [Panda](../characters/panda/source/). Mỗi nhân vật có thế thủ, ba đòn chính và vận lực. Các thư mục có `.gdignore` để game không nạp trực tiếp tranh nền xanh.
- Godot 4.5.1 nhập dự án thành công. Chạy `--windowed --script res://tools/figure/preview_combat_board.gd` từ gốc dự án để xuất lại [bảng 15 dáng](../tools/figure/preview_combat_board.gd). Đã xem ảnh xuất và đối chiếu đủ 15 tệp với bản thử.
- Chờ duyệt chuyển động trước khi đưa vào game. Trong `.codex-attachments/roster-20261227/` có bản thử đã kiểm tra 7 đòn mỗi người theo hai hướng tại `classes/merge80`. Các tệp ghép lớp, mã xem trước và nhật ký được giữ riêng ở `combat/ban-thu` trên máy này.
- Tại `classes/merge80`, chạy Godot với `--headless --script res://tools/figure/check_fight.gd` và `--headless --script res://qa_timing.gd`. Đạt 22 động tác từ thế thủ và khi chạy ở 30/60/120 hình mỗi giây, gồm cả ấn Mahoraga. Đã đối chiếu thời điểm ra đòn và về thủ trong 528 lượt theo 8 hướng. Chạy `--windowed --script res://phone.gd -- <thư_mục_ảnh>` để xuất 647 khung dọc ở 30 hình mỗi giây. Chưa thử trong trận thật.

## Trang bị cấp 1–80 và đục lỗ

- 27/12/2026 · Sáu ô trang bị có sáu phẩm, tối đa năm dòng phụ, tăng theo cấp nguồn từ 1 tới 80. Xem [bảng phẩm và ngọc](storyboard/character-classes.md#c07), [chỉ số](../world/equipment/equipment_affixes.tres) và [cơ chế](../world/equipment/hunt_equipment.gd). Bộ cũ giữ dòng đã có. Chưa thêm hiệu ứng đồng bộ khi mặc đủ bộ. Chỉ kiểm tra hai lớp đang chơi được.
- Mở **Túi đồ → chọn trang bị → Đục lỗ / Khảm ngọc** hoặc vào Cường hóa. Chọn lỗ khóa kế tiếp, xác nhận phí, chọn ngọc rồi khảm. Tối đa 1/1/2/3/3/4 lỗ. [Giao diện](../world/ui/inventory/campus_gem_panel.gd), [giá](../world/equipment/gem_rules.tres), [giao dịch](../world/equipment/hunt_economy.gd). Lưu thêm `gear_drilled` theo từng món. Phân giải hàng loạt giữ món đã đục.
- [Mục 09](../QUY-CHUAN-CODING.md#tests) đạt 12/12 bộ sau khi sửa bài cửa hàng và chạy riêng lại đăng nhập. Bản ghép đã đối chiếu với dự án, 157 mục trong `check_campus.gd`. [Bài mới](../tools/check_gear_progression.gd) đạt 9 phần, gồm lưu cũ, hoàn tác, tỉ lệ rơi và mô phỏng 60 bộ mỗi phẩm. Đã thử Godot có hình, ảnh và số liệu trên MSI ở `.codex-attachments/gear-80/Trang-bi.html`. Chạy `./play.ps1` để mở game.

## Ba dáng chạy đang chờ duyệt

- Kiểm thử chính đạt 11/11 bộ mục 09 sau khi chạy lại `check_campus.gd` (156 mục). Trong `check_growth`, một điểm nhanh nhẹn cộng 0,15% chí mạng kể cả khi tỉ lệ gốc bằng 0. Đã tái hiện đòn 28 thay vì 14 và cố định hạt giống cho riêng phép thử đòn thường. Không đổi sát thương trong game.
- 27/12/2026 · [Bản thử](../tools/figure/preview_run.gd) của Megumi, Nobara và Panda dùng chung chuyển động và bộ khớp Yuji. Dựng lại theo [mục 15](../QUY-CHUAN-CODING.md#figure-art). Đã xem chuyển động trong Godot, cả ba không hụt bước ở 32 khung. Tranh gốc và lệnh cắt nằm trong `characters/<tên>/source/`. Chưa thay Megumi trong game hay mở lớp mới.
- Trên máy MSI, mở `.codex-attachments/roster-20261227/classes/` để xem `Ky-nang.html`. Bản thử giao diện riêng ở `game/` trong thư mục này. Các tệp cần đối chiếu khi tích hợp gồm `world/ui/entrance/, world/ui/, characters/nobara/nails.gd`, hai ảnh `characters/<tên>/skills.png` của Nobara và Panda, `tools/check_entrance.gd` và bài chụp `skills_screen.gd`. Đã thử ba ô lưu, mở lại, giữ phím, chặn ô thứ tư và đổi chiêu 4 sang ô 1 cho cả bốn lớp. Chỉ lấy phần giao diện, đối chiếu bản cơ chế mới nhất với Claude trước khi ghép.
- Bản thử riêng đạt `branch_buttons.gd` (32 lựa chọn, khóa ở cấp chiêu 4, mở ở 5) và `tools/check_classes.gd` (học, trang bị, sát thương, lưu, hồi sinh, Auto). Nobara và Panda đều qua Rừng trúc, S07, S12, S17 và S19 không gục trong lượt thử.
- Sau khi chốt dáng gốc, làm tiếp dáng thủ, ra đòn và vận lực. Đo tỉ lệ, duyệt chuyển động rồi mới đổi đồng bộ hình ở chọn lớp, chiến đấu, bảng nhân vật và hồi sinh. Kiểm tra lại Auto và lưu riêng trên bản tích hợp.

## Ký hiệu nhiệm vụ và mục tiêu trên bản đồ

- 27/12/2026 · [Bản đồ M](../world/map/region_atlas.gd) đánh dấu việc phụ và sáu việc săn, hiện cấp còn thiếu lúc nhận việc. Nhãn BOSS chỉ địa điểm, chấm xanh là boss đang sống tại khu hiện tại. Phó bản ẩn các việc ngoài trận. [Bản đồ khu](../world/map/campus_map.gd) tách dấu vết, lối thoát, nạn nhân và vật cản, cập nhật chú giải theo đợt.
- Chạy [mục 09](../QUY-CHUAN-CODING.md#tests), đạt 11/11 bộ. Chạy lại [verify_region_ui](../tools/verify_region_ui.gd) sau khi chỉnh nhãn, đạt 21 mục. Ảnh thử bảy vùng trong `.codex-attachments/roster-20261227/classes/`. Khu ở xa không có dữ liệu sinh tồn theo thời gian thực.

## Mua hàng trực tiếp từ HUD

- 27/12/2026 · Bấm **Cửa hàng** ở mọi khu, chọn ô, kiểm tra tổng tiền rồi bấm **Mua**. Bốn thẻ lọc, tối đa 99 thuốc hoặc bùa mỗi lượt. Trang bị bán riêng theo lớp và bậc cấp. **Trang bị ngay** chọn đúng món vừa mua nếu đủ cấp. Bán đồ, đổi ấn và nhiệm vụ phụ vẫn cần đến điểm giao dịch.
- [Khung cửa hàng](../world/ui/inventory/campus_shop.gd) · [Lưới và chi tiết](../world/ui/inventory/shop_catalog.gd) · [Túi đồ](../world/ui/inventory/campus_bag.gd) · [Giao dịch](../world/equipment/hunt_economy.gd). `CampusGame.buy(id, quantity)` lưu theo nhân vật và hoàn tác khi ghi lỗi. Giữ nguyên định dạng save.
- Chạy [mục 09](../QUY-CHUAN-CODING.md#tests) bằng Godot 4.5.1. Đạt 11/11 bộ, gồm 156 mục trong `check_campus.gd` và [kiểm thử giao dịch](../tools/check_shop_trade.gd) ở 31 khu, phó bản, hai lớp và ba nhân vật. Đã kiểm tra cửa sổ thật với save thử. Ảnh ở `.codex-attachments/roster-20261227/shop/Cua-hang.html`. Chạy `./play.ps1` để vào game.

## Bản đồ chi tiết bảy vùng

- 27/12/2026 · Godot 4.5.1 nhập tài nguyên và chạy đạt 10/10 bộ mục 09, gồm 155 mục trong `check_campus.gd`. [Kiểm thử giao diện](../tools/verify_region_ui.gd) kiểm tra cả hai lớp, 31 khu, 24 đường nội vùng, 12 chiều liên vùng, thanh thu phóng, thẻ, NPC và boss theo chương. Đã xem bảy vùng, nhiệm vụ và nhân vật mới trong cửa sổ game. `git diff --cached --check` đạt.
- **M** mở thẳng bản đồ vùng hiện tại. Chọn một trong bảy thẻ bên phải hoặc bấm **Bảy vùng** rồi chọn đảo. Kéo thanh thu phóng bên trái hoặc cuộn chuột. **Vị trí của tôi** và **Tìm nhiệm vụ** chỉ định vị. Bấm mốc để đi bộ. **Lộ trình** giữ sơ đồ Tokyo–Kawasaki cũ. Bấm minimap vẫn mở bản đồ khu.
- [Điều khiển](../world/map/campus_map.gd) · [Dữ liệu bản đồ](../world/map/region_atlas.gd) · [Khung và ký hiệu](../world/map/atlas_panel.gd). Nhãn NPC theo tiến độ. BOSS đánh dấu địa điểm, gồm cả trận mô phỏng và đấu lại. Giữ nguyên save và cơ chế đi bộ. Ảnh cùng album `Ban-do.html` ở `.codex-attachments/roster-20261227/map-hub/`.

## Tuyến chơi đến cấp 80

- 27/12/2026 · Godot 4.5.1 nhập tài nguyên và chạy đạt 10/10 bộ headless mục 09, gồm 154 mục trong `check_campus.gd`, `tools/check_regions.gd`, `tools/check_dungeons.gd` và `tools/verify_region_ui.gd`. Đã chạy lại `check_regions.gd` sau khi bổ sung ca kiểm tra. `git diff --cached --check` đạt. Mô hình 27 quái/phút, chỉ tính EXP săn quái đúng bãi, ước tính 71,43 ngày liên tục tới cấp 80.
- [Cách chơi](../README.md#từ-kawasaki-đến-shibuya) · Nhận thưởng S04 từ Gojo rồi gặp Nanami cấp 20 ở Phố ga. **M → Bảy vùng → Tìm nhiệm vụ** định vị khu. Bấm tên để đi, bấm bản đồ nhỏ để xem khu hiện tại. [31 khu](../world/zones/catalog.gd) gồm 22 nền mới và 10 bãi mới có 24 quái thường mỗi bãi. Từ cấp 40 mỗi vùng có hai bãi. Không đổi bảng EXP.
- [S05](../world/story/s05/) và [S06–S19](../world/zones/) dùng [tiến độ](../world/story/main_story.gd), [diễn biến](../world/story/story_director.gd) và [hướng dẫn](../world/story/region_guide.gd). Bản lưu đã trả S04 mở tiếp S05. Từ lúc nhận S18, [sổ tay](../characters/npcs/notebook.tres) thay Nanami ở Phố ga, vẫn đọc được hai trang chiến thuật.
- Sau trận S13 và S16, [sân trường](../world/campus.gd) thay Gojo bằng Bảng liên lạc và Maki bằng Tủ tiếp tế, kể cả lúc chờ nhận thưởng. Dùng tiến độ có sẵn trong bản lưu. Đã kiểm tra cả hai lớp mở bài học, đổi ấn và nhận thưởng phụ qua giao diện.
- [Sáu phó bản](../world/dungeons/dungeons.gd) từ cấp 20, ba lượt mỗi dải mỗi ngày cho từng nhân vật. Vào ở Ijichi hoặc bảng phó bản. Các điểm giao việc mới dùng bảng và máy liên lạc. [Hình trận](../characters/enemies/skins/) gồm Mahito theo mẫu đã gửi và các vật thể cần phá. Một số trận dùng quái sẵn có, các nhân vật khác xuất hiện qua lời kể.
- Kiểm tra hai lớp ở mọi ngưỡng cấp bằng cách cộng gộp EXP và đánh đòn cuối, lưu cấp 80 rồi tải lại. Ba ô cùng tài khoản giữ độc lập cuối S19, một dấu S05 và chưa tập. Đã xem ảnh màu và xám trên 22 nền. Thử Auto ở cấp 23, 33, 43, 53, 63, 73 với chiêu cấp 5, 40 Thể lực, còn lại Sức mạnh hoặc Tinh thần. Không đồ thắng 9/12 lượt, có đồ tối đa bậc 3 cường hóa +4 thắng 12/12. Mỗi trường hợp chỉ một lượt. Chưa thử nhiều người hay treo toàn bộ 1–80 theo thời gian thật.
- Ảnh và nhật ký thử ở `.codex-attachments/roster-20261227/`. Công cụ riêng `auto80.gd` có một lần báo signal 11 khi thoát sau 10 bãi của Triệu hồi sư. Chạy lại ngắn hơn bằng `stable80.gd` nạp sẵn cảnh đã thoát bình thường.

## Chọn nhân vật sau khi đăng nhập

- [Bảng kỹ năng](../world/ui/campus_lesson_panel.gd), HUD, bảng gán và nhiệm vụ đọc `combat.profile`. Hai cột cấp dùng `combat.strength()`, hiển thị sát thương thức thần thay cho % tăng thêm. Godot 4.5.1 nhập tài nguyên, 10/10 bộ mục 09 và `git diff --check` đạt. Trong 155 mục của `check_campus.gd`, `check_skill_preview()` thử cả hai lớp ở cấp 1, 2 và 10 sau khi đổi phím.
- Thử Auto Võ đấu sư không đồ và chưa cộng điểm, đủ chiêu cấp 1, mỗi bãi một lượt đến khi gục. Kính Đình Quyền và Hắc Thiểm lần lượt tăng 5 và 3 điểm thành thục ở Rừng trúc, 8 và 6 ở cả Cống ngầm Kawasaki và Đại lộ Shibuya. Chưa tái hiện tình trạng cả hai chiêu không tăng. Giữ nguyên Auto.

- Chạy `./play.ps1` hoặc F5, đăng nhập rồi chọn nhân vật hoặc ô trống. **Cài đặt → Lưu và đăng xuất** để vào lại bằng nhân vật khác. F6 đã bỏ. Chỉ bản phát triển mới có tùy chọn `./play.ps1 -Login:$false`.
- [Tài khoản](../world/accounts/local_accounts.gd) có ba ô trên máy, tên riêng dài 2–16 ký tự. Ô đầu giữ save cũ. Mỗi ô có tiến độ và thiết lập riêng. [Màn chọn](../world/ui/entrance/entrance.gd) gán tên, lớp và đường dẫn trước khi khởi tạo sân trường. [Mã lớp](../characters/character_classes.gd) xác định kỹ năng, bài tập, trang bị và chiến đấu. Triệu hồi sư luyện Cóc rồi Nue, giữ lớp khi qua cổng và hồi sinh.
- [Kiểm tra đăng nhập](../tools/check_entrance.gd) thử đủ ba ô, từ chối tên trùng và ô thứ tư, kiểm tra tiền và phím sau khi vào lại. Ảnh thử ở `.codex-attachments/roster-20261227/`.
- 27/12/2026 · Godot 4.5.1 nhập tài nguyên và cả 7 bộ mục 09 đạt, 151 mục OK trong `check_campus.gd`. Đã chạy lại `check_accounts()` với save chưa học chiêu và lớp sai. Đã xem danh sách, màn tạo, kỹ năng và cài đặt trong game. Tài khoản chỉ hoạt động trên máy này.

## Đã xong · Sân phong ấn

- [Rừng trúc](../world/zones/forest/zone.tres) có thêm cổng phải sang [Sân phong ấn](../world/zones/bamboo_boss/zone.tres), nơi chỉ có Quỷ Sừng Đỏ. Cổng trái về trường và cổng dưới sang Đền hoang giữ nguyên. Sân là khu phụ mã 8, dùng chung mốc Rừng trúc trên bản đồ thế giới. Xem [quy chuẩn](../QUY-CHUAN-CODING.md#travel).
- Chạy `./play.ps1`, vào rừng và bấm bản đồ nhỏ → **Tới Sân phong ấn** hoặc bấm dòng [nhiệm vụ](../world/ui/campus_quest_panel.gd). Chọn cổng sẽ dừng Auto. Nhấn Q để đánh tiếp trong sân.
- [Bộ đếm](../world/encounters/campus_encounters.gd) dùng chung `hunt` cho rừng và sân. Lượt đầu cần hạ quái tại 12 điểm khác nhau và hạ boss theo thứ tự bất kỳ. Giữ tiến độ khi về trường hoặc hồi sinh trong phiên. Không lưu lượt dở dang sau khi thoát. Phần thưởng, EXP và định dạng save giữ nguyên.
- [Di chuyển](../world/movement/campus_movement.gd) tìm [đường vòng](../world/movement/ground_collision.gd) khi quái chặn lối. Nếu bị vây kín, cần chờ mở lối hoặc đánh. Claude đo Yuji và Megumi khi bị đuổi, trước sửa kẹt 58/316 lượt, sau sửa 0/426. Yuji cấp 1 hoàn thành 6/6 lượt ở 30, 60 và 120 Hz, cả khi có và chưa học đủ chiêu, mất 31–42 giây, không gục. Chưa thử tổ đội.
- 27/12/2026 · Godot 4.5.1 import và cả 7 bộ [mục 09](../QUY-CHUAN-CODING.md#tests) đạt, `check_campus.gd` chạy nguyên khối đạt 149 mục. Đã xem [nền](../world/zones/bamboo_boss/background.png) ở 200%, màu và ảnh xám. Đã thử giao diện 1280 × 720, hai thứ tự hạ quái, hồi sinh về trường, tải lại và chỉ nhận thưởng một lần.
- Công cụ riêng `solo-clear.gd` và `trials.gd` đôi khi báo signal 11 lúc thoát sau khi in kết quả. Chưa rõ nguyên nhân. Bản `solo-tick.gd` thoát bình thường. `trials-preload.gd` nạp sẵn cảnh và giải phóng trước khi thoát, đạt 17/17 đường trong cả 3 lần chạy. Ảnh và nhật ký ở `.codex-attachments/bamboo-boss-20261227/`.

## Rừng trúc · Mở rộng bãi săn

- Người dùng đã duyệt màu [Cao chuyên Tokyo](../world/zones/campus/background.png). [Nền Rừng trúc](../world/zones/forest/background.png) giữ miếu, lối đá và suối. [Khu](../world/zones/forest/zone.tres) tăng 20% mỗi chiều lên 4224 × 2563. Camera giữ cỡ nhân vật. Bản đồ và giới hạn di chuyển dùng kích thước từng khu.
- [Bãi săn](../world/zones/forest/encounter.tres) có 12 cụm từ 2 đến 4 con, tổng cộng 18 Chú linh nhảy và 18 Chú linh bò. Game vẫn chơi đơn.
- Chạy `./play.ps1`, đi cổng phải ở trường, bấm bản đồ nhỏ để xem phân bố quái và Q thử Auto. Phím M mở bản đồ thế giới. Đã soi nền 200% và so Yuji với chú linh ở ba vùng sáng, tối và đậm màu nhất, cả ảnh màu lẫn ảnh xám. Mặt sân trong game có độ rực trung bình 0,19 và độ sáng trung vị 0,55. Ảnh JPEG nhẹ để gửi điện thoại trong `.codex-attachments/bamboo-review-20261227/`.
- 27/12/2026 · [Bản đồ nhỏ](../world/ui/campus_hud.gd) mở khu hiện tại, kể cả khi bấm dấu NPC, cổng hoặc quái. Chọn điểm đi bộ trong bản đồ khu. [Phím M](../world/map/campus_map.gd) mở thế giới từ HUD hoặc từ bản đồ khu, bấm lại để đóng. Godot 4.5.1 nhập tài nguyên và chạy đạt cả 7 bộ mục 09. `check_map_shortcuts()` kiểm tra Tokyo, Phố ga Kawasaki và Rừng trúc.
- Quái thường hồi sau 4 giây, boss sau 8 giây. Mô phỏng 60 giây với mỗi người hạ 1 con mỗi 1,5 giây, dùng bộ đếm hồi sinh thật của game. Đủ 200/200 lượt cho 5 người và 480/480 cho 12 người, có lúc 0 quái thường còn sống. Chưa tính thời gian di chuyển, tranh mục tiêu hoặc tải mạng.
- 27/12/2026 · Godot 4.5.1 nhập tài nguyên và chạy đạt cả 7 bộ kiểm thử. Đã thử cổng hai chiều, bản đồ nhỏ, Auto và 4 ca thoát vây có hoặc không có đồ rơi và chiêu lướt. Đứng ở lối vào 60 giây không mất máu. Công cụ chụp thử từng lỗi khi thoát, lần chạy cuối chụp đủ và thoát bình thường.
- Giữ EXP mỗi quái. Mức tăng 25–45% khi chơi đơn mà Claude đo trước đây là khi tăng mật độ từ 12 lên 36 quái. Ảnh hưởng riêng của việc tách boss được đo dưới đây.

### EXP khi tách Quỷ Sừng Đỏ

Claude đo trên bản sao ngày 27/12/2026. Mỗi ô là nghìn EXP/phút, trung bình 2 lượt Auto solo, mỗi lượt 4 phút trong game, đã học đủ chiêu. Hai cột cuối đo trên bản thử tách boss, trước khi sửa đường đi.

| Nhân vật | Rừng còn boss | Rừng tách boss | Sân phong ấn |
|---|---:|---:|---:|
| Yuji cấp 1 | 125 | 129 | 130 (gục 5 lần) |
| Yuji cấp 5 | 176 | 168 | 135 (gục 2 lần) |
| Yuji cấp 10 | 206 | 198 | 155 (gục 1 lần) |
| Megumi cấp 5 | 126 | 126¹ | 69 |
| Megumi cấp 10 | 125 | 125 | 93 |

¹ Phép đo cũ trước khi cố định lớp nhân vật. Khi đó Megumi chuyển về Yuji nếu gục. Bảng bỏ qua Megumi cấp 1 vì lý do này. Một trong hai lượt cấp 5 ở rừng tách boss cũng đã chuyển nhân vật nên số đo đó chỉ để tham khảo. Megumi không gục hay kẹt trong sân boss.

Giữ nguyên EXP. Với Yuji, tốc độ trong rừng thay đổi dưới 5% ở ba cấp đã đo. Ở cấp 5 và 10, Yuji kiếm EXP nhanh hơn trong rừng so với sân boss. Chưa đo tổ đội hoặc người mới chưa học đủ chiêu.

### Nền khu còn lại

- Sáu nền còn lại chưa sửa. Đối chiếu [storyboard](storyboard/JJK-Storyboard.json) và [cấu hình khu](../world/zones/) khi người dùng yêu cầu tiếp.

| Khu | Ảnh nền trong `world/` | Độ rực trung bình | Độ sáng trung vị |
|---|---|---:|---:|
| Đường núi | `jogo/road.png` | 0,65 | 0,17 |
| Dãy giam cũ | `detention_wing.png` | 0,50 | 0,36 |
| Trại Eishu | `eishu.png` | 0,46 | 0,36 |
| Đền hoang | `abandoned_shrine.png` | 0,41 | 0,34 |
| Phố ga Kawasaki | `kawasaki.png` | 0,41 | 0,38 |
| Roppongi | `roppongi.png` | 0,39 | 0,43 |

## Đã xong · Gán kỹ năng và vật phẩm

- Chạy `./play.ps1`, chọn một kỹ năng đã học hoặc thuốc HP, CE, ấn trong Túi đồ. Bấm **Gán** để chọn ô hoặc kéo thẳng biểu tượng vào ô. **Đổi phím** nhận chữ hoặc số còn dùng được, phím trùng đổi chỗ. Esc hủy. Megumi dùng chung phím, giữ thứ tự chiêu riêng.
- [Bảng Gán](../world/ui/campus_binding_panel.gd) và [cấu hình](../world/settings/campus_bindings.gd) lưu riêng theo nhân vật trong `*_settings.cfg`. Đã kiểm tra Godot 4.5.1, import và cả 7 bộ mục 09 đạt. Thử riêng `check_bindings()` và `check_binding_panel()` trên bản chỉ có thay đổi này. Đã xem cả hai bảng ở 1280 × 720 và mở bảng Gán kỹ năng toàn màn hình.

## Đã xong · HUD và thành thục kỹ năng

- [HUD](../world/ui/campus_hud.gd) và các cửa sổ dùng chung [khung giao diện](../world/ui/hud_look.gd), chữ Fira Sans Condensed và icon kỹ năng cũ. Mở Kỹ năng, Cửa hàng, Túi đồ và Nhân vật từ dải nút góc phải. Cửa hàng cho xem từ xa, mua khi ở gần người bán.
- Nhận bài tập của Gojo, bấm **Kỹ năng → Học** khi có chấm đỏ, dùng phím 1 đánh người rơm rồi học Hắc Thiểm. Chiêu chưa học bị khóa cả khi bật Auto. Mỗi lần dùng chiêu trúng quái được 1 điểm thành thục. Người rơm không tính điểm. Chú lực tính khi bật lúc giao chiến hoặc Auto ngoài sân tập. Chọn nhánh từ cấp 5, tối đa cấp 10.
- [Quy tắc học](../world/progression/campus_lessons.gd) dùng `mastery_steps` trong [growth.tres](../world/progression/growth.tres). [Save v6](../world/accounts/hunt_save.gd) ghi cấp và thành thục, chuyển hai định dạng cũ một lần, giữ cấp đã học và quy đổi điểm dư. Xem [kiến trúc](architecture.md).
- Ngày 27/12/2026, Codex chạy Godot 4.5.1 import và 7 bộ [mục 09](../QUY-CHUAN-CODING.md#tests) đều đạt. Đã thử tự động với tài khoản riêng từ đăng ký đến học, đánh người rơm và đăng nhập lại. Ảnh 720p và 1080p ở `.codex-attachments/hud-review-20261227/`. Claude đã chạy `check_window.gd` đạt. Chưa chơi tay từ tài khoản mới.
- Mở lại bằng `./play.ps1` sau khi kết thúc phiên đang chơi. Bản đồ nhỏ có thể che tên boss sát mép phải và phần đầu Maki ở sân trường. Có thể bấm mũi tên thu gọn bản đồ.

## Đã xong · Bộ sáu dáng Yuji lấy dáng chạy làm chuẩn (`9077466`)

- Trong trận, màn chọn lớp và bảng Nhân vật dùng chung [Figure](../characters/yuji/figure.gd). `skins.gd` căn tỉ lệ theo dáng chạy, `moves.gd` và `run_pose.gd` điều khiển chuyển động. [Bộ dựng hình](../characters/figure/) uốn các mảnh trong `parts.png` trên GPU. Đã thay bộ cũ cả khi hồi sinh và bật hào quang.
- Khi sửa hình, dùng [sáu tranh gốc và lệnh cắt](../characters/yuji/source/) theo [mục 15](../QUY-CHUAN-CODING.md#figure-art). Đã cắt lại 50 mảnh và đóng gói, `parts.png` và `parts.tres` khớp từng byte. Không dùng bản nháp trong `.codex-attachments/` hay đưa thư mục `art/` vào Git.
- Sau khi dọn bản nháp, Claude chạy lại Godot 4.5.1 import, 138 mục trong `check_campus.gd`, 6 bộ trong `tools/` theo [mục 09](../QUY-CHUAN-CODING.md#tests) và `git diff --check`, tất cả đều đạt.
- Codex kiểm tra 8 hướng ở 30/60/120 Hz, chân trụ trượt tối đa 0,000122 đơn vị game. Đã xem 28 khung ở hai hướng tại 1920 × 1080 bằng save thử.
- `check_window.gd` đạt mọi kích thước. Khi thoát, Godot cảnh báo còn 6 `AudioStreamPlayer` do bài thử tạo `GameSettings` nhưng không gọi `setup()`. Chưa chơi thử bằng tay. Chạy `./play.ps1`, dùng WASD, dừng giữa bước, giữ Space gần người rơm và thử phím 1–4.

## Đã xong · Nanami và Ijichi

- Chỉnh tỉ lệ đầu, vai, chân và nét pixel ở `characters/npcs/campus_npcs.png` (ô Ijichi) và `characters/npcs/nanami/nanami.png`. Hai atlas `.tres` cùng tỉ lệ 0,244. Gojo và Maki giữ nguyên từng pixel. Nanami dùng Nearest, không mipmap. Bảng việc và máy tiếp tế giữ lọc cũ trong `world/campus.gd`.
- `world/ui/campus_hud.gd` dời nhãn xuống dưới chân khi vướng cụm nút góc phải. Chạy `./play.ps1`, bấm Ijichi ở Cao chuyên Tokyo hoặc Nanami ở Phố ga Kawasaki sau thưởng S04 từ xa để thử tự đi và mở đúng bảng.
- Codex tự kiểm tra bằng save riêng. Godot 4.5.1 import và 6 bộ [mục 09](../QUY-CHUAN-CODING.md#tests) đạt. Xem `check_npc_art()` và `check_distant_npc_click()` trong `check_campus.gd`. Đã so hai hướng ở 1280 × 720, chân lệch bóng dưới 4 đơn vị.

## Việc còn lại

- **Nitta và Mei Mei ở Phố ga Kawasaki** · Đang dùng bảng việc săn và máy tiếp tế thay cho hai người. Codex chờ người dùng gửi ảnh nguồn trực tiếp vào khung chat. Ảnh có sẵn ở `.codex-attachments/mau-kawasaki/`. Vẽ sau khi chỉnh xong Nanami và Ijichi để cùng phong cách.
- **Hình đối thủ** · Một số chương dùng lại quái trong game. Đối chiếu mẫu trước khi thêm atlas riêng theo `world/encounters/encounter_spawn.gd`.
- **Cân bằng Megumi** · Ở Dãy giam cũ, Megumi hạ quái chậm hơn Yuji khoảng 15% dù dự kiến treo máy nhanh nhất. Đo lại bằng `godot --headless --script res://tools/check_detention.gd -- --measure=20`, thêm `--megumi` để đổi nhân vật.
- **Hiệu ứng Yuji** · Chưa đo riêng lần tải hiệu ứng đầu tiên.

## Nguồn âm thanh

[Hiệu ứng](https://soundeffect-lab.info/sound/battle/) và [giọng 吉田史記](https://soundeffect-lab.info/sound/voice/game.html) của 効果音ラボ đã cắt và phối cho game. [Điều khoản](https://soundeffect-lab.info/agreement/) cho phép tích hợp trong game, cấm phát hành riêng bộ âm.
