# Các vùng cuộn trong ZenHome

Đối chiếu mã ứng dụng ở `51ab31e`. Có **45 vị trí trong 30 tệp** khởi tạo danh sách, vùng cuộn, vòng chọn hoặc khung đổi trang. Một thành phần dùng chung có thể xuất hiện trên nhiều màn hình. Số sau tên trục là dòng trong tệp Dart. Đây là danh sách rà mã và các điểm cần chú ý khi thử lại. Số lượt thao tác thực tế và ảnh kết xuất được ghi riêng trong [báo cáo](README.md).

- **33 vùng dọc và 8 vùng ngang** dùng [hành vi cuộn của ứng dụng](../../zenhome_app/lib/main.dart#L233). Phần bị khuất quyết định độ mờ ở mỗi đầu. Khi nội dung vừa khung, lớp này không tô màu.
- **Một vị trí tạo vòng chọn** được dùng cho cả giờ và phút. Giữ nguyên cơ chế chọn số ở giữa của Flutter. Chữ phía trên và dưới đã được chính vòng chọn làm nhạt.
- **Hai khung đổi trang** dùng `TabBarView` và `PageView`. [Bộ xử lý mép](../../zenhome_app/lib/core/widgets/zen_ui/zen_scroll_edges.dart) bỏ qua vùng đổi trang để tránh một lớp mờ phủ cả màn.
- **Một danh sách sắp xếp** dùng `NeverScrollableScrollPhysics`. Vùng cha xử lý cuộn. Ô nhập chữ và chế độ tương phản cao được kiểm tra riêng trong [bộ kiểm thử](../../zenhome_app/test/core/zen_scroll_edges_test.dart).

| Khu vực | Vị trí trong mã | Khi thử lại |
| --- | --- | --- |
| Mất kết nối | [Dọc 208](../../zenhome_app/lib/core/services/connectivity_service.dart#L208) | Giữ nút thử lại trong vùng an toàn khi phóng chữ. |
| Chọn một hoặc nhiều mục | [Dọc 209](../../zenhome_app/lib/core/utils/helpers.dart#L209) · [Dọc 306](../../zenhome_app/lib/core/utils/helpers.dart#L306) | Cuộn phần lựa chọn dưới tiêu đề. Mục cuối phải chọn được. |
| Xác thực lại | [Dọc 144](../../zenhome_app/lib/core/utils/reauth_helper.dart#L144) · [Dọc 455](../../zenhome_app/lib/core/utils/reauth_helper.dart#L455) · [Dọc 620](../../zenhome_app/lib/core/utils/reauth_helper.dart#L620) | Kiểm tra Google, OTP và mật khẩu với bàn phím mở, đóng. |
| Xác thực quản trị | [Dọc 95](../../zenhome_app/lib/core/widgets/admin_password_dialog.dart#L95) | Trường mật khẩu và nút xác nhận phải cuộn tới được. |
| Cập nhật ứng dụng | [Dọc 296](../../zenhome_app/lib/core/widgets/app_update_dialog.dart#L296) | Mô tả dài không che thao tác dưới cùng. |
| Bộ lọc và hộp thoại dùng chung | [Ngang 593](../../zenhome_app/lib/core/widgets/zen_liquid_glass.dart#L593) · [Dọc 983](../../zenhome_app/lib/core/widgets/zen_liquid_glass.dart#L983) | Mép ngang theo dải lọc. Mép dọc hòa vào mặt hộp thoại. |
| Biểu mẫu dùng chung | [Dọc 39](../../zenhome_app/lib/core/widgets/zen_ui/zen_form.dart#L39) | Khi bàn phím thu chiều cao còn lại, vẫn đưa được ô cuối vào vùng nhìn. |
| Bảng trượt dùng chung | [Dọc 118](../../zenhome_app/lib/core/widgets/zen_ui/zen_sheet.dart#L118) | Phần tiêu đề và nội dung cùng cuộn. Không thêm vạch ngang sát thanh hệ thống. |
| Đăng nhập quản trị | [Dọc 76](../../zenhome_app/lib/features/admin/ui/admin_login_screen.dart#L76) | Ô nhập, nút xác nhận và nút quay lại vẫn dùng được khi màn hình thấp. |
| Sơ đồ rơ-le | [Ngang 361](../../zenhome_app/lib/features/admin/ui/device_mapping_screen.dart#L361) · [Dọc 785](../../zenhome_app/lib/features/admin/ui/device_mapping_screen.dart#L785) | Phân biệt cuộn dải chọn và cuộn danh sách. Không che nút thêm hoặc lưu. |
| Thiết bị đăng nhập | [Dọc 195](../../zenhome_app/lib/features/auth/ui/logged_devices_screen.dart#L195) · [Dọc 212](../../zenhome_app/lib/features/auth/ui/logged_devices_screen.dart#L212) · [Dọc 233](../../zenhome_app/lib/features/auth/ui/logged_devices_screen.dart#L233) · [Dọc 246](../../zenhome_app/lib/features/auth/ui/logged_devices_screen.dart#L246) | Đối chiếu trạng thái trống, tải, lỗi và danh sách có dữ liệu. |
| Hồ sơ | [Dọc 745](../../zenhome_app/lib/features/auth/ui/profile_screen.dart#L745) | Cuộn tới mục cuối với cỡ chữ lớn và kiểm tra vùng an toàn. |
| Tính năng chưa khả dụng | [Dọc 27](../../zenhome_app/lib/features/home/ui/components/disabled_view.dart#L27) | Không phủ dải mờ lên thông báo ngắn vừa khung. |
| Trang chủ | [Dọc 655](../../zenhome_app/lib/features/home/ui/dashboard_screen.dart#L655) | Giữ tên nhà và nhãn kết nối. Thẻ đi qua hai mép trên, dưới một cách liên tục. |
| Lệnh thiết bị | [Dọc 509](../../zenhome_app/lib/features/home/ui/device_card.dart#L509) | Ở màn thấp, cuộn tới cả hai lệnh Bật và Tắt khi trạng thái chưa rõ. |
| Ba tab chính | [Đổi trang 40](../../zenhome_app/lib/features/home/ui/home_navigation_dock.dart#L40) | Không đặt dải mờ lên toàn bộ trang khi đổi tab. |
| Chọn phòng | [Ngang 202](../../zenhome_app/lib/features/home/ui/room_tab.dart#L202) | Khi dịch ngang, nhãn đầu và cuối phải rõ lúc đã tới biên tương ứng. |
| Ngữ cảnh | [Dọc 849](../../zenhome_app/lib/features/home/ui/scene_section.dart#L849) · [Ngang 891](../../zenhome_app/lib/features/home/ui/scene_section.dart#L891) · [Ngang 920](../../zenhome_app/lib/features/home/ui/scene_section.dart#L920) · [Ngang 1278](../../zenhome_app/lib/features/home/ui/scene_section.dart#L1278) · [Theo vùng cha 1317](../../zenhome_app/lib/features/home/ui/scene_section.dart#L1317) | Tách dải biểu tượng và thẻ ngang khỏi cuộn dọc. Danh sách sắp xếp dùng vùng cuộn cha. |
| Tiện ích | [Dọc 90](../../zenhome_app/lib/features/home/ui/scenes_screen.dart#L90) | Có thể xem hết danh sách sau khi đổi giữa ngữ cảnh và hẹn giờ. |
| Hẹn giờ | [Ngang 827](../../zenhome_app/lib/features/home/ui/timer_section.dart#L827) · [Vòng chọn 1112](../../zenhome_app/lib/features/home/ui/timer_section.dart#L1112) | Dải điều khiển cuộn ngang. Giữ số ở giữa vòng chọn giờ và phút dễ đọc. |
| Thông báo | [Dọc 330](../../zenhome_app/lib/features/notifications/ui/notification_history_screen.dart#L330) · [Ngang 384](../../zenhome_app/lib/features/notifications/ui/notification_history_screen.dart#L384) | Dải lọc và lịch sử dùng hai trục độc lập. |
| Giới thiệu | [Đổi trang 95](../../zenhome_app/lib/features/onboarding/ui/onboarding_screen.dart#L95) · [Dọc 101](../../zenhome_app/lib/features/onboarding/ui/onboarding_screen.dart#L101) | Vuốt ngang đổi trang. Chỉ nội dung bên trong trang có thể mờ ở hai đầu dọc. |
| Khởi động | [Dọc 77](../../zenhome_app/lib/features/onboarding/ui/splash_screen.dart#L77) | Không phủ mờ khi logo và nội dung vừa hết khung. |
| Tùy chỉnh giao diện | [Dọc 202](../../zenhome_app/lib/features/settings/ui/appearance_preferences.dart#L202) | Đổi bảng màu, cỡ chữ, tương phản và kính. Không lưu lại mép của màu trước. |
| Cập nhật Hub | [Dọc 664](../../zenhome_app/lib/features/settings/ui/esp_ota_dialog.dart#L664) | Kiểm tra mô tả và phần tiến trình khi nội dung dài. |
| Cấu hình lại Hub | [Dọc 275](../../zenhome_app/lib/features/settings/ui/hub_reconfig_screen.dart#L275) | Bàn phím và trường mật khẩu không che thao tác cuối. |
| Thành viên | [Dọc 604](../../zenhome_app/lib/features/settings/ui/member_screen.dart#L604) | Đối chiếu đầu, giữa và cuối danh sách khi lọc hoặc tải lại. |
| Cài đặt | [Dọc 298](../../zenhome_app/lib/features/settings/ui/settings_screen.dart#L298) | Nhãn và biểu tượng tab vẫn rõ khi cuộn danh sách dài. |
| Lịch sử cập nhật | [Dọc 155](../../zenhome_app/lib/features/settings/ui/version_changelog_screen.dart#L155) | Mục cuối phải đọc được trọn vẹn. |
| Kết nối Wi-Fi | [Dọc 1109](../../zenhome_app/lib/features/setup/ui/wifi_setup_screen.dart#L1109) | Cuộn tới trường nâng cao và nút tiếp tục khi màn hình thấp. |

## Cách rà

Tìm trong `zenhome_app/lib` các hàm dựng `SingleChildScrollView`, `ListView`, `CustomScrollView`, `GridView`, `NestedScrollView`, `TabBarView`, `PageView`, `ReorderableListView`, `ListWheelScrollView`, `CupertinoPicker`, `Scrollable`, `AnimatedList` và `AnimatedGrid`, kể cả hàm dựng có tên. Đối chiếu trục, bộ điều khiển và cấu hình cuộn theo từng vị trí. Không đếm lại các lệnh đọc vị trí, các phần con của cùng một vùng cuộn hay mã nội bộ Flutter. Khi ứng dụng có thêm loại vùng cuộn, bổ sung loại đó vào danh sách kiểm tra.

Khi thử thủ công, cuộn qua đầu, giữa và cuối, sau đó đổi chiều hoặc thay kích thước màn hình. So sánh với một trường hợp nội dung vừa khung. Khi thao tác trên vùng con, vùng cha phải giữ đúng độ mờ. Lặp lại ở hai giao diện, cả khi tắt kính. Các xử lý mới không được chặn kéo, chạm hay thay đổi bản nháp trong biểu mẫu.
