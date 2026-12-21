# Rà soát bảo mật ZenHome, 26/11/2026

Luồng tạo nhà, mời thành viên và đọc cấu hình chia sẻ đã được cập nhật sau đợt rà soát dưới đây. [Phân tích hiện hành về nhà và quyền thành viên](NHA_VA_QUYEN_THANH_VIEN.md)

Đối tượng đánh giá gồm ứng dụng Flutter, web quản trị, backend Node.js, Firestore, firmware ESP32 và công cụ phát hành trong thư mục làm việc. Các thử nghiệm dùng máy phát triển, dữ liệu giả lập và khóa thử khi cần. Việc chuyển dữ liệu khách hàng, đổi khóa đang sử dụng và nạp firmware lên thiết bị thực tế thuộc giai đoạn triển khai.

## Luồng tin cậy sau khi sửa

| Kênh | Cách xác thực và giới hạn quyền | Khi có lỗi |
| --- | --- | --- |
| Ứng dụng → Firebase | Firebase Auth cấp UID. Firestore đối chiếu UID với hồ sơ gốc, liên kết thành viên theo cả tên và UID, quyền sửa tự động hóa và trạng thái đình chỉ. Thông tin đăng nhập của nhà nằm trong tài liệu chỉ chủ nhà được đọc. | Lời mời và thao tác rời nhà được ghi theo lô. Thành viên bị đình chỉ mất quyền đọc nhà và sửa lịch. |
| Ứng dụng → HTTPS API | Với lệnh từ xa, app gửi Firebase ID token. Máy chủ kiểm tra nhà, thiết bị, quyền của thành viên và thiết bị đã đăng ký trước khi gửi lệnh. Đăng nhập bằng email đi thẳng tới Firebase. Đăng nhập bằng số điện thoại hoặc username dùng HTTPS origin cấu hình lúc build để máy chủ xác minh mật khẩu với Firebase trước khi trả bí danh đăng nhập. | Không đọc công khai hồ sơ hoặc bảng tra số điện thoại. Backend giới hạn yêu cầu đăng nhập. Mật khẩu và phản hồi token của Firebase trong luồng tra bí danh phải được loại khỏi log proxy/APM. |
| Web quản trị → REST / Socket.IO | Máy chủ xác minh thông tin đăng nhập ở điểm vào. Passkey dùng thử thách WebAuthn, kiểm tra origin và RP ID. Các thao tác quản trị có bước kiểm tra vai trò. | Cần quản lý bí mật quản trị ngoài trình duyệt khi vận hành. Token phiên trong sessionStorage vẫn chịu rủi ro nếu origin quản trị bị XSS. |
| Chủ nhà → hub mới | Chủ nhà xin vé ghép có hạn qua HTTPS. Wi-Fi thiết lập của hub có mã riêng lấy qua USB. App thiết lập khóa cục bộ ngẫu nhiên, hub gửi vé tới API bằng HTTPS để xác lập liên kết. Hoàn tất ghép cần phản hồi xác thực của hub. | Vé hết hạn hoặc sai liên kết làm ghép thất bại. Định danh thiết bị sản xuất tại nhà máy và chứng thực phần cứng chưa được thiết lập. |
| Điện thoại chủ nhà ↔ ESP32 qua LAN / BLE | Dò tìm UDP và quảng bá BLE chỉ dùng để tìm hub. Hai đầu dùng khóa cục bộ, nonce và mã xác thực HMAC cho thao tác điều khiển. Phản hồi gắn với yêu cầu. Thành viên dùng API theo quyền thay vì được phát khóa quản trị của chủ nhà. | Gửi gói tin qua Wi-Fi hoặc ghi thành công vào đặc tính BLE chưa đủ để báo bật thiết bị. Đổi điện thoại chủ nhà có thể cần ghép lại vật lý. |
| Backend ↔ ESP32 qua MQTT/TLS | Chứng chỉ máy chủ được kiểm tra. Lệnh rơ-le, phản hồi trạng thái và lệnh quản trị có mã xác thực riêng theo loại thông điệp và thiết bị. Backend kiểm tra nonce trước khi ghi nhận phản hồi. | Bản tin không hợp lệ không xác nhận thao tác. Nhiệt độ và trạng thái kết nối vẫn phụ thuộc quyền broker. Dữ liệu nhiệt quá cũ hoặc hub mất kết nối dẫn tới trạng thái thiếu dữ liệu mới. |
| Phát hành → điện thoại / ESP32 | Firmware dùng SHA-256 và ECDSA P-256. Công cụ phát hành xác minh chữ ký bằng chính khóa công khai mà firmware tin cậy. APK phát hành được đối chiếu chứng thư ký của APK hiện có. App kiểm tra SHA-256 khi tải và trước khi mở bộ cài. | Bản phát hành firmware thiếu chữ ký hoặc chữ ký sai khóa bị từ chối. Android release không tự chuyển sang khóa debug. Dữ liệu cập nhật APK thiếu SHA-256 cần được xuất bản lại trước khi dùng bộ cài trong app. |

## Những xung đột đã xử lý

- **Độ tin cậy của rơ-le.** Trước đây firmware có thể phát thành công sau khi ghi I²C thất bại, và app có thể coi một lần ghi BLE là đã bật tải. Luồng mới đối chiếu kết quả ghi phần cứng và phản hồi của hub. ACK chỉ chứng minh mức mà firmware có thể quan sát. Muốn xác nhận tiếp điểm hoặc dòng điện thực tế cần cảm biến hồi tiếp.
- **Thủ công và hẹn giờ.** Trước đây bộ đếm tự tắt có thể bị xóa khi hết hạn trong thời gian ưu tiên thao tác thủ công. Firmware đã xử lý riêng việc hết hạn và giữ khả năng thử lại khi điều khiển thất bại. API báo lỗi ghi/xóa lịch nếu Firestore thất bại.
- **Quyền trên giao diện và quyền thật.** Đã bỏ đường ghi rộng vào hồ sơ chủ nhà của thành viên. Mời, nhận lời, rời nhà chỉ thay đổi liên kết tương ứng. Quyền sửa lịch, hẹn giờ, ngữ cảnh và giới hạn theo thiết bị được kiểm ở các điểm xử lý tương ứng. Bảng số điện thoại không còn cho khách truy cập đọc trực tiếp.
- **Thu hồi quyền và cache.** Chỉ bản ghi liên kết hiện hành được dùng khi ủy quyền từ xa. App mới loại thông tin đăng nhập chủ nhà khỏi cấu hình thành viên cũ. Bản sao lưu, ứng dụng hoặc firmware đã phân phối trước đây có thể còn giữ bí mật cũ. Cần luân chuyển các bí mật đó khi chuyển hệ thống.
- **Phát hành không đồng bộ.** Đã sửa bước kiểm tra TypeScript của backend, phiên bản Flutter trong CI, xử lý thiếu chữ ký firmware và đường xuất bản metadata riêng cho APK hoặc firmware. Kiểm tra chữ ký thực hiện trước khi phát hành. Quá trình phát hành lên các dịch vụ khác nhau vẫn có thể gián đoạn và cần chạy lại sau khi khắc phục lỗi.

## Kết quả kiểm chứng

Các kiểm thử cục bộ đã đạt gồm 6 bài backend, 18 bài trong lượt Flutter chạy tuần tự và 2 bài kiểm tra SHA-256 của APK. Web build thành công, firmware ESP32 biên dịch và liên kết thành công. Các hàm điều khiển rơ-le được thử với thanh ghi mô phỏng. Ba mẫu HMAC tạo từ TypeScript khớp với dữ liệu firmware dùng để ký. Firestore Emulator đã kiểm tra mời, nhận lời, sửa lịch, đình chỉ, rời nhà, đọc tài liệu riêng và chạy lại tác vụ chuyển dữ liệu.

Trong ngày rà soát, `npm audit --omit=dev` ban đầu báo 20 mục ở backend và 4 mục ở web. Sau khi cập nhật cây phụ thuộc và lockfile, cả hai đều báo 0 cảnh báo đã biết cho các phụ thuộc production. Web dùng ghi đè gRPC riêng cho Firestore vì phiên bản Firestore hiện tại giới hạn gRPC ở nhánh cũ.

Gradle đã chạy thành công tác vụ `validateSigningRelease`. Chữ ký của APK hiện có và firmware hiện có đã được đối chiếu riêng với dấu vân tay chứng thư Android và khóa công khai nhúng trong firmware.

## Chuyển dữ liệu và thiết bị đang sử dụng

1. Chuẩn bị bản sao lưu được bảo vệ và kiểm tra cấu hình trên môi trường thử. Backend dùng HTTPS origin qua `PUBLIC_SERVER_URL`. App dùng `--dart-define=ZENHOME_SERVER_URL=https://<máy-chủ>`. Backend dùng `FIREBASE_WEB_API_KEY` của cùng dự án cho đăng nhập bằng bí danh. Chuỗi chứng chỉ HTTPS/MQTT phải phù hợp kho CA của firmware, hiện có ISRG Root X1.
2. Phối hợp phát hành backend, quy tắc Firestore, ứng dụng và firmware. Quy tắc mới chặn đọc chung các hồ sơ cũ còn chứa mật khẩu. Từ thư mục `zenhome-server`, chạy `npx --no-install tsx migrate_home_security.ts --project=PROJECT_ID` để *xem trước*. Thêm `--apply` để chuyển dữ liệu trên dự án đã chọn. Script dùng Application Default Credentials và không in giá trị mật khẩu. Bản ghi có quan hệ tên–UID không đủ bằng chứng sẽ được liệt kê để chủ nhà xác nhận hoặc mời lại.
3. Ghép một hub thử bằng tài khoản chủ nhà và mã thiết lập vật lý. Hub cũ thiếu khóa mới cần ghép lại. Cấp tài khoản broker theo thiết bị, áp dụng ACL theo topic, thu hồi tài khoản dùng chung cũ và kiểm tra rằng broker thực sự yêu cầu chứng chỉ client nếu triển khai mTLS.
4. Kiểm tra bật/tắt và hẹn giờ khi có Internet, khi còn LAN nhưng mất Internet và khi chỉ còn BLE. Kiểm tra đồng thời hai điện thoại, mất điện giữa lệnh, lỗi bus, khóa thành viên giữa phiên, mất mạng giữa OTA và phục hồi sau khi ghép lại. Ghi nhận riêng phản hồi trên màn hình, trạng thái firmware và điện áp/dòng đo ở tải.
5. CI phát hành cần khóa ECDSA tương ứng và keystore Android phát hành. Dấu vân tay chuẩn của Android lấy từ APK `ZenHome_Release.apk` có SHA-256 khớp với metadata cục bộ tại thời điểm rà soát. Nếu tổ chức luân chuyển khóa ký, cần xác minh chuỗi chuyển tiếp và cập nhật dấu vân tay trước lần phát hành đó.

## Phạm vi còn phụ thuộc triển khai

- Kiểm thử chức năng dùng Firestore Emulator, khóa/chứng chỉ thử và kiểm tra tương thích dữ liệu ký không xác nhận cấu hình trên Firebase, broker hoặc proxy thật. Kiểm thử relay mô phỏng không đo độ trễ, hành vi của tiếp điểm điện, chất lượng BLE hay khả năng phục hồi khi mất nguồn.
- Danh sách thu hồi phiên quản trị lưu trong bộ nhớ tiến trình. Cụm nhiều instance cần chia sẻ trạng thái này nếu yêu cầu thu hồi ngay trên mọi kết nối.
- Trang quản trị và quyền ghi vào cấu hình phát hành là vùng tin cậy cao. Người có quyền sửa workflow hoặc đánh cắp khóa ký có thể phát hành bản có chữ ký hợp lệ. Secure Boot, mã hóa flash, chống hạ phiên bản bằng eFuse và việc broker bắt buộc mTLS cần kiểm tra trên phần cứng và hạ tầng.
- Lệnh điều khiển rơ-le có phản hồi riêng. Với một số thao tác quản trị cloud, thành công ở bước publish chỉ xác nhận đã gửi lệnh. Trạng thái hoàn thành cần đối chiếu lại với hub.
- Thiết bị cũ và bản sao lưu đã cấp phát nằm ngoài phạm vi tác động của việc sửa mã. Không có thao tác triển khai, thay thông tin đăng nhập đang dùng hoặc phát hành bản nhị phân trong đợt này.

Nguyên tắc phân tách thông tin bí mật theo tài liệu Firestore và mô hình xác thực tài khoản được đối chiếu với tài liệu chính thức. [Bảo vệ trường dữ liệu Firestore](https://firebase.google.com/docs/firestore/security/rules-fields) · [Firebase Auth REST API](https://firebase.google.com/docs/reference/rest/auth)
