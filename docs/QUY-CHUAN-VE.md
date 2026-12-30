# Quy chuẩn vẽ · Jujutsu Kaisen 2D

Đọc khi vẽ mới, vẽ lại hoặc duyệt hình. Việc viết mã theo [quy chuẩn coding](../QUY-CHUAN-CODING.md). Số mục giữ như trước khi tách.

- [11 · Pixel art và căn vị trí NPC](#pixel-art)
- [12 · Mọi thiết kế phải bám sát Jujutsu Kaisen](#jjk-design)
- [12a · Tìm ảnh mẫu khi chưa có](#reference-search)
- [13 · Chất lượng nhân vật, hoạt ảnh và hiệu ứng theo mẫu Yuji](#yuji-art)
- [15 · Quy trình vẽ nhân vật có chuyển động](#figure-art)
- [16 · Vẽ bản đồ không viền, màu dịu](#map-art)

<a id="pixel-art"></a>
## 11 · Pixel art và căn vị trí NPC

- Áp dụng [quy chuẩn Jujutsu Kaisen](#jjk-design) trước khi phác thảo.
- Tra [storyboard](storyboard/JJK-Storyboard.json) và ảnh mẫu. Phác thảo đúng tóc, mặt, trang phục, phụ kiện, dáng đứng và hướng nhìn. So trực tiếp với Gojo, Maki và Yuji ở kích thước chơi.
- Dùng cho nhân vật, NPC, quái và vật phẩm. Nền bản đồ theo [mục 16](#map-art), không có viền.
- Dùng PNG nền trong, viền tối liền nét, cụm pixel rõ, 3–5 sắc độ mỗi chất liệu và cùng hướng sáng. Giữ độ dày nét, tỉ lệ đầu và thân nhất quán. Không dựng nhân vật bằng ô vuông trong mã, chữ ASCII hay hình khối tạm.
- NPC dùng nét liền như nhân vật điều khiển được. Dùng [atlas sân trường](../characters/npcs/campus_npcs.tres) và [atlas nhân viên](../characters/npcs/staff.tres), khung không chồng nhau, lọc tuyến tính có mipmap, tỉ lệ đồng nhất. Chiều cao phần hiện hình của người trưởng thành chênh dưới 10% so với Yuji. Không kéo dãn riêng từng trục.
- Đặt neo ở giữa hai đế giày, sai số dọc dưới 4 đơn vị thế giới. Dùng `ZoneNpc.bind()` để đặt hình và bóng. NPC sân trường dùng `NPC_ROW_Y` và `NPC_POSITIONS`. Tên, vùng bấm, bản đồ và đích đi lấy từ cùng tọa độ. Không vẽ sẵn bóng hay tên vào ảnh.
- Thêm NPC vào `check_npc_art()` và kiểm tra bấm từ xa. Xem lại hai hướng quay, đường chân, tên và bóng ở tỉ lệ chơi trước khi bàn giao. Xem [kiểm thử](../QUY-CHUAN-CODING.md#tests).

<a id="jjk-design"></a>
## 12 · Mọi thiết kế phải bám sát Jujutsu Kaisen

- **Bắt buộc từ bản phác thảo đến bản đưa vào game**, kể cả khi vẽ lại. Áp dụng cho nhân vật, NPC, quái, boss, bản đồ, vật phẩm, trang bị, kỹ năng, hoạt ảnh, hiệu ứng, màn chuyển cảnh, giao diện, icon và họa tiết.
- Trước khi vẽ, xác định đối tượng và giai đoạn cốt truyện. Đối chiếu ảnh người dùng cung cấp, [storyboard](storyboard/JJK-Storyboard.json), [mẫu hình ảnh](storyboard/JJK-Storyboard.html) và tài nguyên đã duyệt của dự án. Thiếu ảnh thì [tự tìm trên Google](#reference-search). Chỉ [hỏi người dùng](../QUY-CHUAN-CODING.md#ask) khi đã tìm mà vẫn không xác định được tạo hình, hoặc các mẫu mâu thuẫn nhau.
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
| Nét vẽ | Đặt nhân vật cạnh Yuji ([dáng thủ](../characters/yuji/source/guard.png)) ở đúng kích thước chơi. Viền đậm đều và liền, tương phản mạnh, mảng sáng tối rõ. Trau chuốt hướng mặt, dáng tóc, bàn tay, nếp áo và giày. Không để lộ khớp ghép, viền nền hoặc mảnh ảnh từ ô bên cạnh. |
| Đứng và chạy | Mọi dáng cùng tỉ lệ, kích thước và bộ đồ. Khi thở, hai chân đứng yên. Khi chạy, hai chân luân phiên trụ, đạp đất, bật lên và tiếp đất, tay đưa ngược chân, bàn chân trụ không trượt. Tính nhịp theo [quãng đường di chuyển](../characters/yuji/run_pose.gd). |
| Ra đòn | Vẽ rõ lấy đà, chạm mục tiêu và thu đòn. Neo điểm chạm vào tay, chân bằng [`mark()`, `foot()`](../characters/yuji/figure.gd), vũ khí hoặc thức thần ở cả hai hướng. Cú lóe va chạm phải trùng nhịp gây sát thương. Khi chuyển từ chạy sang đánh rồi về thủ, giữ nguyên nét vẽ và kích thước nhân vật, tránh trượt chân. |
| Kỹ năng | Mỗi chiêu có hình dáng và nhịp riêng, đọc được lúc tụ lực, phát chiêu, va chạm và tan biến. Đặt vệt dài sau nhân vật, điểm chạm trước mục tiêu khi cần. Không để ánh sáng che mất động tác hoặc dấu hiệu cảnh báo. Xem [các khung hiệu ứng](../characters/yuji/skill_bursts.png) và [cách tách lớp](../characters/yuji/painted_skills.gd). |
| Hào quang kéo dài | Sau lúc bùng lên, ngọn lửa hoặc dòng chú lực vẫn phải đổi hình, có chuyển động bên trong và nối vòng mượt. Chiêu 4 dùng [tám khung lửa](../characters/figure/energy_aura.png) và [shader](../characters/figure/energy_aura.gdshader) để tạo các vệt sáng đi lên. Chọn màu theo nhân vật trong [`PALETTES`](../characters/figure/energy_aura.gd) và giữ tên, mặt cùng động tác dễ nhìn. **Chỉ co giãn, xoay hoặc đổi độ trong suốt của một ảnh tĩnh là chưa đạt.** |

**Kiểm tra trước khi bàn giao**

- Xem trực tiếp trong Godot ở tỉ lệ chơi, cả tốc độ thật và quay chậm. Với nhân vật điều khiển được, thử chạy ngang, dọc, chéo, đảo hướng, thả phím và chuyển sang đánh. Kiểm tra cả trái lẫn phải ở 30, 60 và 120 FPS.
- Thử kỹ năng trên mục tiêu đứng yên và di chuyển. Với hiệu ứng kéo dài, xem ít nhất hai vòng sau khi kích hoạt và kiểm tra lúc hết hiệu lực. Thử nhiều hiệu ứng cùng lúc để phát hiện che khuất hoặc giật khung hình.
- Chạy [kiểm thử tự động](../QUY-CHUAN-CODING.md#tests) và đối chiếu hình ảnh. Ghi kết quả vào bàn giao, kèm ảnh so sánh hoặc clip cho phần chuyển động. Nếu còn lỗi hình hoặc chưa xem được trong game, ghi rõ phần chưa đạt.

<a id="figure-art"></a>
## 15 · Quy trình vẽ nhân vật có chuyển động

Áp dụng mỗi khi vẽ mới hoặc vẽ lại nhân vật điều khiển được. Làm theo đúng thứ tự dưới đây. Mẫu hoàn chỉnh là Yuji, gồm tranh gốc và lệnh cắt trong [characters/yuji/source/](../characters/yuji/source/), hình và chuyển động trong [characters/yuji/](../characters/yuji/).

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

- Ngoại trang vẽ đè lên tranh chạy có sẵn của lớp, giữ khổ tranh, tay chân và nắm tay. Trước khi cho xem, chạy [check_overlay.gd](../tools/figure/check_overlay.gd) với `-- yuji <tranh.png>` hoặc `-- megumi <tranh.png>`. Lệch quá 6 px thì vẽ lại.

**3. Cắt thành ít mảnh lớn**

- Mỗi tranh cắt tối đa chín mảnh gồm đầu, mũ hoặc cổ áo, thân, hai tay, hai chân và hai giày. Tay và chân là một mảnh dài, không cắt ở khuỷu hay gối.
- Mỗi tranh có một tệp `cut_<tên>.gd` kế thừa [cutter.gd](../tools/figure/cutter.gd). Dùng [crop.gd](../tools/figure/crop.gd) để xem lưới tọa độ khi khoanh vùng.
- Tô tiếp phần bị mảnh khác che, nhất là vai, hông, cổ và cổ giày. Khi khớp xoay, không được lộ khoảng trống.

**4. Khai báo khớp và chuyển động**

- Ghi tọa độ khớp và hệ số tỉ lệ của từng tranh vào `skins.gd`. Trong mỗi cặp, bên xa đứng trước, bên gần đứng sau.
- Dùng lại [characters/figure/](../characters/figure/) để uốn mảnh quanh khớp và đặt chân bằng động học nghịch. Không viết lại phần này cho nhân vật mới.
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
- Bổ sung kiểm thử tương đương `check_proportions()`, `check_guard()`, `check_run_cycle()`, `check_locomotion()`, `check_skeletal_combo()`, `check_skill_poses()` và `check_reactions()` trong [check_campus.gd](../check_campus.gd). Xem lại trong cửa sổ game thật theo [mục 13](#yuji-art).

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
