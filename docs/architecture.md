# Kiến trúc và tiến độ Phase A

Đối chiếu mã nguồn với baseline `3a04ec8` và GDD v8.1. Các thay đổi đầu tiên giữ luồng tutorial và vòng chiến đấu hiện tại để có thể kiểm thử từng phần trước khi mở rộng RPG.

## Khởi động và tài khoản

- `world/entrance.tscn` là scene khởi động. `entrance.gd` hiển thị ảnh nền, tải `campus.tscn` trên luồng nền, rồi mở đăng nhập. Khi xác thực, giao diện đợi luồng xử lý xong mới đọc hồ sơ.
- `local_accounts.gd` quản lý tài khoản trên máy. Mỗi tài khoản có một tên nhân vật, mã lớp lấy từ `campus_combat.tres` và đường dẫn save riêng. Mật khẩu được kiểm tra bằng PBKDF2-HMAC-SHA256 với salt ngẫu nhiên riêng. Dữ liệu cục bộ có thể bị người có quyền truy cập máy sửa đổi.
- Trước khi thêm scene vào cây, màn hình vào game gán `player_name` và `save_path`. HUD và hành trang đọc cùng tên. Save cũ `user://hunt.cfg` được giữ riêng. Khi làm bản online, chuyển xác thực và quyền sở hữu tiến độ sang máy chủ.
- Đăng ký thành công trở về đăng nhập. Sau đăng nhập, `world/class_preview.gd` hiển thị nhân vật, chỉ số cấp 1 và lối chơi. Tài khoản đã có nhân vật chỉ được tiếp tục bản lưu.
- Kiểm tra toàn luồng bằng `tools/check_entrance.gd`. Các bài kiểm thử gameplay nạp trực tiếp `world/campus.tscn` và dùng save thử.

## Mở rộng bản đồ và kết nối các hệ thống

- `world/zones/catalog.gd` nạp danh sách khu sau khi khởi tạo script. Mỗi scene giữ một danh sách chỉ đọc. Godot có thể dùng chung các tài nguyên bên trong, vì vậy trạng thái thay đổi theo lượt chơi nằm ở scene, `campus_encounters.gd` và tiến độ người chơi.
- Mỗi tệp `world/zones/*.tres` chứa mã khu, tên, nền, cổng, khu đích, điểm trên bản đồ thế giới, thứ tự menu, giới hạn đi lại và liên kết tới cấu hình quái. Tên trên cổng lấy từ khu đích. `CampusGame.zone_locked()` dùng chung cho bản đồ và thao tác chuyển khu. Các điều kiện riêng khi trả nhiệm vụ vẫn được kiểm tra trong `transfer()`.
- `CampusGame` gắn `CampusHUD` trước khi các bảng giao diện khởi tạo. Bản đồ, bản đồ nhỏ và bảng nhiệm vụ gọi `request_walk()`. HUD đóng bản đồ và phát tín hiệu `walk_requested`. Scene dừng Auto, hủy tiếp cận NPC và giới hạn điểm đến.
- `enemy_field.gd` cung cấp nhân vật, phép chiếu, phông chữ và hàm giới hạn vị trí cho quái. Khi tạo nhóm, `campus_encounters.gd` truyền nhiệm vụ cho quái cốt truyện và mô phỏng cho mục tiêu ở Đường núi. Mô phỏng được đặt lại tại chỗ để các tham chiếu vẫn hợp lệ khi chơi lại.

- Cổng đông dùng `zone.gate`. Cổng tây dùng `CampusGame.SHRINE_GATE` và điều kiện `zone_locked(SHRINE)`. Chọn đền trên bản đồ khi đã mở sẽ đi bộ tới cổng. `transfer()` kiểm tra lại điều kiện và chọn điểm trở về tương ứng.
- `CampusGame.approach()` xử lý khoảng cách cho cả ba NPC. Gojo, Maki và Ijichi dùng chung `characters/campus_npcs.tres`, `NPC_ROW_Y` và `place_npc()`. Xem [quy chuẩn pixel art](../QUY-CHUAN-CODING.md#pixel-art). `world/dungeon_panel.gd` hiển thị ba nhóm cấp và tạm dừng gameplay khi mở. Chưa có phó bản chơi được, không thay đổi save. Kiểm tra riêng bằng `godot --headless --script res://tools/check_travel.gd`.

### Khi thêm khu

- Khi chạm cổng, `world/zone_transition.gd` hiện nền và tên khu đích đã nạp sẵn. `CampusGame` tạm dừng điều khiển và chiến đấu, gọi `transfer()` một lần khi màn hình đã che kín rồi căn lại camera trước khi hiện khu mới. Các lệnh chuyển khu trực tiếp từ cốt truyện và hồi sinh vẫn đồng bộ.

1. Đối chiếu storyboard. Tạo cấu hình quái theo `encounter_definition.gd`, dùng ID duy nhất và giữ thứ tự spawn mong muốn.
2. Tạo tài nguyên theo `world/zones/zone.gd` và thêm vào cuối `load_zones()`. Giữ nguyên mã khu cũ vì nhiệm vụ tham chiếu mã này. Chọn `menu_row` duy nhất, `landmark` trong khoảng 0–1 và đặt cổng trong phạm vi đi lại. `walk_y = Vector2.ZERO` dùng giới hạn chung.
3. Với khu cốt truyện, đăng ký nhiệm vụ trong `main_story.gd` và kiểm tra logic riêng trong `story_director.gd`. Kiểm tra lối đi và lối về, khóa nhiệm vụ, chơi lại, thứ tự menu và giới hạn di chuyển. Bổ sung ca kiểm thử cho hành vi mới.
4. Chạy `godot --headless --import` rồi `godot --headless --script res://check_campus.gd`. Kiểm tra cả nhật ký vì lỗi trong callback vẽ có thể không làm Godot trả mã thoát khác 0.

## Hiện trạng

| Thành phần | Trách nhiệm hiện tại |
| --- | --- |
| `world/campus.gd` | Điều phối input, chuyển map và thứ tự cập nhật mục tiêu, di chuyển, hit, camera trong mỗi tick. Các thuộc tính và phương thức mà HUD và bản đồ sử dụng vẫn được cung cấp tại scene. |
| `world/campus_movement.gd` | Quản lý hướng, hướng nhìn và đích di chuyển. Xử lý phím, đi tới đích, đi vòng Gojo và Maki, giới hạn sân, dịch chuyển Ảnh Trảm và pose theo quãng đường. |
| `world/campus_shortcuts.gd` | Dùng cùng tọa độ để vẽ và nhận thao tác trên năm biểu tượng cạnh bản đồ nhỏ và hai bình thuốc cạnh kỹ năng 4. Cửa hàng có thể mở độc lập với hội thoại. Scene kiểm tra khoảng cách đến Maki khi giao dịch. |
| `world/game_settings.gd` | Đọc và lưu tùy chọn trong tệp riêng theo đường dẫn save. Quản lý nhạc nền, âm hiệu ứng và kích thước cửa sổ. Auto và bộ lọc nhặt đồ đọc chung các giá trị đã áp dụng. |
| `world/settings_panel.gd` | Giữ bản nháp Cài đặt và Thiết lập, nghe thử âm lượng, hủy hoặc áp dụng. Scene tạm dừng chiến đấu khi bảng mở. |
| `world/campus_tutorial.gd` | Giữ trạng thái hội thoại, tiếp cận Gojo và tiến độ bài tập. Tính tiến độ từ đòn trúng trong sân tập, giữ chỉ số bước mà HUD dùng. |
| `world/campus_auto_combat.gd` | Giữ trạng thái bật/tắt, mục tiêu hiện tại và vị trí trong rotation. Chọn mục tiêu, xác định điểm áp sát và chọn kỹ năng theo chú lực. Scene tiếp tục điều phối thao tác hủy Auto và chọn lại mục tiêu sau hồi sinh. |
| `world/campus_targeting.gd` | Quản lý dấu chọn dùng chung cho Tab và Auto. Tab duyệt mục tiêu sống trong khung nhìn theo khoảng cách trên mặt đất, dùng thứ tự spawn khi bằng khoảng cách. Chọn thủ công không bật Auto hoặc ngăn hồi sinh. Cận chiến và Ảnh Trảm ưu tiên mục tiêu trong tầm. Dấu chọn được xóa khi chuyển bản đồ, nhân vật gục hoặc người chơi bấm Esc. |
| `world/campus_combat.gd` | Chọn mục tiêu khi đòn trúng, tính sát thương và hẹn đòn kép. Scene nhận mã hành động đã trúng để cập nhật tutorial và hit pause. |
| `world/combat_profile.gd`, `world/campus_combat.tres` | Schema và dữ liệu chiến đấu. Slot phím ánh xạ tới ID kỹ năng, rotation tham chiếu các ID đó. Sát thương theo thứ tự action của `yuji.gd`. Schema được kiểm tra trước khi scene khởi tạo gameplay. |
| `world/encounter_definition.gd`, `world/encounter_spawn.gd` | Schema cho encounter và điểm spawn. ID của người rơm hướng dẫn được dùng để xác định đích di chuyển. Thứ tự trong danh sách spawn quyết định thứ tự mục tiêu. |
| `world/campus_training.tres`, `world/bamboo_forest.tres` | Vị trí và loại mục tiêu, điều kiện hồi sinh và thời gian chờ của hai khu vực. Dữ liệu được kiểm tra trước khi tạo mục tiêu. |
| `world/campus_encounters.gd` | Tạo các mục tiêu bằng script hiện có, đổi nhóm khi chuyển map và quản lý bộ đếm hồi sinh. Báo cho scene khi mục tiêu đã hồi sinh để Auto Combat chọn lại mục tiêu. |
| `characters/yuji/yuji.gd`, `world/combat_target.gd`, `world/forest_curse.gd` | Trạng thái đòn đánh, animation và VFX người chơi. Mục tiêu quản lý HP và đòn kép. Quái rừng quản lý hành vi và nhịp ra đòn. |
| `world/enemy_motion.gd` | Mỗi quái giữ trạng thái chuyển tư thế riêng. Sau khi xử lý di chuyển và ra đòn, gọi `animate(dt)` một lần mỗi nhịp mô phỏng. Nhịp bước theo quãng đường thực đi. Độ nhún, độ nghiêng và chuyển khung chỉ áp dụng khi vẽ thân, giữ nguyên vị trí chiến đấu và thanh máu. |
| `world/enemy_fx.gd` | Dùng chung hiệu ứng vung đòn, vụ nổ và mảnh văng. Đồng hồ đòn đánh điều khiển hình ảnh. Thời điểm trúng và vùng sát thương do từng kỹ năng quyết định. |
| `characters/sprite_atlas.gd` và bốn atlas `.tres` | Lưu 39 khung hình của Yuji, quái, boss và NPC, cùng điểm neo chân, tỉ lệ, ba vùng ảnh ghép của cú đấm và pivot khuỷu tay. Tọa độ rect, neo và pivot tính theo pixel trên ảnh gốc. Khung đánh cuối của boss giữ phần tràn 3 px bên phải như baseline, có khai báo riêng để các khung khác vẫn được kiểm tra theo biên ảnh. |
| `characters/campus_npcs.tres` | Gojo và Maki dùng chung tỉ lệ trên một ảnh. Neo chân nằm giữa chiều rộng mỗi khung để khi quay mặt, chân vẫn nằm trên bóng. Kích thước vùng tương tác độc lập với tỉ lệ vẽ. |
| `world/forest_attack_timing.gd`, `world/forest_attack_timing.tres` | Lưu cooldown lúc spawn, giữa các đòn và sau Địa Chấn, cùng thời gian lấy đà, giữ pose đánh và hồi phục. Schema kiểm tra các giá trị trước khi tạo quái. Yuji tiếp tục dùng thời lượng hành động để giới hạn việc tung đòn. |
| `world/campus_hud.gd`, `world/campus_map.gd` | HUD và bản đồ dùng giao diện của scene. |
| `world/hunt_save.gd` | Đọc save cũ, kiểm tra phiên bản và ghi checkpoint qua tệp tạm. |
| `world/hunt_progress.gd` | Quản lý tiến độ bài tập, lần dọn rừng đầu tiên, cấp, EXP, HP tối đa và số lượng vật phẩm theo ID. |
| `world/hunt_economy.gd` | Quy định loot, giá mua bán, lượng hồi phục và thời gian hồi chung. Ghi ví và túi đồ cùng một checkpoint, hoàn tác giao dịch nếu ghi lỗi. |
| `world/campus_shop.gd` | Vẽ cửa hàng và thanh thuốc trên HUD, dùng chung tọa độ cho hiển thị và thao tác chuột. |
| `world/hunt_equipment.gd` | Danh mục trang bị, độ hiếm, thứ tự rơi, quyền sở hữu, ô đang mặc và các chỉ số cộng thêm. |
| `world/campus_bag.gd` | Vẽ lưới 5 × 4, lọc, phân trang, xem nhanh, ghim chi tiết và nhận thao tác mặc, tháo, dùng thuốc. |
| `world/campus_item_tooltip.gd` | Hiện thông tin món đang trỏ độc lập với món đã ghim. Tách chỉ số gốc khỏi phần cộng do cường hóa. |
| `world/campus_gear_filter.gd` | Duyệt đồ đã có hoặc danh mục, lọc theo nghề và độ hiếm. Không ghi trạng thái lọc vào save. |
| `characters/yuji/locomotion.gd`, `rig_profile.gd`, `locomotion.tres` | Bộ xương gồm 15 khớp. Đòn Space và phản ứng khi trúng đòn dùng hình gốc của từng khớp. Hồn ma lấy đầu rời từ `base_head`, không kèm khăn. Khi hạ gục, lớp nhân vật được đưa lên trước quái và đồ rơi. |
| `characters/yuji/guard_skin.gd` | Thế đứng trên sân và trong tab Nhân vật dùng khung 0 của atlas. Thân trên và dải quần đi theo nhịp thở, đế giày giữ nguyên vị trí. |
| `characters/yuji/run_cycle.gd` | Tám tư thế toàn thân trong `tools/run_art/yuji.png`. Lệnh `godot --headless --script tools/bake_yuji_run.gd` cắt nguyên từng tư thế và căn chân vào `run_strip.png`. Game chọn khung theo quãng đường, lật theo hướng Yuji và ẩn lớp này khi dừng hoặc tấn công. |
| `characters/yuji/stride_skin.gd`, `stride_profile.gd`, `stride_profile.tres` | Bộ xương vẫn tính tư thế chân để chuyển sang combo. Đặt `use_run_sprites = false` trong `locomotion.gd` để dùng lại hình chạy ghép từ các bộ phận. |
| `characters/yuji/combo_pose.gd` | Ba cú đấm thẳng tay trước, đấm thẳng tay sau và móc lên dùng thời gian hành động và mốc trúng đòn từ `yuji.gd`. Chân trước giữ trụ, chân sau xoay quanh mũi giày. Chỉ các xương đổi tư thế. `campus_combat.gd` quyết định trúng đòn và sát thương. Các kỹ năng khác dùng atlas cũ. |
| `characters/yuji/reaction_pose.gd` | Phản ứng theo hướng và độ mạnh của đòn đánh trúng. Khi người chơi chạy khỏi vùng Địa Chấn, nhân vật tiếp tục di chuyển bình thường. |
| `world/campus_revival.gd`, `campus_revival_panel.gd` | Khi HP về 0 trong rừng, dừng Auto Combat và tạm dừng mô phỏng để chờ chọn. HUD chỉ nhận thao tác trên hai nút. Về làng dùng luồng chuyển về trường. Hồi sinh tại chỗ giữ nguyên đợt quái và vị trí. Cả hai hồi đầy HP và bảo vệ 2 giây. |
| `characters/yuji/respawn_effect.gd`, `spirit_art.gd` | Hồn ma dùng vùng ảnh và điểm neo đầu của bộ xương, bay trên bia mộ đến khi người chơi chọn. Tại chỗ, hồn ma nhập lại cơ thể. Di chuyển, tấn công hoặc về trường kết thúc hiệu ứng. Trạng thái chờ chỉ tồn tại trong phiên chơi. |
| `characters/yuji/cloth_joint.gd` | Nối ống tay và ống quần tại khuỷu tay và đầu gối. Viền nằm dưới hai mảnh vải, nếp gấp ở trên. Cả hai lớp xoay theo đường phân giác của góc gập, không đổi chiều dài xương. |
| Giày trong `characters/yuji/locomotion.tres` | Vùng ảnh giày ôm sát mép gót, mũi và đáy đế. Điểm xoay nằm trên hàng pixel chia cổ giày và thân giày. Cổ giày nghiêng theo ống quần. Khi nhấc chân, góc đế và khoảng cách tới mũi hoặc gót quyết định độ nâng cổ chân. |
| `world/campus_character_panel.gd` | Nhân vật dùng một bộ xương độc lập với đồng hồ riêng khi trận đấu tạm dừng. Khung 0 của atlas là ảnh dự phòng. Phần bên phải có Chỉ số và Tiềm năng. |
| `world/campus_collection.gd` | Quản lý hiển thị ngoại trang, thú cưỡi và danh hiệu. Dùng `visible_item()` khi vẽ, giữ nguyên món đã gắn. Lưu riêng `hidden_cosmetics`, mặc định hiện cả ba với save cũ. |

Ảnh Trảm giữ cơ chế chọn mục tiêu và nhịp cắt trong `yuji.gd`. Đòn cận chiến dùng khung hit theo hướng nhân vật từ Resource. Auto Combat đọc chi phí chú lực và thứ tự kỹ năng từ cùng Resource với combat.

## Xác minh

Sáu người rơm đứng cùng một hàng ở nửa dưới sân và dùng chung bộ đếm 6 giây, tính lại khi nhân vật đánh hoặc Auto đang theo mục tiêu. Ở Rừng trúc, `bamboo_forest.tres` bật `individual_respawn` với 5 giây cho từng quái thường và 8 giây cho boss. Quái hồi sinh tại điểm gốc với đầy HP kể cả khi Auto đang đánh. Mở giao diện tạm dừng, chờ người chơi hồi sinh và thời gian dừng khi trúng đòn đều tạm ngưng bộ đếm.

`check_campus.gd` kiểm tra tuần tra, quay về điểm gốc, hồi sinh lệch thời điểm, nhặt đồ khi túi đầy, trang bị duy nhất, quay lại mục tiêu sau khi nhặt và phần thưởng nhiệm vụ một lần.

Godot 4.5.1 đã phân tích cả 19 script với `--headless --check-only --script`. Kiểm thử độc lập và đối chiếu với commit `3a04ec8` đã xác nhận dữ liệu của 19 điểm spawn và 37 khung hình, các mốc cooldown và việc báo lỗi khi Resource sai.

Nghiệm thu tích hợp đã chạy `godot --headless --import` và `godot --headless --script res://check_campus.gd` trên bản sao tạm với thư mục save riêng. Cả hai lệnh thoát với mã 0. Toàn bộ kịch bản đã chạy tới kiểm tra cuối, bao gồm input, camera, HUD, chuyển map, bài tập Gojo, combat, boss, hồi sinh và Auto Combat chọn lại mục tiêu. Chế độ headless bỏ qua chụp ảnh, nên phần nghiệm thu hình ảnh vẫn còn.

## Phase B · Bài tập và nhiệm vụ Rừng trúc

Yuji dùng bộ kỹ năng và rotation của class Brawler (Võ đấu sư) trong `campus_combat.tres`. Class khai báo danh sách nhân vật tương thích. Bấm biểu tượng nhiệm vụ dưới thanh HP để xem mục tiêu và số mảnh bùa trong túi.

1. Nhận bài tập từ Gojo. Đánh trúng người rơm bằng Ảnh Trảm rồi Hắc Thiểm để nhận 25 EXP.
2. Qua cổng hoặc nói chuyện với Gojo để vào rừng. Hạ quái ở đủ 12 điểm thường và điểm boss trong một lượt vào rừng để nhận 100 EXP và 2 mảnh bùa trúc. Mỗi phần thưởng nhiệm vụ chỉ cấp một lần.
3. Mỗi lần đổi bước nhiệm vụ, game ghi cấp vào `[hunt]` và ghi class, tiến độ, EXP, túi đồ vào `[campus_progress]` phiên bản 1. Save cũ giữ giáp và các khóa khác. Mở lại game bắt đầu ở sân trường với tiến độ đã lưu. Trong một lượt vào rừng, `campus_encounters.gd` ghi nhận từng điểm đã hạ. Quái hồi sinh vẫn được tính là đã hạ tại điểm đó. Auto ưu tiên những điểm chưa hoàn thành khi chọn mục tiêu kế tiếp.

Nếu gặp phiên bản lạ hoặc dữ liệu lỗi, game hiển thị cảnh báo và chặn ghi đè. Khi ghi checkpoint thất bại do lỗi I/O, scene thử lại sau 5 giây chơi. Smoke test dùng thư mục save riêng để kiểm tra chuyển đổi, tiếp tục bài tập, tải lại và chống nhận thưởng trùng. Phần hình ảnh còn chờ kiểm tra với renderer.

`campus_lessons.gd` kiểm tra mốc nhiệm vụ và ghi các ID kỹ năng đã học vào `lessons`. `campus_lesson_panel.gd` hiển thị điều kiện học khi đối thoại với Gojo. Bậc II cộng lần lượt 4, 3 và 8 sát thương cho ba chiêu đầu (cả hai nhịp của Kính Đình Quyền). Chú lực bậc II nâng hệ số từ 1,3 lên 1,4. Các giá trị cộng dồn với trang bị trước khi nhân hệ số.

## Phase B1 · EXP và điểm tiềm năng

- `growth.tres` dùng schema `growth_rules.gd`. Phần tử đầu của `exp_steps` là EXP cần từ cấp 1 lên 2. Sau phần tử cuối, mỗi cấp cộng thêm `extra_exp_per_level` vào ngưỡng trước. Bảng phải tăng dần. Resource cũng quy định thưởng quái, boss, nhiệm vụ, HP, CE và hệ số mỗi thuộc tính.
- `campus_encounters.gd` gán `mob_level` và `boss_level` từ cấu hình từng khu. `combat_target.gd` phát `damaged` kèm HP thực mất và cờ chí mạng. `campus_combat.gd` dùng RNG riêng cho mỗi đòn, kể cả đòn trễ. `campus_growth_notice.gd` vẽ số sát thương tại điểm trúng và EXP trên đầu nhân vật. `growth_rules.gd` tính chênh lệch phần thưởng tích lũy trước và sau đòn đánh theo cấp tại thời điểm trúng đòn. Vượt 10 cấp theo cả hai hướng nhận 0 EXP. Mỗi cấp quái cao hơn trong giới hạn cộng 5%.
- `hunt_progress.gd` giữ phần trăm của một điểm EXP trong `exp_cents`. Save cũ mặc định bằng 0. EXP cập nhật ngay trên HUD, ghi gộp trong một giây và lưu khi rời scene. `enemy_defeated` tiếp tục xử lý nhiệm vụ và tiến độ, không cộng EXP lần hai.
- `hunt_progress.gd` xử lý EXP dư, nhiều cấp cùng lúc và điểm khả dụng. `campus_growth_notice.gd` hiển thị lượng EXP và hiệu ứng lên cấp. `campus_potential.gd` giữ bản cộng thử riêng, chỉ áp dụng khi xác nhận. Nếu ghi lỗi, hoàn tác điểm và giữ bản thử. Tốc độ di chuyển áp dụng cho cả bàn phím, chuột và Auto.
- `hunt_save.gd` giữ phiên bản 1, bổ sung `exp_required` và `potential` gồm tổng điểm đã nhận và số điểm đã cộng theo ID. Save cũ dùng ngưỡng 100 và được bù `(level - 1) × points_per_level`. Khi thay đổi mức thưởng, tổng điểm đã lưu được giữ nguyên. Khi hạ ngưỡng EXP, phần dư có thể tạo thêm cấp khi đọc save. Dữ liệu phân bổ vượt tổng điểm hoặc có ID sai bị từ chối trước khi ghi.

## Phase B · Kinh tế tại sân trường

Cửa hàng Maki chỉ liệt kê món có giá mua và có tab đổi ấn riêng. Nút Bán chỉ nằm trong phần chi tiết vật phẩm có giá bán của Túi đồ. Mua, bán và đổi ấn đều cần ở gần Maki. `curse_tools.gd` định nghĩa giá, chỉ số và thời gian hiệu lực. `hunt_economy.gd` ghi phần thưởng cùng chi phí và hoàn tác nếu ghi lỗi. Chọn Dùng trong túi để kích hoạt một ấn trong 300 giây. Save phiên bản 1 bổ sung `imprint` và `imprint_until` (giây Unix theo đồng hồ máy). Save cũ mặc định chưa học bậc II và chưa dùng ấn.

Mỗi lần xuất hiện, quái có hai mốc xét rơi đồ. Mốc đầu xảy ra khi máu lần đầu xuống 50% hoặc thấp hơn và quái còn sống. Mốc sau xảy ra khi quái chết, kể cả do đòn kép. Hạ trong một đòn chỉ xét mốc chết. `hunt_economy.gd` dùng bảng `RATES` và xét từng loại độc lập.

| Mốc | Yên | Mảnh nguyền | Đá | Trang bị |
| --- | --- | --- | --- | --- |
| Còn sống, qua nửa máu | 35% × 5 | 15% × 1 | 5% × 1 | 5% |
| Hạ quái thường | 80% × 10 | 60% × 1 | 30% × 1 | 20% |
| Hạ boss | 100% × 50 | 100% × 4 | 100% × 3 | 75% |

`ground_loot.gd` giữ vật phẩm trên đất tối đa 45 giây mô phỏng hoặc đến khi đổi map. Trang bị phù hợp nghề đã sở hữu hoặc đang trên đất được loại khỏi danh sách rơi. Sau 0,28 giây, nhân vật nhặt được đồ trong bán kính 68 đơn vị mặt đất. Khi đầy túi, Yên và vật phẩm có thể cộng dồn vẫn được nhận. Chỉ ghi vào save khi nhặt được, gộp các món cùng bước vật lý. Auto tạm đổi đích di chuyển, giữ mục tiêu sống và thứ tự kỹ năng, bỏ qua món chưa có chỗ chứa.

Maki bán thuốc HP và CE với giá lần lượt 30 và 25 Yên, mua lại với giá 15 và 12 Yên. Mỗi mảnh nguyền bán được 8 Yên. Thuốc hồi tối đa 40 HP hoặc 35 CE. Thời gian hồi chung 3 giây tính theo phiên chơi. Tất cả giá và phần thưởng là thông số thử nghiệm cho bản chơi cục bộ.

Maki bán Bùa hồi sinh với giá 100 Yên. `revival_charm` là một chồng vật phẩm trong inventory phiên bản 1. Save cũ thiếu khóa này có số lượng 0. `hunt_economy.gd` trừ 1 bùa khi người chơi chọn hồi sinh tại chỗ và hoàn lại nếu ghi lỗi. Khi đó bảng vẫn mở để thử lại hoặc về làng miễn phí.

## Phase B · Trang bị

`hunt_equipment.gd` nhận ID nghề từ hồ sơ chiến đấu khi tạo nhân vật. Món thiếu trường `classes` được dùng chung cho năm nghề hợp lệ. Món có danh sách nghề dùng quy tắc `supports` khi lọc, nhận đồ, tải ô đang mặc, mặc và cường hóa. `can_use` kiểm tra thêm quyền sở hữu. Xem danh mục nghề khác không đổi nghề, cấp đồ hay số ô đã dùng. Các món riêng mới là Bùa hồ linh (Triệu hồi sư), Nhẫn tử nguyệt (Thuật sư), Giáp trấn thủ (Hộ vệ) và Găng thanh liên (Hỗ trợ). Chỉ Võ đấu sư có hồ sơ chiến đấu chơi được trong bản này.

`RARITIES` quy định tên, màu viền, cấp mặc và số ô khảm. `can_toggle()` kiểm tra cấp khi mặc và cho phép tháo đồ trong save cũ. Vật phẩm dùng `supplies.png`, trang bị dùng `equipment.png`. Ba ô bộ sưu tập thuộc bảng nhân vật.

Ba bộ lọc của Hành trang dùng chung sức chứa. Mỗi trang có tối đa 20 ô, mỗi ID trang bị hoặc chồng vật phẩm chiếm một ô. `hunt_progress.gd` tính sức chứa từ 32 ô ban đầu và số lần nâng cấp `bag_upgrades` trong save phiên bản 1, mặc định bằng 0. Mỗi lần mua Túi mở rộng ở Maki tốn 200 Yên và tăng 8 ô ngay. `hunt_economy.gd` lưu giao dịch cùng ví và khôi phục cả hai nếu ghi lỗi. Khi đầy vẫn có thể cộng dồn vật phẩm cũ hoặc mua thêm ô. Phần thưởng nhiệm vụ một lần và đồ có sẵn trong save luôn được giữ.

Mỗi món có một ID duy nhất và chỉ nhận một lần. Save trước khi có trang bị nhận băng tay tập luyện chưa mặc, giữ nguyên giáp cũ và chỉ số ban đầu. Võ đấu sư có hai lựa chọn cho mỗi ô Đầu, Thân, Chân, Tay, Bùa và Nhẫn. Quái thường lần lượt cho áo, bùa, khăn, giày và nhẫn ngọc bích. Boss lần lượt cho quyền giáp, áo choàng, ấn chú, mặt nạ, giày hỏa vân và nhẫn huyết ngọc. Đây là quy tắc thử nghiệm.

Save phiên bản 1 bổ sung danh sách `gear` và ánh xạ `equipped` theo ô. Bộ đọc kiểm tra ID trùng, món chưa sở hữu và sai ô. Đổi trang bị ghi ngay và hoàn tác khi ghi lỗi. Công được cộng vào từng đòn trước hệ số buff, kể cả đòn kép. Thủ giảm sát thương nhận vào, tối thiểu còn 1. Tăng giới hạn HP hoặc CE giữ nguyên lượng hiện có. Tháo đồ giới hạn lại lượng hiện có theo chỉ số mới.

## Phase B · Cường hóa

`world/enhancement.tres` chứa ba dãy 15 giá trị. Phần tử đầu là phí Yên, số đá và xác suất phần trăm để lên +1, phần tử cuối để lên +15. `enhancement_rules.gd` kiểm tra độ dài, chi phí dương và xác suất 1–100. Giao diện và giao dịch cùng tra theo cấp hiện tại. `hunt_economy.gd` tiêu hao cả hai tài nguyên cho mỗi lần thử hợp lệ. Nếu ghi thất bại thì hoàn lại Yên, đá và cấp cũ. Save cũ thiếu `gear_levels` mặc định mọi món ở +0. Cấp gắn với ID trang bị và được giữ khi tháo.

Mỗi cấp tăng 1 CE tối đa nếu món có CE cơ bản, các món khác tăng 1 HP tối đa. Món có Công cộng thêm 1 Công mỗi 3 cấp. Món có Thủ cộng thêm 1 Thủ mỗi 5 cấp. Chỉ món đang mặc có hiệu lực. `gear_effect.gd` dùng chung năm họa tiết quầng sáng, tính chuyển động tia và đốm sáng bằng thời gian của giao diện. Hiệu ứng không thay đổi độ hiếm.
