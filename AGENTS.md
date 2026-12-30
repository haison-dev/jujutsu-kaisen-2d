# Hướng dẫn coding cho AI

Trước khi sửa mã, đọc [QUY-CHUAN-CODING.md](QUY-CHUAN-CODING.md). Dùng [mục lục](QUY-CHUAN-CODING.md#toc) để tra kiến trúc, quy tắc viết mã, lint và kiểm thử.

Mọi thiết kế mới hoặc vẽ lại đều phải tuân thủ [mục 12 · Bám sát Jujutsu Kaisen](docs/QUY-CHUAN-VE.md#jjk-design), kể cả icon nhỏ và bản phác thảo. Thiếu ảnh mẫu thì tự tìm trên Google rồi làm tiếp, theo [cách tìm ảnh mẫu](docs/QUY-CHUAN-VE.md#reference-search).

Khi vẽ mới hoặc vẽ lại nhân vật điều khiển được, làm theo [mục 15 · Quy trình vẽ nhân vật có chuyển động](docs/QUY-CHUAN-VE.md#figure-art).

Khi vẽ mới hoặc vẽ lại bản đồ, làm theo [mục 16 · Vẽ bản đồ không viền, màu dịu](docs/QUY-CHUAN-VE.md#map-art). Không vẽ viền quanh vật thể trong nền. Dùng màu dịu để nhân vật nổi bật.

# Chọn subagent trong Codex

- Khi nhận việc, đọc [bảng phân công theo tác vụ](docs/PHAN-CONG-AI.md). Tách yêu cầu theo kết quả cần bàn giao rồi tự chọn subagent ở cột **Codex** cho từng phần. Dùng đúng tên, model và mức suy luận của subagent. Khi vẽ hoặc vẽ lại, dùng `game-astra-xhigh`.
- Mở subagent với `fork_turns="none"` và ghi đủ yêu cầu, tệp, tiêu chí đạt trong tin giao. Không chép cả phiên sang.
- Tối đa 3 subagent chạy đồng thời, mỗi tệp chỉ có một người sửa. Phiên chính phân việc và kiểm kết quả. Không tự chuyển yêu cầu sang công cụ khác vì bảng ưu tiên model của công cụ đó.

# Phân công giữa Codex và Claude Code

- Ngay khi bắt đầu một chức năng, Codex phân công theo phạm vi. Codex vẽ, thiết kế và viết mã giao diện, rồi tích hợp giao diện với game. Claude Code phát triển cơ chế và nội dung game theo phần được giao, đồng thời kiểm thử phần đó.
- Nếu người dùng giao trực tiếp cho Codex, làm đúng phần được giao. Khi phối hợp hai bên, Codex giao việc qua phiên Claude Code trong VS Code để người dùng theo dõi. Nêu rõ phạm vi, tệp được sửa và tiêu chí kiểm tra. Không mở Terminal riêng để giao việc.
- Mỗi bên chỉ sửa các tệp được giao. Khi phát hiện lỗi ngoài phạm vi, gửi cách tái hiện cho bên phụ trách tệp đó.
- Mỗi tệp chỉ có một bên sửa tại một thời điểm. Claude báo kết quả và phần chưa kiểm tra. Codex xác minh trước khi báo hoàn thành.
- Nếu mất kết nối, Codex báo người dùng và tiếp tục phần của mình. Chỉ làm thay phần Claude khi người dùng đồng ý.

# Commit, push và bàn giao

- Sau khi hoàn thành và kiểm thử từng chức năng, Codex cập nhật `docs/BAN-GIAO.md` và tạo commit cục bộ với thông điệp tiếng Việt. Chỉ đưa các thay đổi thuộc chức năng đó và phần bàn giao vào commit.
- Chỉ push code khi người dùng yêu cầu rõ cho lần push đó.
- Viết `docs/BAN-GIAO.md` ngắn gọn để phiên mới có thể tiếp tục ngay. Ghi chức năng đã xong, các tệp chính, cách chạy và kết quả kiểm thử, cùng việc còn dang dở hoặc đang bị chặn. Dẫn tới tệp nguồn khi cần chi tiết.
- Khi bắt đầu phiên mới, đọc `docs/BAN-GIAO.md` nếu đã có.

# Chạy thử sau khi thay đổi cơ chế game

- Chỉ kiểm thử ngầm bằng Godot `--headless`. **Chỉ mở cửa sổ game khi người dùng yêu cầu**, kể cả sau khi thêm tính năng mới.
- Khi được yêu cầu mở game, chạy `./play.ps1` từ thư mục gốc dự án để đóng cửa sổ game cũ của dự án và mở bản mới toàn màn hình. Kiểm tra cửa sổ mới phản hồi và để game mở.
- Đưa người dùng đến màn hình có tính năng mới nếu có thể làm an toàn, giữ nguyên tiến độ chơi. Báo ngắn gọn điểm mới và cách thử.

# Ảnh mẫu quái và boss

Khi làm bản đồ mới, báo cho người dùng từng loại quái thường và tên boss. Dùng ảnh người dùng gửi nếu có. Chưa có thì tự tìm theo [cách tìm ảnh mẫu](docs/QUY-CHUAN-VE.md#reference-search) và làm tiếp, không dừng lại chờ.

# Bám sát storyboard

Trước khi sửa cốt truyện, nhiệm vụ, bản đồ, NPC, cảnh chiến đấu hoặc âm thanh, tra phần liên quan trong `docs/storyboard/JJK-Storyboard.json`. Đây là bản thiết kế chính. Ưu tiên yêu cầu mới nhất của người dùng khi có khác biệt. `docs/storyboard/index.html` là bản phác thảo cũ.

- Với phân cảnh, tra `scenes` theo mã S01–S19. Đối chiếu `shots`, `logic`, `retry` và `next` với tiến độ hiện có. Dùng `qa` và `specs` liên quan để chọn ca kiểm thử.
- Với khu an toàn và NPC, tra `hub.npcs` và `hub.routes`. Với hình ảnh, xem `docs/storyboard/JJK-Storyboard.html`. Với âm thanh, tra `music`, `sounds` và `docs/storyboard/JJK-Audio.csv`.
- Bấm NPC để mở danh sách chức năng. Nếu đứng xa, nhân vật tự đi tới gần rồi mở danh sách. Không gán phím tắt riêng cho NPC.
- Phân biệt nội dung đề xuất với phần đã có trong mã nguồn. Chỉ triển khai phần được yêu cầu, giữ tương thích save và lối chơi một nhân vật. Đồng đội xuất hiện qua lời kể hoặc cảnh chuyển.

Kiểm tra theo mục 09 bằng `powershell -NoProfile -ExecutionPolicy Bypass -File tools/verify.ps1`. Dùng -StructureOnly để kiểm tra nhanh cấu trúc và diff. Báo riêng phần hình ảnh và cảm giác chơi chưa kiểm chứng.
