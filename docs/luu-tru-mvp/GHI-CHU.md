# Ghi chú và đầu việc trước mốc MVP

**Lưu trữ trước mốc MVP.** Xem [kế hoạch hiện tại](../KE-HOACH.md) và [bàn giao MVP](../BAN-GIAO.md).

**Mục lục** · [LT01 Đề xuất trước MVP](#lt01) · [LT02 Tạm dừng ngày 29/12](#lt02) · [LT03 Việc còn lại khi bàn giao](#lt03)

<a id="lt01"></a>
## LT01 · Đề xuất trước MVP

**Thức tỉnh** · [Thiết kế Thức tỉnh](THUC-TINH.md) đã được duyệt ở các mốc cấp 40, 60 và 80. Tại mốc MVP, cơ chế vẫn ở giai đoạn thiết kế.

**Khắc chế Lãnh địa** · Đề xuất chưa triển khai tại mốc MVP.

- Khi boss mở Lãnh địa, người chơi có thể dùng ô 8 để đối kháng. Trong vùng chồng lấn, hai bên tranh chấp và vô hiệu hóa hiệu ứng tất trúng của nhau. Lãnh địa tinh luyện hơn sẽ áp đảo.
- Giản dị Lãnh địa là cách phòng thủ riêng, chặn tất trúng nhưng người chơi vẫn phải né đòn thường. Gây đủ sát thương lên người thi triển có thể phá kết giới.
- Gợi ý hình ảnh gồm hai mép kết giới va nhau, vùng giao thoa đổi màu và vết nứt khi phòng thủ vỡ. Giữ rõ dấu báo đòn, báo khi boss mở, khi tranh chấp và khi tất trúng bị vô hiệu.
- Thử Yuji, Megumi và Nobara với boss ở trong, ngoài và khi đi qua vùng giao thoa. Kiểm hai bên ngang sức, chênh lệch độ tinh luyện, né đòn thường khi đang phòng thủ, phá kết giới và dọn hiệu ứng khi gục hoặc đổi khu.

<a id="lt02"></a>
## LT02 · Tạm dừng cuối ngày 29/12/2026

**Việc cần làm phiên sau**

1. **Động tác và hiệu ứng kỹ năng của ba lớp, làm Yuji trước.** Với các ô 5–8, giữ động tác riêng đã tốt hoặc chọn bất kỳ động tác phù hợp từ ô 1–4 của lớp đó. Không cần ghép theo thứ tự hay vẽ thêm động tác và bộ tranh mới. Chỉ vẽ thêm hiệu ứng riêng cho từng chiêu.
   - Giữ nguyên nhịp trúng, thời lượng, tầm đánh và sát thương. Xem từng khung khi tắt hiệu ứng để phát hiện đứt khớp. Sau đó xem trong cảnh có quái, lấy hào quang ô 4 làm chuẩn độ nổi bật và giữ rõ dáng nhân vật.
   - Chưa ghép `check_picture_sets`. Khi ghép, cho phép dùng lại bộ tranh hợp lệ. Không bắt buộc `flurry`, `smash` và `black_chain` có atlas riêng.
2. **Ngoại trang biến hình toàn bộ và tăng chỉ số.** Ví dụ, Yuji trang bị ngoại trang Gojo sẽ trông như Gojo và vẫn dùng bộ kỹ năng của Yuji. Chưa chốt chỉ số nào tăng và mức tăng.

**Thú cưỡi** cần có liên hệ rõ ràng với thế giới anime *Jujutsu Kaisen*. Rà lại năm mẫu hiện có theo yêu cầu này.

**Trạng thái khi tạm dừng**

- `d7d806c` đã qua nhập sạch, `check_structure.gd` và `check_mount_art.gd` với 16.800 khung trên đúng bản commit. `e57f228` đã thêm phản lực khi quái trúng đòn.
- Giữ cả các tệp ngoài Git trong `.codex-attachments/`, đặc biệt bộ khớp đang dùng cho [cảnh thử CPU Yuji ô 7](../../.codex-attachments/tam-ky-nang/yuji/yuji-7-arena.gif) và [cảnh thử Rừng Đinh](../../.codex-attachments/tam-ky-nang/nobara/rung-dinh.mp4). Chưa đo kết xuất GPU.
- Phiên sau rà và chốt riêng các thay đổi còn trên cây gồm nhãn Thi diệt quái, Rừng Đinh của Nobara và hiệu ứng Panda, Megumi. Bản nháp hình nhân cho quái thường chưa nối vào game và chưa đưa lên git.

<a id="lt03"></a>
## LT03 · Việc còn lại theo bàn giao cũ

- **Hình đối thủ** · Một số chương dùng lại quái trong game. Đối chiếu mẫu trước khi thêm atlas riêng theo `world/encounters/encounter_spawn.gd`.
- **Cân bằng Megumi** · Ở Dãy giam cũ, Megumi hạ quái chậm hơn Yuji khoảng 15% dù dự kiến treo máy nhanh nhất. Đo lại bằng `godot --headless --script res://tools/check_detention.gd -- --measure=20`, thêm `--megumi` để đổi nhân vật.
- **Hiệu ứng Yuji** · Chưa đo riêng lần tải hiệu ứng đầu tiên.
