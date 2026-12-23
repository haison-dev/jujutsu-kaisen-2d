# Hướng dẫn coding cho AI

Trước khi sửa mã, đọc [QUY-CHUAN-CODING.md](QUY-CHUAN-CODING.md). Dùng [mục lục](QUY-CHUAN-CODING.md#toc) để tra kiến trúc, quy tắc viết mã, lint và kiểm thử.

Mọi thiết kế mới hoặc vẽ lại đều phải tuân thủ [mục 12 · Bám sát Jujutsu Kaisen](QUY-CHUAN-CODING.md#jjk-design), kể cả icon nhỏ và bản phác thảo. Thiếu mẫu để xác định đúng tạo hình thì hỏi người dùng trước khi vẽ.

# Phân công giữa Codex và Claude Code

- Mỗi nhiệm vụ phát triển đều chia cho cả hai ngay từ đầu. Codex phụ trách phác thảo, kiến trúc, mã chính và tích hợp. Claude Code phụ trách phần phụ và kiểm thử. Với việc nhỏ, một bên thực hiện, bên kia rà soát độc lập.
- Codex giao việc qua phiên Claude Code trong VS Code để người dùng theo dõi. Nêu rõ phạm vi, tệp được sửa và tiêu chí kiểm tra. Không mở Terminal riêng để giao việc.
- Claude chỉ sửa các tệp được giao cho từng nhiệm vụ, ví dụ bộ kiểm thử, tài liệu hoặc mô-đun phụ. Nếu phát hiện lỗi trong mã chính, Claude gửi cách tái hiện để Codex sửa rồi kiểm thử lại.
- Mỗi tệp chỉ có một bên sửa tại một thời điểm. Claude báo kết quả và phần chưa kiểm tra. Codex xác minh trước khi báo hoàn thành.
- Nếu mất kết nối, Codex báo người dùng và tiếp tục phần của mình. Chỉ làm thay phần Claude khi người dùng đồng ý.

# Chạy thử sau khi thay đổi cơ chế game

- Sau khi thêm tính năng game và kiểm thử Godot `--headless` đạt, Codex tự mở game để người dùng xem, trừ khi người dùng yêu cầu khác. Với các thay đổi khác, chỉ mở khi người dùng yêu cầu.
- Chạy `./play.ps1` từ thư mục gốc dự án để đóng cửa sổ game cũ của dự án và mở bản mới toàn màn hình. Kiểm tra cửa sổ mới phản hồi và để game mở.
- Đưa người dùng đến màn hình có tính năng mới nếu có thể làm an toàn, giữ nguyên tiến độ chơi. Báo ngắn gọn điểm mới và cách thử.

# Ảnh mẫu quái và boss

Khi làm bản đồ mới, báo trước cho người dùng từng loại quái thường và tên boss để người dùng gửi ảnh mẫu trước khi vẽ tạo hình.

# Bám sát storyboard

Trước khi sửa cốt truyện, nhiệm vụ, bản đồ, NPC, cảnh chiến đấu hoặc âm thanh, tra phần liên quan trong `docs/storyboard/JJK-Storyboard.json`. Đây là bản thiết kế chính. Ưu tiên yêu cầu mới nhất của người dùng khi có khác biệt. `docs/storyboard/index.html` là bản phác thảo cũ.

- Với phân cảnh, tra `scenes` theo mã S01–S19. Đối chiếu `shots`, `logic`, `retry` và `next` với tiến độ hiện có. Dùng `qa` và `specs` liên quan để chọn ca kiểm thử.
- Với khu an toàn và NPC, tra `hub.npcs` và `hub.routes`. Với hình ảnh, xem `docs/storyboard/JJK-Storyboard.html`. Với âm thanh, tra `music`, `sounds` và `docs/storyboard/JJK-Audio.csv`.
- Bấm NPC để mở danh sách chức năng. Nếu đứng xa, nhân vật tự đi tới gần rồi mở danh sách. Không gán phím tắt riêng cho NPC.
- Phân biệt nội dung đề xuất với phần đã có trong mã nguồn. Chỉ triển khai phần được yêu cầu, giữ tương thích save và lối chơi một nhân vật. Đồng đội xuất hiện qua lời kể hoặc cảnh chuyển.
