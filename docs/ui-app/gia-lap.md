# Kiểm tra ZenHome trên giả lập Android

## Xem nhanh mà không cần tài khoản

Mở [bộ ảnh trước và sau](README.md) ngay trên GitHub. Nếu đã tải nhánh về máy, mở [xem.html](xem.html) cùng thư mục `images`. Chọn từng màn hình và cấu hình hiển thị. Mở ảnh ở kích thước gốc để đọc nhãn nhỏ. Toàn bộ ảnh là PNG do Android chụp, dùng một nhà mẫu.

Để xem lại số liệu đã lưu, chỉ cần Node.js. Từ thư mục gốc của kho mã chạy các lệnh sau.

```powershell
node docs/ui-app/kiem-tra.cjs
node docs/ui-app/kiem-tra.cjs --runs
node --test zenhome_app/tool/ui_frames.test.cjs
```

Bộ kiểm tra đọc dữ liệu cục bộ và báo lỗi khi thiếu lượt, sai chuỗi thao tác, sai thứ tự khung hình, sai tần số hay có trường ngoài dự kiến. Bảng đầu gồm 240 thao tác. Bảng bổ sung tách riêng 64 lần vuốt được đo khi đảo thứ tự chạy. Dùng `--json` để xử lý kết quả bằng công cụ khác.

Trang đối chiếu đã được kiểm tra trên Edge ở chiều rộng 320, 390, 720 và 1.280 px. Cả 11 cặp ảnh ở từng chiều rộng đều mở đúng kích thước gốc. Các cấu hình này kiểm tra trang xem ảnh. Kích thước Android dùng để đánh giá app được ghi riêng dưới đây.

## Mở máy ảo riêng

Đã thử trên Windows với Flutter 3.47.5, Dart 3.13.4, Node.js 20 và Android 14. Cài Android SDK Platform Tools, Emulator, Command-line Tools, Build Tools và ảnh hệ thống `system-images;android-34;google_apis;x86_64`. Đặt `ANDROID_HOME` hoặc `ANDROID_SDK_ROOT` nếu SDK ở ngoài vị trí mặc định. Thêm `platform-tools` vào PATH để dùng trình đọc khung hình.

```powershell
Set-Location zenhome_app
.\tool\ui_avd.ps1 Prepare
.\tool\ui_avd.ps1 Start -Gpu host
.\tool\ui_avd.ps1 Status
```

Công cụ chỉ làm việc với `ZenHome_UI_API34` trên cổng 5570. Lệnh Prepare tạo AVD khi chưa có và giữ nguyên cấu hình đã tồn tại. Nếu đang dùng cổng đó cho máy khác, hãy dừng lệnh thử. Cấu hình mặc định gồm 2 lõi, 720 × 1520 px, mật độ 320 dpi, 60 Hz. Emulator có thể nâng RAM thực tế so với mức 1.536 MB trong cấu hình.

- Dùng `Start -Gpu host -Headless` khi chỉ cần chụp qua ADB. Để khởi động đầy đủ, kịch bản bỏ qua snapshot. Khi cần khởi động lại, chạy Stop, đợi máy ảo tắt rồi Start.
- Nếu SDK thiếu thư viện QEMU, sửa lại bộ cài Emulator hoặc truyền `-EmulatorDir` trỏ tới thư mục Emulator đầy đủ, cùng phiên bản và được tin cậy. Bộ thử đã dùng một bản cài QA đầy đủ trên máy làm việc.
- Nếu dùng `-Gpu software`, ghi nhận đây là môi trường khác và đo lại cả hai bản. Không gộp kết quả từ hai chế độ GPU.

## Nạp đúng bản thử

Máy ảo độc lập với hệ thống tài khoản và máy chủ. Để đi hết luồng đã đăng nhập, cần bộ thử Dev có Firebase Auth và Firestore Emulator, Hub mô phỏng cùng một nhà đã tạo sẵn. Nhánh này có mã giao diện Flutter, trình đo, kiểm thử, ảnh và dữ liệu. Bộ dựng Dev nội bộ, cấu hình mạng thử, tài khoản và khóa ký nằm ngoài nhánh.

1. Dùng bản sao Dev có mã gói `com.example.zenhome_app.dev` và các dịch vụ kết nối tới môi trường cục bộ. Với phép đo, dựng **profile**, kiến trúc Android x64, đích `tool/profile_ui.dart`. Đích này gọi app chính và gắn thêm bộ thu `FrameTiming`. Chạy `lib/main.dart` bình thường sẽ không ghi mẫu.
2. Sau khi cấu hình Dev và dữ liệu mẫu đã sẵn sàng, cài APK. Lệnh Install kiểm tra mã gói và kiến trúc trước khi cài, giữ dữ liệu đăng nhập và thiết lập chuyển tiếp từ máy ảo tới các cổng 15443, 18189 và 19199 trên máy chủ thử. Bộ chuyển tiếp trạng thái Hub chỉ đọc của lần đo là cấu hình bổ sung tại máy thử.
3. Kiểm tra đúng tên nhà, trạng thái Hub và hai thiết bị trước khi so sánh. Không dùng APK phát hành, thiết bị gia đình thật hoặc tài khoản thật cho kịch bản này.

```powershell
# Đặt biến này thành đường dẫn APK Dev đã dựng cho x86_64
.\tool\ui_avd.ps1 Install -Apk $env:ZENHOME_UI_DEV_APK
.\tool\ui_avd.ps1 Viewport -Size Regular -FontScale 1.0
.\tool\ui_avd.ps1 Viewport -Size Compact -FontScale 1.3
.\tool\ui_avd.ps1 Viewport -Size Compact -FontScale 2.0
.\tool\ui_avd.ps1 Viewport -Size Wide -FontScale 1.0
.\tool\ui_avd.ps1 Viewport -Size Regular -FontScale 1.0
```

Kiểm tra từng cấu hình trước khi chuyển sang lệnh kế. Mỗi lần đổi kích thước cần chờ giao diện ổn định. Để chụp PNG gốc trên cả Windows PowerShell 5.1, dùng Node ghi trực tiếp dữ liệu nhị phân từ ADB.

```powershell
node -e "const b=require('node:child_process').execFileSync('adb',['-s','emulator-5570','exec-out','screencap','-p'],{maxBuffer:12000000});require('node:fs').writeFileSync('zenhome-screen.png',b,{flag:'wx'})"
```

Chỉ chụp dữ liệu mẫu, kiểm tra ảnh trước khi chia sẻ. Không chụp màn hình đăng nhập, mã truy cập hay thông tin nhà thật.

## Thu số đo mới và chạy kiểm thử

- Cố định cùng kích thước, tỷ lệ chữ, trạng thái thiết bị, nhiệt độ và chế độ GPU trong mỗi cặp so sánh. Thử mỗi thao tác một lần để làm nóng.
- Thao tác bằng một ngón. Đợi ít nhất 3 giây sau khi nhấc tay rồi đọc kết quả. Khi nhập nhanh, mẫu trước có thể bị bỏ do hai khoảng ghi chồng nhau.
- `ui_frames.cjs` đọc các bản ghi số của tiến trình Dev hiện tại. Mỗi lần đọc có thể chứa cả thao tác làm nóng lẫn các lần chạm trước. Lọc theo số thứ tự trong cùng phiên, đối chiếu với ảnh sau mỗi thao tác và tách riêng từng kịch bản. Chọn tên tệp mới khi lưu. Trình đọc từ chối ghi đè.
- Quy trình chính xác và cách tính nằm trong [ghi chú đo lường](do-luong.md). Sau khi xong, đưa máy về Regular, chữ 100% và đóng AVD.

```powershell
node tool/ui_frames.cjs
node tool/ui_frames.cjs --out phien-do-moi.json
.\tool\ui_avd.ps1 Viewport -Size Regular -FontScale 1.0
.\tool\ui_avd.ps1 Stop

# Từ zenhome_app, với các gói Flutter đã được cài theo pubspec.lock
flutter test --no-pub --concurrency=1 -r expanded
node --test tool/ui_frames.test.cjs
```

[Quay về kế hoạch](README.md)
