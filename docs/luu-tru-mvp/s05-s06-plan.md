# Thiết kế S05–S06 và bãi treo máy cấp 15–40

**Lưu trữ trước mốc MVP.** Xem [kế hoạch hiện tại](../KE-HOACH.md) và [bàn giao MVP](../BAN-GIAO.md).

<a id="toc"></a>
**Mục lục** · [P01 Phạm vi](#p01) · [P02 Bãi treo máy](#p02) · [P03 S05](#p03) · [P04 S06](#p04) · [P05 Phó bản đơn](#p05) · [P06 Tạo hình](#p06) · [P07 Kiểm thử](#p07) · [P08 Khu an toàn](#p08) · [P09 Đường đi](#p09) · [P10 Vùng theo cấp](#p10)

**Trạng thái ngày 25/12/2026** · Đã có Dãy giam cũ, Phố ga Kawasaki, việc săn và [tuyến đi bộ tám khu](#p09). S05–S06, Cống ngầm, phó bản đơn và các vùng từ cấp 30 vẫn là đề xuất. Xem [bàn giao](../BAN-GIAO.md) để biết phần đã kiểm thử.

<a id="p01"></a>
## P01 · Phạm vi và thứ tự

1. Bãi treo máy cấp 15–30, dùng lại quái đã có.
2. Khu an toàn Phố ga Kawasaki cùng NPC mới.
3. S05, sau đó S06.
4. Bãi treo máy cấp 20–29 ở Cống ngầm.
5. Phó bản đơn cấp 20–29.

Các khoảng cấp trong P02–P08 đã theo lộ trình mới ở [P10](#p10).

Mọi class dùng chung cốt truyện. Không mục tiêu nào được bắt buộc một chiêu riêng của Yuji. Theo storyboard, đồng đội chỉ xuất hiện qua lời kể.

<a id="p02"></a>
## P02 · Bãi treo máy

**Lý do thêm Dãy giam cũ** · Quái thường ở Rừng trúc (cấp 1) và Đền hoang (cấp 5) ngừng cho EXP khi người chơi cao hơn quái quá 10 cấp. Từ cấp 16, người chơi cần một bãi mới. Boss đền cấp 10 cho EXP tới hết cấp 20. Các khu cốt truyện chỉ có một đợt quái.

| Bãi | Cấp quái | Cấp người chơi phù hợp | Quái |
|---|---:|---:|---|
| Eishu · Dãy giam cũ | 20 | 15–30 | `DETENTION_CURSE` đã có, không cần vẽ mới |
| Cống ngầm | 25 | 20–29 | Ruồi đầu đơn và bầy ruồi đầu |

**Phép tính ban đầu ngày 24/12, thay bằng bảng ở P10** · Tính theo bảng EXP mới, 27 quái mỗi phút, treo 24/24:

| Đoạn | Mục tiêu | Kết quả |
|---|---:|---:|
| Cấp 1–30 với bãi cấp 1, 5, 20 | 1 ngày | 1,02 ngày |
| Cấp 30–40 với bãi cấp 35 | 1 ngày | 0,95 ngày |
| Cấp 30–40 với bãi cấp 30 | 1 ngày | 1,15 ngày |

Mốc 27 quái mỗi phút đo ở Rừng trúc đã tính cả boss. Khi làm Cống ngầm, đo lại bằng Auto rồi chỉnh số quái, máu và thời gian hồi sinh.

- **Dãy giam cũ đã đo ngày 25/12/2026** · 12 quái, hồi sinh 24 giây, không có boss. Cộng điểm treo máy, không trang bị, mỗi lượt Auto 10 phút game ở cấp 15, 20, 25, 30. Yuji hạ khoảng 27 quái mỗi phút, lên từ cấp 15 đến 30 mất khoảng 21 giờ. Megumi hạ khoảng 23 quái mỗi phút, mất khoảng 25 giờ. Không ai gục trong 16 lượt đo.
- Bố trí tối thiểu 10 điểm quái, hồi sinh riêng từng con như Đền hoang. Áp dụng cơ chế Tinh anh hiện có.
- Dãy giam cũ mở sau khi nhận thưởng Eishu. Cống ngầm mở sau khi nhận thưởng S06.
- **Ruồi đầu** bay lượn quanh mục tiêu, dừng lại lấy đà rồi bổ nhào theo đường thẳng. Người chơi né bằng cách bước ngang.
- **Bầy ruồi đầu** là một mục tiêu gồm nhiều con, di chuyển chậm, gây sát thương trong một vòng nhỏ có báo trước. Loại này phạt người đứng yên và hợp với chiêu diện rộng.

<a id="p03"></a>
## P03 · S05 Dấu vết dưới rạp phim

Cấp quái 22. Theo đúng ba cảnh S05A–S05C trong [storyboard](../storyboard/JJK-Storyboard.json).

1. **Rạp phim** · Xem dấu ở ghế và cửa thoát theo thứ tự bất kỳ. Không có giao tranh.
2. **Cống ngầm** · Một người biến đổi chắn lối. Sau lời Nanami, mục tiêu khóa rời khỏi nạn nhân và chuyển sang cụm chú lực. Phá hai cụm để đi tiếp.
3. **Cảnh kể** · Mahito chạm tay vào tường, đầu mối dẫn tới Junpei.

- Người biến đổi là nạn nhân, không cho EXP hay vật phẩm. Tab, Auto, đòn diện rộng và thức thần đều bỏ qua họ sau khi nhận diện.
- Cụm chú lực cho tiến độ, không cho EXP sát thương, giống nguồn chú lực ở Đường núi.
- Ruồi đầu canh quanh cụm chú lực để cảnh này có giao tranh. Đây là phần thêm so với storyboard.
- Thua thì bắt đầu lại ở miệng cống, giữ dấu đã điều tra.

<a id="p04"></a>
## P04 · S06 Một cánh cửa khép muộn

Cấp mục tiêu 27. Hai pha tách mục tiêu, có mốc lưu ở giữa.

1. **Chặn thức thần** · Junpei đứng cuối hành lang và không nhận sát thương. Moon Dregs quét xúc tu theo đường kẻ sàn. Cắt đứt hai xúc tu.
2. **Cảnh kể S06B** · Lưu mốc khi kết cảnh. Thử lại ở pha sau không phải xem lại cảnh này.
3. **Phá vỏ lãnh địa** · Tránh bàn tay trồi từ sàn, phá đủ ba vết nứt. Đòn nào của class nào cũng phá được vết nứt.

- Không đánh trúng Mahito trước khi vỏ vỡ. Lời kết ghi Mahito thoát đi, không ghi đã chết.
- Bàn tay trồi có vòng báo trước. Hai lần trồi liên tiếp luôn chừa một lối thoát.
- Thưởng khởi điểm: S05 bằng 8% thanh EXP cấp 22, S06 bằng 10% thanh EXP cấp 27. Tính Yên theo mức tăng của ba nhiệm vụ trước.

<a id="p05"></a>
## P05 · Phó bản đơn cấp 20–29

Đấu lại Mahito trong **mô phỏng** qua Ijichi, giống cách Đấu lại Jogo. Kết quả không ảnh hưởng cốt truyện. Đây là nội dung đầu tiên cho bảng `world/ui/dungeon_panel.gd`.

| Chiêu | Dấu hiệu | Cách né |
|---|---|---|
| Vươn tay | Bàn tay phủ chú lực tím kéo về sau | Bước ngang khỏi đường thẳng |
| Tay lưỡi dao | Cánh tay xoắn thành chuỗi lưỡi dao | Ra khỏi vùng quét hình quạt |
| Biến dạng, khi còn 50% máu | Thân phồng to, đứng yên | Lùi ra, phản công khi hết đà |

Chưa đặt phần thưởng và số lượt mỗi ngày. Hỏi người dùng khi làm tới bước này. Dạng giáp đen dành cho S18.

<a id="p06"></a>
## P06 · Tạo hình

Ảnh mẫu và nguồn nằm trên máy tại `.codex-attachments/mau-s05-s06/GHI-CHU.md`, không commit.

- **Cần vẽ** · Mahito, Junpei, Moon Dregs, Nanami, người biến đổi, ruồi đầu, cụm chú lực, vết nứt và bàn tay trồi.
- **Nền** · Rạp phim, cống ngầm, hành lang trường Satozakura, Dãy giam cũ.
- **Junpei** mặc đồng phục đen ở S06, không mặc đồng phục Cao chuyên.
- **Nanami** cầm dao quấn vải xám trắng đốm đen. Màu xanh ngọc chỉ là hiệu ứng chú lực.
- **Còn thiếu mẫu** cho cống ngầm và rạp phim. Tìm hoặc hỏi trước khi vẽ.

<a id="p07"></a>
## P07 · Kiểm thử

- Auto ở mỗi bãi trong 10 phút game. So EXP mỗi phút với mục tiêu ở P02.
- Cấp 15, 16, 30, 31 ở Dãy giam cũ và 15, 35, 36 ở Cống ngầm nhận đúng EXP.
- Tab, Auto, đòn diện rộng và thức thần không gây sát thương lên nạn nhân. Hạ mục tiêu ở S05 không sinh EXP hay vật phẩm sai.
- Rời khu, thua hoặc thoát game giữa mỗi pha, sau đó nạp lại đúng mốc và không nhận thưởng hai lần.
- Phá hai vết nứt cùng lúc không làm mất hoặc nhân đôi tiến độ.
- Yuji và Megumi đều qua được S05–S06 khi không dùng chiêu 3.
- Save đã xong S04 mở được S05. Mã khu và giá trị `Kind` cũ không đổi, phần mới thêm vào cuối.

<a id="p08"></a>
## P08 · Khu an toàn

Người dùng yêu cầu ngày 25/12/2026: thêm khu an toàn có NPC mới, không chỉ có Cao chuyên Tokyo. Mỗi chặng cấp có một khu để nghỉ, mua bán và nhận việc gần bãi treo máy.

| Khu | Cấp | Mở khi | NPC đề xuất |
|---|---:|---|---|
| Phố ga Kawasaki | 20–29 | Nhận thưởng S04 từ Gojo | Nitta Akari, Mei Mei, Nanami Kento |

Các khu an toàn sau nằm trong [P10](#p10).

**Phố ga Kawasaki** đã có bảng việc săn, máy tiếp tế và Nanami. Bảng và máy đảm nhiệm chức năng của Nitta và Mei Mei trong lúc chờ hình nhân vật. Lối vào rạp phim thuộc kế hoạch S05.

| NPC | Vai trò | Chức năng |
|---|---|---|
| Nitta Akari | Quản lý phụ | Giao việc săn ở Dãy giam cũ. Sau này đưa vào phó bản và hoạt động theo khung giờ |
| Mei Mei | Buôn bán | Mua thuốc, bán đồ. Dùng chung giao dịch với Maki |
| Nanami Kento | Chiến thuật | Mở sau S04. Đọc điểm yếu và dấu hiệu đòn, theo mục N7 trong storyboard |

- Khu không có quái, không nhận sát thương. Auto không chọn mục tiêu.
- Bấm NPC để mở danh sách chức năng, không gán phím tắt riêng. Đứng xa thì tự đi tới.
- Sau S18A, Nanami chỉ còn sổ tay ở mọi khu, kể cả khi tải lại.
- **Việc săn** · Hạ 100 quái ở Dãy giam cũ, nhận một lần 2.310.000 EXP và 160 Yên theo [cấu hình nhiệm vụ](../../world/zones/detention_wing/hunt.tres).
- **Mẫu tạo hình** · Người dùng cho phép tự tìm ảnh. Nitta Akari và Mei Mei ở `.codex-attachments/mau-kawasaki/`, Nanami ở `mau-s05-s06/`. Phố ga dùng ảnh ga Kawasaki do Codex tìm.

<a id="p09"></a>
## P09 · Đường đi giữa các khu

Người dùng chốt ngày 25/12/2026:

- Mọi khu thường đều đi bộ qua cổng. Dịch chuyển chỉ dành cho phó bản và hoạt động theo khung giờ có bản đồ riêng, vào bằng cách bấm NPC.
- **Mỗi bản đồ có tối đa 2 cổng.** Trường là điểm đầu, đi ra bằng cổng bên phải, các khu sau nối tiếp nhau.
- Cổng có thể đặt ở cạnh dưới hoặc cạnh trên cho đa dạng.

Tuyến hai chiều đã triển khai trong `a50d782` gồm tám khu. Các vùng tiếp theo nằm trong [P10](#p10).

**Cao chuyên Tokyo ↔ Rừng trúc ↔ Đền hoang ↔ Roppongi ↔ Trại Eishu ↔ Dãy giam cũ ↔ Đường núi ↔ Phố ga Kawasaki**

- Trường chỉ có một cổng. Mỗi khu giữa tuyến có một cổng về và một cổng đi tiếp. Khu cuối chỉ có cổng về cho tới khi làm vùng tiếp theo.
- Đền hoang và Rừng trúc nằm trên đường tới Roppongi. Khu nằm trước một khu đã mở thì luôn đi qua được, kể cả khi chưa nhận việc phụ ở đó. Save cũ không bị chặn.
- Roppongi, Eishu và Đường núi sau khi xong nhiệm vụ thì đi ngang không gặp quái, không tự bắt đầu trận. Muốn đánh lại thì chọn đấu lại.
- Dãy giam cũ mở sau khi nhận thưởng Eishu. Phố ga Kawasaki mở sau khi nhận thưởng S04 từ Gojo. Việc săn ở Dãy giam cũ nhận tại ga.
- Auto chiến đấu không kích hoạt cổng. Chọn cổng hoặc điểm đến sẽ dừng Auto.
- Chọn khu trên bản đồ hoặc nhận nhiệm vụ thì nhân vật tự đi qua từng cổng. Bấm phím di chuyển để hủy.
- Cổng cạnh dưới hoặc cạnh trên đưa nhân vật ra theo chiều dọc, đủ xa để không kích hoạt lại cổng.
- Khi gục, chọn về làng để hồi sinh ngay tại trường. Lựa chọn hồi sinh tại chỗ vẫn giữ nguyên.

<a id="p10"></a>
## P10 · Mỗi khoảng 10 cấp là một vùng mới

Người dùng yêu cầu ngày 25/12/2026: người chơi cấp 20–29, 30–39, 40–49… phải chơi ở arc, khu vực và bản đồ mới, không ở mãi khu khởi đầu. Mỗi vùng có đủ khu an toàn, bãi treo máy, nhiệm vụ chính và phó bản.

| Cấp | Vùng | Arc | Khu an toàn và NPC đề xuất | Cấp quái | Ngày treo 24/24 |
|---:|---|---|---|---:|---:|
| 1–19 | Tokyo khởi đầu | S01–S04 | Cao chuyên Tokyo | 1, 5, 20 | Dưới 1 |
| 20–29 | Kawasaki | S05–S06 | Phố ga. Nitta Akari, Mei Mei, Nanami | 25 | 0,5 |
| 30–39 | Kyoto | S07–S08 | Cao chuyên Kyoto. Utahime, Miwa, Gakuganji | 35 | 1 |
| 40–49 | Cầu Yasohachi | S09 | Thị trấn chân cầu | 45 | 13 |
| 50–59 | Okinawa | S10–S11 | Khu khách sạn ven biển | 55 | 15 |
| 60–69 | Ngoại vi Shibuya | S12–S15 | Trạm Meiji Jingumae. Ino Takuma | 65 | 19 |
| 70–80 | Trung tâm Shibuya | S16–S19 | Trạm chỉ huy | 75 | 22 |

- Ngày treo tính theo bảng EXP hiện tại và 27 quái mỗi phút, chưa đo ở các bãi chưa làm. Tổng tới cấp 80 khoảng 72 ngày, khớp mốc 2,5 tháng đã chốt.
- Quái hơn kém quá 10 cấp không cho EXP, nên bãi cũ tự hết tác dụng. Dãy giam cũ còn cho EXP tới cấp 30, nhưng Cống ngầm cho nhiều hơn khoảng 20–50% mỗi quái.
- Từ cấp 40, mỗi vùng cần ít nhất hai bãi treo máy, vì người chơi ở lại khoảng hai đến ba tuần.
- Mỗi vùng nằm trên một đảo hoặc vùng đất riêng của bản đồ thế giới, nối bằng cầu và đường đi bộ theo [P09](#p09).
- Vùng mới mở theo cốt truyện. Bản đồ ghi cấp phù hợp. Khi quái thường không còn cho EXP, game gợi ý vùng tiếp theo.
- Storyboard đặt S07–S08 ở rừng Cao chuyên Tokyo. Ở đây vùng 30–39 chuyển sang Kyoto theo yêu cầu có khu vực mới. Lời kể cần sửa cho khớp khi làm tới.
