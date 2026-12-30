# Ngoại trang biến hình Gojo và Sukuna

**Bàn giao cho Claude Code · 30/12/2026.** Đã có hai biểu tượng và [bản xem trên máy](../.codex-attachments/mau-ngoai-trang/bien-hinh/xem.html). Phần chỉ số, thưởng EXP, giá và điều kiện mở dưới đây là **đề xuất để thử**. Chưa bán hai bộ, chưa cộng chỉ số hay EXP cho người chơi.

## Phạm vi đã thống nhất

- Dùng `outfit_gojo` và `outfit_sukuna` trong ô `collection_outfit`. Chân dung lấy từ khung đầu của [NPC Gojo](../characters/npcs/campus_npcs.tres) và [Sukuna](../characters/enemies/skins/sukuna.tres) có sẵn. Hình lấy qua `Wardrobe.art_path(id)`. [Nhân vật thử đồ](../world/ui/character_preview.gd) có bộ khớp riêng.
- Mặc đổi ngoại hình nhưng giữ lớp gốc, trang bị, vũ khí, tám ô kỹ năng, Lãnh địa, cấp và tiến độ của nhân vật. Kiểm cả Yuji, Megumi, Nobara và Panda. Ẩn hình chỉ trả về dáng gốc, bộ đang mặc vẫn có hiệu lực. Tháo mới mất chỉ số.
- [Wardrobe](../world/progression/wardrobe.gd) hiện có sáu bộ, chưa có thuộc tính cộng. Giữ mã, quyền sở hữu, điều kiện và giá cũ. Hai bộ mới chỉ xuất hiện khi Claude thêm dữ liệu đã chốt. Dùng Yên hoặc điểm boss như cửa hàng hiện hành. Nên mở trước cấp 80 để còn hưởng EXP.

## Dữ liệu giao diện sẽ đọc

Giữ các trường `name`, `level`, `chapter`, `yen`, `points` của `Wardrobe.entry(id)`. Thêm `tier` kiểu `int` theo [Gear.RARITIES](../world/equipment/hunt_equipment.gd) và `bonuses` dạng `Dictionary[String, float]`. Mỗi khóa là một dòng, dùng mã `Gear.STAT_NAMES` và khóa riêng `exp`. Hệ số `0.10` hiển thị **+10%**. Không chọn `ce` làm dòng phần trăm vì `max_energy` hiện cộng CE theo điểm.

**Đề xuất số dòng** bằng `tier + 1`, đã tính cả EXP nếu có. Đây là danh sách cố định theo mã bộ. Giữ nguyên cách sinh dòng ngẫu nhiên của trang bị.

| Bậc | Độ hiếm | Dòng | Xếp bậc thử |
| --- | --- | ---: | --- |
| 0 | Thường | 1 | Đồ tập Cao chuyên |
| 1 | Không phổ biến | 2 | Đồ thi đấu giao lưu |
| 2 | Hiếm | 3 | Đồ dạo phố |
| 3 | Sử thi | 4 | Đồ hè Okinawa |
| 4 | Huyền thoại | 5 | Áo khoác đêm Shibuya |
| 5 | Thần thoại | 6 | Lễ phục chú thuật sư, Gojo, Sukuna |

**Mẫu để kiểm bố cục và cân bằng.** Hai bộ đều có EXP. Cần chốt lại hệ số, phân bậc sáu bộ cũ, giá và yêu cầu mở trước khi phát hành.

| Bộ | Năm dòng chiến đấu | Dòng EXP |
| --- | --- | --- |
| Gojo | `hp` +8%, `physical_guard` +5%, `curse_guard` +5%, `energy_regen` +6%, `cooldown` +3% | `exp` +10% |
| Sukuna | `physical_attack` +5%, `curse_attack` +5%, `crit` +3%, `crit_damage` +8%, `penetration` +3% | `exp` +10% |

## Việc Claude cần ghép

1. Trong [Wardrobe](../world/progression/wardrobe.gd), chỉ đọc bộ hợp lệ đang sở hữu từ `worn.get(OUTFIT, "")`. Giá trị thiếu bằng 0. Dùng `wear`, `take_off`, `buy` và hoàn tác hiện có khi lưu lỗi. Không cộng từ danh sách đã mua, mục đang xem, `collection.visible_item()` hay bản sao nhân vật thử đồ.
2. Trong [HuntProgress](../world/progression/hunt_progress.gd), tính chỉ số chiến đấu một lần ở `modifier(id)`, trước các giới hạn của `stat(id)`. Sau đổi hoặc tháo thành công, gọi [sync_equipment_stats()](../world/campus.gd) để giới hạn HP, CE theo mức mới. Không hồi đầy khi mặc đi mặc lại.
3. Chỉ thưởng EXP một lần trên **phần vừa nhận** tại `_apply_experience(amount, cents)`. Đề xuất tính `roundi((amount * 100 + cents) * (1.0 + bonus_exp))` theo phần trăm của một điểm EXP. Sau đó cộng số dư cũ `exp_cents` và xử lý lên cấp như hiện nay. Không nhân lại số dư, EXP đã lưu, EXP yêu cầu, điểm kỹ năng hay tiền. Phát `experience_gained` theo mức thực nhận. Dừng đúng [cấp 80](../world/progression/growth_rules.gd), không tích EXP vượt trần.
4. [HuntSave](../world/accounts/hunt_save.gd) vẫn lưu `owned` và `worn`. Không ghi bản sao chỉ số hay hệ số EXP. Nạp bản lưu thiếu `wardrobe` với bộ trống, mã bị loại bỏ trở về mặc định. Không áp dụng thưởng trong `restore_exp()` hoặc khi đăng nhập. Lỗi ghi phải trả lại bộ cũ, tiền, điểm, EXP và chỉ số liên quan.

## Kiểm tra trước khi báo xong

- Mở rộng [check_wardrobe](../tools/check_wardrobe.gd) và [check_wardrobe_panel](../tools/check_wardrobe_panel.gd). Thử mua, xem trước, mặc Gojo → Sukuna → Gojo, ẩn, hiện, tháo, đổi nhân vật, đăng nhập lại và lưu thất bại. So HP hiện tại, HP tối đa, tốc độ hồi CE và chỉ số chiến đấu với bộ gốc. Đảm bảo đủ dòng không tràn ở 720p và 1080p.
- Ví dụ với EXP +10%, thưởng 100 thành 110, nhận 1,20 từ sát thương thành 1,32. Số dư 0,70 trước đó tăng thành 2,02. Xem thử hoặc tháo thì thưởng 100 vẫn là 100. Còn thiếu 0,50 để đạt cấp 80 chỉ ghi nhận 0,50. Ở cấp tối đa, bảng đồ báo không nhận thêm EXP.
- Thử đủ bốn lớp ở tư thế đứng, chạy, quay hai hướng, thi triển, cưỡi thú và đổi khu. Chạy thêm `check_outfits`, `check_eight_skills`, `check_player_domain`, `check_structure` với Godot `--headless --audio-driver Dummy`. Sau khi có cơ chế, chạy bộ kiểm tra theo [mục 09](../QUY-CHUAN-CODING.md).
