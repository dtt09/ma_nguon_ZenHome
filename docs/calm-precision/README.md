# ZenHome · Bố cục, kính mờ và mép cuộn

Bản giao diện trên nhánh `feature/calm-precision` bắt đầu từ `c086803` của `main`. Mã giao diện đã kiểm tra ở `51ab31e`. Ứng dụng giữ phiên bản 1.9.2+217, `compileSdk` 36 và `targetSdk` 34. Bản thử dùng nhà và thiết bị mô phỏng. Các số liệu dưới đây không xác nhận hiệu năng của bản phát hành trên Redmi.

| Hạng mục | Kết quả chính |
| --- | --- |
| [Mép cuộn](scroll-review.md) | 45 vị trí trong mã. Các thanh cố định vẫn rõ, phần nội dung sắp khuất mờ theo khoảng cách. |
| [Bảng trượt](sheet-edges.json) | Bỏ hai nét viền sát đáy và hai bên, cả khi tắt kính. |
| [Điều hướng Android](system-bars.json) | Không thấy dải đen trong 88 ảnh kiểm tra và 12 ảnh thử lại khi đóng bàn phím. Bàn phím mặc định trên Android 8.0 và 17 vẫn có thể tự tô đen. |
| [Độ mượt](measurements.json) | Đã đo cuộn, đổi tab và mở bảng. Chưa đạt ổn định cả hai mục tiêu trên máy ảo. Cần đo trên Redmi. |

## Những điểm nên xem trước

1. **Trang chủ.** Đổi phòng, kéo dải chọn phòng sang hai phía, cuộn lưới thiết bị rồi kéo ngược về đầu. Thẻ khuất dần ở chỗ tiếp giáp với thanh thông tin và thanh tab. Tên nhà, tình trạng kết nối và ba tab luôn rõ. Ở cuối danh sách, toàn bộ hàng cuối và nút thao tác phải đọc được.
2. **Kết nối Hub.** Chạm nhãn kết nối ở góc trên. Nền kính chỉ lấy mẫu khi bảng trên cùng đã dừng chuyển động. Vào **Cài đặt → Giao diện và ngôn ngữ → Kính mờ** để bật hoặc tắt. App ghi nhớ lựa chọn trên máy.
3. **Xoay ngang.** Ở chiều rộng đủ lớn, lời chào nằm cạnh nhiệt độ và thanh phòng nằm cạnh phần sắp xếp. Mỗi thẻ trên màn thấp xếp biểu tượng, tên, trạng thái và công tắc trên cùng một hàng nếu đủ chỗ. Cỡ chữ lớn có thể đưa nội dung về một cột. Cảnh báo rơ-le vẫn dùng hết chiều rộng an toàn.
4. **Biểu mẫu và bảng nổi.** Mở bàn phím, chạm vào trường cuối và đóng bàn phím. Kiểm tra lại nút Lưu, Xác nhận, Hủy và trạng thái của bản nháp. Nền thanh hệ thống phải khớp với màn hình vừa trở lại.

![Mép trên, mép dưới, dải chọn phòng và bảng kết nối trong hai giao diện](scroll-edges.png)

## Phạm vi và quyết định thiết kế

Đã rà 65 màn hình và trạng thái theo 9 nhóm. Mỗi trạng thái có bản sáng và tối. Một màn có thể có nhiều trạng thái như đang tải, ngoại tuyến, lỗi hoặc xác nhận.

| Nhóm | Số trạng thái | Điểm cần kiểm tra |
| --- | ---: | --- |
| Trang chủ | 12 | Kết nối, đổi nhà, đổi phòng, điều khiển, hẹn giờ nhanh và xác nhận lệnh |
| Tiện ích | 7 | Ngữ cảnh, hẹn giờ, lịch định kỳ, lịch đã lưu khi mất mạng |
| Thông báo | 2 | Lọc theo loại, ngày và mức quan trọng |
| Cài đặt và thành viên | 7 | Cỡ chữ, bảng màu, kính mờ, quyền và các trạng thái tải |
| Quản trị và hỗ trợ | 8 | Rơ-le, cấu hình Hub, mạng, phản hồi và lịch sử cập nhật |
| Bắt đầu và tài khoản | 15 | Hướng dẫn, đăng ký, đăng nhập, OTP và khôi phục |
| Hồ sơ và bảo mật | 4 | Thông tin cá nhân, liên kết tài khoản, phiên và xác nhận xóa |
| Thiết lập Hub | 6 | Hướng dẫn, Wi-Fi, MQTT nâng cao và kết quả ghép nối |
| Cập nhật ứng dụng | 4 | Bản cập nhật mẫu, tải xuống, lỗi và yêu cầu cập nhật |

**Bố cục.** Bộ ảnh đối chiếu gồm Hunonic, RalliSmart, FPT Life, Lumi Life+, Tuya Smart, eWeLink, Smart Life, Aqara Home và Shelly Smart Control. Ưu tiên dải lọc phòng ngắn như FPT Life, lưới thiết bị dễ quét như Tuya và lối tắt ngữ cảnh như Lumi. Việc nhóm theo phòng và phân biệt chạm với nhấn giữ cũng tham khảo [Apple Home](https://support.apple.com/guide/iphone/intro-to-home-iph22d98bbca/27/ios/27), [Google Home](https://support.google.com/googlehome/answer/7073578?hl=en) và [SmartThings](https://www.samsung.com/us/support/answer/ANS10002533/).

**Chữ và biểu tượng.** Dùng Be Vietnam Pro đóng gói cùng ứng dụng và biểu tượng Lucide. Tên phòng chỉ hiện lại trên mỗi thẻ khi cần phân biệt nhiều phòng. Màu, biểu tượng và chữ cùng truyền đạt các trạng thái bật, tắt, chưa rõ, đang xử lý, khóa an toàn và chỉ đọc. Khi mất mạng, trạng thái cũ có nhãn riêng. Giao diện giữ luồng xác nhận cho thiết bị chưa rõ trạng thái, ngăn chạm lặp khi đợi phản hồi và tách bộ đếm khóa khỏi cả danh sách.

**Điện thoại nhỏ.** Trên màn hình dọc thấp, nhãn trạng thái kết nối thu gọn và giữ thông tin đầy đủ trong chú thích. Với nhà mẫu và cỡ chữ 130% ở 320 × 568 dp, thiết bị đầu nằm trọn phía trên dải mờ. Cảnh báo luôn được ưu tiên nếu có. Nút sắp xếp giữ vùng chạm tối thiểu 48 × 48 dp. Các menu sắp xếp, chọn nhà và lịch trình cắt phần tô sáng theo góc bo.

**Mép cuộn.** Đã rà [45 vị trí trong 30 tệp](scroll-review.md) gồm 33 vùng dọc, 8 vùng ngang, một vòng chọn, hai bộ chuyển trang và một danh sách sắp xếp dùng vùng cuộn cha. [ZenScrollBehavior](../../zenhome_app/lib/core/widgets/zen_ui/zen_scroll_edges.dart) dùng khoảng cách còn khuất ở hai đầu. Dải chuyển sắc dọc dài 24 dp, dải ngang 20 dp. Cường độ tăng theo khoảng cách và về 0 khi hết nội dung. Trên nền đặc, hai dải vẽ riêng và nhận màu từ bề mặt gần nhất, kể cả khi thẻ nằm trong một bảng kính. Khi danh sách đặt thẳng trên kính, một mặt nạ trong suốt theo vùng nhìn cho phép nền kính thực sự xuyên qua ở sát mép. Mặt nạ chỉ được vẽ khi có nội dung khuất, dùng lại dải chuyển sắc khi mức mờ giữ nguyên và tắt khi bàn phím mở, khi giảm chuyển động hoặc khi tắt kính. Các dải bỏ qua chạm và không dựng lại cây nội dung theo từng điểm cuộn. Các vùng cuộn lồng nhau được tách theo trục và độ sâu. Trang lật, ô nhập chữ, danh sách không tự cuộn và chế độ tương phản cao được loại trừ.

**Bảng chạm mép.** Bỏ nét viền ngoài và đường sáng lồng bên trong ở [bảng trượt](../../zenhome_app/lib/core/widgets/zen_ui/zen_sheet.dart) và bỏ viền trong [bảng thao tác](../../zenhome_app/lib/core/widgets/zen_liquid_glass.dart) dùng cho xác thực hoặc quản trị. Giữ góc bo phía trên, đường viền của các hộp thoại rời và thanh tab nổi. [Bốn kiểm thử điểm ảnh](../../zenhome_app/test/core/zen_sheet_edges_test.dart) phát hiện một bước đổi màu ở hàng cuối trên bản cũ, rồi đều qua khi sửa. Mỗi bài kiểm tra cả hai kiểu bảng ở một tổ hợp sáng hoặc tối với kính bật hoặc tắt. So sánh năm điểm ảnh sát mép với vị trí cách cạnh 8 px.

**Kính mờ.** [ZenGlassPanel](../../zenhome_app/lib/core/widgets/zen_ui/zen_glass_panel.dart) giới hạn bộ lọc nền trong khung bảng nổi. Không có bộ lọc lấy mẫu nền trên từng thẻ hoặc thanh tab. Thanh tab có nền đậm tối thiểu 96%. Khi giảm chuyển động, bật tương phản cao, nhập chữ hoặc một bảng khác đang che phía trên, bộ lọc tắt. Các nút mở bảng và chuyển tab đã bỏ phần gợn sóng kéo dài dưới lớp kính. Hiệu ứng mờ mép cuộn hoạt động độc lập với tùy chọn kính.

## Thanh hệ thống Android

[ZenSystemBars](../../zenhome_app/lib/core/theme/zen_system_bars.dart) yêu cầu nền và đường phân cách trong suốt. Biểu tượng hệ thống chuyển độ sáng theo giao diện. Nút và nội dung tương tác vẫn chừa vùng an toàn. [MainActivity](../../zenhome_app/android/app/src/main/kotlin/com/example/zenhome_app/MainActivity.kt) khôi phục bố cục tràn mép sau khi cửa sổ lấy lại tiêu điểm trên API 26–28. Cấu hình khởi động, sáng và tối dùng cùng quy tắc. Tham khảo [hướng dẫn Android](https://developer.android.com/develop/ui/views/layout/edge-to-edge) và [tài liệu Flutter về giao diện hệ thống](https://api.flutter.dev/flutter/services/SystemChrome/setEnabledSystemUIMode.html).

**Kết quả trên Android 8–17.** Đã chạy 12 máy ảo x86_64 từ API 26 đến 37, gồm cả 8.1 và 12L, màn hình 720 × 1520 px ở mật độ 2×. Dùng ảnh hệ thống Google APIs ở Android 10 vì máy ảo AOSP cấu hình thử chỉ cấp 16 MB cho ứng dụng và hết bộ nhớ khi tải. Không đổi giới hạn bộ nhớ trong ứng dụng. Lượt kiểm tra thanh hệ thống trải qua nhiều bản trên cùng nhánh. Đã thử lại sau lần sửa xử lý tài nguyên ở API 26, 34, 36 và 37.

- **88 ảnh khi giao diện đã ổn định và bàn phím đóng** đều có nội dung, không ghi nhận dải đen sát đáy hoặc hai bên. 42 ảnh Trang chủ dọc gồm 24 ảnh dùng ba phím và 18 ảnh dùng cử chỉ từ Android 10 đến 17. Ở cả 42 ảnh, màu chiếm nhiều nhất ở cạnh trên và cạnh dưới khớp nền ứng dụng, sáng `#F4F2EE`, tối `#0B0F14`. 46 ảnh còn lại kiểm tra bảng nổi, xoay ngang, cuộn, camera và trạng thái sau khi đổi kiểu điều hướng hoặc trở về dọc.
- **Camera và vùng an toàn.** Mô phỏng lỗ camera trên Android 14 ở chiều dọc và cả hai chiều ngang. Phần nền vẫn phủ sát viền, phần điều khiển tránh vùng bị che. Sau khi tắt mô phỏng lỗ camera, Android vẫn báo thanh trên cao 136 px ở lượt thử này. Ứng dụng tiếp tục chừa đúng chiều cao đó. Không ép một khoảng cố định theo mẫu máy.
- **Độ rõ ký hiệu.** Trên Android 9, bộ ba phím hệ thống màu xám ở chế độ sáng có độ tương phản cao nhất 2,9963∶1 so với nền. Đây là trường hợp duy nhất trong 42 ảnh có một dải không đạt mốc tham khảo 25 điểm ảnh ở 3∶1. Có 2.004 điểm ảnh của dải này đạt 2∶1. Giữ nền trong suốt, ghi riêng trường hợp này trong `contrastNotes`. Việc đếm điểm ảnh giúp phát hiện mất ký hiệu, không thay thế đánh giá khả năng đọc trên điện thoại.

Kết quả này áp dụng cho các ảnh đã lấy mẫu. Màu biểu tượng trong lúc Android vừa khởi động, màn hình khởi chạy của hệ điều hành và cách HyperOS vẽ thanh cử chỉ có thể khác.

**Kiểm tra sau khi bỏ viền ở `51ab31e`.** Với ảnh Flutter sáng và tối ở 320 × 568 và 390 × 844 dp, chênh lệch màu lớn nhất giữa năm điểm sát cạnh và vị trí 8 px bên trong giảm từ **40 xuống 2** trên thang 0–255. Đo riêng tại Android 8.0 với ba phím và Android 17 với ba phím hoặc cử chỉ. Lấy thêm 12 ảnh gồm 6 cặp Trang chủ và bảng Hub, ngoài 88 ảnh đã nêu. Cả 12 ảnh không có dải đen. Trên 6 ảnh mở bảng, mức chênh lệch lớn nhất ở vùng lấy mẫu là **1/255**. Các điểm đo tránh hình phím và vạch cử chỉ. Xem [giá trị từng cạnh](sheet-edges.json).

![Phần dưới bảng Hub trên máy ảo Android 8.0 và 17 với ba phím và cử chỉ](sheet-android.png)

**Đổi kiểu điều hướng khi đang dùng app.** Trên máy ảo Android 16, khi đổi giữa cử chỉ và ba phím, Android từng tạo lại cửa sổ Flutter. Ở hai lượt đối chứng, 4 trong 18 ảnh ZenHome có vùng nội dung đen, đều ở gần giây 2 và 3. Cùng máy đó, Cài đặt Android có đủ nội dung ở cả 18 ảnh. Sau khi thêm `assetsPaths` vào [cấu hình MainActivity](../../zenhome_app/android/app/src/main/AndroidManifest.xml), Android cập nhật vùng an toàn ngay trong cửa sổ hiện tại. [Khai báo của Android](https://android.googlesource.com/platform/frameworks/base/+/master/core/res/res/values/attrs_manifest.xml#1060) mô tả thay đổi lớp tài nguyên lúc chạy.

Thử lại bốn lượt hai chiều bằng lệnh chuyển lớp điều hướng của Android trên AVD. Cả 48 ảnh đều giữ được nội dung và nhật ký không ghi nhận lần nào khởi tạo lại cửa sổ ZenHome. Độ lệch dọc đo được ở giữa danh sách là **0 px** ở cả hai lượt đã cuộn. Bảng Hub dịch lên **48 px** khi đổi về ba phím. Mỗi lượt có một ảnh trước khi đổi và 11 ảnh lấy mẫu trong khoảng 12 giây sau lệnh. Đây là ảnh lấy mẫu rời, không chứng minh được trạng thái của mọi khung hình xen giữa. Xem [phép đo khi chuyển chế độ](navigation-change.json).

![Các thanh điều hướng chụp từ máy ảo Android](android-bars.png)

Kiểm tra màu trên ảnh PNG gốc trước khi thu nhỏ. Mỗi ảnh phải có nội dung ứng dụng ở vùng giữa. Hai cạnh ngoài và dải cuối được kiểm tra bằng cách đếm hàng hoặc cột có trên 90% điểm ảnh đen tuyệt đối. Dải đo rộng tối đa 120 px khi dọc và 105 px khi ngang. Đối chiếu thêm màu xuất hiện nhiều nhất ở dòng cuối với nền Trang chủ để nhận diện cả dải lệch màu. Có thể kiểm tra lại các phép đo trong [system-bars.json](system-bars.json).

**Bàn phím.** Trên máy ảo Android 8.0 và 17, bàn phím hệ thống mặc định có thể tự tô đen vùng điều hướng khi đang nhập. Ảnh chụp lúc mở bàn phím có lần lượt 75 và 88 hàng với trên 90% điểm ảnh đen. Khi đóng lại, cả hai máy trở về 0 hàng, nền app khớp từ cạnh trên tới cạnh dưới. Đây là số đo riêng, không gộp vào các ảnh Trang chủ ở trên. Android có thể giao phần này cho cửa sổ nhập liệu. Xem [mã xử lý cửa sổ Android 8](https://github.com/aosp-mirror/platform_frameworks_base/blob/android-8.0.0_r1/services/core/java/com/android/server/policy/PhoneWindowManager.java#L7346-L7364) và [bộ điều khiển điều hướng của bàn phím Android](https://github.com/aosp-mirror/platform_frameworks_base/blob/main/core/java/android/inputmethodservice/NavigationBarController.java).

## Bằng chứng kiểm tra

- **146/146** bài kiểm thử Flutter đạt. Bản gốc có 37 bài. Bộ kiểm thử kiểm tra các cặp màu văn bản chính ở ngưỡng 4,5∶1 trên từng bảng màu sáng và tối.
- Phân tích tĩnh báo **0 lỗi, 17 cảnh báo và 149 gợi ý**. Cả 17 cảnh báo trùng với mã gốc, tập trung ở năm tệp ngoài phạm vi chỉnh sửa. Chúng nằm trong phần mạng cục bộ, phiên, tiện ích nhà, xác thực quản trị và đồng bộ xác thực.
- **910 lượt kết xuất** từ 65 trạng thái × 2 giao diện × 7 cấu hình. Tiếng Việt gồm 390 × 844 ở 100%, 320 × 640 ở 200%, 320 × 568 ở 130%, ngang 760 × 360 ở 100% và ngang 640 × 320 ở 200%. Tiếng Anh gồm 360 × 760 ở 150% và ngang 844 × 390 ở 130%. Hai cấu hình ngang tiếng Việt chừa 24 dp phía trên và 48 dp bên phải. Trường hợp 320 × 568 chừa 32 dp trên, 48 dp dưới. Trường hợp 844 × 390 chừa 44 dp bên trái cho camera, 24 dp trên và dưới. Không ghi nhận tràn bố cục hay thao tác thử trượt mục tiêu. Đây là kết xuất Flutter với dữ liệu mẫu.
- [Kiểm tra điểm ảnh, vị trí cuộn và vùng chạm](../../zenhome_app/test/core/zen_scroll_edges_test.dart), [kiểm tra thanh Android](../../zenhome_app/test/core/zen_system_bars_test.dart), [kính và bàn phím](../../zenhome_app/test/core/zen_glass_panel_test.dart), [xoay và phóng chữ](../../zenhome_app/test/features/home/dashboard_overview_test.dart) và [lưới điều khiển](../../zenhome_app/test/home_responsive_test.dart) đều nằm trong nhánh.
- Bộ xem ngoại tuyến có **212 ảnh** gồm 130 ảnh mới, 38 ảnh trước khi thêm kính, 24 ảnh từ giao diện gốc cùng 20 ảnh minh họa cuộn, màn hình nhỏ và thanh hệ thống. Hai ảnh dài cho phép thử cuộn danh sách. Khi mở ngoại tuyến, 212 ảnh đều giải mã được và 65 trạng thái vừa vùng hiển thị qua 455 trường hợp ở 7 kích thước cửa sổ. Công tắc trên ảnh chỉ để xem. Chọn **Trang chủ → Tổng quan căn nhà → Cuộn thử** để kéo danh sách, hoặc **Kết nối Hub → Màn nhỏ · Chữ 130%** để xem bảng trên màn thấp. Tệp hoàn chỉnh chiếm 4.944.496 byte.

## Hiệu năng

Đo trên máy ảo Android 14 ở 60 Hz, 720 × 1520 px, Flutter 3.47.5 ở chế độ profile, dữ liệu mẫu ngoại tuyến. Các lượt đo dùng ứng dụng thử riêng trên máy ảo. Nhóm có tên bắt đầu bằng `final-` đo ngay trước khi bỏ viền bảng. Phần cuối mục này ghi lại kết quả trên bản `51ab31e` sau khi bỏ viền. Không sử dụng tài khoản hay thiết bị điện trong nhà. [Số đo và các khoảng thời gian gốc](measurements.json) gồm cả các lượt chậm và lượt thiếu mẫu.

| Thao tác | Lượt đo | Hợp lệ | Khung/giây | P95 giữa hai khung (ms) | Khoảng dài nhất (ms) | Vẽ lâu nhất trong Flutter (ms) |
| --- | --- | ---: | ---: | ---: | ---: | ---: |
| Ba lần chuyển tab đầu | `final-glass-start` | 2/3 | 35,77 | 99,70 | 99,70 | 138,58 |
| Chuyển tab khi đã tải | `final-glass-warm` | 6/6 | 58,31 | 19,86 | 33,31 | 25,44 |
| Chuyển tab trong lượt dài | `final-sustained` | 6/6 | 53,64 | 33,56 | 83,19 | 86,42 |
| Cuộn đi và về | `final-sustained` | 10/10 | 55,41 | 19,51 | 301,52 | 291,05 |
| Mở bảng Hub trước khi rút gọn hiệu ứng chạm | `avd-fade-glass-warm` | 5/5 | 43,88 | 49,16 | 82,86 | — |
| Mở bảng Hub khi bật kính | `final-glass-warm` | 5/5 | 51,40 | 35,12 | 98,89 | 90,35 |
| Mở bảng Hub khi tắt kính | `final-glass-off` | 5/5 | 58,89 | 18,85 | 32,08 | 21,09 |
| Mở bảng Hub khi bật kính trở lại | `final-glass-on` | 5/5 | 54,15 | 34,92 | 64,59 | 132,64 |
| Mở bảng Hub sau thay đổi camera | `final-offset` | 5/5 | 50,25 | 40,73 | 82,26 | 40,20 |

**Cách đọc.** Tần số hiển thị bằng số khoảng có dữ liệu chia cho tổng thời gian của các khoảng đó. P95 là mốc mà 95% số khoảng đã đo ngắn hơn hoặc bằng. Công cụ lấy mốc trình bày của SurfaceFlinger trong cửa sổ 1.000 ms. Cột cuối đo riêng giai đoạn vẽ của Flutter, gồm cả những lần không thu đủ mốc trình bày, nếu có dữ liệu. Hai phép đo có phạm vi khác nhau. Ví dụ, lượt chuyển tab `final-glass-on` có giá trị tổng hợp 60,20 khung/giây nhưng một lần mở Cài đặt chỉ thu được ít khung và Flutter ghi nhận một khung mất 483,03 ms để vẽ. Khi mở bàn phím trong luồng tài khoản mẫu, khoảng dài nhất giữa hai khung đạt 415,69 ms. Cửa sổ bàn phím được Android vẽ riêng.

Trong lượt `final-sustained`, năm cặp chạm mở và đóng bảng dùng tọa độ cũ sau khi thay đổi camera. Ảnh cho thấy bảng không mở. Các lần này vẫn lưu trong dữ liệu, đã loại khỏi phép tính. Lượt `final-offset` dùng tọa độ theo thanh trạng thái cao 136 px và đã xác nhận lại trạng thái mở, đóng.

**Kết luận.** Cuộn và chuyển tab có thể chạm 58–60 khung/giây khi đã tải, nhưng máy ảo **chưa đạt ổn định** cả hai mục tiêu từ 58 khung/giây và P95 tối đa 17 ms. Chênh lệch giữa hai phiên còn phụ thuộc tải máy chủ. Trong loạt thử này, tắt kính giúp mở bảng nhanh hơn. Không suy ra mức tăng cố định trên điện thoại từ các mẫu này.

**So sánh bộ lọc.** [112 thao tác mở và đóng bảng](glass-trials.json) trên một bản thử riêng. Mỗi cách được làm nóng một lượt, sau đó thử 5 vòng đổi thứ tự. Hai cách cùng độ mờ được thử đối đầu thêm 10 vòng, luân phiên cách chạy trước. Mỗi vòng dùng cùng nội dung và cùng vị trí. Bản thử có bộ chọn phương án riêng, không đưa bộ chọn đó vào ứng dụng. Việc so sánh diễn ra trước khi bỏ nét viền ở sát màn hình.

| Cách lấy mẫu | Khung/giây khi mở, 5 lần | P95 hiển thị (ms) | Trung vị vẽ khung cuối (ms) | Khung vẽ quá 50 ms |
| --- | ---: | ---: | ---: | ---: |
| Sigma 9, giữ màu biên | 50,21 | 35,39 | 17,31 | 2 |
| Sigma 5, giữ màu biên | 48,04 | 51,71 | 50,69 | 4 |
| Sigma 5, giới hạn trong bảng | 48,03 | 46,13 | 39,70 | 5 |
| Sigma 9, giới hạn trong bảng | 53,83 | 35,35 | 41,62 | 0 |
| Thu nhỏ 3 lần, sigma 3 rồi phóng lại | 52,65 | 33,73 | 35,05 | 2 |
| Sigma 3,5, giữ màu biên | 52,05 | 38,56 | 52,78 | 4 |

Trong 10 lượt mở bổ sung cho mỗi cách ở sigma 9, giữ màu biên đạt 54,65 khung/giây, P95 hiển thị 34,70 ms và có 2 khung vẽ quá 50 ms. Cách giới hạn trong bảng đạt 52,48 khung/giây, 34,50 ms và có 4 khung vẽ quá 50 ms. P95 riêng của phần vẽ Flutter tốt hơn khi giới hạn vùng (19,61 ms so với 29,02 ms), trong khi trung vị thời gian vẽ khung cuối gần nhau (32,44 và 31,02 ms). Hai trong mười lượt của cách đầu và một trong mười lượt của cách sau thu được dưới mười khung. Khung cuối thu được có thể khác khung bật kính.

Giữ `sigmaX = sigmaY = 9` và `TileMode.clamp`. Kết quả chưa cho thấy phương án thay thế mượt hơn nhất quán. Trên ảnh, giảm độ mờ cũng khiến hình công tắc phía sau bảng hiện rõ hơn. Cách giới hạn chi phí hiện dùng là chỉ vẽ một [bộ lọc nền](https://api.flutter.dev/flutter/widgets/BackdropFilter-class.html) cho bảng trên cùng khi đã dừng, bên trong phần được cắt theo góc bo.

### Đo lại bản bỏ viền

Lần đầu chạy sau khi cài gói thử (`rimless-start`) và lượt tiếp theo trên cùng máy ảo (`rimless-sustained`). Lấy ảnh sau mỗi thao tác. Đã đối chiếu 49 ảnh kết quả với các trạng thái Trang chủ, Tiện ích, Cài đặt, danh sách sau khi cuộn và bảng Hub. Bảng dưới chọn các nhóm chính. Toàn bộ dữ liệu gốc nằm trong [measurements.json](measurements.json).

| Nhóm thao tác | Hợp lệ | Khung/giây | P95 hiển thị (ms) | Khoảng dài nhất (ms) | P95 dựng (ms) | P95 vẽ (ms) | Vẽ lâu nhất (ms) |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| Ba lần đổi tab đầu tiên | 3/3 | 10,88 | 198,22 | 198,22 | 133,31 | 112,06 | 112,06 |
| Hai lần vuốt đầu tiên | 2/2 | 34,32 | 50,26 | 250,58 | 2,83 | 42,72 | 383,41 |
| Đổi tab lại trong lượt đầu | 6/6 | 52,57 | 33,86 | 36,73 | 3,35 | 22,15 | 34,85 |
| Năm lần mở Hub trong lượt đầu | 5/5 | 33,42 | 98,57 | 310,30 | 15,69 | 260,73 | 466,17 |
| Đổi tab ở lượt sau | 6/6 | 60,32 | 19,11 | 22,61 | 4,27 | 19,95 | 516,24 |
| Vuốt dọc ở lượt sau | 10/10 | 50,40 | 34,26 | 167,96 | 1,41 | 17,95 | 315,91 |
| Mở Hub ở lượt sau | 5/5 | 52,66 | 32,46 | 82,92 | 3,29 | 20,22 | 432,63 |
| Đóng Hub ở lượt sau | 5/5 | 60,42 | 22,07 | 22,84 | 2,64 | 386,84 | 422,00 |

Ở lượt sau, trung vị tần số của từng lần vuốt là **50,28 khung/giây**. Tần số tính trên toàn bộ các khoảng là **50,40 khung/giây**. Trong 377 khoảng hiển thị khi vuốt có 11 khoảng dài hơn 50 ms. Thời gian dựng của Flutter ở P95 chỉ 1,41 ms nhưng phần vẽ đạt 17,95 ms và có một khung vượt 300 ms. Khi đổi tab ở lượt sau, chỉ số trình bày trung bình xấp xỉ 60 khung/giây vẫn bỏ sót một lần Flutter ghi nhận 516,24 ms ở phần vẽ. Tần số tính từ cửa sổ ngắn có thể nhỉnh hơn tần số danh định của màn hình. Không dùng tốc độ của một vài lượt tốt để kết luận toàn bộ máy đạt mục tiêu. Việc bỏ đường viền giải quyết chênh màu sát cạnh. Các số đo trên không đủ để quy chênh lệch thời gian giữa hai phiên cho riêng thay đổi này.

## Cách kiểm tra lại

Tại thư mục `zenhome_app`, dùng Flutter đã cài của dự án. Lệnh phân tích vẫn in đầy đủ cảnh báo hiện có.

```sh
flutter pub get
flutter analyze --no-fatal-warnings --no-fatal-infos
flutter test -r expanded
```

Để kiểm tra trên điện thoại Redmi với bản thử an toàn, dùng [công cụ đo của dự án](../../zenhome_app/tool/measure_android_tabs.cjs) với đúng gói ZenHome. Đo riêng lần đầu và lần đã tải. Ở mỗi lượt, giữ nguyên tần số màn hình, cùng nhà mẫu, cùng số thiết bị, cùng quãng vuốt và không bật quay màn hình.

```sh
node tool/measure_android_tabs.cjs
node tool/measure_android_tabs.cjs --trace tabs.pftrace
```

## Việc còn cần xác nhận trước phát hành

1. **Redmi và HyperOS.** Kiểm tra cử chỉ, ba nút, vùng camera, phím quay lại, cả hai chiều ngang và bàn phím người dùng đang dùng. Lặp từng thao tác tối thiểu 5 lần ở 60 Hz, đo riêng 120 Hz nếu thiết bị cho phép. Mục tiêu của tài liệu thiết kế là từ 58 khung hình/giây và P95 không quá 17 ms ở 60 Hz cho chuyển tab và cuộn Trang chủ.
2. **Đo các lần khựng đã thấy trên giả lập.** Trên máy thật, ưu tiên đo lần mở Tiện ích và Cài đặt đầu tiên, cuộn 10 lần, sau đó mở và đóng bảng Hub khi bật và tắt kính. Nếu vẫn xuất hiện khung trên 50 ms, dùng đường thời gian của Flutter và Perfetto để đối chiếu lúc nhận thao tác, dựng nội dung, vẽ và hiển thị. Giữ công tắc tắt kính cho máy yếu.
3. **Tích hợp.** Nhánh xuất phát từ mã sạch trên GitHub. Cần đối chiếu riêng các thay đổi nghiệp vụ đang phát triển ở nhánh khác khi tích hợp. Kiểm tra trên môi trường thử với Hub và tài khoản được phép trước khi phát hành. Trong lượt kiểm tra này không gửi OTP, lệnh điều khiển thật, cập nhật firmware hay yêu cầu xóa dữ liệu.
