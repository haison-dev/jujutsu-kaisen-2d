# Kiến trúc và tiến độ Phase A

Đối chiếu mã nguồn với baseline `3a04ec8` và GDD v8.1. Các thay đổi đầu tiên giữ luồng tutorial và vòng chiến đấu hiện tại để có thể kiểm thử từng phần trước khi mở rộng RPG.

## Khởi động và tài khoản

- `characters/megumi/motion.gd` dùng `poses.png` cho dáng đứng, ba đòn thể thuật, năm dáng kết ấn và trúng đòn. `poses.tres` đặt vùng ảnh, điểm neo chân và tỉ lệ. Khi chạy, `run.tres` chọn tám khung riêng trong `run.png` theo quãng đường. Sân tập truyền quãng đường trực tiếp, Rừng trúc bỏ hệ số chiếu ở `forest_farm.gd`. Khi sửa `docs/storyboard/megumi-poses.png`, chạy `godot --headless --script tools/bake_megumi.gd` rồi import lại. `head.png` chỉ còn là chân dung trên HUD.
- `characters/megumi/summon_life.gd` quản lý HP, thanh máu, chuyển động theo chủ và thu bóng. Cóc chốt điểm tiếp đất khi bắt đầu mỗi cú nhảy 0,32 giây, dùng 8 khung của `toad_hop_atlas.tres`. Nue dùng 8 khung của `nue_cruise_atlas.tres` khi bay đuổi và tăng độ cao để tránh che Song Khuyển. `practice.gd` xử lý hồi chiêu và ngắt chiêu khi hết HP. Quái trong rừng giữ mục tiêu trong lúc lấy đà.
- `characters/megumi/forest_farm.gd` dùng chung bộ chiêu với sân tập. F6 đổi lối đánh trong Rừng trúc và Dãy giam cũ. Q bật Auto theo bán kính và thiết lập nhặt đồ của nhân vật. Campus quản lý quái, di chuyển, HP, CE, EXP, hồi sinh và lưu tiến độ. Thời gian hồi của Megumi vẫn giảm khi đổi về Yuji trong phiên. Rời bản đồ hoặc bị hạ sẽ về Yuji.
- `characters/megumi/shadow_fx.gd` đặt điểm neo cho 16 khung trong `shadow_bursts.png` và bốn khung nước trong `toad_splash.png`. `practice.gd` đặt hào quang sau Megumi ở sân tập, Rừng trúc và Dãy giam cũ. `shadow_aura.gdshader` nối tám khung trong `shadow_aura.png` theo thời gian cường hóa. `shadow_fx.gd` vẽ bóng dưới chân và gộp 14 tia vào một lượt vẽ. Ngọc Khuyển phát hiệu ứng khi cắn trúng. Nue dùng danh sách điểm trúng đòn tại mốc va chạm. Ma Hư La dùng nhịp vung kiếm và thời điểm bánh xe thích nghi. Các hiệu ứng chỉ hiển thị, không tính sát thương.
- Trong sân tập, `characters/megumi/practice.gd` quản lý thời gian, sát thương và loại đòn đã thích nghi. `characters/megumi/mahoraga.gd` dùng cùng đồng hồ để xoay bánh xe, ghép thêm 4 tư thế từ `mahoraga_run_atlas.tres` vào chu kỳ chạy khi xuất hiện và khi bám mục tiêu nghi thức.
- Khi không còn mục tiêu, `characters/megumi/hound.gd` đưa từng con về sau Megumi. `summon_motion.gd` chọn 8 khung từ `hound_run_atlas.tres` theo quãng đường thực đi. Trạng thái áp sát và thời điểm cắn được xét riêng.
- `characters/megumi/summon_motion.gd` đọc 16 khung trong `dog_toad.tres`. Mỗi con có một `characters/megumi/hound.gd` điều khiển mục tiêu, thời gian và khung cắn riêng. Bạch Khuyển dùng `characters/megumi/white_hound.gdshader` trên cùng atlas. Dạng Hồn thừa hưởng bộ khung của Hắc Khuyển và chỉ được chọn khi ra chiêu vào boss sau Eishu. Cóc gom trong 0,30 giây rồi giữ mục tiêu tại điểm neo trong 2 giây. Đồng hồ trói độc lập với động tác của Megumi để có thể nối Nue. Đặt lại sân tập xóa các điểm neo.
- `characters/megumi/nue_flight.gd` lấy thời gian thi triển từ `practice.gd`. Đường bay của Nue, đầu tia sét và các điểm trên vệt sáng đều tính từ thời gian này. Mốc `IMPACT` dùng chung cho điểm chạm, sát thương và Truy kích. Khi khóa thủ công bằng `campus_targeting.gd`, Nue giữ mục tiêu đã chọn lúc ra chiêu và cập nhật điểm chạm đến khi sét đánh. Sau khi phóng, điểm xuất phát và điểm điều khiển của đường cong giữ nguyên.

- `./play.ps1 -Megumi` mở thẳng `characters/megumi/practice.tscn`. Sân thử dùng người rơm của trường và không khởi tạo tài khoản, lưu tiến độ hay thay đổi lớp của Yuji. Chạy `./play.ps1` để về game chính.

- `world/entrance.tscn` là scene khởi động. `entrance.gd` hiển thị ảnh nền, tải `campus.tscn` trên luồng nền, rồi mở đăng nhập. Khi xác thực, giao diện đợi luồng xử lý xong mới đọc hồ sơ.
- `local_accounts.gd` quản lý tài khoản trên máy. Mỗi tài khoản có một tên nhân vật, mã lớp lấy từ `campus_combat.tres` và đường dẫn save riêng. Mật khẩu được kiểm tra bằng PBKDF2-HMAC-SHA256 với salt ngẫu nhiên riêng. Dữ liệu cục bộ có thể bị người có quyền truy cập máy sửa đổi.
- Trước khi thêm scene vào cây, màn hình vào game gán `player_name` và `save_path`. HUD và hành trang đọc cùng tên. Save cũ `user://hunt.cfg` được giữ riêng. Khi làm bản online, chuyển xác thực và quyền sở hữu tiến độ sang máy chủ.
- Đăng ký thành công trở về đăng nhập. Sau đăng nhập, `world/class_preview.gd` hiển thị nhân vật, chỉ số cấp 1 và lối chơi. Tài khoản đã có nhân vật chỉ được tiếp tục bản lưu.
- Kiểm tra toàn luồng bằng `tools/check_entrance.gd`. Các bài kiểm thử gameplay nạp trực tiếp `world/campus.tscn` và dùng save thử.

## Mở rộng bản đồ và kết nối các hệ thống

- `world/zones/catalog.gd` nạp danh sách khu sau khi khởi tạo script. Mỗi scene giữ một danh sách chỉ đọc. Godot có thể dùng chung các tài nguyên bên trong, vì vậy trạng thái thay đổi theo lượt chơi nằm ở scene, `campus_encounters.gd` và tiến độ người chơi.
- `zone.map_size` mặc định là 3520 × 2136. [Rừng trúc](../world/zones/forest.tres) dùng 4224 × 2563. `zone.yard` và khoảng lùi ở hai góc dưới tăng theo cùng tỉ lệ. Camera giữ cỡ nhân vật. Nền, shader, bản đồ nhỏ và bản đồ khu dùng `CampusGame.map_size` của khu hiện tại để quy đổi tọa độ.
- Mỗi tệp `world/zones/*.tres` chứa mã khu, tên, nền, cổng, khu đích, điểm trên bản đồ thế giới, thứ tự menu, giới hạn đi lại và liên kết tới cấu hình quái. Tên trên cổng lấy từ khu đích. `CampusGame.zone_locked()` dùng chung cho bản đồ và thao tác chuyển khu. `world/zones/gate.gd` lưu khu đích, tâm cổng và điểm xuất hiện tại khu hiện tại khi đi chiều ngược lại. Cổng đầu tiên xác định `zone.gate` và `zone.destination` trên bản đồ.
- Khu 6 (`world/zones/detention_wing.tres`) mở sau khi nhận thưởng Eishu. Vào từ cổng song sắt giữa Eishu. Sau khi nhận thưởng, đi ngang Roppongi, Trại Eishu hoặc Đường núi ở chế độ `director.passing` sẽ không sinh quái hay kích hoạt trận Jogo. Bấm dòng “Đấu lại” trên bảng nhiệm vụ gọi `replay_story()`. Chọn đấu lại tại Gojo giữ yêu cầu tới đúng cổng cuối. Cấp 15–30 là gợi ý. `world/detention_wing.tres` dùng lại quái Eishu cấp 20, hồi sinh riêng, không có boss. Khu không thuộc danh sách chương nên `StoryDirector` bỏ qua mọi lượt hạ quái ở đây.
- `world/zones/zone.gd` khai báo `Region`, tên và cấp gợi ý từng vùng. Xếp `menu_row` liên tiếp theo thứ tự vùng. Tokyo cấp 1–19 gồm khu 0–6. Kawasaki cấp 20–29 gồm khu 7 trên đất phía đông qua cầu. Nút vùng chỉ đổi góc nhìn. Chọn địa điểm mới bắt đầu đi bộ. Mở khu theo tiến độ cốt truyện, giữ cấp gợi ý riêng của từng bãi săn.
- Phố ga Kawasaki (khu 7) nối với cổng phải Đường núi, mở sau khi nhận thưởng S04. Từ bảng việc săn, người chơi đi qua Đường núi để về khu 6. Khu an toàn để trống `encounter`, không có quái hoặc sát thương. `station_panel.gd` điều khiển bảng việc săn, máy tiếp tế và hướng dẫn sau S04. `detention_hunt.tres` lưu mức thưởng, `shrine_quests.gd` quản lý tiến độ độc lập với Đền hoang. Kiểm tra bằng `tools/check_safe_zone.gd` và `check_station()`.
- S05 mới có cơ chế và kiểm thử. `world/zones/catalog.gd` chưa có rạp phim và cống. `tools/check_s05.gd` dựng tạm khu 9 và 10 từ Phố ga khi thiếu hai khu này. Chạy toàn bộ theo mục 09 hoặc thêm `-- --only=state`, `-- --only=yuji` hay `-- --only=megumi` sau tên script.
- `world/s05/progress.gd` giữ bước nhiệm vụ, hai dấu vết và trạng thái nhận diện trong khóa lưu `s05`. `HuntProgress.interact_s05()` xử lý nhận và trả nhiệm vụ sau thưởng Jogo, không đổi `MainStory.chapters`. Save cũ thiếu khóa này bắt đầu ở bước mời nhận. Dữ liệu nhiệm vụ nằm trong `world/s05/mission.tres`.
- `world/s05/encounter.tres` có nạn nhân, hai cụm chú lực và bốn ruồi đầu. `Sewer.bind()` gắn nhóm mục tiêu một lần, `start()` đặt lại sau khi tải khu, `advance()` chạy trước bước cập nhật mục tiêu. Chỉ ruồi đầu cho EXP và vật phẩm. Cần nối tín hiệu `milestone_reached` với lưu tiến độ và cảnh kể khi tích hợp.
- `CampusGame` gắn `CampusHUD` trước khi các bảng giao diện khởi tạo. Bấm bản đồ nhỏ mở khu hiện tại. Phím M mở bản đồ thế giới từ HUD hoặc từ bản đồ khu. Bấm M lần nữa để đóng bản đồ thế giới. Chọn điểm trong bản đồ khu hoặc bấm nhiệm vụ có thể gọi `request_walk()`. HUD đóng bản đồ và phát tín hiệu `walk_requested`. Scene dừng Auto, hủy tiếp cận NPC và giới hạn điểm đến.
- `enemy_field.gd` cung cấp nhân vật, phép chiếu, phông chữ và hàm giới hạn vị trí cho quái. Khi tạo nhóm, `campus_encounters.gd` truyền nhiệm vụ cho quái cốt truyện và mô phỏng cho mục tiêu ở Đường núi. Mô phỏng được đặt lại tại chỗ để các tham chiếu vẫn hợp lệ khi chơi lại.

- [Sân phong ấn](../world/zones/bamboo_boss.tres) có mã 8, nối hai chiều với Rừng trúc qua `gates[2]` của rừng. Khu phụ (`is_side_area`) không có `landmark_art` riêng. Bản đồ thế giới dùng mốc Rừng trúc. Mở bản đồ khu trong rừng để chọn cổng hoặc nút “Tới Sân phong ấn”.
- Tuyến hai chiều theo `menu_row` có mã khu 0 ↔ 1 ↔ 2 ↔ 3 ↔ 4 ↔ 6 ↔ 5 ↔ 7. Khu đầu và cuối có một cổng. Khu giữa có cổng về ở `gates[0]` và cổng đi tiếp ở `gates[1]`. Khi Roppongi đã mở, người chơi qua được Đền hoang kể cả khi chưa nhận việc phụ. Auto không kích hoạt cổng. Bản đồ và Gojo gọi `CampusGame.walk_to_zone()`. `world/zones/catalog.gd` tìm cổng kế tiếp theo đường ngắn nhất. Khi chạm cổng, game ghi nhớ đích cuối để tiếp tục sau `transfer()`. Di chuyển thủ công hoặc gục sẽ hủy lộ trình. Hồi sinh về trường gọi `transfer(0)` từ mọi khu.
- `CampusGame.load_residents()` lọc NPC theo khu. `world/zone_npc.gd` quản lý ảnh, bóng, tên, vị trí và vùng bấm. `CampusGame.approach()` lấy đích từ danh sách đang hiện. Gojo, Maki và Ijichi dùng chung `characters/campus_npcs.tres`. Xem [quy chuẩn pixel art](../QUY-CHUAN-CODING.md#pixel-art). `world/dungeon_panel.gd` hiển thị ba nhóm cấp trong khi mô phỏng vẫn chạy. Chưa có phó bản chơi được, không thay đổi save. Kiểm tra riêng bằng `godot --headless --script res://tools/check_travel.gd`.

### Khi thêm khu

- Khi chạm cổng, `world/zone_transition.gd` hiện nền và tên khu đích đã nạp sẵn. `CampusGame` tạm dừng điều khiển và chiến đấu, gọi `transfer()` một lần khi màn hình đã che kín rồi căn lại camera trước khi hiện khu mới. Nhiệm vụ cốt truyện dùng cùng lộ trình đi bộ. Hồi sinh về trường vẫn gọi `transfer(0)` trực tiếp. Xem [quy chuẩn di chuyển](../QUY-CHUAN-CODING.md#travel).

1. Đối chiếu storyboard. Tạo cấu hình quái theo `encounter_definition.gd`, dùng ID duy nhất và giữ thứ tự spawn mong muốn.
2. Tạo tài nguyên theo `world/zones/zone.gd` và thêm vào cuối `load_zones()`. Giữ nguyên mã khu cũ vì nhiệm vụ tham chiếu mã này. Với khu trên tuyến chính, xếp `menu_row` liên tục từ 0. Nối khu mới với khu cuối bằng hai cổng đối ứng. `catalog.gd` kiểm tra số cổng, thứ tự và đường về. Chọn cạnh cổng theo lối đi trên nền. Đặt `at` và `arrival` trên mặt sàn, hướng từ `at` đến `arrival` đi vào trong khu. Với cổng cạnh trên hoặc dưới, giữ cùng tọa độ X và tránh vị trí Auto đứng đánh. Điểm xuất hiện phải cách mọi tâm cổng ít nhất 120 đơn vị. Trên nền `world/map/world.png`, đặt tâm `landmark` và kích thước `landmark_size` theo tỉ lệ 0–1. Gán `landmark_art` là ảnh PNG trong suốt hoặc vùng AtlasTexture trên `world/map/landmarks.png`. Mỗi khu trên tuyến chính ngoài Cao chuyên có đường nối từ `destination` tới khu đó. Đặt tên chặng ở `stop_name`. Trong `trail_offsets`, nhập số lẻ điểm (ít nhất 3). Điểm thứ i lệch so với vị trí i/(n−1) trên đoạn nối trung điểm cạnh dưới hai hình địa điểm, theo hệ tọa độ 1632 × 964. Điểm giữa là chặng dừng. Hai đầu nên nằm dưới hình địa điểm. Khi đổi vị trí địa điểm trong tài nguyên khu, đường và cầu được tính lại lúc khởi tạo bản đồ. Người chơi bấm điểm tròn để chọn chặng rồi bấm “Đi tiếp”. Chặng chỉ là điểm chọn trên bản đồ, không tạo khu chiến đấu hay dữ liệu lưu. Nhân vật phải đi qua cổng và đáp ứng điều kiện mở khu. Khi rê chuột, `campus_map.gd` nâng riêng hình địa điểm và giữ cố định bóng, nhãn và đường. `walk_y = Vector2.ZERO` dùng giới hạn chung.
3. Với khu cốt truyện, đăng ký nhiệm vụ trong `main_story.gd` và kiểm tra logic riêng trong `story_director.gd`. Kiểm tra lối đi và lối về, khóa nhiệm vụ, chơi lại, thứ tự menu và giới hạn di chuyển. Bổ sung ca kiểm thử cho hành vi mới.
4. Chạy `godot --headless --import` rồi `godot --headless --script res://check_campus.gd`. Kiểm tra cả nhật ký vì lỗi trong callback vẽ có thể không làm Godot trả mã thoát khác 0.

## Hiện trạng

| Thành phần | Trách nhiệm hiện tại |
| --- | --- |
| `world/campus.gd` | Điều phối input, chuyển map và thứ tự cập nhật mục tiêu, di chuyển, hit, camera trong mỗi tick. Các thuộc tính và phương thức mà HUD và bản đồ sử dụng vẫn được cung cấp tại scene. |
| `world/ground_collision.gd` | Quét đường đi giữa hai vị trí chân trong mặt phẳng đã chia cho PROJECT. Bán kính tiếp xúc của NPC, người rơm, quái thường và boss lần lượt là 97, 80, 64 và 88. Đi phím trượt theo tiếp tuyến. Khi bị chặn trên đường tới đích, `campus_movement.gd` tìm đường vòng quanh các vật cản gần đó và tính lại sau mỗi 0,1 giây nếu cần. Auto và tiếp cận để đánh giữ quy tắc riêng. Khi bị kéo, quái dừng trước chân người chơi. |
| `world/campus_movement.gd` | Quản lý hướng, hướng nhìn và đích di chuyển. Xử lý phím, đi tới đích, tránh NPC, người rơm và quái đang sống, giới hạn sân, di chuyển khi dùng Đấm áp sát và pose theo quãng đường. |
| `world/campus_shortcuts.gd` | Dùng cùng tọa độ để vẽ và nhận thao tác trên bảy biểu tượng cạnh bản đồ nhỏ và hai ô vật phẩm cạnh kỹ năng 4. Cửa hàng có thể mở độc lập với hội thoại. Scene kiểm tra khoảng cách đến Maki khi giao dịch. |
| `world/campus_bindings.gd`, `world/campus_binding_panel.gd` | Bảng Gán nhận thao tác từ Kỹ năng và Túi đồ. Bốn ô chiêu Yuji và hai ô vật phẩm có phím riêng. Gán trùng đổi chỗ. Phím và chuột gọi `use_bound_skill()` hoặc `use_bound_item()`. Hồi chiêu, thành thục và Auto vẫn theo mã chiêu gốc. Megumi dùng cùng phím và giữ thứ tự chiêu riêng. `game_settings.gd` lưu mục `bindings` trong tệp cài đặt của nhân vật, giữ nguyên phần `options`. |
| `world/game_settings.gd` | Đọc và lưu tùy chọn trong tệp riêng theo đường dẫn save. Quản lý nhạc nền, âm hiệu ứng và kích thước cửa sổ. Auto và bộ lọc nhặt đồ đọc chung các giá trị đã áp dụng. |
| `world/settings_panel.gd` | Giữ bản nháp Cài đặt và Thiết lập, nghe thử âm lượng, hủy hoặc áp dụng. Khi bảng mở, phím điều khiển chiến đấu bằng tay bị chặn và Auto vẫn chạy. |
| `world/campus_tutorial.gd` | Giữ trạng thái hội thoại, tiếp cận Gojo và tiến độ bài tập. Tính tiến độ từ đòn trúng trong sân tập, giữ chỉ số bước mà HUD dùng. |
| `world/campus_auto_combat.gd` | Giữ trạng thái bật/tắt, mục tiêu hiện tại và vị trí trong rotation. Chọn mục tiêu, xác định điểm áp sát và chọn kỹ năng theo chú lực. Scene tiếp tục điều phối thao tác hủy Auto và chọn lại mục tiêu sau hồi sinh. |
| `world/campus_targeting.gd` | Quản lý dấu chọn dùng chung cho Tab và Auto. Tab duyệt mục tiêu sống trong khung nhìn theo khoảng cách trên mặt đất, dùng thứ tự spawn khi bằng khoảng cách. Chọn thủ công không bật Auto hoặc ngăn hồi sinh. Cận chiến và Đấm áp sát ưu tiên mục tiêu trong tầm. Dấu chọn được xóa khi chuyển bản đồ, nhân vật gục hoặc người chơi bấm Esc. |
| `world/campus_combat.gd` | Chọn mục tiêu khi đòn trúng, tính sát thương và hẹn đòn kép. Scene nhận mã hành động đã trúng để cập nhật tutorial và hit pause. |
| `world/campus_strike.gd` | Bảo đảm đòn đánh và kỹ năng của Yuji luôn trúng. Chọn mục tiêu, cho nhân vật chạy tới khi còn xa, bám theo mục tiêu tới lúc chạm. Không có mục tiêu trong tầm thì không ra đòn và không tốn chú lực. Megumi theo cùng quy tắc trong `characters/megumi/practice.gd`. `check_sure_hits` trong `check_campus.gd` kiểm tra phần này. |
| `world/combat_profile.gd`, `world/campus_combat.tres` | Schema và dữ liệu chiến đấu. Slot phím ánh xạ tới ID kỹ năng, rotation tham chiếu các ID đó. Sát thương theo thứ tự action của `yuji.gd`. Schema được kiểm tra trước khi scene khởi tạo gameplay. |
| `world/encounter_definition.gd`, `world/encounter_spawn.gd` | Schema cho encounter và điểm spawn. ID của người rơm hướng dẫn được dùng để xác định đích di chuyển. Thứ tự trong danh sách spawn quyết định thứ tự mục tiêu. |
| `world/campus_training.tres`, `world/bamboo_forest.tres`, `world/bamboo_boss.tres` | Vị trí và loại mục tiêu, điều kiện hồi sinh và thời gian chờ của từng khu vực. Dữ liệu được kiểm tra trước khi tạo mục tiêu. |
| `world/campus_encounters.gd` | Tạo các mục tiêu bằng script hiện có, đổi nhóm khi chuyển map và quản lý bộ đếm hồi sinh. Báo cho scene khi mục tiêu đã hồi sinh để Auto Combat chọn lại mục tiêu. |
| `characters/yuji/yuji.gd`, `world/combat_target.gd`, `world/forest_curse.gd` | Trạng thái đòn đánh, animation và VFX người chơi. Mục tiêu quản lý HP và đòn kép. Quái rừng quản lý hành vi và nhịp ra đòn. |
| `characters/yuji/painted_skills.gd`, `characters/yuji/skill_fx.gd`, `world/campus.tscn` | Yuji vẽ vệt đòn và hào quang trong `Pixels`. Lớp `SkillForeground` vẽ chú lực trên tay và điểm chạm trước mục tiêu. Hai lớp dùng chung `skill_bursts.png` và đồng hồ của đòn đánh. |
| `world/enemy_motion.gd` | Game đặt trần 120 FPS và mô phỏng ở 120 Hz. Mỗi quái gọi `animate(dt)` sau khi di chuyển và ra đòn. Nhịp đi, nhảy, bò hoặc chống tay phụ thuộc quãng đường thực đi. Lưới vẽ nội suy khung trung gian từ atlas, giữ riêng tọa độ chiến đấu và thanh máu. `forest_curse.gd` lưu mốc mắt và bàn tay theo từng tư thế. |
| `world/forest_curse.gd` | Mỗi vòng di chuyển và đòn đập của Quỷ Sừng Đỏ có 8 tư thế từ `forest_motion_atlas.tres` và `forest_steps_atlas.tres`. `forest_strikes_atlas.tres` bổ sung lúc lấy đà, duỗi tay và thu đòn. Pha 1 của `attack_phase()` là thời điểm tiếp xúc. |
| `world/story_curse.gd`, `world/jogo/trial_target.gd` | Roppongi và Eishu dùng `story_steps_atlas.tres` và `story_stride_atlas.tres` cho bước chạy, `story_cast_atlas.tres`, `finger_cast_atlas.tres` và `boss_cast_atlas.tres` cho đòn đánh. Hai pha lấy đà và thu đòn dùng thời lượng riêng, đổi khung tại thời điểm phát chiêu. Đường núi dùng `jogo/cast_steps_atlas.tres` cho động tác niệm, vung vuốt và đập cánh. `SpriteAtlas.frame_destination()` căn từng tư thế theo neo chân. |
| `world/enemy_fx.gd` | Lõi năng lượng, sóng xung kích và vụ nổ dùng các ảnh `ember_core.png`, `ember_wave.png` và `ember_burst.png`, mỗi ảnh có 16 khung. Chỉ lõi năng lượng lặp lại. Khi mục tiêu mất máu, lớp va chạm phát 16 khung `hit_spark.png` tại vị trí trúng đòn trong 0,26 giây. Game xóa các hiệu ứng còn lại khi đổi khu. Liên xạ chỉ hiện tụ lực và đạn bay, không vẽ đường ngắm trên nền. |
| `characters/sprite_atlas.gd` và các atlas `.tres` | Lưu khung hình của quái, boss và NPC, cùng điểm neo chân, tỉ lệ và vùng ảnh phụ. Tọa độ rect và neo tính theo pixel trên ảnh gốc. Khung đánh cuối của boss giữ phần tràn 3 px bên phải như baseline, có khai báo riêng để các khung khác vẫn được kiểm tra theo biên ảnh. |
| `characters/campus_npcs.tres` | Gojo và Maki dùng chung tỉ lệ trên một ảnh. Neo chân nằm giữa chiều rộng mỗi khung để khi quay mặt, chân vẫn nằm trên bóng. Kích thước vùng tương tác độc lập với tỉ lệ vẽ. |
| `world/forest_attack_timing.gd`, `world/forest_attack_timing.tres` | Lưu cooldown lúc spawn, giữa các đòn và sau Địa Chấn, cùng thời gian lấy đà, giữ pose đánh và hồi phục. Khi boss đổi mục tiêu, phần lấy đà còn lại tối thiểu là 0,30 giây cho đòn thường và 0,45 giây cho Địa Chấn. Schema kiểm tra các giá trị trước khi tạo quái. Yuji tiếp tục dùng thời lượng hành động để giới hạn việc tung đòn. |
| `world/campus_hud.gd`, `world/campus_map.gd` | HUD và bản đồ dùng giao diện của scene. HUD giữ lại lớp biểu tượng và lớp HP, CE giữa các lần thay đổi. Số lượng, hồi chiêu và hiệu ứng chiến đấu cập nhật riêng. HUD vẽ theo hệ 1440×810 rồi phóng theo cửa sổ. `campus.gd layout()` đặt `oversampling_override` bằng mức phóng đó để chữ được dựng đúng cỡ trên màn hình. |
| `world/hud_look.gd`, `world/campus_shortcuts.gd` | `hud_look.gd` giữ bảng màu và các hình dùng chung: thanh vát, nút tròn, dải mờ, thẻ kem, icon nét, và bộ khung cửa sổ gồm nền nâu, thẻ tiêu đề vát, nút, thẻ lọc, thẻ bên phải, ô vật phẩm, ổ khóa. `campus_shortcuts.gd` xếp 4 nút trên dải ở góc phải, 3 nút tròn bên trái dải và 2 ô vật phẩm cạnh vòng kỹ năng. |
| `world/map/trail.gd` | Dựng đường đất theo địa hình, tạo cầu ở giao điểm với suối và tái sử dụng hình học khi kéo hoặc thu phóng. |
| `world/hunt_save.gd` | Đọc save cũ, kiểm tra phiên bản và ghi checkpoint qua tệp tạm. |
| `world/hunt_progress.gd` | Quản lý tiến độ bài tập, lần dọn rừng đầu tiên, cấp, EXP, HP tối đa và số lượng vật phẩm theo ID. |
| `world/hunt_economy.gd` | Quy định loot, giá mua bán, lượng hồi phục và thời gian hồi chung. Ghi ví và túi đồ cùng một checkpoint, hoàn tác giao dịch nếu ghi lỗi. |
| `world/campus_shop.gd` | Vẽ cửa hàng và thanh thuốc trên HUD, dùng chung tọa độ cho hiển thị và thao tác chuột. |
| `world/hunt_equipment.gd` | Danh mục trang bị, độ hiếm, thứ tự rơi, quyền sở hữu, ô đang mặc và các chỉ số cộng thêm. |
| `world/campus_forge.gd` | Chọn trang bị đã sở hữu, xem chỉ số qua `Gear.bonus_at`, dùng chung giao dịch cường hóa với hành trang. |
| `world/campus_bag.gd` | Vẽ ví ở đầu bảng và lưới 5 cột cuộn theo hàng. Hiện chi tiết khi rê chuột và mở menu thao tác khi bấm vật phẩm. |
| `world/campus_item_tooltip.gd` | Hiện thông tin món đang trỏ độc lập với món đã ghim. Tách chỉ số gốc khỏi phần cộng do cường hóa. |
| `world/campus_gear_filter.gd` | Duyệt đồ đã có hoặc danh mục, lọc theo nghề và độ hiếm. Không ghi trạng thái lọc vào save. |
| `characters/figure/` | Phần dựng hình dùng chung cho nhân vật. `body.gd` giữ một tư thế theo pixel của tranh gốc. `pieces.gd` tạo lưới cho từng mảnh và đặt chân bằng động học nghịch. `limb.gdshader` uốn mảnh quanh khớp trên GPU. `part_atlas.gd` lưu vị trí từng mảnh trong ảnh và kiểm tra dữ liệu. |
| `characters/yuji/figure.gd`, `skins.gd`, `parts.tres` | Màn chọn lớp, tab Nhân vật và trong game đều dùng `Figure`. Sáu tranh gồm thủ, chạy, ba cú đấm và vận lực chung một ảnh `parts.png`, mỗi lúc chỉ hiện một tranh. `skins.gd` lưu khớp và hệ số đưa mọi tranh về tỉ lệ của dáng chạy. Hiệu ứng bám theo `mark()`, `foot()` và `neck()`. Đòn lướt và đòn kép vẽ dư ảnh bằng `show_trail()`. |
| `characters/yuji/run_pose.gd` | Tính dáng chạy theo quãng đường và hướng đi. Bàn chân trụ di chuyển ngược đúng quãng đường của nhân vật nên không trượt ở cả tám hướng. Khi chân không đủ dài, hông tự hạ xuống. |
| `characters/yuji/moves.gd`, `yuji.gd` | `moves.gd` chứa nhịp thở 4,8 giây và mốc tư thế của từng đòn, bắt đầu từ tư thế đang có. Đòn thứ ba là cú đấm móc. `yuji.gd` giữ đồng hồ đòn đánh, hồi chiêu và hiệu ứng. `campus_combat.gd` xử lý trúng đòn và sát thương. |
| `characters/yuji/reaction_pose.gd` | Phản ứng theo hướng và độ mạnh của đòn đánh trúng. Khi người chơi chạy khỏi vùng Địa Chấn, nhân vật tiếp tục di chuyển bình thường. |
| `world/campus_revival.gd`, `campus_revival_panel.gd` | Khi HP về 0 trong rừng, dừng Auto Combat và tạm dừng mô phỏng để chờ chọn. HUD chỉ nhận thao tác trên hai nút. Về làng dùng luồng chuyển về trường. Hồi sinh tại chỗ giữ nguyên đợt quái và vị trí. Cả hai hồi đầy HP và bảo vệ 2 giây. |
| `characters/yuji/respawn_effect.gd`, `spirit_art.gd` | Hồn ma dùng mảnh đầu trong `parts.png` và điểm cổ của nhân vật, bay trên bia mộ đến khi người chơi chọn. Tại chỗ, hồn ma nhập lại cơ thể. Di chuyển, tấn công hoặc về trường kết thúc hiệu ứng. Trạng thái chờ chỉ tồn tại trong phiên chơi. |
| `tools/figure/` | Tranh gốc, lệnh cắt, đóng gói và đo tỉ lệ. Quy trình ở [mục 15](../QUY-CHUAN-CODING.md#figure-art). |
| `world/campus.gd` · `layout()` | Khung `Pixels` vẽ nhân vật với hai pixel cho mỗi pixel màn hình, tối đa 2,4 pixel cho mỗi đơn vị game. Đổi kích thước cửa sổ thì khung đổi theo. |
| `world/campus_character_panel.gd` | Nhân vật xem trước dùng một `Figure` và đồng hồ riêng. Phần bên phải có Chỉ số và Tiềm năng. |
| `world/campus_collection.gd` | Quản lý hiển thị ngoại trang, thú cưỡi và danh hiệu. Dùng `visible_item()` khi vẽ, giữ nguyên món đã gắn. Lưu riêng `hidden_cosmetics`, mặc định hiện cả ba với save cũ. |

Đấm áp sát chốt tâm vùng theo vị trí mục tiêu lúc Yuji lao tới. Ở nhịp đấm, `campus_combat.gd` đánh một lần lên mỗi mục tiêu sống trong vùng. Nhánh Xung kích tăng bán kính 25%. Nhánh Tập trung cộng 60% sát thương lên mục tiêu chính trong vùng. Đòn cận chiến dùng khung hit theo hướng nhân vật từ Resource. Auto Combat đọc chi phí chú lực theo cấp kỹ năng và thứ tự kỹ năng từ cùng Resource với combat.

## Xác minh

Sáu người rơm đứng cùng một hàng ở nửa dưới sân và dùng chung bộ đếm 6 giây, tính lại khi nhân vật đánh hoặc Auto đang theo mục tiêu. Mỗi quái trong Rừng trúc hồi sau 4 giây. Quỷ Sừng Đỏ ở Sân phong ấn hồi sau 8 giây. Quái hồi sinh tại điểm gốc với đầy HP kể cả khi Auto đang đánh. Bộ đếm tiếp tục khi mở bảng giao diện và ngừng trong lúc chờ hồi sinh hoặc dừng hình khi trúng đòn.

`check_campus.gd` kiểm tra tuần tra, quay về điểm gốc, hồi sinh lệch thời điểm, nhặt đồ khi túi đầy, trang bị duy nhất, quay lại mục tiêu sau khi nhặt và phần thưởng nhiệm vụ một lần.

Godot 4.5.1 đã phân tích cả 19 script với `--headless --check-only --script`. Kiểm thử độc lập và đối chiếu với commit `3a04ec8` đã xác nhận dữ liệu của 19 điểm spawn và 37 khung hình, các mốc cooldown và việc báo lỗi khi Resource sai.

Nghiệm thu tích hợp đã chạy `godot --headless --import` và `godot --headless --script res://check_campus.gd` trên bản sao tạm với thư mục save riêng. Cả hai lệnh thoát với mã 0. Toàn bộ kịch bản đã chạy tới kiểm tra cuối, bao gồm input, camera, HUD, chuyển map, bài tập Gojo, combat, boss, hồi sinh và Auto Combat chọn lại mục tiêu. Chế độ headless bỏ qua chụp ảnh, nên phần nghiệm thu hình ảnh vẫn còn.

## Phase B · Bài tập và nhiệm vụ Rừng trúc

Yuji dùng bộ kỹ năng và rotation của class Brawler (Võ đấu sư) trong `campus_combat.tres`. Class khai báo danh sách nhân vật tương thích. Bấm biểu tượng nhiệm vụ dưới thanh HP để xem mục tiêu và số mảnh bùa trong túi.

1. Nhận bài tập từ Gojo. Đánh trúng người rơm bằng Đấm áp sát rồi Hắc Thiểm để nhận 365.000 EXP.
2. Qua cổng phía đông vào Rừng trúc. Hạ quái tại 12 trong 36 điểm khác nhau trong rừng và hạ Quỷ Sừng Đỏ ở Sân phong ấn theo thứ tự bất kỳ. Phần thưởng một lần gồm 1.460.000 EXP và 2 mảnh bùa trúc.
3. [Cấu hình rừng](../world/bamboo_forest.tres) đặt `clear_goal` cho quái thường. [Bộ đếm](../world/campus_encounters.gd) dùng chung `hunt` cho hai khu. Tiến độ dở dang được giữ qua chuyển khu và hồi sinh trong phiên chơi, không ghi vào save. Bấm dòng nhiệm vụ để đi tới mục tiêu còn thiếu. Auto chỉ chiến đấu trong khu hiện tại. Sau khi hoàn thành, người chơi có thể tiếp tục farm toàn khu.

Nếu gặp phiên bản lạ hoặc dữ liệu lỗi, game hiển thị cảnh báo và chặn ghi đè. Khi ghi checkpoint thất bại do lỗi I/O, scene thử lại sau 5 giây chơi. Smoke test dùng thư mục save riêng để kiểm tra chuyển đổi, tiếp tục bài tập, tải lại và chống nhận thưởng trùng. Phần hình ảnh còn chờ kiểm tra với renderer.

`campus_lesson_panel.gd` xếp kỹ năng bên trái theo thứ tự khai báo trong `campus_lessons.gd` và tính chiều cao hàng theo số kỹ năng. Bên phải là chi tiết của chiêu đang chọn: thanh thành thục, bảng so sánh cấp hiện tại với cấp kế, hai nhánh và nút **Học**. `campus_lessons.gd` kiểm tra mốc mở, học chiêu miễn phí và hoàn tác khi lưu lỗi. `campus.gd` gọi `practice()` mỗi lần chiêu đánh trúng quái ngoài sân tập. Chú lực tính khi bật lúc giao chiến hoặc đang Auto. Đầy thanh thì chiêu lên một cấp, thanh về 0 và game lưu ngay. Điểm lẻ được ghi gộp cùng EXP.

`mastery_steps` trong `growth.tres` giữ chín mốc cho từng ID kỹ năng. Các mốc dựa trên số lần Auto đánh trúng mỗi giờ, đo bằng mô phỏng 10 phút: Đấm áp sát khoảng 690 lần, Chú lực 60, Kính Đình Quyền và Hắc Thiểm 24–126. Theo nhịp này, cả bốn chiêu đạt cấp 10 sau khoảng 1.700 giờ Auto, gần lúc nhân vật đạt cấp 80. `min_character_level` đặt cấp nhân vật tối thiểu để mở kỹ năng, bốn kỹ năng Yuji hiện dùng 0. Theo thiết kế, Mở rộng lãnh địa mở ở cấp nhân vật 40.

Save phiên bản 6 ghi `lessons` dưới dạng `{levels, mastery}`. `levels` chỉ chứa chiêu đã học. `mastery` là điểm của thanh hiện tại. Save cũ dùng mảng ID hoặc `{earned, levels}` được đổi một lần khi đọc: chiêu đã mở thành đã học, cấp cũ giữ nguyên, điểm kỹ năng còn dư mua cấp rẻ nhất trước và phần lẻ thành tỷ lệ của thanh kế tiếp. Cấp 2 cộng lần lượt 4, 3 và 8 sát thương cho ba chiêu đầu, gồm cả hai nhịp của Kính Đình Quyền, và tăng 10 điểm phần trăm cho hệ số Chú lực. Mỗi cấp từ cấp 3 cộng tiếp 2, 2, 4 sát thương và 5 điểm phần trăm. Combat cộng sát thương kỹ năng với phần thưởng trang bị trước khi nhân hệ số.

Mỗi kỹ năng cấp 5 có hai nhánh trong `build_rules.tres`. Hai bộ tiềm năng cùng dùng cấp kỹ năng, lưu lựa chọn nhánh riêng trong `potential.choices`. Tẩy bộ đang dùng mở lại các lựa chọn của bộ đó. Megumi có dữ liệu nhánh sẵn cho lúc class được mở ở màn tạo nhân vật.

Mỗi cấp nâng của kỹ năng Yuji cộng 1 CE tiêu hao và giảm 2% hồi chiêu gốc, lấy từ `campus_combat.tres`. Hệ số giảm hồi chiêu từ chỉ số nhân với hồi chiêu theo cấp kỹ năng. Bảng kỹ năng hiện giá trị hiện tại và sau lần nâng kế tiếp.

## Phase B1 · EXP và điểm tiềm năng

Chỉ số chiến đấu và tiềm năng lấy từ `world/build_rules.tres`. Công tăng theo cấp. Thủ thể thuật và thủ chú thuật giảm sát thương theo tỷ lệ, với 30% ở mức chuẩn cùng cấp, trước khi áp dụng giảm sát thương chung. Tốc đánh chạy theo đồng hồ đòn thường, còn hồi chiêu và Chú lực chạy theo thời gian thực. Auto dùng cùng công thức với thao tác tay.

Save phiên bản 3 giữ tổng điểm và hai bộ tiềm năng trong `potential.builds`, với `potential.active` là chỉ số bộ đang dùng. Save phiên bản 1–2 được giữ tổng điểm và hoàn điểm đã cộng khi đổi sang bảng mới. Bộ 2 mở cấp 40. Tẩy điểm miễn phí đến hết cấp 30. Các thao tác lưu thất bại hoàn lại cả điểm và tiền. Các hệ số PK đã có trong dữ liệu class, phần mô phỏng đối thủ vẫn dùng luật PvE.

Save phiên bản 4 giữ từng trang bị theo ID món. Món trùng dùng hậu tố `#` và dùng chung ảnh với mẫu gốc. `gear_affixes`, `gear_locks` và `gear_bands` lưu dòng phụ, dòng đang khóa và bậc cấp của mỗi món. Món cũ giữ nguyên sở hữu, vị trí đang mặc và cấp cường hóa. Lần chuyển đầu tạo dòng phụ theo độ hiếm và các mốc cường hóa đã đạt. Thiết lập Auto có thể phân giải đồ rơi theo độ hiếm và giữ đồ mang dòng đã chọn.

Save phiên bản 5 ghi `gear_sockets` theo ID món và ô khảm. Ngọc rời dùng stack `gem/<loại>/<cấp>`. `gem_rules.tres` đặt chỉ số tối đa, tỷ lệ rơi, số viên để ghép, chi phí tháo và giới hạn ngọc có hiệu lực. Mỗi loại dùng ba viên cấp cao nhất đang mặc. Hành trang hiển thị ngọc rời và số ô đã khảm, còn bảng Cường hóa có tab Ngọc khảm để ghép, khảm hoặc tháo.

- `growth.tres` dùng bảng số nguyên 64 bit gồm 79 ngưỡng EXP từ cấp 1 lên 2 đến cấp 79 lên 80. Cấp 80 là cấp tối đa và dừng nhận EXP. Auto nhận đủ EXP theo quy tắc chênh cấp ở mọi giờ trong ngày. Với tốc độ quy đổi 27 quái thường cùng cấp mỗi phút, mô hình cho khoảng 152 ngày khi Auto 12 giờ mỗi ngày và 76 ngày khi Auto 24/24. Kịch bản 4 tháng giả định nguồn thưởng hoạt động tăng khoảng 25–30% so với Auto 12 giờ mỗi ngày.
- `campus_encounters.gd` gán `mob_level` và `boss_level` từ cấu hình từng khu. Quái thường cấp L cho `3.000 + 600 × (L − 1)` EXP cho cả thanh máu. Boss cùng cấp cho gấp 5. `growth_rules.gd` tính chênh lệch phần thưởng tích lũy trước và sau đòn đánh theo cấp tại thời điểm trúng đòn. Vượt 10 cấp theo cả hai hướng nhận 0 EXP. Mỗi cấp quái cao hơn trong giới hạn cộng 5%. Thưởng nhiệm vụ được tăng theo tỷ lệ ngưỡng EXP cũ và mới ở cấp quái của khu.
- `hunt_progress.gd` giữ phần trăm của một điểm EXP trong `exp_cents`. Save cũ mặc định bằng 0. EXP cập nhật ngay trên HUD, ghi gộp trong một giây và lưu khi rời scene. `enemy_defeated` tiếp tục xử lý nhiệm vụ và tiến độ, không cộng EXP lần hai.
- `hunt_progress.gd` xử lý EXP dư, nhiều cấp cùng lúc và điểm khả dụng. `campus_growth_notice.gd` hiển thị lượng EXP và hiệu ứng lên cấp. `campus_potential.gd` giữ bản cộng thử riêng, chỉ áp dụng khi xác nhận. Nếu ghi lỗi, hoàn tác điểm và giữ bản thử. Tốc độ di chuyển áp dụng cho cả bàn phím, chuột và Auto.
- `hunt_save.gd` quy đổi EXP của save phiên bản 1 theo tỷ lệ thanh EXP đã lưu, dùng ngưỡng 100 với save chưa có `exp_required`. Từ phiên bản 2, game kiểm tra giá trị EXP theo mốc đã ghi trong save. Khi mốc hiện tại thấp hơn, game khôi phục tiến độ tiềm năng và kỹ năng trước rồi dùng EXP dư để lên cấp và cộng điểm thưởng. `campus_hud.gd` hiển thị phần trăm ngay trên thanh EXP một dòng ở đáy màn hình. `exp_format.gd` định dạng số EXP cho bảng nhân vật và thưởng nhiệm vụ. Số EXP bay hiển thị dạng `+3000`.

## Phase B · Kinh tế tại sân trường

Cửa hàng Maki chỉ liệt kê mặt hàng có giá mua. Khi bấm Maki, danh sách chức năng mở các bảng riêng để đổi ấn chú cụ, nhận hoặc trả nhiệm vụ phụ. Nút Bán nằm trong menu của vật phẩm có giá bán ở Túi đồ. Mua, bán và đổi ấn đều cần ở gần Maki. `curse_tools.gd` định nghĩa giá, chỉ số và thời gian hiệu lực. `hunt_economy.gd` ghi phần thưởng cùng chi phí và hoàn tác nếu ghi lỗi. Chọn Dùng trong túi để kích hoạt một ấn trong 300 giây. Save phiên bản 1 bổ sung `imprint` và `imprint_until` (giây Unix theo đồng hồ máy). Save cũ mặc định chưa học bậc II và chưa dùng ấn.

Tại Rừng trúc, Đền hoang và Dãy giam cũ, mỗi bản đồ đếm riêng 300–600 giây chơi tại đó. Khi đến hạn, lần hồi sinh quái thường kế tiếp chuyển một con thành tinh anh nếu chưa có tinh anh sống. Tinh anh có gấp đôi HP và thêm 2 sát thương cận chiến. Nó vẫn dùng điểm sinh của quái thường và không được tính là boss. Không cộng dồn nhiều lần xuất hiện khi chờ.

Mỗi quái có một lượt xét thưởng khi HP lần đầu xuống 50% hoặc thấp hơn mà vẫn còn sống, một lượt nữa khi bị hạ. Đòn hạ gục ngay chỉ xét lượt cuối. Yên cơ sở bằng 10 + 2 × (cấp quái thường của bản đồ − 1). Ví dụ Rừng trúc là 10, Đền hoang là 18. Mỗi cột dưới đây xét độc lập. Các phẩm trong cột trang bị loại trừ nhau.

| Mốc | Yên | Mảnh nguyền | Đá | Trang bị |
| --- | --- | --- | --- | --- |
| Qua nửa máu | 30% × 0,5 | 15% × 1 | 5% × 1 | 4% từ nhóm quái thường |
| Hạ quái thường | 75% × 1 | 60% × 1 | 30% × 1 | 18% từ nhóm quái thường |
| Hạ tinh anh | 85% × 2 | 80% × 1 | 60% × 1 | Tím 12%, vàng 2%, đỏ 0,2% |
| Hạ boss | 95% × 5 | 100% × 4 | 100% × 3 | Tím 60%, vàng 8%, đỏ 0,2% |

Mỗi lần hạ tinh anh hoặc boss có 2 kết quả đỏ trong 1.000 kết quả đồng khả năng. Nếu không còn món hợp nghề của phẩm đã chọn, lượt đó không rơi trang bị và không chọn lại. Phần thưởng nhiệm vụ giữ nguyên.

`ground_loot.gd` giữ vật phẩm trên đất tối đa 45 giây mô phỏng hoặc đến khi đổi map. Trang bị phù hợp nghề đã sở hữu hoặc đang trên đất được loại khỏi danh sách rơi. Sau 0,28 giây, nhân vật nhặt được đồ trong bán kính 68 đơn vị mặt đất. Khi đầy túi, Yên và vật phẩm có thể cộng dồn vẫn được nhận. Chỉ ghi vào save khi nhặt được, gộp các món cùng bước vật lý. Auto tạm đổi đích di chuyển, giữ mục tiêu sống và thứ tự kỹ năng, bỏ qua món chưa có chỗ chứa.

Maki bán thuốc HP và CE với giá lần lượt 30 và 25 Yên, mua lại với giá 15 và 12 Yên. Mỗi mảnh nguyền bán được 8 Yên. Thuốc hồi tối đa 40 HP hoặc 35 CE. Thời gian hồi chung 3 giây tính theo phiên chơi. Tất cả giá và phần thưởng là thông số thử nghiệm cho bản chơi cục bộ.

Maki bán Bùa hồi sinh với giá 100 Yên. `revival_charm` là một chồng vật phẩm trong inventory phiên bản 1. Save cũ thiếu khóa này có số lượng 0. `hunt_economy.gd` trừ 1 bùa khi người chơi chọn hồi sinh tại chỗ và hoàn lại nếu ghi lỗi. Khi đó bảng vẫn mở để thử lại hoặc về làng miễn phí.

## Phase B · Trang bị

`hunt_equipment.gd` nhận ID nghề từ hồ sơ chiến đấu khi tạo nhân vật. Món thiếu trường `classes` được dùng chung cho năm nghề hợp lệ. Món có danh sách nghề dùng quy tắc `supports` khi lọc, nhận đồ, tải ô đang mặc, mặc và cường hóa. `can_use` kiểm tra thêm quyền sở hữu. Xem danh mục nghề khác không đổi nghề, cấp đồ hay số ô đã dùng. Các món riêng mới là Bùa hồ linh (Triệu hồi sư), Nhẫn tử nguyệt (Thuật sư), Giáp trấn thủ (Hộ vệ) và Găng thanh liên (Hỗ trợ). Chỉ Võ đấu sư có hồ sơ chiến đấu chơi được trong bản này.

`RARITIES` quy định tên, màu viền, cấp mặc và số ô khảm. `can_toggle()` kiểm tra cấp khi mặc và cho phép tháo đồ trong save cũ. Vật phẩm dùng `supplies.png`, trang bị dùng `equipment.png`. Ba ô bộ sưu tập thuộc bảng nhân vật.

Ba bộ lọc của Hành trang dùng chung sức chứa. Lưới hiển thị tối đa năm hàng, mỗi hàng năm ô. Cuộn trong lưới hoặc bấm thanh cuộn để đến các hàng còn lại. Mỗi ID trang bị hoặc chồng vật phẩm chiếm một ô. `hunt_progress.gd` tính sức chứa từ 32 ô ban đầu và số lần nâng cấp `bag_upgrades` trong save, mặc định bằng 0. Mỗi lần mua Túi mở rộng ở Maki tốn 200 Yên và tăng 8 ô ngay. `hunt_economy.gd` lưu giao dịch cùng ví và khôi phục cả hai nếu ghi lỗi. Khi đầy vẫn có thể cộng dồn vật phẩm cũ hoặc mua thêm ô. Phần thưởng nhiệm vụ một lần và đồ có sẵn trong save luôn được giữ.

Nút Tự phân giải trong Hành trang xử lý các món đang có từ độ hiếm đã chọn trở xuống. Bảng xác nhận hiện số món và số Mảnh nguyền. Game giữ đồ đang mặc, đồ còn ngọc, đồ đã cường hóa và đồ có dòng đang khóa. `hunt_economy.gd` lưu toàn bộ giao dịch một lần và trả lại tất cả món nếu ghi lỗi.

Mỗi món có một ID duy nhất và chỉ nhận một lần. Save trước khi có trang bị nhận băng tay tập luyện chưa mặc, giữ nguyên giáp cũ và chỉ số ban đầu. Võ đấu sư có hai lựa chọn cho mỗi ô Đầu, Thân, Chân, Tay, Bùa và Nhẫn. Quái thường lần lượt cho áo, bùa, khăn, giày và nhẫn ngọc bích. Boss lần lượt cho quyền giáp, áo choàng, ấn chú, mặt nạ, giày hỏa vân và nhẫn huyết ngọc. Đây là quy tắc thử nghiệm.

Save phiên bản 1 bổ sung danh sách `gear` và ánh xạ `equipped` theo ô. Bộ đọc kiểm tra ID trùng, món chưa sở hữu và sai ô. Đổi trang bị ghi ngay và hoàn tác khi ghi lỗi. Công được cộng vào từng đòn trước hệ số buff, kể cả đòn kép. Thủ giảm sát thương nhận vào, tối thiểu còn 1. Tăng giới hạn HP hoặc CE giữ nguyên lượng hiện có. Tháo đồ giới hạn lại lượng hiện có theo chỉ số mới.

## Phase B · Cường hóa

`world/enhancement.tres` chứa ba dãy 15 giá trị. Phần tử đầu là phí Yên, số đá và xác suất phần trăm để lên +1, phần tử cuối để lên +15. `enhancement_rules.gd` kiểm tra độ dài, chi phí dương và xác suất 1–100. Giao diện và giao dịch cùng tra theo cấp hiện tại. `hunt_economy.gd` tiêu hao cả hai tài nguyên cho mỗi lần thử hợp lệ. Nếu ghi thất bại thì hoàn lại Yên, đá và cấp cũ. Save cũ thiếu `gear_levels` mặc định mọi món ở +0. Cấp gắn với ID trang bị và được giữ khi tháo.

Mỗi cấp tăng 1 CE tối đa nếu món có CE cơ bản, các món khác tăng 1 HP tối đa. Món có Công cộng thêm 1 Công mỗi 3 cấp. Món có Thủ cộng thêm 1 Thủ mỗi 5 cấp. Chỉ món đang mặc có hiệu lực. `gear_effect.gd` dùng chung năm họa tiết quầng sáng, tính chuyển động tia và đốm sáng bằng thời gian của giao diện. Hiệu ứng không thay đổi độ hiếm.
