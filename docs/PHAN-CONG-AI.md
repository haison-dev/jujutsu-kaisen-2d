# Phân công AI theo tác vụ

**Cách chọn** · Xác định phần việc đã được giao rồi chọn subagent ở dòng tương ứng. Cột **Model và mức suy luận** ghi cấu hình của từng subagent. Phiên chính giữ nguyên model.

**Vẽ và vẽ lại** · Codex dùng `game-astra-xhigh` (Astra xhigh) cho nhân vật, hoạt ảnh, hiệu ứng, bản đồ, icon và mọi tranh trong giao diện. Tách việc vẽ khỏi viết mã HUD, shader hay dựng hình. Áp dụng [quy chuẩn hình ảnh](QUY-CHUAN-VE.md#jjk-design) trước khi vẽ.

| STT | Tác vụ | Model và mức suy luận | Subagent Codex |
| ---: | --- | --- | --- |
| 1 | Brainstorm ý tưởng game | Sol medium | `game-sol-medium` |
| 2 | Code review thông thường | Sol medium | `game-sol-medium` |
| 3 | Localization | Sol medium | `game-sol-medium` |
| 4 | Viết documentation | Luna low | `game-luna-low` |
| 5 | Game Design Document (GDD) | Astra high | `game-astra-high` |
| 6 | Phân tích codebase | Astra high | `game-astra-high` |
| 7 | Lập implementation plan | Astra high | `game-astra-high` |
| 8 | Game balancing | Astra high | `game-astra-high` |
| 9 | Code review quan trọng | Astra high | `game-astra-high` |
| 10 | Thiết kế kiến trúc game | Astra xhigh | `game-astra-xhigh` |
| 11 | Security audit | Astra xhigh | `game-astra-xhigh` |
| 12 | Prototype gameplay | Sol medium | `game-sol-medium` |
| 13 | Implement tính năng thông thường | Sol medium | `game-sol-medium` |
| 14 | UI, HUD, menu | Sol medium | `game-sol-medium` |
| 15 | Viết unit test | Sol medium | `game-sol-medium` |
| 16 | Build, CI/CD, deployment | Sol medium | `game-sol-medium` |
| 17 | Inventory, crafting, quest | Sol high | `game-sol-high` |
| 18 | Save/load system | Sol high | `game-sol-high` |
| 19 | Refactor một module | Sol high | `game-sol-high` |
| 20 | Implement core gameplay | Astra high | `game-astra-high` |
| 21 | Combat system | Astra high | `game-astra-high` |
| 22 | AI, NPC, pathfinding | Astra high | `game-astra-high` |
| 23 | Shader, rendering | Astra high | `game-astra-high` |
| 24 | Physics, collision | Astra high | `game-astra-high` |
| 25 | Performance optimization | Astra high | `game-astra-high` |
| 26 | Multiplayer, netcode | Astra xhigh | `game-astra-xhigh` |
| 27 | Debug lỗi phức tạp | Astra xhigh | `game-astra-xhigh` |
| 28 | Refactor toàn kiến trúc | Astra xhigh | `game-astra-xhigh` |
| 29 | Sửa bug đơn giản | Luna low | `game-luna-low` |

## Khi cần tăng mức suy luận

- Dòng 29 dành cho lỗi đã rõ nguyên nhân, sửa cục bộ và có thể kiểm tra trực tiếp. Nếu phát hiện vấn đề rộng hơn, chuyển sang dòng của hệ thống liên quan. Khi phải truy lỗi qua nhiều trạng thái hoặc khó tái hiện, dùng dòng 27.
- Giữ mức mặc định cho thay đổi thông thường. Khi xử lý giao tranh nhiều cơ chế tương tác hoặc chuyển đổi dữ liệu lưu có nguy cơ mất tiến độ, dùng `game-astra-xhigh`. Bàn giao nguyên nhân, tệp và ca kiểm thử cho subagent mới sau khi subagent cũ đã ngừng sửa.
- Nếu thiếu subagent, dùng model và mức tương ứng trong Codex khi có thể. Nếu không có, báo rõ giới hạn và tiếp tục phần được phép với lựa chọn gần nhất đang có. Không báo đã dùng một model khi chưa gọi được.

## Phạm vi và bàn giao

- Tách chức năng theo phần cần bàn giao. Chẳng hạn, Túi đồ có icon dùng `game-astra-xhigh`, giao diện ở dòng 14, xử lý vật phẩm ở dòng 17 và dữ liệu lưu ở dòng 18.
- Phiên chính phân việc theo tệp và tiêu chí đạt, tối đa 3 subagent chạy đồng thời. Phần phụ thuộc làm lần lượt. Mỗi tệp chỉ có một người sửa tại một thời điểm. Subagent trả kết quả cho phiên chính, không tự mở thêm nhóm.
- Đối chiếu thay đổi, lệnh kiểm thử và kết quả thực tế trước khi bàn giao. Tuân thủ [quy trình dự án](../AGENTS.md) và [mục 09](../QUY-CHUAN-CODING.md#tests).
