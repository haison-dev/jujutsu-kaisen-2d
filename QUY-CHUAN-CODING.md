# Hướng dẫn coding cho AI · Jujutsu Kaisen 2D

Đọc [AGENTS.md](AGENTS.md) trước khi làm việc. Chỉ sửa phần được yêu cầu. Giữ tương thích save và lối chơi một nhân vật.

<a id="toc"></a>
## Mục lục

| Mã | Tra nhanh |
|---|---|
| 01 | [Xác nhận yêu cầu mơ hồ](#ask) |
| 02 | [Chọn đúng nơi sửa](#architecture) |
| 03 | [Giảm phụ thuộc và kiểu động](#types) |
| 04 | [Viết gọn và tái sử dụng](#reuse) |
| 05 | [Đặt tên thống nhất](#names) |
| 06 | [Tối ưu hiệu năng](#performance) |
| 07 | [Kiểm chứng và comment](#evidence) |
| 08 | [Chặn lỗi lặp bằng lint](#lint) |
| 09 | [Kiểm thử tự động](#tests) |
| 10 | [Cập nhật tài liệu và trả lời](#finish) |
| 11 | [Pixel art và căn vị trí NPC](#pixel-art) |
| 12 | [Mọi thiết kế phải bám sát Jujutsu Kaisen](#jjk-design) |
| 12a | [Tìm ảnh mẫu khi chưa có](#reference-search) |
| 13 | [Chất lượng nhân vật, hoạt ảnh và hiệu ứng theo mẫu Yuji](#yuji-art) |
| 14 | [Đi bộ qua cổng và giới hạn dịch chuyển](#travel) |
| 15 | [Quy trình vẽ nhân vật có chuyển động](#figure-art) |
| 16 | [Vẽ bản đồ không viền, màu dịu](#map-art) |

<a id="ask"></a>
## 01 · Xác nhận yêu cầu mơ hồ

- Nếu câu hỏi hoặc yêu cầu có nhiều cách hiểu, **hỏi lại và chờ người dùng chọn** trước khi trả lời theo một cách hiểu hoặc sửa phần liên quan.
- Hỏi một câu ngắn, đưa 2–3 lựa chọn cụ thể và đánh dấu phương án đề xuất. Khi thiếu dữ liệu để đưa lựa chọn, hỏi thẳng thông tin còn thiếu.
- Ví dụ “Bạn muốn tối ưu A. FPS khi chiến đấu, B. thời gian tải bản đồ hay C. cấu trúc mã?”
- Khi yêu cầu đã rõ, thực hiện ngay. Không hỏi lại điều người dùng đã chốt.

<a id="architecture"></a>
## 02 · Chọn đúng nơi sửa

Tra [thư mục theo khu và nhân vật](docs/architecture.md#folders), [kiến trúc](docs/architecture.md) và đọc mã gọi hàm trước khi sửa. Với nội dung game, tra [storyboard](docs/storyboard/JJK-Storyboard.json) theo [AGENTS.md](AGENTS.md).

| Trách nhiệm | Điểm bắt đầu |
|---|---|
| Khởi động, đăng nhập, chọn lớp, đặt tên và đường dẫn lưu theo tài khoản | `world/ui/entrance/entrance.tscn`, `world/ui/entrance/entrance.gd`, `world/ui/entrance/class_preview.gd`, `world/ui/character_preview.gd`, `world/accounts/local_accounts.gd`, `characters/character_classes.gd`, `characters/megumi/combat.tres` |
| Điều phối scene, input, chuyển khu | `world/campus.gd` |
| Bản thử Nobara vừa chạy vừa ném | `world/combat/class_arts.gd`, `characters/nobara/arts.gd`, `characters/nobara/motion.gd`, `characters/nobara/nails.gd`, `characters/nobara/kite_preview.gd` |
| Hiệu ứng bốn kỹ năng Nobara | `characters/nobara/fx.gd`, `characters/nobara/brush.gd`, `tools/preview_nobara_fx.gd` |
| Màn chuyển cảnh khi qua cổng | `world/zones/zone_transition.gd` |
| Âm thanh, màn hình, tùy chọn Auto và bảng điều chỉnh | `world/settings/game_settings.gd`, `world/ui/settings_panel.gd`, `world/combat/campus_auto_combat.gd`, `world/equipment/ground_loot.gd` |
| Nền, ánh sáng, cổng, đích, mốc bản đồ, giới hạn đi lại | `world/zones/*/zone.tres`, `world/zones/{zone,gate,catalog}.gd`, `world/zones/campus_grade.gdshader` |
| Chuyển động boss theo lớp, khớp và bước chân | `characters/enemies/story/layers/` (cắt tranh trong `source/`), `characters/figure/pieces.gd`, `tools/check_regions.gd` |
| Boss cốt truyện, đấu tập và lịch hồi Sukuna | `characters/enemies/story/duel_boss.gd`, `world/story/story_director.gd`, `world/story/sukuna_hunt.gd` |
| Lãnh địa và pha đặc biệt của boss | `characters/enemies/story/boss_domain.gd`, `characters/enemies/story/boss_fx.gd`, `tools/check_boss_domain.gd` |
| Lãnh địa người chơi và giải đấu sức mạnh | `world/progression/player_domain.gd`, `world/dungeons/tournament_*.tres`, `world/ui/dungeon_panel.gd`, `characters/megumi/forest_farm.gd`, `characters/megumi/domain_fx.gd`, `tools/check_player_domain.gd` |
| Vệt sáng và lóe va chạm dùng chung cho Panda và boss | `characters/figure/energy_stroke.gd`, `characters/panda/impact.gd`, `characters/enemies/story/boss_fx.gd` |
| Sinh quái, hồi sinh quái, dữ liệu quái cần | `world/encounters/campus_encounters.gd`, `world/encounters/enemy_field.gd` |
| Dịch vụ từng vùng và chỉ đường | `characters/npcs/zone_npc.gd`, `characters/npcs/haven_staff.gd`, `world/story/region_guide.gd`, `world/ui/station_panel.gd`, `world/campus.gd` |
| Phó bản cá nhân, quái hồi sinh, lượt mỗi ngày và đổi điểm tại Ijichi | `world/dungeons/dungeon.gd`, `world/dungeons/dungeons.gd`, `world/zones/*/dungeon.tres`, `world/dungeons/dungeon_log.gd`, `world/dungeons/point_shop.gd`, `world/ui/dungeon_panel.gd`, `tools/check_dungeons.gd`, `tools/check_dungeon_panel.gd` |
| Nhịp bước, chuyển tư thế và hiệu ứng đòn đánh của quái | `characters/enemies/enemy_motion.gd`, `characters/enemies/enemy_fx.gd` |
| Va chạm mặt đất, trượt và vòng qua vật cản | `world/movement/ground_collision.gd`, `world/movement/campus_movement.gd`, `world/zones/zone.gd` |
| Nhân vật, di chuyển, sát thương, Auto | `characters/yuji/yuji.gd`, `world/movement/campus_movement.gd`, `world/combat/campus_combat.gd`, `world/combat/campus_auto_combat.gd` |
| Sát thương lan, hiệu ứng và giới hạn theo chiêu | `world/combat/campus_combat.gd`, `characters/figure/splash_fx.gd`, `tools/check_area_skills.gd` |
| Hình, tư thế và chuyển động của Yuji khi nghỉ, chạy, đánh và trúng đòn | `characters/yuji/figure.gd`, `skins.gd`, `moves.gd`, `run_pose.gd`, `reaction_pose.gd`, `parts.tres` trong cùng thư mục |
| Phần dựng hình dùng chung cho mọi nhân vật, cắt tranh và đo tỉ lệ | `characters/figure/`, `tools/figure/` theo [mục 15](#figure-art), [thử dáng chạy](tools/figure/preview_run.gd) |
| Hiệu ứng bốn kỹ năng Yuji | `characters/yuji/painted_skills.gd`, `characters/yuji/skill_fx.gd`, `characters/yuji/skill_bursts.png`, `characters/yuji/energy_rim.gdshader` |
| HUD, bản đồ, bảng nhiệm vụ | `world/ui/campus_hud.gd`, `world/map/campus_map.gd`, `world/map/trail.gd`, `world/ui/campus_quest_panel.gd`, `world/ui/campus_shortcuts.gd`, `world/ui/hud_look.gd` |
| Tám ô chiêu, Hoạt động và Cẩm nang | `world/settings/campus_bindings.gd`, `world/ui/campus_binding_panel.gd`, `world/ui/class_icons.gd`, `world/ui/activity_panel.gd`, `world/ui/handbook_panel.gd`, `world/ui/handbook_catalog.gd`, `tools/check_skill_bar.gd` |
| Nút nhanh, học kỹ năng và cường hóa | `world/ui/campus_shortcuts.gd`, `world/ui/campus_lesson_panel.gd`, `world/progression/campus_lessons.gd`, `world/ui/inventory/campus_forge.gd`, `world/ui/inventory/forge_preview.gd`, `world/equipment/enhancement_rules.gd` |
| Bộ trang bị bán theo lớp và khoảng cấp | `world/equipment/shop_sets.gd`, `world/equipment/hunt_equipment.gd`, `tools/check_shop_trade.gd` |
| Cửa hàng, mua theo số lượng và trang bị ngay | `world/ui/inventory/campus_shop.gd`, `world/ui/inventory/shop_catalog.gd`, `world/equipment/hunt_economy.gd`, `world/ui/inventory/campus_bag.gd`, `tools/check_shop_trade.gd` |
| Sân thử Megumi độc lập | `characters/megumi/practice.tscn`, `characters/megumi/practice.gd`, `characters/megumi/mahoraga.gd`, `characters/megumi/mahoraga.tres` |
| Chọn mục tiêu, nhịp cắn và màu lông của Song Khuyển | `characters/megumi/hound.gd`, `characters/megumi/white_hound.gdshader` |
| Dáng đứng, chạy, cận chiến và kết ấn của Megumi | `characters/megumi/motion.gd`, `characters/megumi/moves.gd`, `characters/megumi/parts.tres`, `characters/megumi/source/` |
| S05 · Điều tra và cống ngầm | `world/story/s05/progress.gd`, `world/zones/theatre/s05.tres`, `world/zones/sewer/sewer.gd`, `world/zones/sewer/s05_encounter.tres`, `tools/check_s05.gd` |
| S06–S19 · Nhiệm vụ, đợt quái và diễn biến | `world/zones/*/`, `world/story/main_story.gd`, `world/story/story_director.gd`, `tools/check_regions.gd` |
| Bảy vùng · Nền, vật chứng, bản đồ và kiểm thử đến cấp 80 | `world/zones/*/background.png`, `world/regions/`, `characters/enemies/skins/`, `world/map/region_art.gd`, `world/map/region_atlas.gd`, `world/map/atlas_panel.gd`, `tools/verify_region_ui.gd` |
| Eishu · Dãy giam cũ (khu 6, luyện cấp 15–30) | `world/zones/detention_wing/zone.tres`, `world/zones/detention_wing/encounter.tres`, `world/map/campus_map.gd`, `tools/check_detention.gd` |
| Megumi trong các khu, chọn nhóm quái, dùng chiêu và né đòn | `characters/megumi/forest_farm.gd`, `world/campus.gd`, `world/ui/campus_hud.gd` |
| Hào quang chiêu 4 và bảng màu theo nhân vật | `characters/figure/energy_aura.gd`, `characters/figure/energy_aura.gdshader` |
| Vệt bóng, tia điện và va chạm của thức thần | `characters/megumi/shadow_fx.gd` |
| Máu, trạng thái thu bóng và tư thế chờ của thức thần | `characters/megumi/summon_life.gd` |
| Chuyển động Ngọc Khuyển và hiệu ứng gom, trói của Cóc | `characters/megumi/summon_motion.gd`, `characters/megumi/dog_toad.tres` |
| Đường bay của Nue và quỹ đạo tia sét | `characters/megumi/nue_flight.gd`, `characters/megumi/nue.png` |
| Hành trang, thông tin khi rê chuột, chỉ số và cấp mặc | `world/ui/inventory/campus_bag.gd`, `world/ui/inventory/campus_item_tooltip.gd`, `world/equipment/hunt_equipment.gd`, `world/ui/hud_art.gd` |
| Dòng phụ, khóa dòng, tẩy dòng và phân giải tự động | `world/equipment/equipment_affixes.tres`, `world/equipment/hunt_equipment.gd`, `world/equipment/hunt_economy.gd`, `world/ui/inventory/campus_forge.gd`, `world/equipment/ground_loot.gd` |
| Đục lỗ, ghép, khảm, tháo ngọc và giới hạn theo loại | `world/equipment/gem_rules.tres`, `world/equipment/hunt_equipment.gd`, `world/equipment/hunt_economy.gd`, `world/ui/inventory/campus_gem_panel.gd` |
| Cốt truyện, tiến độ, giao dịch, lưu game | `world/story/main_story.gd`, `world/story/story_director.gd`, `world/progression/hunt_progress.gd`, `world/equipment/hunt_economy.gd`, `world/accounts/hunt_save.gd` |
| Thang EXP, phân bổ EXP và hiển thị số rút gọn | `world/progression/growth.tres`, `world/progression/growth_rules.gd`, `world/progression/hunt_progress.gd`, `world/progression/exp_format.gd` |
| Chỉ số class, phát triển tiềm năng và hệ số kháng của quái | `world/progression/build_rules.tres`, `world/progression/build_rules.gd`, `world/progression/hunt_progress.gd`, `world/combat/campus_combat.gd` |
| Trang bị và tiềm năng khi kiểm thử Auto | `tools/combat_loadout.gd`, `tools/check_classes.gd`, `tools/check_regions.gd`, `tools/check_dungeons.gd` |

- Tạo `world/zones/<khu>/zone.tres` cùng `background.png` và `encounter.tres` nếu khu có quái. Đặt màu nền tại `background_tint`. Thêm khu vào cuối `load_zones()`. Giữ mã khu cũ. Dùng cấu hình của khu làm nguồn chung cho gameplay và HUD. Áp dụng [quy tắc di chuyển](#travel) khi nối khu, làm bản đồ hoặc thêm chức năng NPC.
- Mỗi nhân vật có một thư mục `characters/<tên>/`. Đặt tranh gốc và lệnh cắt tại `source/` có `.gdignore`. Đặt tài nguyên game bên ngoài `source/`. Dùng `characters/figure/` cho mã dựng hình chung và `tools/figure/` cho công cụ chung.
- Chuyển tệp cùng `.uid` hoặc `.import`, cập nhật nơi nạp tĩnh và động. Giữ nguyên ID khu, lớp và thứ tự lưu. Chạy `tools/check_structure.gd` để kiểm tra quy ước.
- Đặt dữ liệu cân bằng trong tài nguyên hiện có. Giữ trạng thái từng lượt chơi ngoài tài nguyên dùng chung.
- HUD hiển thị và phát yêu cầu. Module nghiệp vụ quyết định điều kiện, chi phí và phần thưởng.
- Vẽ khung, thanh, nút và icon nét của HUD bằng `hud_look.gd` để cùng bảng màu và không vỡ khi đổi độ phân giải. Icon mới thêm một ô vào `world/ui/art/glyphs.svg` và một tên vào `Glyph`.
- Chữ trên HUD dùng `CampusHUD.text()`. Tên và nhãn trong thế giới dùng `world_text()` hoặc `Target.draw_name()`. Các hàm này căn chữ theo pixel màn hình hoặc mức phóng của camera để chữ sắc nét. Font chung là `CampusHUD.FONT`, có đủ dấu tiếng Việt.

<a id="types"></a>
## 03 · Giảm phụ thuộc và kiểu động

- Khai báo kiểu tham số, giá trị trả về và phần tử của mảng, từ điển khi biết kiểu. Dùng `:=` khi Godot suy luận được kiểu cụ thể.
- Ưu tiên truyền đúng dữ liệu hàm cần. Quái dùng `EnemyField`. Chỉ truyền cả `CampusGame` hoặc `CampusHUD` khi thực sự cần.
- Scene gốc nối các thành phần. Tránh để module con dò cây bằng `get_parent()` hoặc phụ thuộc đường dẫn node của module khác.
- Gọi hàm trực tiếp cho thao tác đơn giản. Dùng signal cho sự kiện như `walk_requested` khi nơi phát không cần biết nơi xử lý.
- Với dữ liệu save hoặc JSON chưa rõ kiểu, kiểm tra kiểu và miền giá trị trước khi sử dụng.

<a id="reuse"></a>
## 04 · Viết gọn và tái sử dụng

- Nếu 1–2 dòng rõ nghĩa là đủ, viết đúng 1–2 dòng. Không thêm lớp, hàm bọc, cờ hoặc cấu hình dự phòng cho nhu cầu giả định.
- Mỗi hàm làm một việc. Trả về sớm khi điều kiện không hợp lệ. Tránh lồng nhiều nhánh hoặc nén nhiều lệnh trên một dòng.
- Tìm hàm có sẵn trước khi viết. **Từ hàm thứ ba có cùng logic, bắt buộc gom phần chung vào một hàm** và chuyển mọi nơi liên quan sang dùng hàm đó.
- Đặt hàm chung tại module sở hữu quy tắc. Chỉ truyền phần khác nhau. Giữ riêng các nghiệp vụ có quy tắc khác nhau dù cú pháp giống nhau.

<a id="names"></a>
## 05 · Đặt tên thống nhất

Viết định danh bằng tiếng Anh. Dùng cùng một tên cho cùng khái niệm trong phạm vi sửa. Giữ nguyên khóa save, ID tài nguyên và API đang được dùng.

| Loại | Quy tắc | Ví dụ |
|---|---|---|
| File, hàm, biến, tham số | `snake_case`, hàm bắt đầu bằng động từ | `load_zones`, `map_index` |
| Thành phần nội bộ | Tiền tố `_` | `_active_targets` |
| Lớp, kiểu, enum | `PascalCase` | `CampusGame`, `Phase` |
| Hằng, giá trị enum | `UPPER_SNAKE_CASE` | `MAP_SIZE`, `TRAINING_POST` |
| Boolean | `is_`, `has_`, `can_`, `should_` | `can_attack` |
| Danh sách, số lượng, đơn vị | Số nhiều, `_count`, ghi rõ đơn vị nếu dễ nhầm | `targets`, `target_count`, `respawn_seconds` |
| Signal | Sự kiện đã xảy ra | `enemy_defeated`, `walk_requested` |

Tránh tên mơ hồ như `data`, `tmp`, `g` trong mã mới. Giữ các viết tắt quen thuộc như `hp`, `id`, `dt`.

<a id="performance"></a>
## 06 · Tối ưu hiệu năng

- Trong `_process`, `_physics_process` và `_draw`, tránh tải tài nguyên, tạo mảng tạm, dò node hoặc quét toàn bộ mục tiêu lặp lại khi dữ liệu chưa đổi.
- Tính một lần và dùng lại trong cùng lượt cập nhật. Chỉ lưu kết quả lâu hơn khi biết rõ lúc nào phải cập nhật lại.
- Khi tối ưu tốc độ, đo trước và sau trên cùng tình huống. Chỉ báo mức cải thiện đã đo được.

<a id="evidence"></a>
## 07 · Kiểm chứng và comment

- Đọc mã thực thi, nơi gọi, tài nguyên và test. Comment có thể lỗi thời. Xác minh hành vi trước khi dựa vào nhận xét cũ.
- Ưu tiên tên rõ nghĩa. Chỉ comment ngắn về lý do khó suy ra, ràng buộc tương thích hoặc ngoại lệ. Xóa comment sai trong phần đang sửa.

<a id="lint"></a>
## 08 · Chặn lỗi lặp bằng lint

- Khi cùng lỗi AI xuất hiện lần thứ hai, tìm nguyên nhân và thêm quy tắc lint nếu có thể phát hiện tĩnh đáng tin cậy.
- Tìm bộ lint hiện có trước. Nếu chưa có, đặt kiểm tra nhỏ trong `tools/`, ghi lệnh chạy vào [mục 09](#tests) và nối vào quy trình tự động. Không dựng cả framework cho một lỗi.
- Mỗi quy tắc cần một mẫu sai bị chặn và một mẫu đúng được phép. Báo đường dẫn, dòng, cách sửa và trả mã thoát khác 0 khi vi phạm.
- Lỗi phụ thuộc trạng thái lúc chạy cần test hồi quy. Không dùng dò chuỗi dễ báo nhầm để thay test hành vi.

<a id="tests"></a>
## 09 · Kiểm thử tự động

1. Xem `git status --short` trước khi sửa. Giữ nguyên thay đổi ngoài phạm vi.
2. Khi sửa lỗi, tái hiện bằng test. Khi đổi hành vi, thêm ca bình thường và ca biên vào [check_campus.gd](check_campus.gd), gọi từ `run()`. Dùng save riêng của test.
3. Chạy lint hiện có nếu có. Sau khi sửa mã hoặc tài nguyên, chạy khối PowerShell sau từ gốc dự án.

```powershell
$godot = '..\Tools\Godot-4.5.1\Godot_v4.5.1-stable_win64_console.exe'
if (-not (Test-Path -LiteralPath $godot)) { $godot = (Get-Command godot -ErrorAction Stop).Source }
function Invoke-CampusCheck([string[]] $Options) {
    $log = & $godot --headless --audio-driver Dummy @Options 2>&1 | ForEach-Object { "$_" }
    $exitCode = $LASTEXITCODE
    $log
    if ($exitCode -ne 0 -or $log -match 'ERROR:|Assertion failed') { throw 'Godot check failed' }
}
Invoke-CampusCheck -Options @('--import')
Invoke-CampusCheck -Options @('--script', 'res://tools/check_structure.gd')
Invoke-CampusCheck -Options @('--script', 'res://check_campus.gd')
Invoke-CampusCheck -Options @('--script', 'res://tools/check_travel.gd')
Invoke-CampusCheck -Options @('--script', 'res://tools/check_builds.gd')
Invoke-CampusCheck -Options @('--script', 'res://tools/check_basic_attack.gd')
Invoke-CampusCheck -Options @('--script', 'res://tools/check_basic_attack_panel.gd')
Invoke-CampusCheck -Options @('--script', 'res://tools/check_gear_progression.gd')
Invoke-CampusCheck -Options @('--script', 'res://tools/check_wardrobe.gd')
Invoke-CampusCheck -Options @('--script', 'res://tools/check_wardrobe_panel.gd')
Invoke-CampusCheck -Options @('--script', 'res://tools/check_chests.gd')
Invoke-CampusCheck -Options @('--script', 'res://tools/check_chest_panel.gd')
Invoke-CampusCheck -Options @('--script', 'res://tools/check_entrance.gd')
Invoke-CampusCheck -Options @('--script', 'res://tools/check_detention.gd')
Invoke-CampusCheck -Options @('--script', 'res://tools/check_safe_zone.gd')
Invoke-CampusCheck -Options @('--script', 'res://tools/check_s05.gd')
Invoke-CampusCheck -Options @('--script', 'res://tools/check_regions.gd')
Invoke-CampusCheck -Options @('--script', 'res://tools/check_boss_domain.gd', '--', '--only=rules')
Invoke-CampusCheck -Options @('--script', 'res://tools/check_boss_domain.gd', '--', '--only=bosses')
Invoke-CampusCheck -Options @('--script', 'res://tools/check_player_domain.gd', '--', '--only=rules')
Invoke-CampusCheck -Options @('--script', 'res://tools/check_player_domain.gd', '--', '--only=classes')
Invoke-CampusCheck -Options @('--script', 'res://tools/check_yuji_domain.gd')
Invoke-CampusCheck -Options @('--script', 'res://tools/check_nobara_domain_fx.gd')
Invoke-CampusCheck -Options @('--script', 'res://tools/check_panda_domain_fx.gd')
Invoke-CampusCheck -Options @('--script', 'res://tools/check_dungeons.gd')
Invoke-CampusCheck -Options @('--script', 'res://tools/check_dungeon_panel.gd')
Invoke-CampusCheck -Options @('--script', 'res://tools/check_skill_bar.gd')
Invoke-CampusCheck -Options @('--script', 'res://tools/verify_region_ui.gd')
Invoke-CampusCheck -Options @('--script', 'res://tools/check_shop_trade.gd')
Invoke-CampusCheck -Options @('--script', 'res://tools/check_classes.gd')
Invoke-CampusCheck -Options @('--script', 'res://tools/check_area_skills.gd')
Invoke-CampusCheck -Options @('--script', 'res://tools/check_kiting.gd')
Invoke-CampusCheck -Options @('--script', 'res://tools/check_panda_fx.gd')
git diff --check
if ($LASTEXITCODE -ne 0) { throw 'Git diff check failed' }
```

4. Kiểm tra thư mục bằng `tools/check_structure.gd`. Ví dụ, `world/zones/forest/background.png` thuộc Rừng trúc. Tệp `world/background.png` đặt sai chỗ sẽ làm bài kiểm tra báo đường dẫn và thoát với mã 1.
5. Xem cảnh báo, xác nhận test chạy đến cuối. Không kết luận chỉ dựa vào số dòng `OK`. Sửa lỗi rồi chạy lại. Không tắt assert để qua test.

Dùng `check_boss_domain.gd -- --only=auto-bosses` để đo cân bằng Auto ở cấp theo chương. Mặc định Auto mặc đồ cửa hàng. Thêm `--bare` để đối chứng khi không mặc đồ và không cộng điểm. So sánh cả hai lượt bật và tắt pha, kể cả khi vượt giới hạn thời gian ở lượt đối chứng.

Các trận Auto theo chương và phó bản dùng [bộ đồ cửa hàng](tools/combat_loadout.gd) đúng cấp. Thêm `--bare` sau dấu `--` để đối chiếu khi không mặc đồ, ví dụ `godot --headless --script res://tools/check_dungeons.gd -- --only=brawler --bare`. Giữ nguyên giới hạn thời gian khi so sánh. Ca qua Rừng trúc vẫn dùng nhân vật mới.

Dùng `--headless --script res://tools/preview_nobara_fx.gd -- --checks-only` để kiểm tra vệt đinh, sát thương lan, đổi khu và số đinh khi bật hoặc tắt hiệu ứng. Khi thay hiệu ứng Nobara, chạy thêm bằng Godot có hình. Lệnh sau ghi 768 khung JPEG ở 60 bước mỗi giây, kiểm tra số mục tiêu trúng từng chiêu ở cả hai hướng. Phát 384 khung đầu ở tốc độ thật và 384 khung sau ở nửa tốc độ.

```powershell
& $godot --path . --windowed --resolution 1280x720 --script res://tools/preview_nobara_fx.gd --audio-driver Dummy --disable-vsync --quit-after 880 -- "$env:TEMP/nobara-fx"
```

6. Khi sửa chế độ màn hình hoặc kích thước cửa sổ, chạy [check_window.gd](tools/check_window.gd) trên desktop Windows với cửa sổ thật. Dùng Godot đã xác định ở bước 3 và bỏ `--headless`.

```powershell
& $godot --fullscreen --script res://tools/check_window.gd
if ($LASTEXITCODE -ne 0) { throw 'Godot window check failed' }
```

7. Sau khi thêm tính năng game và kiểm thử đạt, Codex tự mở game cho người dùng xem theo [AGENTS.md](AGENTS.md). Với thay đổi chỉ ở tài liệu, kiểm tra mục lục, liên kết và lệnh vừa viết.

<a id="finish"></a>
## 10 · Cập nhật tài liệu và trả lời

- **Mọi mục mới phải có mã, anchor duy nhất và liên kết trong [mục lục](#toc) ngay trong cùng lần sửa.** Đổi tên hoặc xóa mục thì cập nhật liên kết tương ứng. Giữ anchor cũ nếu còn nơi tham chiếu.
- Khi thêm module, cập nhật [mục 02](#architecture) và [tài liệu kiến trúc](docs/architecture.md). Khi thêm lint hoặc test runner, cập nhật [mục 09](#tests).
- Trả lời tiếng Việt bằng 1–3 gạch đầu dòng ngắn. Nêu kết quả, kiểm thử và điều còn vướng nếu có. Chỉ giải thích dài khi người dùng yêu cầu.

<a id="pixel-art"></a>
## 11 · Pixel art và căn vị trí NPC

- Áp dụng [quy chuẩn Jujutsu Kaisen](#jjk-design) trước khi phác thảo.
- Tra [storyboard](docs/storyboard/JJK-Storyboard.json) và ảnh mẫu. Phác thảo đúng tóc, mặt, trang phục, phụ kiện, dáng đứng và hướng nhìn. So trực tiếp với Gojo, Maki và Yuji ở kích thước chơi.
- Dùng cho nhân vật, NPC, quái và vật phẩm. Nền bản đồ theo [mục 16](#map-art), không có viền.
- Dùng PNG nền trong, viền tối liền nét, cụm pixel rõ, 3–5 sắc độ mỗi chất liệu và cùng hướng sáng. Giữ độ dày nét, tỉ lệ đầu và thân nhất quán. Không dựng nhân vật bằng ô vuông trong mã, chữ ASCII hay hình khối tạm.
- NPC dùng nét liền như nhân vật điều khiển được. Dùng [atlas sân trường](characters/npcs/campus_npcs.tres) và [atlas nhân viên](characters/npcs/staff.tres), khung không chồng nhau, lọc tuyến tính có mipmap, tỉ lệ đồng nhất. Chiều cao phần hiện hình của người trưởng thành chênh dưới 10% so với Yuji. Không kéo dãn riêng từng trục.
- Đặt neo ở giữa hai đế giày, sai số dọc dưới 4 đơn vị thế giới. Dùng `ZoneNpc.bind()` để đặt hình và bóng. NPC sân trường dùng `NPC_ROW_Y` và `NPC_POSITIONS`. Tên, vùng bấm, bản đồ và đích đi lấy từ cùng tọa độ. Không vẽ sẵn bóng hay tên vào ảnh.
- Thêm NPC vào `check_npc_art()` và kiểm tra bấm từ xa. Xem lại hai hướng quay, đường chân, tên và bóng ở tỉ lệ chơi trước khi bàn giao. Xem [kiểm thử](#tests).

<a id="jjk-design"></a>
## 12 · Mọi thiết kế phải bám sát Jujutsu Kaisen

- **Bắt buộc từ bản phác thảo đến bản đưa vào game**, kể cả khi vẽ lại. Áp dụng cho nhân vật, NPC, quái, boss, bản đồ, vật phẩm, trang bị, kỹ năng, hoạt ảnh, hiệu ứng, màn chuyển cảnh, giao diện, icon và họa tiết.
- Trước khi vẽ, xác định đối tượng và giai đoạn cốt truyện. Đối chiếu ảnh người dùng cung cấp, [storyboard](docs/storyboard/JJK-Storyboard.json), [mẫu hình ảnh](docs/storyboard/JJK-Storyboard.html) và tài nguyên đã duyệt của dự án. Thiếu ảnh thì [tự tìm trên Google](#reference-search). Chỉ [hỏi người dùng](#ask) khi đã tìm mà vẫn không xác định được tạo hình, hoặc các mẫu mâu thuẫn nhau.
- Giữ đúng tạo hình, trang phục, màu sắc, ký hiệu, chú cụ và đặc trưng thuật thức. Chỉ giản lược chi tiết để hình rõ ở kích thước chơi. Không tự đổi nhân vật, thêm phụ kiện sai bối cảnh, dùng nhân vật vô danh hoặc mang hình ảnh từ game khác vào thay thế.
- Với nút chức năng và khung giao diện, dùng bảng màu, nét vẽ và họa tiết đã duyệt. Ảnh game khác chỉ dùng để tham khảo bố cục và thao tác. Ví dụ, icon Tổ đội dùng mẫu Yuji và Gojo đã duyệt.
- Trước khi bàn giao, so trực tiếp với mẫu ở kích thước hiển thị thực tế, kể cả trạng thái thu gọn. Sửa mọi chi tiết sai trước khi tích hợp. Với sprite, kiểm tra thêm [quy chuẩn pixel art](#pixel-art). Nhân vật, hoạt ảnh và hiệu ứng phải đạt [chuẩn chất lượng Yuji](#yuji-art).

<a id="reference-search"></a>
### 12a · Tìm ảnh mẫu khi chưa có

- Ảnh người dùng gửi luôn được ưu tiên. Chưa có ảnh thì tự tìm trên Google, không dừng việc để chờ.
- Tìm bằng tên nhân vật hoặc địa danh kèm "Jujutsu Kaisen", thử cả tiếng Anh và tiếng Nhật. Không đưa tên, email người dùng hoặc thông tin dự án vào câu tìm kiếm.
- Chọn ảnh từ anime, manga hoặc trang chính thức, đúng giai đoạn cốt truyện. Đối chiếu ít nhất hai ảnh để chắc về tóc, trang phục, màu sắc và vũ khí. Không lấy fan art, cosplay hoặc ảnh AI làm mẫu. Với địa danh có thật, dùng thêm ảnh chụp thực tế.
- Lưu ảnh vào `.codex-attachments/mau-<tên>/` kèm `GHI-CHU.md` ghi đường dẫn nguồn. Thư mục này không đưa vào git.
- Ảnh tìm được chỉ để đối chiếu. Tự vẽ lại theo nét của dự án, không cắt ghép ảnh đó vào game. Khi bàn giao, cho người dùng xem hình đã vẽ cạnh ảnh mẫu để góp ý.

<a id="yuji-art"></a>
## 13 · Chất lượng nhân vật, hoạt ảnh và hiệu ứng theo mẫu Yuji

**Lấy Yuji trong game làm mức chất lượng tối thiểu** khi vẽ mới hoặc vẽ lại nhân vật, NPC, quái, boss, thức thần và kỹ năng. Giữ tạo hình, màu sắc và cách chuyển động riêng của từng đối tượng theo [mục 12](#jjk-design). Không bàn giao hình tạm, tư thế vẽ sơ sài hoặc hiệu ứng còn thiếu chuyển động.

| Hạng mục | Tiêu chí đạt khi xem trong game |
|---|---|
| Khớp chuyển động | Nhân vật điều khiển được dựng theo [mục 15](#figure-art). Vải hai bên khớp phủ lên nhau và cong mềm ở nếp gập. Kiểm tra lúc gập sâu, đổi chân trụ, dừng giữa bước và ra đòn ngay. |
| Nét vẽ | Đặt nhân vật cạnh Yuji ([dáng thủ](characters/yuji/source/guard.png)) ở đúng kích thước chơi. Viền đậm đều và liền, tương phản mạnh, mảng sáng tối rõ. Trau chuốt hướng mặt, dáng tóc, bàn tay, nếp áo và giày. Không để lộ khớp ghép, viền nền hoặc mảnh ảnh từ ô bên cạnh. |
| Đứng và chạy | Mọi dáng cùng tỉ lệ, kích thước và bộ đồ. Khi thở, hai chân đứng yên. Khi chạy, hai chân luân phiên trụ, đạp đất, bật lên và tiếp đất, tay đưa ngược chân, bàn chân trụ không trượt. Tính nhịp theo [quãng đường di chuyển](characters/yuji/run_pose.gd). |
| Ra đòn | Vẽ rõ lấy đà, chạm mục tiêu và thu đòn. Neo điểm chạm vào tay, chân bằng [`mark()`, `foot()`](characters/yuji/figure.gd), vũ khí hoặc thức thần ở cả hai hướng. Cú lóe va chạm phải trùng nhịp gây sát thương. Khi chuyển từ chạy sang đánh rồi về thủ, giữ nguyên nét vẽ và kích thước nhân vật, tránh trượt chân. |
| Kỹ năng | Mỗi chiêu có hình dáng và nhịp riêng, đọc được lúc tụ lực, phát chiêu, va chạm và tan biến. Đặt vệt dài sau nhân vật, điểm chạm trước mục tiêu khi cần. Không để ánh sáng che mất động tác hoặc dấu hiệu cảnh báo. Xem [các khung hiệu ứng](characters/yuji/skill_bursts.png) và [cách tách lớp](characters/yuji/painted_skills.gd). |
| Hào quang kéo dài | Sau lúc bùng lên, ngọn lửa hoặc dòng chú lực vẫn phải đổi hình, có chuyển động bên trong và nối vòng mượt. Chiêu 4 dùng [tám khung lửa](characters/figure/energy_aura.png) và [shader](characters/figure/energy_aura.gdshader) để tạo các vệt sáng đi lên. Chọn màu theo nhân vật trong [`PALETTES`](characters/figure/energy_aura.gd) và giữ tên, mặt cùng động tác dễ nhìn. **Chỉ co giãn, xoay hoặc đổi độ trong suốt của một ảnh tĩnh là chưa đạt.** |

**Kiểm tra trước khi bàn giao**

- Xem trực tiếp trong Godot ở tỉ lệ chơi, cả tốc độ thật và quay chậm. Với nhân vật điều khiển được, thử chạy ngang, dọc, chéo, đảo hướng, thả phím và chuyển sang đánh. Kiểm tra cả trái lẫn phải ở 30, 60 và 120 FPS.
- Thử kỹ năng trên mục tiêu đứng yên và di chuyển. Với hiệu ứng kéo dài, xem ít nhất hai vòng sau khi kích hoạt và kiểm tra lúc hết hiệu lực. Thử nhiều hiệu ứng cùng lúc để phát hiện che khuất hoặc giật khung hình.
- Chạy [kiểm thử tự động](#tests) và đối chiếu hình ảnh. Ghi kết quả vào bàn giao, kèm ảnh so sánh hoặc clip cho phần chuyển động. Nếu còn lỗi hình hoặc chưa xem được trong game, ghi rõ phần chưa đạt.

<a id="travel"></a>
## 14 · Đi bộ qua cổng và giới hạn dịch chuyển

- **Mọi khu thường đều đi bộ qua cổng**, kể cả khu an toàn, bãi săn và khu cốt truyện. Bản đồ, bảng nhiệm vụ và NPC không được đưa người chơi thẳng tới khu thường. Nitta Akari chỉ giao việc săn và trao thưởng. Ijichi không có chức năng đi nhanh.
- Cao chuyên Tokyo chỉ có một cổng bên phải. Các khu trên tuyến chính nối tiếp theo `menu_row` với tối đa hai cổng trên tuyến, cổng về đứng trước cổng đi tiếp. Riêng Rừng trúc có thêm cổng thứ ba bên phải tới Sân phong ấn. Sân chỉ có cổng về rừng và dùng chung mốc Rừng trúc trên bản đồ thế giới.
- Chọn cạnh theo nền. Khi thêm khu, giữ nguyên mã khu cũ và kiểm tra đường đi cho save cũ. Khu đã mở phải đi tới được kể cả khi người chơi chưa nhận việc phụ trên đường.
- Auto chiến đấu không được kích hoạt cổng. Bấm cổng hoặc chọn đường đi phải dừng Auto. Đi ngang khu cốt truyện đã nhận thưởng không tự bắt đầu trận đấu lại.
- Khi chọn điểm đến hoặc nhận nhiệm vụ đi Roppongi, Trại Eishu hay Đường núi, dùng `CampusGame.walk_to_zone()`. Nhân vật tự đi qua từng cổng, giữ đích cuối sau mỗi lần chuyển khu và hủy lộ trình khi người chơi tự di chuyển. Kiểm tra điều kiện mở từng cổng. Chỉ gọi `transfer()` cho hành trình này khi nhân vật đã chạm cổng.
- **Chỉ cho phép dịch chuyển vào bản đồ riêng của phó bản hoặc hoạt động theo khung giờ** khi người chơi bấm NPC và chọn chức năng tương ứng. Đây là quy tắc cho tính năng sau này. Không thêm lối vào trực tiếp từ bản đồ, phím tắt hay bảng nhiệm vụ.
- Khi gục và chọn về làng, hủy lộ trình và hồi sinh ngay tại trường như hiện tại. Giữ riêng luồng này trong `world/combat/campus_revival.gd`.
- Khi thay đổi đường đi, kiểm tra hai chiều, cổng khóa, hủy giữa đường và hồi sinh. Tham khảo `check_walking_route()` và `check_story()` trong [check_campus.gd](check_campus.gd).

<a id="figure-art"></a>
## 15 · Quy trình vẽ nhân vật có chuyển động

Áp dụng mỗi khi vẽ mới hoặc vẽ lại nhân vật điều khiển được. Làm theo đúng thứ tự dưới đây. Mẫu hoàn chỉnh là Yuji, gồm tranh gốc và lệnh cắt trong [characters/yuji/source/](characters/yuji/source/), hình và chuyển động trong [characters/yuji/](characters/yuji/).

**1. Vẽ mỗi nhóm động tác thành một tranh liền cả người**

- Vẽ sáu tranh gồm chạy, thủ, đấm thẳng tay trước, đấm thẳng tay sau, đòn móc lên và vận lực. Nhân vật có lối đánh khác thì thay bằng các đòn chính của nhân vật đó. Mỗi tranh là khoảnh khắc mạnh nhất của động tác.
- **Không vẽ rời từng bộ phận rồi ghép lại, không yêu cầu tranh dạng bảng nhiều layer.** Cách đó làm nét đứt ở khớp và mỗi mảnh một tỉ lệ.
- Tranh nhìn nghiêng, mặt quay sang phải, nền trơn một màu, thấy đủ từ tóc đến đế giày, cao khoảng 1.300 px. Không vẽ bóng, chữ hay hiệu ứng vào tranh.
- Nét tham khảo Vũ Trụ Đại Chiến, với viền ngoài đậm và đều, nét trong mảnh hơn, khoảng ba sắc độ phẳng cho mỗi chất liệu, tương phản mạnh. Người cao khoảng 3,2 đầu. Chỉ lấy cách đi nét, tạo hình vẫn theo [mục 12](#jjk-design).
- Vẽ đúng tay. Khi quay sang phải, tay ở phía xa là tay trái và nắm đấm thẳng phải thấy ngón cái. Tay ở phía gần là tay phải, chỉ thấy lưng và cạnh ngoài nắm tay.

**2. Chốt dáng gốc rồi giữ một tỉ lệ**

- Dáng đầu tiên được người dùng duyệt là dáng gốc. Với Yuji, đó là dáng chạy. Không vẽ lại hay chỉnh dáng gốc cho khớp dáng khác. Các dáng còn lại chỉnh theo dáng gốc.
- Mọi dáng cùng khuôn mặt, tóc, màu và chi tiết trang phục như cổ tay đỏ, số cúc, mũ áo.
- Dùng `measure.gd` để so bằng số. Đầu, thân và chân lệch dưới 6% so với dáng gốc. Nắm tay và giày lệch dưới 15%. Tay duỗi thẳng được dài hơn tay đang co.

**3. Cắt thành ít mảnh lớn**

- Mỗi tranh cắt tối đa chín mảnh gồm đầu, mũ hoặc cổ áo, thân, hai tay, hai chân và hai giày. Tay và chân là một mảnh dài, không cắt ở khuỷu hay gối.
- Mỗi tranh có một tệp `cut_<tên>.gd` kế thừa [cutter.gd](tools/figure/cutter.gd). Dùng [crop.gd](tools/figure/crop.gd) để xem lưới tọa độ khi khoanh vùng.
- Tô tiếp phần bị mảnh khác che, nhất là vai, hông, cổ và cổ giày. Khi khớp xoay, không được lộ khoảng trống.

**4. Khai báo khớp và chuyển động**

- Ghi tọa độ khớp và hệ số tỉ lệ của từng tranh vào `skins.gd`. Trong mỗi cặp, bên xa đứng trước, bên gần đứng sau.
- Dùng lại [characters/figure/](characters/figure/) để uốn mảnh quanh khớp và đặt chân bằng động học nghịch. Không viết lại phần này cho nhân vật mới.
- Mọi tranh dùng chung một tư thế trong `body.gd`. Chỉ đổi tranh giữa lúc tay chân đang chuyển động nhanh, mỗi lúc chỉ hiện một tranh. Đòn đánh bắt đầu từ đúng tư thế hiện tại và kết thúc đúng dáng thủ.

**5. Đóng gói và đo**

```powershell
# Dùng $godot ở mục 09. Thay yuji và jab bằng tên nhân vật và tên tranh. Chạy cùng lúc tối đa ba lệnh cắt.
& $godot --headless --script res://characters/yuji/source/cut_jab.gd
& $godot --headless --script res://tools/figure/pack.gd -- res://characters/yuji/source/art res://characters/yuji/parts
& $godot --headless --import
& $godot --headless --script res://tools/figure/measure.gd -- yuji
```

Thư mục `art/` là kết quả cắt nên không đưa vào git. Lưu tranh gốc và lệnh cắt.

Để thử ba dáng chạy trước khi duyệt, giữ cả ảnh ghép trong `art/`. Lệnh cuối xuất 32 khung ở `.codex-attachments/class-preview/` và kiểm tra tầm với của chân.

```powershell
foreach ($id in 'megumi', 'nobara', 'panda') {
    $folder = "res://characters/$id/source"
    & $godot --headless --script "$folder/cut_run.gd"
    & $godot --headless --script res://tools/figure/pack.gd -- "$folder/art" "$folder/art/parts"
}
& $godot --windowed --resolution 1080x400 --script res://tools/figure/preview_run.gd
```

**6. Duyệt trước, đưa vào game sau**

- Cho người dùng xem bản thử chuyển động được, dáng gốc trước, các dáng nghỉ và chiến đấu sau. Chỉ đưa vào game khi người dùng duyệt.
- Khi tích hợp, chuyển mọi nơi đang dùng bộ cũ gồm trong trận, chọn lớp, bảng Nhân vật, hồi sinh và hào quang. Xóa bộ cũ trong cùng lần sửa, rồi tìm lại tên tệp cũ để chắc không còn nơi nào gọi.
- Bổ sung kiểm thử tương đương `check_proportions()`, `check_guard()`, `check_run_cycle()`, `check_locomotion()`, `check_skeletal_combo()`, `check_skill_poses()` và `check_reactions()` trong [check_campus.gd](check_campus.gd). Xem lại trong cửa sổ game thật theo [mục 13](#yuji-art).

<a id="map-art"></a>
## 16 · Vẽ bản đồ không viền, màu dịu

**Không vẽ viền quanh vật thể và không dùng màu nền quá rực khiến nhân vật bị chìm.** Hai yêu cầu này áp dụng cho mọi nền khu, kể cả nhà, cây, đá, hàng rào, đèn, cổng và đồ đạc. Bối cảnh vẫn theo [mục 12](#jjk-design).

**Không viền**

- Không vẽ đường viền quanh vật thể, dù là nét đen, nét tối cùng màu hay nét sáng ở mép.
- Tách vật bằng mảng sáng tối và chênh lệch độ đậm nhạt với phần phía sau. Hai mảng màu chạm thẳng vào nhau.
- Khe gạch, vân gỗ, tán lá và vết nứt chỉ đậm hơn màu quanh nó một chút, không thành nét liền.
- Không lấy nét vẽ của Yuji hay ảnh có viền làm mẫu cho nền.

**Màu dịu**

Claude đề xuất các mốc dưới đây để so sánh trên thang 0–1. Người dùng chưa duyệt các con số này. Khi đánh giá, ưu tiên khả năng nhìn rõ nhân vật ở kích thước chơi.

| Vùng | Mốc tham khảo |
|---|---|
| Mặt đất đi được | Độ rực trung bình tối đa 0,35, và 90% số điểm ảnh dưới 0,50. Độ sáng trung vị từ 0,40 đến 0,70, khu ban đêm từ 0,35. |
| Cả ảnh nền | Độ rực trung bình tối đa 0,40, và 90% số điểm ảnh dưới 0,65. |

- Độ rực là S trong HSV (`Color.s`), độ sáng là `Color.get_luminance()`. Theo phép đo của Claude, Yuji có độ rực trung bình 0,43 và độ sáng trung vị 0,24.
- Màu nhấn như hoa, đèn, biển hiệu đặt ở rìa, ngoài lối đi. Ánh đèn hắt xuống mặt đất phải mờ.
- Mặt đất ít hoa văn và ít tương phản. Vật ở xa nhạt hơn vật ở gần. Khu tối diễn tả bằng tông màu và ánh sáng, không hạ cả nền xuống tối ngang bộ đồ Yuji.

**Kiểm tra trước khi đưa vào game**

- Phóng ảnh 200% và soát mép từng vật để chắc không còn viền.
- Đo độ rực và độ sáng theo bảng trên.
- Trong Godot, đặt Yuji và một quái của khu ở chỗ sáng nhất, tối nhất và nhiều màu nhất, xem ở tỉ lệ chơi. Với khu an toàn, dùng NPC trong khu. Xem thêm bản xám. Bóng dáng vẫn phải tách khỏi nền.
- Cho người dùng xem một khu mẫu và chờ duyệt trước khi vẽ các khu còn lại.
