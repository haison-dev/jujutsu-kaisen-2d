# Hướng dẫn coding cho AI · Jujutsu Kaisen 2D

Đọc [AGENTS.md](AGENTS.md) trước khi làm việc. Chỉ sửa phần được yêu cầu. Giữ tương thích save và lối chơi một nhân vật.

<a id="toc"></a>
## Mục lục

| Mã | Tra nhanh |
|---|---|
| 01 | [Xử lý yêu cầu mơ hồ](#ask) |
| 02 | [Chọn đúng nơi sửa](#architecture) |
| 03 | [Giảm phụ thuộc và kiểu động](#types) |
| 04 | [Viết gọn và tái sử dụng](#reuse) |
| 05 | [Đặt tên thống nhất](#names) |
| 06 | [Tối ưu hiệu năng](#performance) |
| 07 | [Kiểm chứng và comment](#evidence) |
| 08 | [Chặn lỗi lặp bằng lint](#lint) |
| 09 | [Kiểm thử tự động](#tests) |
| 10 | [Cập nhật tài liệu và trả lời](#finish) |
| 11 | [Pixel art và căn vị trí NPC](docs/QUY-CHUAN-VE.md#pixel-art) |
| 12 | [Mọi thiết kế phải bám sát Jujutsu Kaisen](docs/QUY-CHUAN-VE.md#jjk-design) |
| 12a | [Tìm ảnh mẫu khi chưa có](docs/QUY-CHUAN-VE.md#reference-search) |
| 13 | [Chất lượng nhân vật, hoạt ảnh và hiệu ứng theo mẫu Yuji](docs/QUY-CHUAN-VE.md#yuji-art) |
| 14 | [Đi bộ qua cổng và giới hạn dịch chuyển](#travel) |
| 15 | [Quy trình vẽ nhân vật có chuyển động](docs/QUY-CHUAN-VE.md#figure-art) |
| 16 | [Vẽ bản đồ không viền, màu dịu](docs/QUY-CHUAN-VE.md#map-art) |

<a id="ask"></a>
## 01 · Xử lý yêu cầu mơ hồ

- Khi yêu cầu có nhiều cách hiểu, **tự chọn phương án hợp lý nhất rồi làm tiếp**. Khi bàn giao, nêu phương án đã chọn trong một câu để người dùng sửa nếu cần.
- **Chỉ dừng lại hỏi** khi chọn sai sẽ khó hoàn tác, như xóa dữ liệu, đổi định dạng save hoặc đưa nội dung ra ngoài, hoặc khi thiếu thông tin chỉ người dùng mới có. Hỏi một câu ngắn, đưa 2–3 lựa chọn và đánh dấu phương án đề xuất.
- Khi yêu cầu đã rõ, thực hiện ngay. Không hỏi lại điều người dùng đã chốt.

<a id="architecture"></a>
## 02 · Chọn đúng nơi sửa

Tra [thư mục theo khu và nhân vật](docs/architecture.md#folders), [kiến trúc](docs/architecture.md) và đọc mã gọi hàm trước khi sửa. Với nội dung game, tra [storyboard](docs/storyboard/JJK-Storyboard.json) theo [AGENTS.md](AGENTS.md).

Tra tệp bắt đầu của từng chức năng trong [bản đồ mã](docs/BAN-DO-MA.md) bằng cách tìm từ khóa.

- Tạo `world/zones/<khu>/zone.tres` cùng `background.png` và `encounter.tres` nếu khu có quái. Đặt màu nền tại `background_tint`. Thêm khu vào cuối `load_zones()`. Giữ mã khu cũ. Dùng cấu hình của khu làm nguồn chung cho gameplay và HUD. Áp dụng [quy tắc di chuyển](#travel) khi nối khu, làm bản đồ hoặc thêm chức năng NPC.
- Mỗi nhân vật có một thư mục `characters/<tên>/`. Đặt tranh gốc và lệnh cắt tại `source/` có `.gdignore`. Đặt tài nguyên game bên ngoài `source/`. Dùng `characters/figure/` cho mã dựng hình chung và `tools/figure/` cho công cụ chung.
- Chuyển tệp cùng `.uid` hoặc `.import`, cập nhật nơi nạp tĩnh và động. Giữ nguyên ID khu, lớp và thứ tự lưu. Chạy `tools/check_structure.gd` để kiểm tra quy ước.
- Đặt dữ liệu cân bằng trong tài nguyên hiện có. Giữ trạng thái từng lượt chơi ngoài tài nguyên dùng chung.
- HUD hiển thị và phát yêu cầu. Module nghiệp vụ quyết định điều kiện, chi phí và phần thưởng.
- Bảng Dev / Tester dùng `world/ui/dev_tester_panel.gd` để nhận thao tác và `world/settings/dev_tester.gd` để áp dụng vào phiên thử.
- Vẽ khung, thanh, nút và icon nét của HUD bằng `hud_look.gd` để cùng bảng màu và không vỡ khi đổi độ phân giải. Icon mới thêm một ô vào `world/ui/art/glyphs.svg` và một tên vào `Glyph`.
- Chữ trên HUD dùng `CampusHUD.text()`. Tên và nhãn trong thế giới dùng `world_text()` hoặc `Target.draw_name()`. Các hàm này căn chữ theo pixel màn hình hoặc mức phóng của camera để chữ sắc nét. Font chung là `CampusHUD.FONT`, có đủ dấu tiếng Việt.
- Huy hiệu danh hiệu trên tên nhân vật dùng [title_badge.gd](world/ui/title_badge.gd), chung font HUD và mức phóng camera. Đặt khoảng cách với đầu nhân vật và tên ở `CampusHUD`.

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
- Không chữa lỗi lặp bằng cách viết thêm hướng dẫn. [check_docs.gd](tools/check_docs.gd) giới hạn độ dài các tệp phải đọc đầu phiên.
- Bật hook một lần trên mỗi máy bằng `git config core.hooksPath tools/hooks`. [Hook](tools/hooks/pre-commit) chặn commit khi sai cấu trúc, tài liệu hỏng hoặc gọi tệp chưa có trong git. Không bỏ qua hook.
- Lỗi phụ thuộc trạng thái lúc chạy cần test hồi quy. Không dùng dò chuỗi dễ báo nhầm để thay test hành vi.

<a id="tests"></a>
## 09 · Kiểm thử tự động

1. Xem `git status --short` trước khi sửa. Giữ nguyên thay đổi ngoài phạm vi.
2. Khi sửa lỗi, tái hiện bằng test. Khi đổi hành vi, thêm ca bình thường và ca biên vào [check_campus.gd](check_campus.gd), gọi từ `run()`. Dùng save riêng của test.
3. Chạy lint hiện có nếu có. Sau khi sửa mã hoặc tài nguyên, chạy khối PowerShell sau từ gốc dự án.

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File tools/verify.ps1
```

   Thêm `-StructureOnly` để chỉ kiểm tra cấu trúc và diff. Khi thêm bộ thử mới vào `tools/`, thêm một dòng gọi trong [verify.ps1](tools/verify.ps1). Riêng `check_window.gd` cần cửa sổ thật nên chạy theo bước 6.

   Các lệnh khác trong tài liệu dùng biến `$godot`. Khai báo một lần trong cửa sổ PowerShell trước khi chạy.

```powershell
$godot = '..\Tools\Godot-4.5.1\Godot_v4.5.1-stable_win64_console.exe'
if (-not (Test-Path -LiteralPath $godot)) { $godot = (Get-Command godot -ErrorAction Stop).Source }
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

7. Mặc định chỉ chạy ngầm bằng `--headless`. Chỉ mở cửa sổ game khi người dùng yêu cầu, theo [AGENTS.md](AGENTS.md). Các bước cần cửa sổ thật mà chưa được yêu cầu thì ghi là chưa kiểm chứng. Với thay đổi chỉ ở tài liệu, kiểm tra mục lục, liên kết và lệnh vừa viết.

<a id="finish"></a>
## 10 · Cập nhật tài liệu và trả lời

- **Mọi mục mới phải có mã, anchor duy nhất và liên kết trong [mục lục](#toc) ngay trong cùng lần sửa.** Đổi tên hoặc xóa mục thì cập nhật liên kết tương ứng. Giữ anchor cũ nếu còn nơi tham chiếu.
- Khi thêm module, cập nhật [mục 02](#architecture) và [tài liệu kiến trúc](docs/architecture.md). Khi thêm lint hoặc test runner, cập nhật [mục 09](#tests).
- Trả lời tiếng Việt bằng 1–3 gạch đầu dòng ngắn. Nêu kết quả, kiểm thử và điều còn vướng nếu có. Chỉ giải thích dài khi người dùng yêu cầu.

<a id="travel"></a>
## 14 · Đi bộ qua cổng và giới hạn dịch chuyển

- **Mọi khu thường đều đi bộ qua cổng**, kể cả khu an toàn, bãi săn và khu cốt truyện. Bản đồ, bảng nhiệm vụ và NPC không được đưa người chơi thẳng tới khu thường. Nitta Akari chỉ giao việc săn và trao thưởng. Ijichi không có chức năng đi nhanh.
- Bảng F10 của nhân vật Test trong bản debug có lệnh dịch chuyển riêng để kiểm thử khu. Mở bảng chuyển tiến độ của phiên hiện tại sang lưu trong bộ nhớ.
- Cao chuyên Tokyo chỉ có một cổng bên phải. Các khu trên tuyến chính nối tiếp theo `menu_row` với tối đa hai cổng trên tuyến, cổng về đứng trước cổng đi tiếp. Riêng Rừng trúc có thêm cổng thứ ba bên phải tới Sân phong ấn. Sân chỉ có cổng về rừng và dùng chung mốc Rừng trúc trên bản đồ thế giới.
- Chọn cạnh theo nền. Khi thêm khu, giữ nguyên mã khu cũ và kiểm tra đường đi cho save cũ. Khu đã mở phải đi tới được kể cả khi người chơi chưa nhận việc phụ trên đường.
- Auto chiến đấu không được kích hoạt cổng. Bấm cổng hoặc chọn đường đi phải dừng Auto. Đi ngang khu cốt truyện đã nhận thưởng không tự bắt đầu trận đấu lại.
- Khi chọn điểm đến hoặc nhận nhiệm vụ đi Roppongi, Trại Eishu hay Đường núi, dùng `CampusGame.walk_to_zone()`. Nhân vật tự đi qua từng cổng, giữ đích cuối sau mỗi lần chuyển khu và hủy lộ trình khi người chơi tự di chuyển. Kiểm tra điều kiện mở từng cổng. Chỉ gọi `transfer()` cho hành trình này khi nhân vật đã chạm cổng.
- **Chỉ cho phép dịch chuyển vào bản đồ riêng của phó bản hoặc hoạt động theo khung giờ** khi người chơi bấm NPC và chọn chức năng tương ứng. Đây là quy tắc cho tính năng sau này. Không thêm lối vào trực tiếp từ bản đồ, phím tắt hay bảng nhiệm vụ.
- Khi gục và chọn về làng, hủy lộ trình và hồi sinh ngay tại trường như hiện tại. Giữ riêng luồng này trong `world/combat/campus_revival.gd`.
- Khi thay đổi đường đi, kiểm tra hai chiều, cổng khóa, hủy giữa đường và hồi sinh. Tham khảo `check_walking_route()` và `check_story()` trong [check_campus.gd](check_campus.gd).
