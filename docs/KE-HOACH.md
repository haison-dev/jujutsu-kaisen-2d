# Kế hoạch phát triển sau MVP

**Mục lục** · [KH01 Mốc xuất phát](#kh01) · [KH02 Thứ tự triển khai](#kh02) · [KH04 Ổn định lượt chơi đầu](#kh04) · [KH05 Cân bằng tiến độ](#kh05) · [KH06 Hoàn thiện trận và giao diện](#kh06) · [KH07 Chơi thử Windows](#kh07) · [KH08 Mở rộng](#kh08) · [KH03 Lưu trữ](#kh03)

<a id="kh01"></a>
## KH01 · Mốc xuất phát

MVP đã được xác nhận. Gói Windows x64 gần nhất được dựng từ `aa52470` bằng Godot 4.5.1. Mã nguồn đã có ba lớp Yuji, Megumi và Nobara, tiến độ riêng theo ô, bài tập mở đầu, nhiệm vụ S02–S19, 31 khu và phó bản cá nhân. S01 trong storyboard tương ứng với đầu tuyến, bản hiện tại đưa người chơi thẳng vào sân tập. [Kiểm thử vùng](../tools/check_regions.gd) có ca S05–S19, tải lại giữa chương và nhận thưởng một lần. Kế hoạch dưới đây bổ sung kiểm chứng qua một lượt chơi từ cấp 1 với trang bị kiếm được trong game. [Bàn giao MVP](BAN-GIAO.md) · [Phạm vi đang chơi được](../README.md#nhiệm-vụ-chính)

Mục tiêu đợt tới là người chơi mới hiểu việc cần làm, đi được hết chính tuyến bằng bất kỳ lớp nào trong ba lớp và tiếp tục đúng tiến độ khi mở lại game.

<a id="kh02"></a>
## KH02 · Thứ tự triển khai

| Thứ tự | Giai đoạn | Điều kiện chuyển bước |
| --- | --- | --- |
| 1 | Ổn định đăng nhập, tạo nhân vật và S01–S04 | Qua lượt chơi đầu bằng cả ba lớp, giữ đúng tiến độ khi tải lại |
| 2 | Cân bằng cấp, trang bị và tài nguyên từ S05–S19 | Ba lớp đều có đường đi hết chính tuyến bằng đồ kiếm được theo cấp |
| 3 | Làm rõ cách đánh boss, mục tiêu và đường đi | Tín hiệu trận đọc được khi tắt tiếng hoặc giảm hiệu ứng. Cổng và NPC chỉ đúng mục tiêu |
| 4 | Đóng gói và chơi thử Windows | Chạy được trên máy thử, dùng được bản lưu MVP và xử lý xong lỗi chặn tiến độ |
| 5 | Chọn một phần mở rộng nhỏ | Chọn theo phản hồi từ bản thử và kiểm chứng trên cả ba lớp |

**Việc làm ngay.** Tạo ba hồ sơ thử cấp 1. Chơi Yuji từ đăng nhập đến trả S04 để ghi đường đi, thời lượng, cổng, lần gục và điểm lưu. Lặp tuyến đó với Megumi và Nobara. Sửa lỗi mất save, mất hoặc nhân đôi thưởng và kẹt tuyến trước, rồi xử lý các đoạn thiếu chỉ dẫn. Dùng nhân vật thử cấp 80 để tái hiện lỗi nhanh, dùng nhân vật cấp 1 để nghiệm thu giai đoạn đầu.

<a id="kh04"></a>
## KH04 · Giai đoạn 1 · Ổn định lượt chơi đầu

1. Rà luồng đăng ký → tạo nhân vật → bấm Gojo → bài tập và học kỹ năng → Roppongi → Eishu → đường núi. Kiểm tra đường tới NPC, nút nhiệm vụ, điều kiện mở cổng và chỉ dẫn sau khi trả thưởng.
2. Dùng bản sao save MVP và save mới để thử thoát ở lúc nhận việc, giữa trận và sau báo cáo. Kiểm tra cả đổi ô nhân vật và trường hợp bấm báo cáo hai lần.
3. Sửa theo ca tái hiện nhỏ nhất. Chạy lại các bộ [đăng nhập](../tools/check_entrance.gd), [sân trường](../check_campus.gd) và [qua cổng](../tools/check_travel.gd).

**Nghiệm thu tự động.** Cổng khóa rồi mở đúng mốc. Nhận thưởng một lần. Sau tải lại, mốc truyện, kỹ năng, Yên, trang bị và ô nhân vật khớp với lúc lưu.

**Chơi thử.** Cả ba lớp đi từ cấp 1 tới trả S04. Người chơi tìm được NPC, biết cách học chiêu và nhận ra mục tiêu kế tiếp từ giao diện trong game.

<a id="kh05"></a>
## KH05 · Giai đoạn 2 · Cân bằng tiến độ S05–S19

1. Đo trước khi chỉnh. Chạy Kawasaki S05–S06, Kyoto và Yasohachi S07–S09, rồi Okinawa đến Shibuya S10–S19. Ghi cấp vào chương, phần EXP còn thiếu, thời gian đánh boss, lần gục, lượng thuốc dùng và món trang bị vừa thay. Ca sống sót dùng HP và CE tự nhiên, vì ca Auto của bộ kiểm tra vùng cấp lại HP để kiểm tra luồng.
2. Đo ba lớp với trang bị cùng dải cấp kiếm được qua nhiệm vụ hoặc mua trong game bằng Yên kiếm trên đường. Dùng [bộ đồ cửa hàng](../tools/combat_loadout.gd) để tái lập phép đo. Giữ riêng số liệu đánh tay và Auto. Dùng [bảng cân bằng hiện có](../world/progression/build_rules.tres) để truy nguồn chênh lệch.
3. Xử lý ngưỡng cấp làm đứt tuyến và các trận chặn riêng một lớp trước. Mỗi lượt thử chỉnh một nhóm thông số như EXP, giá thuốc hoặc HP boss, rồi đo lại ở chương liền trước và liền sau. Dùng phó bản cá nhân làm tuyến kiếm đồ bổ sung nếu phép đo cho thấy có ích.

**Nghiệm thu tự động.** Chạy lại [kiểm tra vùng](../tools/check_regions.gd), [tiến độ trang bị](../tools/check_gear_progression.gd) và [phó bản](../tools/check_dungeons.gd) sau mỗi nhóm chỉnh. Qua tải lại ở các điểm nối vùng, giữ đúng cấp, túi đồ, phần thưởng và quyền vào khu.

**Chơi thử.** Mỗi lớp có một lượt hoàn thành S19 bằng trang bị và tài nguyên có thể kiếm trong game. Ghi các đoạn cần dừng để lên cấp hoặc kiếm đồ và dùng kết quả để chốt mục tiêu cân bằng. Mốc thời lượng và độ khó vẫn là đề xuất cho tới khi có dữ liệu chơi thử.

<a id="kh06"></a>
## KH06 · Giai đoạn 3 · Hoàn thiện trận, đường đi và giao diện

1. Ưu tiên các trận có cơ chế quyết định tiến độ như Eishu, Hanami S08, Mahito S18 và lối thoát S19. Rà vùng báo đòn, khoảng nghỉ giữa các đòn của boss, điều kiện thử lại và trạng thái nhiệm vụ khi gục hoặc rời trận. Đối chiếu cảnh liên quan trong [storyboard chính](storyboard/JJK-Storyboard.json).
2. Rà hướng dẫn trên HUD và bản đồ khi đổi khu. Kiểm tra dịch vụ học và trả việc sau S13, tiếp tế sau S16. Thử bấm NPC từ xa để đi tới và mở đúng chức năng.
3. Kiểm tra dáng nghỉ, chạy, đánh và chân dung của ba lớp. Ưu tiên hiệu ứng che dấu báo đòn, lỗi ảnh cũ quay lại và phần chữ khó đọc ở giao diện.

**Nghiệm thu tự động.** Qua [kiểm tra boss và Lãnh địa](../tools/check_boss_domain.gd) và [giao diện theo vùng](../tools/verify_region_ui.gd). Thử gục, đổi khu và tải lại giữa hai pha. Boss, vùng sát thương và hiệu ứng lặp được dọn đúng, còn mốc truyện và dịch vụ đã mở được giữ.

**Chơi thử.** Kiểm tra trên bản có hình bằng cả ba lớp. Người chơi nhận ra khi nào boss sắp đánh, đang nghỉ hoặc chuẩn bị dịch chuyển kể cả khi tắt tiếng. Thử thêm ở chế độ giảm hiệu ứng và trong cảnh đông quái.

<a id="kh07"></a>
## KH07 · Giai đoạn 4 · Chơi thử Windows

1. Chạy [bộ kiểm tra đầy đủ](../QUY-CHUAN-CODING.md#tests), dựng gói Windows x64 từ commit đã kiểm tra và ghi phiên bản vào tệp kê khai. Khởi động bằng tệp `.exe` trong thư mục giải nén để kiểm tra bộ tài nguyên đóng gói.
2. Cho nhóm nhỏ thử từ hồ sơ mới và bản sao save MVP. Thu phiên bản bản dựng, lớp, khu, bước nhiệm vụ và cách tái hiện theo [hướng dẫn chơi thử](OPEN-TEST.md).
3. Xử lý và thử lại theo thứ tự mất dữ liệu → kẹt tiến độ → lỗi chiến đấu hoặc điều khiển → trình bày. Dựng lại gói từ commit đã sửa.

**Điều kiện kết thúc.** Bộ kiểm tra đầy đủ đạt, gói mở được trên máy thử, save MVP tải tiếp đúng mốc và các lỗi chặn tiến độ đã được kiểm tra lại trên gói mới. Ghi riêng nhận xét về hình ảnh, hiệu năng và cảm giác chơi.

<a id="kh08"></a>
## KH08 · Giai đoạn 5 · Chọn phần mở rộng sau chơi thử

Ưu tiên thử **một thử thách cá nhân sau S19** nếu phản hồi cho thấy người chơi muốn tiếp tục sau chính tuyến. Tận dụng khu và luồng phó bản hiện có. Thiết kế một vòng vào trận, đánh boss có cơ chế riêng, nhận thưởng rồi trở về khu an toàn. Nếu phản hồi chủ yếu là lỗi giữ chân người chơi ở các chương trước, xử lý các lỗi đó trước khi chốt phần mở rộng.

**Nghiệm thu đề xuất.** Lối vào mở sau S19. Mỗi lớp có thể vào, đánh, thử lại sau khi gục và nhận đúng thưởng. Tải lại vẫn giữ quyền vào và thưởng đã nhận. Thức tỉnh, ngoại trang tăng chỉ số, lớp mới và tổ đội cần quyết định riêng khi chốt phạm vi các đợt sau.

<a id="kh03"></a>
## KH03 · Lưu trữ

- [Đầu việc và ghi chú trước MVP](luu-tru-mvp/GHI-CHU.md)
- [Thiết kế Thức tỉnh](luu-tru-mvp/THUC-TINH.md) và [đề xuất cơ chế ngoại trang](luu-tru-mvp/NGOAI-TRANG.md)
- [Kế hoạch S05–S06 và bãi treo máy cũ](luu-tru-mvp/s05-s06-plan.md)
- [Nhật ký các bản trước](BAN-GIAO-CU.md)
