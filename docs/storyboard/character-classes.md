# Thiết kế nhân vật và chỉ số class

<a id="toc"></a>
**Mục lục** · [C01 Chỉ số](#c01) · [C02 Nội tại và đối đầu](#c02) · [C03 Bộ chỉ số](#c03) · [C04 Tiềm năng](#c04) · [C05 Cách cộng](#c05) · [C06 Trang bị](#c06) · [C07 Ngọc](#c07) · [C08 Nhiều cách build](#c08) · [M01 Megumi](#m01) · [M02 Kỹ năng](#m02) · [M03 Cốt truyện](#m03) · [M04 Kiểm thử](#m04) · [M05 Nghi thức](#m05)

<a id="c01"></a>
## C01 · Chỉ số và vai trò

Chốt hướng phát triển bốn class. Shoko giữ vai trò NPC y tế. Có thể xem xét lại Hỗ trợ khi có tổ đội. Giữ mã `support` và trang bị hiện có để tương thích dữ liệu cũ.

Các tỷ lệ dùng để cân bằng thử, với 100% là chỉ số cơ sở cùng cấp trước trang bị. S, A, B, C xếp từ mạnh nhất xuống thấp nhất. Yuji dùng chỉ số này trong bản chơi chính. Các class còn lại có dữ liệu chuẩn bị cho màn tạo nhân vật.

| Chỉ số | Yuji Itadori | Megumi Fushiguro | Nobara Kugisaki | Panda |
|---|---:|---:|---:|---:|
| Class | Võ đấu sư | Triệu hồi sư | Thuật sư | Hộ vệ |
| ID | `brawler` | `summoner` | `caster` | `guardian` |
| Máu | 110% | 90% | 75% | 150% |
| Phòng thủ | 110% | 85% | 75% | 150% |
| Sát thương | 110% | 90% | 145% | 70% |
| Tốc độ đánh | 120% | 95% | 100% | 80% |
| Né tránh | 120% | 100% | 105% | 70% |
| Farm quái | A | S | A | B |
| Săn boss | A | A | S | B |
| PK | A | B | A | A |
| Sinh tồn | A | B | C | S |

Hệ số né tránh nhân với giá trị gốc. Ví dụ, nếu xác suất gốc là 5% thì 120% tương ứng 6%. Tách hệ số PvE và PK để có thể chỉnh riêng. Mọi class đều phải tự vượt được cốt truyện.

<a id="c02"></a>
## C02 · Nội tại và đối đầu

| Class | Nội tại thử nghiệm | Cách chơi và đối sách |
|---|---|---|
| Yuji | Mỗi đòn liên tiếp trúng đích tăng 2% sát thương, tối đa 20%. | Áp sát, làm choáng và duy trì combo để ép Nobara hoặc Megumi. Ngắt chuỗi khi Panda phản đòn. |
| Megumi | Thức thần gây thêm 30% sát thương lên quái thường, giảm 30% lên người chơi. Boss giữ nguyên. | Gom quái, đánh nhiều mục tiêu và thả diều Panda. Cho Ngọc Khuyển áp sát để ép Nobara lùi. Yuji có thể vượt qua thức thần để áp sát chủ nhân. |
| Nobara | Cộng 15 điểm phần trăm tỷ lệ chí mạng và 30% sát thương chí mạng. | Đánh xa, đánh dấu và dồn sát thương. Xuyên giáp tạo lợi thế trước Panda. Dễ bị Yuji hạ nếu mất khoảng cách. Gặp Megumi thì hạ hoặc né Ngọc Khuyển trước, rồi dồn sát thương vào chủ nhân. |
| Panda | Phản 20% sát thương thực nhận sau giảm trừ. Đòn phản không kích hoạt phản đòn tiếp. | Dùng giáp, giảm sát thương và khống chế để kéo dài giao tranh với Yuji. Dễ bị Megumi thả diều hoặc Nobara xuyên giáp. |

**Quan hệ khắc chế trong PK**

| Class | Có lợi thế trước | Bất lợi trước |
|---|---|---|
| Yuji | Megumi, Nobara | Panda |
| Megumi | Panda, Nobara (nhẹ) | Yuji |
| Nobara | Panda | Yuji, Megumi (nhẹ) |
| Panda | Yuji | Megumi, Nobara |

**Megumi và Nobara** · Megumi có lợi thế nhẹ vì Nobara ít máu và cần khoảng cách để đánh dấu. Ngọc Khuyển ép Nobara di chuyển nhưng không ép đổi mục tiêu hay khóa cứng. Nobara lật thế bằng cách hạ thức thần hoặc ra đòn lúc Megumi đang triệu hồi. Nobara bù lại bằng khả năng săn boss cao nhất. Khắc chế là lợi thế, không quyết định thắng thua. Chỉnh bằng hệ số PK, giữ nguyên hệ số PvE.

<a id="c03"></a>
## C03 · Bộ chỉ số chi tiết

**Trạng thái** · Bản PvE dùng `world/progression/build_rules.tres`. Các chỉ số PK có dữ liệu và hiển thị trong bảng Nhân vật để dùng khi có đối kháng. Mọi con số là mức khởi điểm để thử.

| Nhóm | Chỉ số | Tác dụng | Nguồn chính | Giới hạn |
|---|---|---|---|---:|
| Tấn công | Công thể thuật | Sát thương vật lí: đấm, đá, vũ khí | Cấp, Sức mạnh, đồ Thân, Tay, Nhẫn, ngọc | |
| Tấn công | Công chú thuật | Sát thương phép: chú lực, thức thần, đinh nổ | Cấp, Tinh thần, trang bị trừ đồ Chân, ngọc | |
| Tấn công | Tốc đánh | Rút ngắn đòn thường | Nhanh nhẹn, đồ Tay, Chân, ngọc | 200% |
| Tấn công | Chí mạng | Cơ hội gây sát thương chí mạng | Nhanh nhẹn, đồ Tay, Nhẫn, ngọc | 60% |
| Tấn công | Sát thương chí mạng | Gốc 200% | Đồ Đầu, Bùa, Nhẫn, ngọc | 300% |
| Tấn công | Xuyên thủ | Bỏ qua một phần cả hai loại thủ | Sức mạnh, đồ Tay, Bùa, ngọc | 50% |
| Tấn công | Chính xác | Trừ thẳng vào Né tránh của đối thủ | Đồ Đầu | 30% |
| Tấn công | Sát thương lên quái | Chỉ tính với quái thường và tinh anh | Ngọc | 9% |
| Tấn công | Sát thương lên boss | Chỉ tính với boss | Ngọc | 9% |
| Tấn công | Sát thương lên người chơi | Chỉ tính trong PK | Ngọc | 9% |
| Sống sót | HP | | Cấp, Thể lực, trang bị, ngọc | |
| Sống sót | Thủ thể thuật | Giảm sát thương vật lí | Cấp, trang bị, ngọc | 60% |
| Sống sót | Thủ chú thuật | Giảm sát thương phép | Cấp, trang bị, ngọc | 60% |
| Sống sót | Giảm sát thương | Giảm mọi loại, tính sau thủ | Thể lực | 30% |
| Sống sót | Né tránh | Tránh hẳn đòn đánh | Nhanh nhẹn, đồ Chân, ngọc | 35% |
| Sống sót | Hút máu | Hồi HP theo sát thương gây ra | Chỉ từ đồ Tay, Nhẫn và ngọc | 5% |
| Sống sót | Hồi HP | Hồi mỗi 5 giây | Thể lực, đồ Thân | 3% HP |
| Khống chế | Hiệu lực khống chế | Kéo dài choáng, trói, làm chậm | Tinh thần, Bùa, ngọc | +50% |
| Khống chế | Kháng khống chế | Rút ngắn khống chế phải nhận | Thể lực, đồ Đầu, Thân, Chân, ngọc | 60% |
| Tiện ích | CE và hồi CE | Dùng chiêu | Tinh thần, Bùa, ngọc | |
| Tiện ích | Giảm hồi chiêu | Không áp dụng cho Lãnh địa | Tinh thần, đồ Chân, Bùa, Nhẫn, ngọc | 40% |
| Tiện ích | Tốc chạy | | Đồ Chân, một ít từ Nhanh nhẹn | +30% |

**Chỉ số gốc của từng class ở cấp 1 → cấp 80, chưa có đồ và điểm tiềm năng**

| Chỉ số | Yuji | Megumi | Nobara | Panda |
|---|---:|---:|---:|---:|
| HP | 110 → 1.153 | 90 → 943 | 75 → 786 | 150 → 1.572 |
| Công thể thuật và Công chú thuật | 11 → 110 | 9 → 90 | 14,5 → 145 | 7 → 70 |
| Thủ thể thuật và Thủ chú thuật | 11 → 110 | 8,5 → 85 | 7,5 → 75 | 15 → 150 |
| Tốc đánh | 120% | 95% | 100% | 80% |
| Né tránh | 6% | 5% | 5,25% | 3,5% |
| Chí mạng / sát thương chí mạng | 5% / 200% | 5% / 200% | 20% / 230% | 5% / 200% |
| Đòn thường | Thể thuật | Thể thuật | Nửa thể thuật, nửa chú thuật | Thể thuật |
| Tỷ trọng chú thuật trong chiêu | 65% | 80% | 80% | 40% |

- HP nhân hệ số C01 với công thức hiện có, 100 HP ở cấp 1 và 12 HP mỗi cấp. Công hiện chưa tăng theo cấp, cần bổ sung.
- Hai bên cùng cấp, thủ ở mức 100% giảm 30% sát thương. Thay phép trừ thẳng hiện nay bằng tỷ lệ phần trăm để thủ không vô hiệu hóa đòn nhanh.
- Mỗi loại quái có Thủ thể thuật và Thủ chú thuật khác nhau, nên một cách cộng điểm không tối ưu ở mọi bãi.
- Hút máu giảm một nửa trong PK và còn một phần ba với đòn diện rộng.
- Trong PK, lần khống chế thứ hai trong 10 giây chỉ còn nửa thời gian, từ lần thứ ba thì miễn nhiễm 5 giây. Boss không bị choáng hay trói, chỉ chịu nửa hiệu lực làm chậm.

<a id="c04"></a>
## C04 · Điểm tiềm năng theo phong cách chơi

**Trước khi đổi công thức** · Mỗi điểm Sức mạnh cộng 1 vào mọi cú đấm, trong khi combo gốc chỉ gây 10, 12, 15. Dồn đủ 237 điểm ở cấp 80 làm đòn thường mạnh gấp khoảng 20 lần. CE hồi 10 mỗi giây trong khi dùng liên tục cả bốn chiêu chỉ tốn khoảng 5,2, nên Tinh thần có ít tác dụng.

Giữ bốn tiềm năng và 3 điểm mỗi cấp. Mỗi điểm cộng theo **phần trăm**:

| Tiềm năng | Mỗi điểm hiệu lực |
|---|---|
| Sức mạnh | +1% Công thể thuật, +0,12% Xuyên thủ |
| Thể lực | +1% HP, +0,1% Giảm sát thương, +0,25% Kháng khống chế |
| Nhanh nhẹn | +0,55% Tốc đánh, +0,15% Chí mạng, +0,12% Né tránh, +0,1% Tốc chạy |
| Tinh thần | +1% Công chú thuật, +0,15% Giảm hồi chiêu, +3 CE, +0,25% Hiệu lực khống chế |

**1. Hiệu lực giảm dần** · Trong mỗi tiềm năng, điểm 1–80 tính 100%, điểm 81–160 tính 60%, từ điểm 161 tính 30%. Giao diện hiện rõ mức đang nhận.

**2. Mốc mở khả năng** · Tính theo số điểm đã cộng. Với 237 điểm chỉ lấy được một mốc 120, nên phải chọn.

| Mốc | Sức mạnh | Thể lực | Nhanh nhẹn | Tinh thần |
|---|---|---|---|---|
| 40 | Đòn cuối combo +20% sát thương | Hồi 1% HP mỗi 5 giây | Trúng 5 đòn liên tiếp: +10% Tốc chạy trong 3 giây | Hồi CE +20% |
| 80 | +10% Xuyên thủ | +15% Kháng khống chế | Chí mạng giảm 0,5 giây hồi chiêu, tối đa một lần mỗi giây | +15% Hiệu lực khống chế |
| 120 | +15% sát thương lên mục tiêu dưới 30% HP | Dưới 30% HP: khiên bằng 15% HP, hồi 60 giây | 15% cơ hội đánh thêm một nhát bằng 60% sát thương | 10% cơ hội chiêu không vào hồi chiêu, trừ Lãnh địa |

**3. Đặc điểm class** · Panda nhận thêm 0,6% Công thể thuật từ mỗi điểm Thể lực, nên dạng trâu vẫn đánh được. Thức thần của Megumi dùng Công chú thuật. Kính Đình Quyền và Hắc Thiểm của Yuji gây cả hai loại sát thương.

**4. Đổi cách cộng** · Tẩy điểm miễn phí tới cấp 30, sau đó tốn Yên. Từ cấp 40 có hai bộ điểm lưu sẵn, ví dụ một bộ treo máy và một bộ PK. Chỉ đổi khi không giao chiến. Có nút cộng theo gợi ý cho người không muốn tự tính.

**Khi triển khai** · Giữ ID `strength`, `vitality`, `agility`, `spirit`. Save cũ được hoàn toàn bộ điểm một lần vì ý nghĩa đã đổi. Hạ hồi CE gốc xuống khoảng 5 mỗi giây và cân lại máu quái cùng lúc với công thức mới.

<a id="c05"></a>
## C05 · Cách cộng gợi ý

Ở cấp 80 có 237 điểm. Thứ tự: **Sức mạnh / Thể lực / Nhanh nhẹn / Tinh thần**. Phần trăm so với cách chia tốt nhất của cùng class và cùng mục tiêu.

| Class | Treo máy | Kiểu chơi khác | Săn boss | PK |
|---|---|---|---|---|
| Yuji | Liên hoàn 150/0/80/7 | Chú quyền, treo máy: 80/0/80/77 (94%) | 80/30/120/7 | 80/120/30/7 |
| Megumi | Hỗn hợp 80/0/80/77 | Thức thần, treo máy: 30/0/80/127 (96%) | 40/60/80/57 (94%) | 40/120/0/77 (98%) |
| Nobara | Hỗn hợp 80/0/80/77 | Nổ chú lực, treo máy: 0/0/80/157 (99%) | 0/70/80/87 | 0/80/80/77 |
| Panda | Đấm nặng 150/0/80/7 | Lì đòn, PK: 40/170/20/7 (93%) | 80/70/80/7 (94%) | 80/120/30/7 |

**Dồn hết vào một tiềm năng** chỉ đạt mức sau, tính theo lựa chọn dồn tốt nhất:

| Mục tiêu | Yuji | Megumi | Nobara | Panda |
|---|---:|---:|---:|---:|
| Treo máy | 77% | 80% | 82% | 77% |
| Săn boss | 62% | 65% | 70% | 68% |
| PK | 61% | 68% | 61% | 76% |

Đây là kết quả mô phỏng bằng công thức, thử mọi cách chia theo bước 10 điểm, chưa phải đo trong game. Mô hình giả định cùng cấp, chưa có đồ ngoài mức hút máu cố định và chưa tính khống chế do mình gây ra, CE hay từng cặp khắc chế. Nhanh nhẹn khoảng 80 điểm còn xuất hiện trong đa số cách cộng, nên theo dõi thêm khi thử.

<a id="c06"></a>
## C06 · Trang bị và dòng chỉ số

**Trạng thái** · Dòng phụ lấy từ `world/equipment/equipment_affixes.tres`. Phần trăm từ đồ và ngọc **cộng chung** với tiềm năng cùng loại. Người đã dồn nhiều Sức mạnh sẽ lợi hơn khi tìm chí mạng, tốc đánh hoặc xuyên thủ thay vì thêm Công thể thuật.

Mỗi món có một **chỉ số chính** cố định theo ô và các **dòng phụ** ngẫu nhiên.

| Ô | Chỉ số chính | Dòng phụ có thể ra |
|---|---|---|
| Đầu | Thủ chú thuật | Hai loại thủ, HP, Kháng khống chế, Công chú thuật, Sát thương chí mạng, Chính xác |
| Thân | HP | HP, Hai loại thủ, Kháng khống chế, Hồi HP, Công thể thuật, Công chú thuật |
| Tay | Công thể thuật hoặc Công chú thuật | Hai loại công, Tốc đánh, Chí mạng, Xuyên thủ, Hút máu |
| Chân | Thủ thể thuật | Né tránh, Hai loại thủ, HP, Kháng khống chế, Tốc đánh, Giảm hồi chiêu, Tốc chạy |
| Bùa | CE | Công chú thuật, Giảm hồi chiêu, Sát thương chí mạng, Xuyên thủ, Hai loại thủ, Hiệu lực khống chế, Hồi CE |
| Nhẫn | Công thể thuật hoặc Công chú thuật | Chí mạng, Sát thương chí mạng, Hút máu, Giảm hồi chiêu, HP, Hai loại công |

| Độ hiếm | Thường | Không phổ biến | Hiếm | Sử thi | Huyền thoại | Thần thoại |
|---|---:|---:|---:|---:|---:|---:|
| Dòng phụ của đồ mới | 0 | 1 | 2 | 3 | 4 | 5 |
| Chất lượng dòng theo mức tối đa của bậc cấp | — | 50–70% | 55–80% | 60–90% | 70–100% | 85–100% |
| Lỗ mở sẵn | 0 | 0 | 1 | 1 | 2 | 3 |
| Tổng lỗ tối đa | 6 | 6 | 6 | 6 | 6 | 6 |

**Mức tối đa của một dòng phụ** · Mức dưới đây ứng với bậc 80. Mức gốc của bậc 1 bằng 60% và tăng theo bậc trang bị. Mỗi phẩm lấy một khoảng ngẫu nhiên theo bảng trên. Đồ Thần thoại cũ giữ bốn dòng cho đến khi tẩy.

| Dòng | Tối đa | Dòng | Tối đa |
|---|---:|---|---:|
| Công thể thuật / Công chú thuật | 10% | HP | 9% |
| Tốc đánh | 9% | Hai loại thủ | 12% |
| Chí mạng | 3% | Né tránh | 3% |
| Sát thương chí mạng | 15% | Hút máu | 0,8% |
| Xuyên thủ | 7% | Giảm hồi chiêu | 5% |
| Kháng khống chế / Hiệu lực khống chế | 12% | Chính xác | 5% |
| Hồi CE | 12% | Hồi HP / Tốc chạy | 0,3% / 4% |
| Sát thương lên quái | 1,5% | Sát thương lên boss | 1,5% |

Hai dòng sát thương lên quái và boss bắt đầu từ Huyền thoại. Từng ô có nhóm dòng riêng trong [bảng phẩm](../../world/equipment/equipment_affixes.tres). Khi tẩy, khóa dòng cũ muốn giữ nếu dòng đó không còn rơi ở phẩm hiện tại.

- Một món không có hai dòng giống nhau.
- Cường hóa chỉ tăng chỉ số chính. Mốc +5, +10 và +15 nâng một dòng phụ ngẫu nhiên thêm 10%.
- Tẩy dòng tốn Yên và Mảnh nguyền, được khóa một dòng muốn giữ.
- Đồ chia theo khoảng 10 cấp, khớp với phó bản và giải đấu.
- Thiết lập Auto thêm bộ lọc tự phân giải theo độ hiếm và dòng phụ, tránh đầy túi khi treo máy.
- Đồ theo bộ làm sau. Tên bộ lấy từ Jujutsu Kaisen và cần người dùng duyệt.

**Kết quả mô phỏng** · Trong ba mục tiêu treo máy, boss và PK, một dòng tối đa tăng khoảng 1–5,5% sức mạnh nếu hợp cách chơi. Ngoại lệ là Hút máu với Nobara khi treo máy, khoảng 7%. Mặc bộ đồ tối ưu cho cách chơi khác đạt 80–100% so với đồ đúng cách chơi. Chênh rõ nhất khi đổi giữa treo máy và PK.

<a id="c07"></a>
## C07 · Ngọc khảm

Mọi phẩm có tối đa 6 lỗ, gồm cả lỗ mở sẵn. Mở **Túi đồ → chọn món → Đục lỗ / Khảm ngọc** hoặc vào thẻ tương ứng trong Cường hóa. Chọn dấu + rồi xem phí và xác suất trước khi xác nhận. Tỉ lệ thành công cho lỗ 1 đến 6 lần lượt là 100%, 90%, 75%, 60%, 40% và 25%. Phí gốc phụ thuộc phẩm và cấp nguồn. Lỗ tự đục thứ hai tốn gấp đôi phí gốc, thứ ba gấp ba và cứ thế tăng. Trượt mất phí, giữ lỗ và ngọc cũ. Thử lại cùng lỗ tốn cùng mức phí. Không hoàn phí khi phân giải. Ngọc có cấp 1–10, ba viên cùng loại và cùng cấp ghép thành một viên cấp kế tiếp. Mỗi cấp cho 10% mức tối đa.

| Nhóm | Ngọc | Cấp 10 | Hợp với |
|---|---|---:|---|
| Theo mục tiêu | Sát thương lên quái | 3% | Treo máy |
| Theo mục tiêu | Sát thương lên boss | 3% | Săn boss, phó bản |
| Theo mục tiêu | Sát thương lên người chơi | 3% | PK, giải đấu |
| Tấn công | Công thể thuật / Công chú thuật | 5% | Theo loại sát thương chính |
| Tấn công | Tốc đánh | 4,5% | Đòn thường |
| Tấn công | Chí mạng / Sát thương chí mạng | 1,5% / 7,5% | Nobara |
| Tấn công | Xuyên thủ | 3,5% | Đối thủ thủ cao |
| Sống sót | HP / Giáp (hai loại thủ) | 4,5% / 6% | Boss, PK |
| Sống sót | Hút máu | 0,4% | Treo máy lâu, class ít máu |
| Sống sót | Né tránh | 1,5% | Yuji |
| Khống chế | Kháng khống chế / Hiệu lực khống chế | 6% | PK |
| Tiện ích | Giảm hồi chiêu / Hồi CE | 2,5% / 6% | Megumi, dạng chú thuật |

- **Mỗi món không khảm hai viên cùng loại. Cả người chỉ có tác dụng tối đa ba viên cùng loại.** Một bộ sáu món mở đủ 36 lỗ cần ít nhất 12 loại để mọi viên đều có tác dụng.
- Tháo ngọc không làm vỡ ngọc, chỉ tốn Yên.
- Một ngọc cấp 10 cần 19.683 viên cấp 1. Nếu quái rơi ngọc với tỉ lệ 5%, treo 24/24 mất khoảng 10 ngày mỗi viên. Ngọc cấp 7 chỉ mất khoảng 9 giờ mà đã đạt 70% sức mạnh.
- Giải đấu có thể giới hạn cấp ngọc theo khoảng cấp nhân vật.

**12 ngọc gợi ý** · Mỗi loại ba viên. Tăng khoảng 26–36% sức mạnh trong mô phỏng.

| Cách chơi | Bốn loại ngọc |
|---|---|
| Yuji treo máy | Lên quái, Tốc đánh, Công thể thuật, Xuyên thủ |
| Megumi thức thần | Lên quái, Giảm hồi chiêu, HP, Công chú thuật |
| Nobara nổ chú lực | Lên quái, Hút máu, Công chú thuật, Giảm hồi chiêu |
| Panda lì đòn PK | Lên người chơi, Tốc đánh, Giáp, Công thể thuật |

Icon ngọc trong `world/ui/art/socket_gem.png` dùng ImageGen tích hợp. Mô tả tạo ảnh dùng một tinh thể ngọc trắng đục có mặt cắt, vết mực và ánh chú lực xanh nhạt, buộc bằng giấy phong ấn và dây đỏ sẫm trên nền trong suốt. Biến thể loại ngọc dùng màu và tên trong game. [Mẫu tham khảo họa tiết chú vật](https://jujutsukaisen.jp/goods/goods5634.php)

**Thứ tự triển khai** · Công thức C03 và tiềm năng C04 trước, tiếp theo là nhánh kỹ năng C08, dòng phụ C06, cuối cùng là ngọc C07. Dòng phụ cần lưu từng món riêng, vì save hiện chỉ giữ một ID cho mỗi loại đồ. Đồ cũ giữ nguyên cấp cường hóa và nhận dòng phụ một lần khi chuyển save.

<a id="c08"></a>
## C08 · Nhiều cách build cho cùng một class

**Trạng thái** · Nhánh Yuji hoạt động từ cấp kỹ năng 5. Nhánh Megumi có dữ liệu để tích hợp khi class này chơi được từ đầu. Các bảng đối kháng và nội dung theo dải cấp định hướng cho các giai đoạn sau.

**Kết quả mô phỏng** · Với quái thường, 124–255 trong 2.600 cách chia điểm đạt từ 90% mức tốt nhất, nên người chơi có khoảng rộng để cộng khác nhau. Nhưng khi quái đổi kháng, Yuji mang cách cộng cũ vẫn đạt 98–100%, Megumi và Nobara 90–100%. Chỉ quái đánh đau mới buộc Yuji, Megumi và Panda đổi rõ, còn 86–88%. Vì vậy **chỉ số thôi chưa đủ, cần lựa chọn làm đổi cách đánh**.

**1. Nhánh kỹ năng** · Mỗi chiêu chọn một trong hai nhánh khi đạt cấp kỹ năng 5. Bốn chiêu cho 16 cách phối. Đổi nhánh cùng lúc với tẩy điểm và lưu trong bộ điểm ở C04.

| Class | Chiêu | Nhánh A | Nhánh B |
|---|---|---|---|
| Yuji | Ảnh Trảm | Tăng 25% bán kính vùng chém | Giữ vùng chém và cộng 60% sát thương lên mục tiêu chính |
| Yuji | Kính Đình Quyền | Nhịp chú lực trễ mạnh hơn | Nhịp trễ làm chậm mục tiêu |
| Yuji | Hắc Thiểm | Trúng thì tăng chí mạng trong vài giây | Mạnh hơn lên mục tiêu thấp máu |
| Yuji | Chú lực | Tăng sát thương | Giảm sát thương nhận và hồi HP |
| Megumi | Ngọc Khuyển | Hai con đánh hai mục tiêu | Cùng cắn mục tiêu đã khóa |
| Megumi | Cóc | Gom rộng hơn | Trói lâu hơn |
| Megumi | Nue | Sét lan rộng | Dồn vào một mục tiêu và làm chậm |
| Megumi | Chú lực | Cường hóa thức thần | Cường hóa bản thân |

Nobara và Panda làm theo cùng khuôn khi có bộ chiêu. Hai nhánh của một chiêu phải ngang nhau ở ít nhất một mục tiêu và không nhánh nào hơn ở mọi mục tiêu.

**2. Lựa chọn phải đánh đổi** · Chỉ có một mốc 120. Mỗi loại ngọc tối đa ba viên. Ngọc theo mục tiêu chỉ mạnh ở treo máy, boss hoặc PK, không mạnh ở cả ba.

**3. Nội dung đòi hỏi khác nhau** · Mỗi khoảng cấp có đủ ba loại thử thách.

| Thử thách | Build có lợi |
|---|---|
| Đàn quái đông, ít máu | Đánh lan, hồi chiêu nhanh |
| Quái ít con, đánh đau | Thể lực, hút máu, né tránh |
| Boss một mục tiêu, có pha khống chế | Dồn sát thương, kháng khống chế |

**4. Khắc chế theo build trong PK**, không chỉ theo class

| Build | Lợi thế trước | Yếu trước |
|---|---|---|
| Dồn sát thương nhanh | Build ít máu, né tránh thấp | Trâu, kháng khống chế |
| Trâu, phản công | Dồn sát thương nhanh | Xuyên thủ, đánh lâu |
| Né tránh, tốc đánh | Đòn chậm, ít chính xác | Chính xác, đòn diện rộng, khống chế |
| Khống chế | Đòn chậm, ít kháng | Kháng khống chế cao |

**5. Được thử thoải mái** · Tẩy điểm rẻ và lưu nhiều bộ. Gợi ý cộng điểm luôn đưa ra ít nhất ba cách chơi, không chỉ một cách tốt nhất.

**Tiêu chí đạt** · Mỗi class có ít nhất ba build khác hẳn nhau, cùng đạt từ 90% mức tốt nhất ở một mục tiêu. Không build nào đứng đầu cả treo máy, boss và PK. Khi có người chơi thật, nếu một build chiếm hơn 40% số người của class thì cân lại.

<a id="m01"></a>
## M01 · Megumi Fushiguro

**Chuyển động trong game** · Megumi dùng [sáu tranh toàn thân](../../characters/megumi/source/) và [chuyển động theo khớp](../../characters/megumi/moves.gd). Đấm, lên gối và đá luân phiên chạm mục tiêu ở giây 0,18 khi tốc độ đánh cơ bản. Megumi kết ấn trước ngực khi gọi Ngọc Khuyển, hạ thấp khi gọi Cóc, nâng tay khi gọi Nue, vận lực với hai tay mở rộng và đẩy ấn về trước khi gọi Ma Hư La.

**Bản phác thảo ban đầu** · [Xem thử 10 chuyển động](megumi-animation.html) · [Bảng 16 tư thế](megumi-poses.png) · [Lệnh ImageGen](megumi-poses-prompt.txt)

Các chuỗi dùng chung khung chuẩn bị và thu thế. Nhịp chuyển động chỉ để xem thử. Khi tích hợp, giữ thời điểm gây sát thương theo M02 và kiểm tra lại thủ ấn từng chiêu với ảnh mẫu.

**Đề xuất thiết kế** · Học sinh năm nhất Cao chuyên Tokyo, sử dụng Thập Chủng Ảnh Pháp. Người chơi điều khiển Megumi ở tầm trung, chọn vị trí để gom đàn và quyết định lúc tiêu chú lực (CE). Khi bị áp sát, Megumi phải tự kéo giãn khoảng cách.

- **Cấp 1** lấy 100 HP và 100 CE từ [growth.tres](../../world/progression/growth.tres) làm gốc. Megumi bắt đầu với 90 HP và 100 CE. Không nhân hệ số máu lần nữa khi mặc đồ.
- **Thức thần** dùng chung mục tiêu và chủ sở hữu với Megumi. Chỉ Ngọc Khuyển tồn tại lâu, tự tấn công trong thời hạn và thu hút quái thường. Các thức thần khác xuất hiện trong một đòn. Boss và người chơi không bị ép đổi mục tiêu.
- **Tạo hình** · [Bản phác thảo pixel art](megumi-concept.png) theo bốn ảnh mẫu người dùng gửi, gồm Megumi đứng thủ và đưa tay thi triển, Ngọc Khuyển đen, Ngọc Khuyển trắng và Nue. Hai màu là mẫu ngoại hình, ô 1 vẫn chỉ gọi một thức thần mỗi lần. Mẫu bổ sung cho ô 2 là Cóc xanh có cánh trắng, bụng màu kem và dấu tròn. Trước khi tích hợp, chỉnh tay kết ấn sát mẫu cổ tay bắt chéo, kiểm tra tỷ lệ với Yuji và neo chân ở kích thước chơi.

![Megumi, cặp Ngọc Khuyển và Nue](megumi-concept.png)

<details>
<summary>Lệnh tạo bản phác thảo bằng ImageGen tích hợp</summary>

Create a transparent pixel-art character design sprite sheet for a side-view 2D RPG. Use the four uploaded Megumi references for subject and costume and the final pink-haired Yuji game atlas ONLY as style reference for pixel size, proportions (3 heads tall), dark outlines, upper left lighting and camera. Do not draw Yuji. Landscape 3:2. Exactly five separated complete sprites with generous transparent margins. Top row: two same-size full-body Megumi Fushiguro sprites, both facing screen right in three quarter profile. Left is a standing ready stance, feet apart, knees slightly bent, hands relaxed. Right is casting, feet planted, arms extended with wrists crossed and fingers spread as in fourth reference. Both have angular serious eyes, unruly sharply radiating spiky blue-black hair, high folded dark indigo collar with two tiny offset gold buttons, matching navy trousers cropped above black socks and ochre brown ankle boots. No scarf. Bottom row three isolated creatures all facing screen right: left a snarling charcoal black Divine Dog with golden eye and red forehead mark, center a white Divine Dog with red forehead mark, right a flying rust orange Nue with pale gray skeletal mask, golden eyes and raised outspread feathered wings. Whole bodies, tails, paws and wing tips in frame. Pixel clusters like a classic arcade beat em up, bold stepped black contours, simple 3-5 tones per material, precise square pixels, consistent scale, no gradients. Completely transparent, no floor shadows, no effects, no text, labels, lines, panels, logos or signature.

</details>

<a id="m02"></a>
## M02 · Bộ kỹ năng đề xuất

**Khóa mục tiêu trong sân tập** · Bấm người rơm để khóa, Tab để đổi, Esc để bỏ khóa. Space tự áp sát mục tiêu đã khóa rồi đánh. Di chuyển để hủy áp sát. Ngọc Khuyển và Ma Hư La đuổi theo mục tiêu mới. Cóc gom quanh điểm đã chọn. Nue theo người rơm đã khóa lúc ra chiêu đến khi sét chạm. Ô 4 luôn cường hóa Megumi. Khi không khóa, các chiêu tự chọn theo bảng dưới. F3 bật hoặc tắt vòng phạm vi trong bản debug.

[Xem GIF combo trong sân tập](megumi-current-combat.gif) · Thể thuật → Chú lực → Song Khuyển → Cóc → Nue → Ma Hư La.

![Sáu biểu tượng kỹ năng Megumi](../../characters/megumi/skills.png)

Hàng trên gồm Thể thuật, Ngọc Khuyển và Cóc có cánh. Hàng dưới gồm Nue, Truy kích và Megumi kết ấn. Sân tập dùng hình kết ấn cho ô 4 Chú lực. Truy kích tự kích hoạt trong combo.

Giữ viền bạc mảnh, nền xanh đen và vệt chú lực xanh lam sáng theo ảnh tham khảo. Ở đường kính 72 px, phân biệt Ngọc Khuyển bằng đầu chó nhìn nghiêng và Truy kích bằng móng vuốt lao thẳng. Đòn thường dùng đường kính 120 px. Đây là bản phác thảo. Trước khi đưa vào HUD, căn lại tâm từng vòng và đối chiếu thủ ấn lãnh địa với ảnh đúng cảnh S09.

<details>
<summary>Lệnh tạo biểu tượng bằng ImageGen tích hợp</summary>

Design one polished original game HUD icon sheet. Use the attached Yuji and Megumi panels ONLY as visual style guidance for the small circular skill buttons and the third still as the winged toad model. No scene or interface outside icons. Transparent landscape 3:2 canvas with EXACTLY SIX equally sized round medallions in a precisely aligned 3-column by 2-row grid, centers at 1/6, 1/2, 5/6 width and 1/4, 3/4 height, diameter 88% of one cell. Thin smooth gunmetal silver rims, deep midnight navy interiors with bold flowing turquoise and electric cyan cursed energy, crisp stylized anime cel shading with dramatic diagonals, dark ink shapes, high contrast. Each miniature should read at 64px. Use one prominent subject filling each disk. No details outside circles. TOP LEFT: a close-up bare clenched human fist punching diagonally up-right out of a navy uniform sleeve, cyan speed trails. TOP MIDDLE: close profile of snarling black wolf Divine Dog head facing right, triangular ears, red forehead mark, single yellow eye, white fangs, curling cyan shadow. TOP RIGHT: olive green winged toad with bulging pale eyes with black slit pupils, cream belly and small white feathered wings like image three, shooting a curled pink tongue toward right. BOTTOM LEFT: Nue, a russet orange feathered owl monster with a pale grey skull mask, sharp golden eyes, outstretched wings diving through a cyan lightning bolt. BOTTOM MIDDLE: dynamic foreshortened black wolf pouncing forward with one huge extended paw, three parallel broad diagonal glowing cyan claw slashes dominate the foreground, unlike profile above. BOTTOM RIGHT: Chimera Shadow Garden domain, waist-up spiky black haired Megumi in dark high collar uniform forming a hand seal at chest, black liquid shadow waves rising on both sides from rippling dark water, backlit by vivid luminous turquoise. No type, letters, labels, watermark, logos, numbers or decoration outside the circular icons. Keep all six circles fully visible.

</details>

Giữ một đòn thường và bốn ô như [hồ sơ chiến đấu hiện tại](../../characters/yuji/combat.tres). Các con số dưới đây là giá trị khởi điểm để thử. 100% ATK là một lần sức tấn công của Megumi sau hệ số class, trước phòng thủ mục tiêu.

| Phím | Chiêu | CE | Hồi | Tác dụng |
|---|---|---:|---:|---|
| Space | Thể thuật | 0 | Theo tốc độ đánh | Đánh gần 100% ATK vào một mục tiêu. Dùng khi cạn CE hoặc cần phá giáp bằng đòn thường. |
| 1 | Ngọc Khuyển | 12 | 12 giây khi bị hạ | Hắc Khuyển đánh dấu và cắn 50% ATK. Bạch Khuyển cắn 40% ATK. Nếu không có quái phụ, cả hai vồ từ hai phía. Khi gọi đàn mới vào boss sau Eishu, dạng Hồn cắn 60% ATK lên boss. |
| 2 | Cóc | 8 | 6 giây | Chọn tâm tại dấu Ngọc Khuyển hoặc mục tiêu gần nhất. Gom tối đa 3 mục tiêu khác trong bán kính 520 về quanh tâm trong 0,30 giây. Cả nhóm chịu 60% ATK một lần và bị trói tại chỗ trong 2 giây. |
| 3 | Nue | 18 | 10 giây | Báo trước 0,6 giây rồi gây 160% ATK trong bán kính 280. Ưu tiên tâm vừa gom trong 3 giây, sau đó dùng dấu Ngọc Khuyển hoặc mục tiêu gần nhất. |
| 4 | Chú lực | 25 | 60 giây | Bật hào quang trong 60 giây dù không có mục tiêu. Tăng 30% sát thương cho thể thuật, thức thần và Truy kích như hệ số Chú lực cơ bản của Yuji. |
| Tự động | Ngọc Khuyển · Truy kích | 0 | Theo Nue | Khi sét đánh trúng mục tiêu còn dấu Ngọc Khuyển, Ngọc Khuyển vồ thêm một lần gây 200% ATK lên mục tiêu đó. |

**Thử tại sân tập** · Chạy `./play.ps1 -Megumi`, bấm 4 → 1 → 2 → 3. Tổng chi phí 63 CE trước hồi phục. Có thể lùi ra xa sau khi đánh dấu. Viền xanh báo chiêu đang chờ. Nhấn R để đặt lại toàn bộ.

[Bảng chuyển động Ngọc Khuyển và Cóc](../../characters/megumi/dog_toad.png) · [Lệnh ImageGen](megumi-dog-toad-prompt.txt)

[Tám tư thế bay của Nue](../../characters/megumi/nue.png) · [Lệnh ImageGen](megumi-nue-prompt.txt)

Nue bay lên từ phía Megumi, phóng sét ở giây 0,28 rồi bổ xuống và bay lên. Đầu tia sét đi theo cung cong, chạm mục tiêu ở giây 0,60. Vệt sáng tan dần sau khi chạm. Ngọc Khuyển vồ theo cung parabol. Lưỡi Cóc chạm đích ở giây 0,18 rồi căng dần khi gom mục tiêu.

Ba hàng đầu là tư thế chờ, chạy, lấy đà, vồ, khép hàm và tiếp đất của Ngọc Khuyển. Đòn cắn gây sát thương ở khung khép hàm. Hàng cuối là Cóc có cánh. Lưỡi cuốn quanh thân từng mục tiêu còn sống và nhả khi hết trói, kể cả khi Megumi đã dùng chiêu khác.

**Farm tự động ở Rừng trúc** · F6 dùng bộ chiêu Megumi, Q bật hoặc tắt Auto. EXP và vật phẩm thuộc nhân vật hiện tại. Rời rừng hoặc bị hạ sẽ về Yuji. Sân tập tách riêng, không nhận EXP.

**HP thức thần** · Hắc Khuyển có 60% HP tối đa của chủ, Bạch Khuyển 50%, Cóc 80%, Nue 40%, Ma Hư La 250%. Hiện thanh máu khi bị thương. Khi cạn HP, thức thần thu về bóng. Mỗi sói hồi 12 giây riêng, Cóc 18 giây, Nue 20 giây, Ma Hư La 180 giây. Gọi lại tốn CE. Sói còn sống tiếp tục cắn. Cóc và Nue đi theo chủ, dùng lại chiêu theo bảng trên và giữ HP hiện tại. Ma Hư La vẫn chịu giới hạn nghi thức 15 giây. Quái có thể đánh thức thần đứng gần hơn chủ. Đòn đập của boss gây sát thương lên mọi thức thần trong vùng.

**Chọn mục tiêu** · Trong bán kính Auto, ưu tiên quái sống gần nhân vật nhất theo khoảng cách mặt đất. Khóa tay được ưu tiên. Lần đầu làm nhiệm vụ dọn rừng, ưu tiên điểm chưa dọn gần nhất để tránh lặp ở quái vừa hồi sinh. Sau khi hoàn thành, xét cả quái hồi sinh. Không đổi sang nhóm đông hơn hoặc quái xa chỉ vì còn EXP. Khi HP còn 48% trở xuống, Auto tìm đường rời boss nếu điểm rút nằm trong bán kính. Đủ 82% HP mới ưu tiên boss trở lại.

Cóc chỉ gom khi có nhiều mục tiêu và Nue sắp sẵn sàng. Khi thiếu CE, Megumi áp sát để đánh thường. Mục tiêu chết giữa đường sét thì Nue tìm quái sống quanh điểm cũ. Ma Hư La tự triệu hồi khi boss còn nhiều máu và đủ 80 CE. Boss chịu sát thương của Cóc nhưng không bị kéo hoặc trói. Khi rảnh tay, Megumi tìm đường tránh vùng đập của boss trong phạm vi Auto.

**Tính sát thương** · Sân tập dùng người rơm với hệ số mục tiêu trung tính, làm tròn từng đòn. Với Chú lực, Nue gây 21 thay vì 16, Truy kích gây 26 thay vì 20. Hệ số quái thường và PK ở C02 dành cho bản triển khai sau.

<a id="m03"></a>
## M03 · Mốc cốt truyện

Theo [storyboard chính](JJK-Storyboard.json), tuyến truyện hiện tại theo góc nhìn Yuji. Đề xuất cho chọn Megumi khi tạo nhân vật và dùng bộ chiêu riêng trong gameplay. Giữ các cảnh kể gốc và ghi rõ góc nhìn khi chuyển cảnh. Không sinh thêm một Megumi chiến đấu bên cạnh người chơi.

| Mốc | Sự kiện trong storyboard | Áp dụng cho Megumi |
|---|---|---|
| S01 → H0 | Megumi phát hiện niêm phong bị xé. Sau cảnh mái trường mở bài tập. | Có sẵn Space và 4 ô cơ bản. Bài tập Gojo yêu cầu Cóc rồi Nue thay cặp chiêu Yuji. Bỏ qua cảnh vẫn chỉ mở bài một lần. |
| S03 → H2 | Megumi đi tìm Nobara. Tiếng tru báo an toàn sau 14 giây. | Giữ tiếng tru theo đồng hồ nhiệm vụ, độc lập với Ngọc Khuyển. Boss còn tối thiểu 1 HP. Vào lại tính từ đầu. |
| S07 → S08 | Megumi đấu Kamo rồi cầm cự trước Hanami. | Đề xuất dùng chuỗi Ngọc Khuyển và Nue để kích hoạt Truy kích trong cửa 2,5 giây. Khi thử lại bảo đảm đủ CE và hai chiêu sẵn sàng. |
| S09 → S10 | Megumi mở Ám Ế Đình Viên trước Finger Bearer thứ hai ở cầu Yasohachi. | Giữ lãnh địa trong cảnh kể. Ô 4 luôn là Chú lực, kể cả khi bỏ qua phim hoặc thử lại. |
| S14 → S15 | Megumi giải thích cơ chế giáp của Awasaka. | Chỉ Space phá ba lớp giáp. Thức thần và đòn bóng không phá thay. |
| S15 → S16 | Megumi mở khe thoát trong lãnh địa của Dagon. | Giữ trong cảnh kể. Xem lại không tiêu CE, không mở lại ô 4. |
| S17 → S18 | Nghi thức điều phục Ma Hư La tại giao lộ. | Đề xuất mở phím 5 sau khi hoàn thành S17. Không gây sát thương trong phim hoặc khi xem lại. Sân tập cho thử riêng, không ghi mốc truyện. |

<a id="m04"></a>
## M04 · Kiểm thử khi triển khai

- Nạp save Yuji cũ, xác nhận giữ class, trang bị, kỹ năng và tiến độ. Tạo Megumi bằng save riêng. Kiểm tra bộ lọc Triệu hồi sư và vật phẩm dùng chung.
- So thời gian dọn cùng đàn 5 quái và hạ cùng boss ở cùng cấp, ngân sách trang bị và chế độ Auto. Megumi cần dẫn đầu khi đánh đàn nhưng vẫn phải tự vượt boss.
- Thử ô 4 khi thiếu 1 CE, khi không có mục tiêu, khi hết 60 giây và khi đặt lại. Kiểm tra sát thương từng đòn và dấu sau khi đổi vị trí. Kiểm tra Nue chỉ kích hoạt Truy kích một lần.
- Chạy các mốc M03 với thao tác bỏ qua, thất bại, thử lại và tải save. Kiểm tra cả hai thứ tự hạ boss S09 đều giữ ô 4 Chú lực. Không ghi đè tiến độ Yuji.
- Khi có công thức C03–C04, thử lại các cách cộng ở C05 bằng Auto và đấu boss trong game. Dồn hết vào một tiềm năng phải kém cách chia tốt nhất ít nhất 15%.
- Kiểm tra giới hạn từng chỉ số, mốc 40/80/120, hiệu lực giảm dần ở điểm 80/81 và 160/161, tẩy điểm và save cũ được hoàn điểm đúng một lần.
- Với đồ và ngọc, kiểm tra không trùng dòng, viên thứ tư cùng loại không có tác dụng, ghép và tháo ngọc không nhân đôi hoặc làm mất vật phẩm khi lỗi ghi save.
- Khi có PK, thử từng cặp ở cùng cấp và đổi vị trí xuất phát. Kiểm tra Panda phản đòn không tạo vòng lặp và người chơi có thể bỏ qua Ngọc Khuyển để áp sát Megumi. Cặp Megumi và Nobara cùng cấp, cùng trang bị nên nghiêng nhẹ về Megumi. Mức thử ban đầu là khoảng 55% số trận.

<a id="m05"></a>
## M05 · Nghi thức Ma Hư La

[Bảng tám tư thế và bánh xe](../../characters/megumi/mahoraga.png) · [Lệnh ImageGen](mahoraga-prompt.txt)

Ma Hư La xuất hiện ở tư thế tiếp đất, lao đến cạnh nhóm mục tiêu rồi vung kiếm theo năm nhịp. Bánh xe xoay một nấc 45° khi gặp loại đòn mới ở giây 1 và 7. Các lần chặn đòn đã học giữ nguyên góc. Hết 15 giây hoặc nhấn R sẽ ẩn cả nhân vật lẫn bánh xe.

Bản thử trong sân tập mô phỏng thích nghi theo S17B. Phím **5** tiêu hao 80 trên 100 CE, duy trì 15 giây và hồi 180 giây tính từ lúc kích hoạt. Phím **4** vẫn là Chú lực. Sân tập không yêu cầu vượt S17.

**Cách thử** · Bấm **1 → 2 → 5** để đánh dấu, gom nhóm và đặt vùng đánh bán kính 360 tại tâm nhóm. Có thể di chuyển hoặc dùng chiêu khác khi nghi thức đang hoạt động. Bấm R để thử lại. Nếu bật Chú lực trước, chờ đủ 80 CE mới dùng phím 5.

| Giây | Đòn giả lập | Phản ứng | Sát thương mỗi mục tiêu trong vùng, chưa tăng cường |
|---|---|---|---:|
| 1 | Chém | Học đòn chém | 20 |
| 4 | Chém | Chặn và phản đòn | 32 |
| 7 | Lửa | Học đòn lửa | 20 |
| 10 | Lửa | Chặn và phản đòn | 32 |
| 13 | Chém | Vẫn nhớ đòn chém | 32 |

Người rơm không tấn công. Mô phỏng chỉ dùng loại đòn đến để tính phản công, không trừ HP Megumi. Hết giây 15, xóa trạng thái thích nghi và giảm 25% sát thương của Megumi cùng thức thần trong 5 giây. Mốc thời gian, sát thương và mức suy yếu là thông số thử nghiệm.
