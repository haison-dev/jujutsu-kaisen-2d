# Ngoại trang theo lớp nhân vật

**Lưu trữ trước mốc MVP.** Xem [kế hoạch hiện tại](../KE-HOACH.md) và [bàn giao MVP](../BAN-GIAO.md).

**Kế hoạch · 30/12/2026.** Ngoại trang phải phù hợp với lớp nhân vật. Yuji và Megumi dùng chung hai bộ Gojo và Sukuna. Đã có hai biểu tượng và [bản xem trên máy](../../.codex-attachments/mau-ngoai-trang/bien-hinh/v20/xem.html). Còn phần luật mua, mặc và khôi phục theo lớp. Chỉ số, thưởng EXP, giá và điều kiện mở dưới đây là **đề xuất để thử**. Chưa bán hai bộ, chưa cộng chỉ số hay EXP cho người chơi.

## Phạm vi đã thống nhất

- Dùng `outfit_gojo` và `outfit_sukuna` trong ô `collection_outfit`. Chân dung lấy từ khung đầu của [NPC Gojo](../../characters/npcs/campus_npcs.tres) và [Sukuna](../../characters/enemies/skins/sukuna.tres) có sẵn. Hình lấy qua `Wardrobe.art_path(id)`. [Nhân vật thử đồ](../../world/ui/character_preview.gd) có bộ khớp riêng.
- Mặc đổi ngoại hình nhưng giữ lớp gốc, trang bị, vũ khí, tám ô kỹ năng, Lãnh địa, cấp và tiến độ của nhân vật. Ẩn hình chỉ trả về dáng gốc, bộ phù hợp đang mặc vẫn có hiệu lực. Tháo mới mất chỉ số.
- [Wardrobe](../../world/progression/wardrobe.gd) hiện có sáu bộ, chưa có thuộc tính cộng. Giữ mã, quyền sở hữu, điều kiện và giá cũ. Hai bộ mới chỉ xuất hiện sau khi thêm dữ liệu đã chốt. Dùng Yên hoặc điểm boss như cửa hàng hiện hành. Nên mở trước cấp 80 để còn hưởng EXP.

## Điều kiện theo lớp

Đọc `progress.profile.class_id` theo [mã lớp](../../characters/character_classes.gd). Quyền dùng hai bộ mới áp dụng cả khi xem thử, mặc, hiển thị trên bản đồ và cưỡi thú.

| Lớp | Mã | Gojo và Sukuna | Yêu cầu ngoại trang |
| --- | --- | --- | --- |
| Yuji | `brawler` | Cho phép | Giữ chuyển động và kỹ năng Yuji |
| Megumi | `summoner` | Cho phép | Giữ động tác kết ấn, thức thần và kỹ năng Megumi |
| Nobara | `caster` | Chặn | Bộ riêng giữ khớp tay và búa |

Tên và mẫu của các bộ dành riêng cho Nobara chưa chốt. Sáu bộ cũ tiếp tục dùng như trước. [Sưu tập](../../world/ui/inventory/wardrobe_panel.gd) và phần hình thống nhất dùng [`Form.supports(outfit: String, class_id: StringName)`](../../characters/figure/form.gd). Với hai mã biến hình, lớp trống hoặc lạ cũng bị chặn. Chưa thêm trường lớp vào `Wardrobe.entry(id)`. Khi ghép luật, dùng cùng một điều kiện cho hình, giao diện và cơ chế để tránh lệch danh sách cho phép.

<a id="cach-ve"></a>
## Cách vẽ ngoại trang biến hình

- **Không cắt một tranh đứng rồi bẻ sang dáng chạy và đánh.** Mỗi động tác dùng tranh liền đã có của lớp, theo [mục 15](../QUY-CHUAN-VE.md#figure-art). Tay áo và ống quần giữ nguyên một mảnh, không cắt ở khuỷu hay gối.
- [cut_forms.gd](../../characters/figure/source/cut_forms.gd) tô lại các mảnh đó theo màu vải của tranh gốc. Đầu, cổ áo, vết rách vai và dáng đứng lấy nguyên từ tranh gốc.
- Áo của Yuji hở một khe dưới mũ đỏ. Khi mặc cả hai bộ, Yuji mượn áo kín cổ của Megumi ở động tác tương ứng. Bảng `JACKETS` nằm trong [form.gd](../../characters/figure/form.gd). Riêng cú đấm chéo giữ áo của Yuji, với lớp bóng `shade` dưới mũ.
- Ở thế thủ và cú đá của Yuji, mỗi tay chân lấy bản vẽ có độ gập gần nhất trong các bộ tranh của Yuji (`_redraw`), để nếp áo không bị xé. Khớp và độ dài giữ nguyên. Không lấy ống quần dáng chạy vì tất nằm ở giày.
- **Gojo khi chạy** là một hình riêng theo vóc dáng đứng. Bốn tranh nguồn `gojo_run_a.png` đến `gojo_run_d.png` là bốn nhịp của nửa vòng chạy. [cut_gojo_run.gd](../../characters/figure/source/cut_gojo_run.gd) tách từng chân, tay, thân và đầu, lấp phần đùi bị che bằng vải của tranh có cùng góc đùi, rồi nhuộm theo màu dáng đứng. Mỗi chân lần lượt hiện bảy tranh trong một vòng nên khớp gập rất ít. Bảng khớp, mốc đổi tranh và cách vung tay nằm ở [gojo_run.gd](../../characters/figure/gojo_run.gd), phần hiển thị ở [gojo_runner.gd](../../characters/figure/gojo_runner.gd). Quỹ đạo bàn chân ở [gojo_stride.gd](../../characters/figure/gojo_stride.gd), cùng tốc độ và chu kỳ với lớp. Đầu chạy và đầu đứng cùng cỡ.
- **Sukuna khi chạy** đứng thẳng lưng hơn lớp: `posture` trong [form.gd](../../characters/figure/form.gd) bớt độ nghiêng thân (`UPRIGHT`) và nâng cổ (`NECK_UP`). Hông và bước chân giữ nguyên.
- Đầu khi đứng và khi cử động lệch dưới 6%. Dáng đứng Gojo được kéo dài chân và thân bằng `taller` trong `cut_forms.gd`, cao 106–109% dáng của lớp. Sukuna cao 94–96%.
- Vẽ lại một bộ bằng cách chạy lệnh dưới lần lượt với `own`, `yuji`, `megumi`, `stand`, rồi `jacket`. Dáng chạy Gojo dựng riêng bằng `cut_gojo_run.gd`. Sau đó chạy `--import` và `check_forms.gd`.

```powershell
& $godot --headless --audio-driver Dummy --script res://characters/figure/source/cut_forms.gd -- gojo own
```

## Dữ liệu giao diện sẽ đọc

Giữ các trường `name`, `level`, `chapter`, `yen`, `points` của `Wardrobe.entry(id)`. Thêm `tier` kiểu `int` theo [Gear.RARITIES](../../world/equipment/hunt_equipment.gd) và `bonuses` dạng `Dictionary[String, float]`. Mỗi khóa là một dòng, dùng mã `Gear.STAT_NAMES` và khóa riêng `exp`. Hệ số `0.10` hiển thị **+10%**. Không chọn `ce` làm dòng phần trăm vì `max_energy` hiện cộng CE theo điểm.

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

## Phần cơ chế cần tích hợp

1. Trong [Wardrobe](../../world/progression/wardrobe.gd), kiểm tra lớp ở `buy_blocked()` trước khi `buy()` trừ tiền hoặc điểm. Chặn trực tiếp trong `wear()` kể cả khi đã sở hữu. Sai lớp phải giữ nguyên bộ đang mặc, tiền, điểm và bản lưu. Cho phép tháo. Phân biệt quyền sở hữu trong `has()` với quyền mặc.
2. Khi tính chỉ số hoặc EXP, chỉ đọc `worn.get(OUTFIT, "")` nếu mã thuộc đúng ô, đang sở hữu và hợp lớp. Sai một trong ba điều kiện thì thưởng bằng 0, kể cả khi gọi trực tiếp hoặc dữ liệu đang mặc bị sai. Không cộng từ danh sách đã mua, mục đang xem, `collection.visible_item()` hay bản sao nhân vật thử đồ.
3. Trong [HuntProgress](../../world/progression/hunt_progress.gd), tính chỉ số chiến đấu một lần ở `modifier(id)`, trước các giới hạn của `stat(id)`. Sau đổi hoặc tháo thành công, gọi [sync_equipment_stats()](../../world/campus.gd) để giới hạn HP, CE theo mức mới. Không hồi đầy khi mặc đi mặc lại.
4. Chỉ thưởng EXP một lần trên **phần vừa nhận** tại `_apply_experience(amount, cents)`. Đề xuất tính `roundi((amount * 100 + cents) * (1.0 + bonus_exp))` theo phần trăm của một điểm EXP. Sau đó cộng số dư cũ `exp_cents` và xử lý lên cấp như hiện nay. Không nhân lại số dư, EXP đã lưu, EXP yêu cầu, điểm kỹ năng hay tiền. Phát `experience_gained` theo mức thực nhận. Dừng đúng [cấp 80](../../world/progression/growth_rules.gd), không tích EXP vượt trần.
5. [HuntSave](../../world/accounts/hunt_save.gd) vẫn lưu `owned` và `worn`. Nạp bản lưu thiếu `wardrobe` với bộ trống. Trong `Wardrobe.restore()`, nếu bản lưu cũ chứa bộ đã sở hữu nhưng sai lớp, **giữ mã trong `owned`**, bỏ riêng ô ngoại trang khỏi `worn` trước khi gọi `show()`. Giữ các món khác, thú cưỡi, danh hiệu, cờ ẩn và tiến độ. Không từ chối toàn bộ bản lưu vì bộ sai lớp. Không ghi bản sao chỉ số hoặc nhân lại EXP khi đăng nhập. Lỗi ghi phải trả lại bộ cũ, tiền, điểm, EXP và chỉ số liên quan.

## Kiểm tra trước khi báo xong

- Mở rộng [check_wardrobe](../../tools/check_wardrobe.gd) và [check_wardrobe_panel](../../tools/check_wardrobe_panel.gd). Với Yuji và Megumi, thử mua, xem trước, mặc Gojo → Sukuna → Gojo, ẩn, hiện, tháo, đổi nhân vật, đăng nhập lại và lưu thất bại. So HP hiện tại, HP tối đa, tốc độ hồi CE và chỉ số chiến đấu với bộ gốc. Đảm bảo đủ dòng không tràn ở 720p và 1080p.
- Với Nobara, thử cả hai mã qua giao diện và gọi trực tiếp `buy()`, `wear()`. Tạo bản lưu thử có bộ sai lớp trong cả `owned` và `worn`, nạp → ghi → nạp lại. Kiểm quyền sở hữu còn nguyên, không mặc nhầm, không đổi hình, chỉ số hay EXP. Kiểm sáu bộ cũ vẫn dùng được trên ba lớp.
- Ví dụ với EXP +10%, thưởng 100 thành 110, nhận 1,20 từ sát thương thành 1,32. Số dư 0,70 trước đó tăng thành 2,02. Xem thử hoặc tháo thì thưởng 100 vẫn là 100. Còn thiếu 0,50 để đạt cấp 80 chỉ ghi nhận 0,50. Ở cấp tối đa, bảng đồ báo không nhận thêm EXP.
- Kiểm hình hai bộ trên Yuji và Megumi khi đứng, chạy, quay hai hướng, thi triển, cưỡi thú và đổi khu. Kiểm hai lớp còn lại giữ nguyên hình riêng. Chạy thêm `check_forms`, `check_form_field`, `check_outfits`, `check_eight_skills`, `check_player_domain`, `check_structure` với Godot `--headless --audio-driver Dummy`. Sau khi có cơ chế, chạy bộ kiểm tra theo [mục 09](../../QUY-CHUAN-CODING.md).
