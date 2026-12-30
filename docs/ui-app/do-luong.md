# Đo độ mượt trên Android

## Kết quả trên cùng một máy ảo

Mỗi bản có 3 lượt đo đầy đủ, mỗi lượt gồm 40 thao tác. Bảng lấy **trung vị của ba p95**, tính riêng theo từng kịch bản và từng khâu. Đơn vị là mili giây. Số nhỏ hơn cho biết khâu đó hoàn tất sớm hơn.

Trong các bảng, mũi tên đi từ bản gốc sang bản thử.

| Thao tác | Dựng giao diện · ms | Vẽ khung hình · ms | Chờ trước khi dựng · ms |
| --- | ---: | ---: | ---: |
| Chạm tab | 2,55 → 3,50 | 19,59 → 19,84 | 4,34 → 6,62 |
| Vuốt trang | 1,31 → 2,76 | 17,96 → 23,63 | 7,17 → 9,50 |
| Chọn 5 ↔ 30 phút | 6,33 → 4,09 | 34,16 → 23,32 | 5,83 → 8,01 |
| Kéo thanh thời lượng | 7,54 → 5,72 | 36,65 → 25,43 | 38,41 → 20,42 |

`Build` là thời gian Flutter chuẩn bị khung giao diện. `Raster` là thời gian vẽ khung hình. `Vsync overhead` là thời gian từ mốc đồng bộ tới lúc ứng dụng bắt đầu khâu dựng. Khâu dựng và vẽ có thể chạy song song trên các khung liên tiếp. Vì vậy, không cộng hai p95.

- **Hẹn giờ.** Khi chọn mốc, p95 khâu dựng giảm từ 6,33 xuống 4,09 ms, khâu vẽ từ 34,16 xuống 23,32 ms. Khi kéo, p95 khâu vẽ giảm từ 36,65 xuống 25,43 ms. Cả ba lượt thử của hai tác vụ đều có p95 vẽ thấp hơn từng lượt tương ứng của bản gốc.
- **Chạm tab.** Tỷ lệ khung vượt chu kỳ giảm, trong khi p95 khâu dựng tăng 0,95 ms và p95 khâu vẽ tăng 0,25 ms. Chưa thể kết luận độ trễ chạm đã giảm.
- **Vuốt trang.** P95 khâu vẽ của lượt đo chính tăng 5,67 ms và độ trễ trước khi dựng cũng tăng. Số khung ghi được dao động theo lượt. Cần kiểm soát tải máy và đo thêm trên thiết bị thật trước khi quy nguyên nhân cho một thành phần cụ thể.
- **Giới hạn còn lại.** P95 vẽ còn cao hơn 16,67 ms ở cả bốn kịch bản. Khi kéo, riêng thời gian chờ trước lúc dựng vẫn có p95 khoảng 20,42 ms trên bản thử.

## Bao nhiêu khung vượt chu kỳ hiển thị

Với màn hình 60 Hz, một chu kỳ dài khoảng 16,67 ms. Tính trên từng khung thực sự được ghi nhận, đếm một lần nếu thời gian dựng **hoặc** vẽ dài hơn chu kỳ. Số khung mỗi thao tác có thể khác nhau do thời lượng hiệu ứng, tốc độ xử lý và cách hệ thống cấp khung.

| Thao tác | Gốc · số khung vượt / tổng | Thử · số khung vượt / tổng | Chênh lệch điểm % |
| --- | ---: | ---: | ---: |
| Chạm tab | 371 / 1378 (26,9%) | 216 / 1227 (17,6%) | -9,3 |
| Vuốt trang | 300 / 1299 (23,1%) | 298 / 1223 (24,4%) | +1,3 |
| Chọn 5 ↔ 30 phút | 655 / 1071 (61,2%) | 209 / 1136 (18,4%) | -42,8 |
| Kéo thanh thời lượng | 278 / 549 (50,6%) | 164 / 739 (22,2%) | -28,4 |

Tổng cộng **8.622 khung** trong 240 thao tác. Chênh lệch tính từ tỷ lệ chưa làm tròn. Số âm ở cột cuối nghĩa là tỷ lệ khung vượt chu kỳ đã giảm.

| Kịch bản | P95 vẽ của bản gốc theo lượt · ms | P95 vẽ của bản thử theo lượt · ms |
| --- | --- | --- |
| Chạm tab | 18,22 · 19,59 · 25,54 | 19,84 · 18,38 · 22,22 |
| Vuốt trang | 17,92 · 17,96 · 23,10 | 21,07 · 23,63 · 28,79 |
| Chọn 5 ↔ 30 phút | 34,16 · 34,12 · 34,73 | 20,50 · 23,32 · 30,03 |
| Kéo thanh thời lượng | 36,65 · 35,93 · 37,19 | 24,59 · 25,43 · 28,79 |

Đây là tỷ lệ theo toàn bộ số khung ghi được từ ba lượt, không phải trung bình của ba phần trăm. Chỉ số này không bao gồm thời gian chờ trước khi dựng, những lần hệ thống chưa kịp tạo khung hoặc khâu ghép hình cuối của Android. Không thể đổi trực tiếp thành FPS, số khung người dùng nhìn thấy bị rớt hoặc độ trễ từ chạm tới phản hồi.

<a id="dao-thu-tu"></a>

## Kiểm tra riêng thao tác vuốt bằng cách đảo thứ tự chạy

Phép đo chính ghi nhận p95 vẽ khi vuốt tăng ở bản thử. Để kiểm tra ảnh hưởng của thứ tự đo, đã chạy thêm **4 cặp, 64 lần vuốt, 2.843 khung**. Hai cặp chạy bản gốc trước, hai cặp chạy bản thử trước. Mỗi lần cài lại đúng APK, giữ phiên nhà mẫu, chờ Hub trực tuyến rồi làm nóng bằng một cặp vuốt. Sau đó ghi 8 lần vuốt như trong phép đo chính. Cả 64 ảnh đều cho thấy đúng tab đích. Dữ liệu bổ sung được [lưu riêng](data/vuot.json).

| Cặp | Thứ tự | Gốc · p95 vẽ | Thử · p95 vẽ | Gốc · vượt chu kỳ | Thử · vượt chu kỳ |
| --- | --- | ---: | ---: | ---: | ---: |
| 1 | Gốc → thử | 29,89 ms | 22,25 ms | 29,3% | 21,9% |
| 2 | Thử → gốc | 23,43 ms | 26,89 ms | 25,1% | 22,0% |
| 3 | Thử → gốc | 23,92 ms | 24,25 ms | 18,6% | 24,5% |
| 4 | Gốc → thử | 27,15 ms | 24,54 ms | 26,2% | 24,4% |

Trung vị p95 vẽ của bốn lượt là **25,54 ms ở bản gốc** và **24,39 ms ở bản thử**. Với bốn giá trị, lấy trung bình hai giá trị ở giữa sau khi sắp xếp. Tỷ lệ khung vượt chu kỳ lần lượt là 340/1.369 (24,8%) và 342/1.474 (23,2%). Bản chạy sau có p95 vẽ thấp hơn ở cả bốn cặp, bất kể giao diện nào chạy sau. Thứ tự và môi trường có thể ảnh hưởng đáng kể. Không gộp phép thử này với bảng chính.

**Kết luận cho thao tác vuốt** là chưa xác định được bản nào mượt hơn một cách ổn định. Cả hai bản đều cần đo trên máy thật. Khi làm lại, kiểm soát nhiệt độ, tải nền và thời gian nghỉ, thay đổi thứ tự giữa các lượt và so từng cặp.

## Điều kiện đo ngày 30/12/2026

- Bản gốc dùng mã giao diện [c086803](https://github.com/dtt09/ma_nguon_ZenHome/commit/c0868035cfc1283552aff8a1d682bea16da2769f). Bản thử dùng [fbd46d4](https://github.com/dtt09/ma_nguon_ZenHome/commit/fbd46d4) trên nền `1.9.2+217`. Mã cài thử 234 và 236 chỉ phân biệt APK nội bộ. Phiên bản phát hành trong kho mã được giữ nguyên.
- Cùng Flutter 3.47.5, Dart 3.13.4, profile x86_64, cùng bộ thu `tool/profile_ui.dart`. Android 14 API 34, AVD `ZenHome_UI_API34`, 720 × 1520 px, 320 dpi, cỡ chữ 100%, nền sáng, 60 Hz. Hai lõi ảo, RAM do Emulator nâng lên 2.560 MB, WHPX và GPU host Intel UHD Graphics 620.
- Dữ liệu giả lập gồm một nhà, Phòng khách, Quạt bàn bật, Đèn đọc sách tắt, hai ngữ cảnh chia sẻ với hai thao tác mỗi cảnh. Quyền chủ nhà. Hub trực tuyến. Quyền vị trí tắt. Tên và trạng thái trong ảnh là dữ liệu mẫu.
- Hai bản dùng cùng cấu hình Dev cục bộ cho Firebase Auth, Firestore, máy chủ thử và luồng trạng thái Hub chỉ đọc. Một bản Dev mới hơn được dùng để khởi tạo lại đăng nhập vào bộ dữ liệu mẫu khi cần. Không có phần cứng thật trong phép thử. Chỉ chọn thời lượng, không bấm bắt đầu đếm ngược. Thời gian đăng nhập, mạng và phản hồi thiết bị nằm ngoài phép đo này.
- Phép đo chính thực hiện theo lô trên cùng máy chủ Windows, bản gốc trước rồi đến bản thử. Giao diện được làm nóng trước khi ghi. Mức tải máy và nhiệt độ chưa được kiểm soát, nên chênh lệch nhỏ cần được xác minh bằng phép thử luân phiên A/B trên điện thoại thật.
- Giữ 3 lượt hoàn chỉnh cho mỗi bên. Loại cả lượt nếu dịch vụ thử hoặc phiên lệnh bị gián đoạn, chưa xác nhận được ứng dụng ở tiền cảnh hoặc thiếu mẫu sau thao tác. Các thử nghiệm thăm dò trên bản Dev `+229`, lần đo ngoại tuyến, bản trung gian 235 và các lượt không đủ bốn kịch bản đều không nằm trong bảng.

## Quy trình lặp lại

Trước mỗi lượt, mở ba trang để làm nóng, quay về Trang chủ. Trước khi đo hẹn giờ, mở Tiện ích → Tự động hóa, chọn 5 phút rồi 30 phút, chờ hiệu ứng kết thúc. Tọa độ dưới đây dùng pixel vật lý ở cấu hình 720 × 1520. Với màn khác, tìm lại điều khiển bằng nhãn trước khi đo.

| Kịch bản | Thao tác trong mỗi lượt | Kiểm tra sau khi thao tác |
| --- | --- | --- |
| Chạm tab | Chạm lần lượt Tiện ích, Cài đặt, Trang chủ tại x = 360, 575, 139 và y = 1402. Lặp 4 vòng, tổng 12 lần. | Tab được chọn đi theo thứ tự Tiện ích → Cài đặt → Trang chủ. |
| Vuốt trang | Vuốt (590, 880) → (90, 885) trong 360 ms, rồi từ (90, 885) về (590, 880). Lặp 4 cặp. | Nội dung và tab đi qua lại giữa Trang chủ và Tiện ích. |
| Chọn mốc | Luân phiên 5 và 30 phút, 6 cặp. Gốc dùng (117, 1060) và (450, 1060). Bản thử dùng (122, 914) và (368, 914). | Vị trí nút kéo thay đổi đúng chiều và trở về giá trị 30 phút ở cuối. |
| Kéo thời lượng | Kéo từ x = 150 đến 565 và ngược lại, 620 ms mỗi chiều, 4 cặp. Gốc ở y = 895, bản thử ở y = 818. | Nút kéo tới gần hai đầu ở các lượt xen kẽ. |

Mỗi lần ghi kiểm tra tên máy ảo, tiến trình và ứng dụng Dev ở tiền cảnh. Từng thao tác phải tạo đúng một mẫu mới, có ít nhất một khung. Sau mỗi lần, chờ 2,6 giây trở lên, đọc kết quả rồi chụp màn hình để đối chiếu vùng chọn của tab hoặc vị trí nút kéo. Số đo chính dùng 120 thao tác mỗi bên. Ảnh phục vụ kiểm tra từng cử chỉ được giữ tại máy thử. Kho mã chỉ lưu ảnh minh họa đã chọn và dữ liệu số.

## Tính lại và kiểm tra sai lệch

```powershell
node docs/ui-app/kiem-tra.cjs
node docs/ui-app/kiem-tra.cjs --runs
node docs/ui-app/kiem-tra.cjs --json
```

[Dữ liệu thô](data/frames.json) tách `main` và `ui`, mỗi bản có 3 lượt theo thứ tự thực hiện. Từng lượt chia thành `tabs`, `tab-swipe`, `preset` và `slider`. Mỗi cử chỉ có nhãn tắt, số thứ tự trong tiến trình, tần số quét, số khung và dãy `frames`. Mỗi khung gồm bốn số nguyên theo micro giây, lần lượt là thời điểm vsync tương đối với khung đầu, thời gian dựng, thời gian vẽ và độ trễ trước khi dựng.

[Bộ thu Flutter](../../zenhome_app/tool/profile_ui.dart) chọn khung có số thứ tự sau thời điểm đặt ngón tay đến 700 ms sau khi nhấc tay. Bộ thu đợi thêm 1,5 giây để nhận các lô dữ liệu từ engine. Khoảng chờ này không kéo dài cửa sổ đo. Chạm khác trong khoảng đuôi làm mẫu trước bị bỏ. Khi tính p95, sắp xếp các giá trị trong một lượt và lấy phần tử thứ `ceil(0,95 × số khung)`, bắt đầu từ 1.

[Trình kiểm tra](kiem-tra.cjs) kiểm tra cấu trúc, số lần, chuỗi nhãn và thứ tự khung. Bộ đọc gốc cùng các bài kiểm thử nằm trong [tool](../../zenhome_app/tool/). Có thể xuất từng lượt để so độ biến thiên trước khi kết luận.

## Hai thử nghiệm kỹ thuật tiếp theo

- Trong [bộ chọn thời lượng](../../zenhome_app/lib/features/home/ui/components/timer_duration_picker.dart), lớp bao ngoài bộ trượt và [thanh trượt dùng chung](../../zenhome_app/lib/core/widgets/luxury_slider.dart) đều có `RepaintBoundary`. Thử lần lượt bỏ lớp ngoài và giảm bóng nút kéo. Đo lại cùng đường kéo sau từng thay đổi, kiểm tra giá trị cuối và hiệu ứng chọn. Đây là giả thuyết cần đo.
- Khi vuốt từ Trang chủ, so cùng quãng vuốt đi qua [vùng ngữ cảnh](../../zenhome_app/lib/features/home/ui/components/scene_shortcuts.dart) với quãng vuốt trên phần trống. Kiểm tra tranh chấp cử chỉ ở hàng kéo thả và số lớp phải vẽ lại trong [khung điều hướng](../../zenhome_app/lib/features/home/ui/home_navigation_dock.dart). Giữ ba điều kiện là chuyển đúng trang, không chạy cảnh khi vuốt và vẫn đổi được thứ tự bằng nhấn giữ.

## Đo tiếp trên máy thật

1. Cố định dữ liệu, độ sáng, tỷ lệ chữ và trạng thái mạng. Đảo thứ tự bản gốc và bản thử giữa các lượt. Ghi model, tần số quét thực tế, nhiệt độ và chế độ tiết kiệm pin.
2. Dùng Flutter DevTools Performance để tìm khung chậm nhất khi vuốt và kéo. So riêng thời gian dựng widget, vẽ, hiệu ứng mờ, bóng và các lớp phải vẽ lại. Chỉ thay một yếu tố mỗi lần.
3. Đo thêm độ trễ từ chạm tới phản hồi đầu tiên, thời gian ổn định sau khi thả, cuộn danh sách dài và thay đổi trạng thái đồng thời ở 8, 24, 80 thiết bị. Thử cả khi bật giảm chuyển động.
4. Đối chiếu ảnh trước và sau, kiểm tra không mất nhãn, phạm vi điều khiển hay phản hồi lựa chọn. Chỉ giữ tối ưu nếu cải thiện lặp lại trên thiết bị thật và không tăng thao tác nhầm.

[Hướng dẫn máy ảo](gia-lap.md) · [Kế hoạch](README.md)
