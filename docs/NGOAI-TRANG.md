# Dựng hình ngoại trang biến hình

**Mục lục** · [NT01 Cách vẽ](#cach-ve)

Gojo và Sukuna dùng bộ dựng hình trong [form.gd](../characters/figure/form.gd). Phần dữ liệu cửa hàng, giá và cộng chỉ số của kế hoạch trước MVP nằm trong [bản lưu ngoại trang](luu-tru-mvp/NGOAI-TRANG.md).

<a id="cach-ve"></a>
## NT01 · Cách vẽ ngoại trang biến hình

- **Không cắt một tranh đứng rồi bẻ sang dáng chạy và đánh.** Mỗi động tác dùng tranh liền đã có của lớp, theo [mục 15](QUY-CHUAN-VE.md#figure-art). Tay áo và ống quần giữ nguyên một mảnh, không cắt ở khuỷu hay gối.
- [cut_forms.gd](../characters/figure/source/cut_forms.gd) tô lại các mảnh đó theo màu vải của tranh gốc. Đầu, cổ áo, vết rách vai và dáng đứng lấy nguyên từ tranh gốc.
- Áo của Yuji hở một khe dưới mũ đỏ. Khi mặc cả hai bộ, Yuji mượn áo kín cổ của Megumi ở động tác tương ứng. Bảng `JACKETS` nằm trong [form.gd](../characters/figure/form.gd). Riêng cú đấm chéo giữ áo của Yuji, với lớp bóng `shade` dưới mũ.
- Ở thế thủ và cú đá của Yuji, mỗi tay chân lấy bản vẽ có độ gập gần nhất trong các bộ tranh của Yuji (`_redraw`), để nếp áo không bị xé. Khớp và độ dài giữ nguyên. Không lấy ống quần dáng chạy vì tất nằm ở giày.
- **Gojo khi chạy** là một hình riêng theo vóc dáng đứng. Bốn tranh nguồn `gojo_run_a.png` đến `gojo_run_d.png` là bốn nhịp của nửa vòng chạy. [cut_gojo_run.gd](../characters/figure/source/cut_gojo_run.gd) tách từng chân, tay, thân và đầu, lấp phần đùi bị che bằng vải của tranh có cùng góc đùi, rồi nhuộm theo màu dáng đứng. Mỗi chân lần lượt hiện bảy tranh trong một vòng nên khớp gập rất ít. Bảng khớp, mốc đổi tranh và cách vung tay nằm ở [gojo_run.gd](../characters/figure/gojo_run.gd), phần hiển thị ở [gojo_runner.gd](../characters/figure/gojo_runner.gd). Quỹ đạo bàn chân ở [gojo_stride.gd](../characters/figure/gojo_stride.gd), cùng tốc độ và chu kỳ với lớp. Đầu chạy và đầu đứng cùng cỡ.
- **Sukuna khi chạy** đứng thẳng lưng hơn lớp: `posture` trong [form.gd](../characters/figure/form.gd) bớt độ nghiêng thân (`UPRIGHT`) và nâng cổ (`NECK_UP`). Hông và bước chân giữ nguyên.
- Đầu khi đứng và khi cử động lệch dưới 6%. Dáng đứng Gojo được kéo dài chân và thân bằng `taller` trong `cut_forms.gd`, cao 106–109% dáng của lớp. Sukuna cao 94–96%.
- Vẽ lại một bộ bằng cách chạy lệnh dưới lần lượt với `own`, `yuji`, `megumi`, `stand`, rồi `jacket`. Dáng chạy Gojo dựng riêng bằng `cut_gojo_run.gd`. Sau đó chạy `--import` và `check_forms.gd`.

```powershell
& $godot --headless --audio-driver Dummy --script res://characters/figure/source/cut_forms.gd -- gojo own
```
