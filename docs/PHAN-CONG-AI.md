# Phân công AI theo tác vụ

**Cách chọn** · Xác định phần việc đã được giao, tìm dòng tương ứng rồi gọi subagent ở cột của công cụ đang dùng. Cột **Ưu tiên** ghi nhóm model và mức suy luận người dùng chọn. Cột còn lại cho biết lựa chọn tương đương trong công cụ kia nếu người dùng giao trực tiếp cho công cụ đó. Phiên chính giữ nguyên model.

**Vẽ và vẽ lại** · Codex dùng `game-astra-xhigh` (Astra xhigh) cho nhân vật, hoạt ảnh, hiệu ứng, bản đồ, icon và mọi tranh trong giao diện. Tách việc vẽ khỏi viết mã HUD, shader hay dựng hình. Áp dụng [quy chuẩn hình ảnh](../QUY-CHUAN-CODING.md#jjk-design) trước khi vẽ.

| STT | Tác vụ | Ưu tiên | Codex | Claude Code |
| ---: | --- | --- | --- | --- |
| 1 | Brainstorm ý tưởng game | Sonnet medium | `game-sol-medium` | `game-sonnet-medium` |
| 2 | Code review thông thường | Sonnet medium | `game-sol-medium` | `game-sonnet-medium` |
| 3 | Localization | Sonnet medium | `game-sol-medium` | `game-sonnet-medium` |
| 4 | Viết documentation | Sonnet low | `game-luna-low` | `game-sonnet-low` |
| 5 | Game Design Document (GDD) | Opus high | `game-astra-high` | `game-opus-high` |
| 6 | Phân tích codebase | Opus high | `game-astra-high` | `game-opus-high` |
| 7 | Lập implementation plan | Opus high | `game-astra-high` | `game-opus-high` |
| 8 | Game balancing | Opus high | `game-astra-high` | `game-opus-high` |
| 9 | Code review quan trọng | Opus high | `game-astra-high` | `game-opus-high` |
| 10 | Thiết kế kiến trúc game | Opus xhigh | `game-astra-xhigh` | `game-opus-xhigh` |
| 11 | Security audit | Opus xhigh | `game-astra-xhigh` | `game-opus-xhigh` |
| 12 | Prototype gameplay | Sol medium | `game-sol-medium` | `game-sonnet-medium` |
| 13 | Implement tính năng thông thường | Sol medium | `game-sol-medium` | `game-sonnet-medium` |
| 14 | UI, HUD, menu | Sol medium | `game-sol-medium` | `game-sonnet-medium` |
| 15 | Viết unit test | Sol medium | `game-sol-medium` | `game-sonnet-medium` |
| 16 | Build, CI/CD, deployment | Sol medium | `game-sol-medium` | `game-sonnet-medium` |
| 17 | Inventory, crafting, quest | Sol high | `game-sol-high` | `game-opus-high` |
| 18 | Save/load system | Sol high | `game-sol-high` | `game-opus-high` |
| 19 | Refactor một module | Sol high | `game-sol-high` | `game-opus-high` |
| 20 | Implement core gameplay | Astra high | `game-astra-high` | `game-opus-high` |
| 21 | Combat system | Astra high | `game-astra-high` | `game-opus-high` |
| 22 | AI, NPC, pathfinding | Astra high | `game-astra-high` | `game-opus-high` |
| 23 | Shader, rendering | Astra high | `game-astra-high` | `game-opus-high` |
| 24 | Physics, collision | Astra high | `game-astra-high` | `game-opus-high` |
| 25 | Performance optimization | Astra high | `game-astra-high` | `game-opus-high` |
| 26 | Multiplayer, netcode | Astra xhigh | `game-astra-xhigh` | `game-opus-xhigh` |
| 27 | Debug lỗi phức tạp | Astra xhigh | `game-astra-xhigh` | `game-opus-xhigh` |
| 28 | Refactor toàn kiến trúc | Astra xhigh | `game-astra-xhigh` | `game-opus-xhigh` |
| 29 | Sửa bug đơn giản | Luna low | `game-luna-low` | `game-sonnet-low` |

## Khi cần tăng mức suy luận

- Dòng 29 dành cho lỗi đã rõ nguyên nhân, sửa cục bộ và có thể kiểm tra trực tiếp. Nếu phát hiện vấn đề rộng hơn, chuyển sang dòng của hệ thống liên quan. Khi phải truy lỗi qua nhiều trạng thái hoặc khó tái hiện, dùng dòng 27.
- Giữ mức mặc định cho thay đổi thông thường. Khi xử lý giao tranh nhiều cơ chế tương tác hoặc chuyển đổi dữ liệu lưu có nguy cơ mất tiến độ, dùng `game-astra-xhigh` trong Codex hoặc `game-opus-xhigh` trong Claude Code. Bàn giao nguyên nhân, tệp và ca kiểm thử cho subagent mới sau khi bên cũ đã ngừng sửa.
- Nếu thiếu subagent, dùng model và mức tương ứng ngay trong công cụ hiện tại khi có thể. Nếu không có, báo rõ giới hạn và tiếp tục phần được phép với lựa chọn gần nhất đang có. Không báo đã dùng một model khi chưa gọi được.

## Phạm vi và bàn giao

- Với chức năng chung, Codex phụ trách hình ảnh, giao diện và tích hợp. Claude Code phụ trách cơ chế, nội dung và kiểm thử phần đó. Chẳng hạn, với Túi đồ, Codex vẽ icon và làm giao diện ở dòng 14, Claude Code xử lý vật phẩm ở dòng 17 và lưu ở dòng 18.
- Khi người dùng giao trực tiếp, làm đúng phần đã giao trong công cụ hiện tại. Tên model ưu tiên không phải là yêu cầu chuyển phiên hoặc gửi dữ liệu ra ngoài. Nếu phiên Claude Code mất kết nối, Codex báo người dùng, tiếp tục phần của mình và chỉ nhận thay phần Claude khi người dùng đồng ý.
- Phiên chính phân việc theo tệp và tiêu chí đạt, tối đa 3 subagent chạy đồng thời. Phần phụ thuộc làm lần lượt. Mỗi tệp chỉ có một người sửa tại một thời điểm. Subagent trả kết quả cho phiên chính, không tự mở thêm nhóm.
- Đối chiếu thay đổi, lệnh kiểm thử và kết quả thực tế trước khi bàn giao. Tuân thủ [quy trình dự án](../AGENTS.md) và [mục 09](../QUY-CHUAN-CODING.md#tests).
