# Quy tắc bố trí và biểu tượng ZenHome

Người mở app để tắt quạt cần nhận ra đúng nhà, đúng phòng, đúng quạt và trạng thái của nó trước khi chạm. Người muốn chạy nhiều lệnh cùng lúc cần nhận ra ngữ cảnh bằng cả hình lẫn tên.

## Bố trí theo việc cần làm

| Vị trí | Nội dung và hành vi | Khi diện tích hẹp |
| --- | --- | --- |
| Đầu trang | Bộ chọn nhà bên trái, kết nối Hub bên phải. Giữ cảnh báo khẩn cấp phía trên các công tắc. | Cho phép nhãn trạng thái xuống dòng. Giữ cảnh báo trước vùng thao tác. |
| Phạm vi điều khiển | Nhà một phòng dùng tên phòng làm tiêu đề, bên dưới là số thiết bị và vai trò. Chuông và hồ sơ nằm bên phải. Nhà nhiều phòng giữ dải chọn phòng. | Đưa nhóm nút xuống dòng khi hàng tiêu đề thiếu chỗ. Khi đã lọc theo phòng, bỏ dòng tên phòng lặp trên mỗi thẻ. |
| Thiết bị | Biểu tượng và công tắc nằm cùng hàng. Tên thiết bị đứng trước trạng thái. Hình cho biết loại thiết bị, chữ BẬT hoặc TẮT và vị trí công tắc cho biết trạng thái. | Giữ trọn tên ngắn, cho tên dài xuống dòng. Ưu tiên đọc đúng tên và trạng thái khi cân nhắc số cột. |
| Ngữ cảnh | Mỗi thẻ có hình, tên, dấu chia sẻ hoặc riêng tư và số lệnh. Chạm thẻ để chạy, chạm dấu ba chấm để quản lý, nhấn giữ để sắp xếp. | Khi đủ chỗ cho hai cảnh, chia đều chiều rộng. Khi còn cảnh ở ngoài màn hình, thanh cuộn gợi ý vuốt ngang. Chuyển sang danh sách dọc khi chỉ đủ một cột. |
| Tạo ngữ cảnh | Đặt tên, chọn hình rồi chọn lệnh theo thiết bị. Lưới hình có nhãn cho lựa chọn hiện tại, viền chọn và mô tả khi nhấn giữ. | Lưới co theo chiều ngang. Các lệnh **Bỏ qua**, **BẬT**, **TẮT** xuống hàng khi cần. Bỏ qua nghĩa là không đưa thiết bị vào cảnh. |
| Hẹn giờ | Chọn thiết bị → hành động → thời lượng → bắt đầu. Hiện sẵn 5, 15, 30 phút và 1 giờ. Dấu ba chấm mở 9 mốc còn lại. Chạm thời lượng để nhập từ 1 đến 1.440 phút. | Xếp dọc hai lựa chọn khi chữ lớn. Mốc thời lượng tự xuống dòng. Dành riêng một vùng cho Lịch trình theo giờ. |

## Cách chọn hình

Dùng cùng họ nét Lucide đã có trong app. Ưu tiên hình dạng dễ nhận ra khi bỏ màu. Không đổi hình quạt thành nút nguồn chỉ vì quạt đã tắt. Với nút chỉ có hình, đưa động từ và đối tượng vào tên trợ năng, chẳng hạn “Tùy chọn ngữ cảnh · Đọc sách”.

| Ý nghĩa | Ký hiệu Lucide trong mã | Quy tắc |
| --- | --- | --- |
| Quạt, đèn, ổ cắm | `fan`, `lightbulb`, `plugZap` | Tái dùng ở thẻ, tạo cảnh, hẹn giờ và lịch trình. |
| Máy bơm, điều hòa, TV, đèn ngủ | `droplet`, `wind`, `tv`, `moon` | Tra theo mã cấu hình. Mã chưa biết dùng `boxes` và giữ tên thật. |
| Nhiều thiết bị được chọn | `layoutGrid` | Tránh gợi ý rằng lệnh chỉ tác động lên một thiết bị. |
| Phòng khách, phòng ngủ, bếp, ngoài trời | `sofa`, `bed`, `utensils`, `fence` | So khớp chính xác mã `room_1` đến `room_4` trước khi xét tên. |
| Làm việc, phòng tắm, phòng ăn, phòng thờ | `lampDesk`, `bath`, `utensilsCrossed`, `landmark` | Tương ứng `room_5` đến `room_8`. |
| Sân thượng, hành lang, nhà xe | `house`, `footprints`, `warehouse` | `room_10` và `room_11` có ký hiệu riêng, tránh nhầm với `room_1`. Phòng chưa rõ dùng `doorOpen`. |
| Đọc sách, tắt toàn bộ | `bookOpen`, `power` | Gợi ý từ tên hoặc danh sách lệnh cho hình mặc định và trường hợp dữ liệu cũ được nhận diện. Giữ lựa chọn cụ thể của người tạo. |
| Chia sẻ, riêng tư, quản lý | `globe`, `lockKeyhole`, `ellipsis` | Dấu phạm vi đi cùng số thao tác. Nút quản lý có vùng chạm riêng. |
| Tắt sau, bật sau | `powerOff`, `power` | Luôn kèm động từ. Hiển thị riêng giá trị thời gian sẽ gửi. |

**Lưới 14 hình ngữ cảnh** gồm mặc định, đọc sách, nguồn, xem phim, bữa ăn, chơi game, ban đêm, làm việc, nghe nhạc, tập luyện, cà phê, đồ uống, đi bộ và về nhà. Hình rộng 22 dp trong ô cao 50 dp. Nút menu, ô chọn hình và các lựa chọn thời lượng mới có mục tiêu chạm ít nhất 48 × 48 dp. Hình trong thẻ ngữ cảnh rộng 21 dp. Tên có tối đa hai dòng trên thẻ, cần kiểm thử các tên dài có cùng tiền tố.

**Tương thích dữ liệu** được ưu tiên khi đổi giao diện. Ví dụ, một cảnh mang tên Đọc sách đã chọn hình phim thì vẫn hiển thị hình phim. Khi chỉ sửa tên, lưu lại hoặc sắp xếp, mã gốc được giữ lại. Chỉ ghi mã hình mới khi người dùng chọn hình mới trong trình sửa. Cần kiểm tra thêm cách các phiên bản cũ hiển thị hai mã mới `book` và `power_settings_new` trước khi phát hành hỗn hợp.

## Kiểm tra trước khi mở rộng

Đã kiểm tra cây trợ năng Android ở 360 dp, nền sáng, chữ 100%. Hai thẻ có nhãn “Đọc sách Đã chia sẻ 2 thao tác” và “Tắt tất cả Đã chia sẻ 2 thao tác”. Mỗi nút tùy chọn có tên riêng gắn với tên cảnh. Hai nút này và chuông thông báo đều có vùng chạm 96 × 96 px, tương đương 48 × 48 dp ở mật độ 320 dpi. Cần thử thêm thứ tự đọc và thao tác thực tế bằng TalkBack.

- **Không dựa vào màu.** Bật thang xám, chọn đúng quạt, phân biệt đang bật với đang tắt, nhận ra thao tác sắp gửi. Lặp lại với nền tối và TalkBack.
- **Không gửi nhầm.** Kiểm tra menu, kéo thả và vuốt chuyển trang với 1, 2, 3 và 12 cảnh. Mỗi lần sắp xếp chỉ thay thứ tự một lần. Mọi lần mở menu phải có 0 lệnh điều khiển.
- **Chữ lớn và tên gần giống.** Thử “Đèn phòng ngủ bên trái” và “Đèn phòng ngủ bên phải”, tên phòng tùy chỉnh, 320 dp ở 130% và 200%. Kiểm tra dòng cuối có thể cuộn qua thanh điều hướng và bàn phím.
- **Trạng thái mạng.** Tách “chưa biết”, “đang gửi” và “đã xác nhận” khi thử Hub ngắt kết nối. Việc thấy giá trị gần nhất trong bộ nhớ đệm chưa chứng minh thiết bị đã phản hồi.

Mã liên quan nằm trong [bộ ánh xạ hình](../../zenhome_app/lib/features/home/ui/components/home_icons.dart), [bộ chọn phòng](../../zenhome_app/lib/features/home/ui/room_tab.dart), [thẻ ngữ cảnh](../../zenhome_app/lib/features/home/ui/components/scene_shortcuts.dart), [trình tạo](../../zenhome_app/lib/features/home/ui/components/scene_editor_controls.dart) và [bộ chọn thời lượng](../../zenhome_app/lib/features/home/ui/components/timer_duration_picker.dart).

[Quay lại kế hoạch](README.md) · [Đối chiếu chín ứng dụng](doi-chieu.md)
