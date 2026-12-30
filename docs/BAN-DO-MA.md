# Bản đồ mã · Chọn đúng nơi sửa

Tìm dòng theo chức năng cần sửa, không cần đọc cả bảng. Quy tắc đặt tệp ở [mục 02](../QUY-CHUAN-CODING.md#architecture).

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
| Phần dựng hình dùng chung cho mọi nhân vật, cắt tranh và đo tỉ lệ | `characters/figure/`, `tools/figure/` theo [mục 15](QUY-CHUAN-VE.md#figure-art), [thử dáng chạy](../tools/figure/preview_run.gd) |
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
