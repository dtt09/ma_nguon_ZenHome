# Nhật ký quản trị và kiểm tra bản sao lưu

Tính năng này dành cho WebAdmin của máy chủ IoT ZenHome. Máy chủ lưu nhật ký trong SQLite và đọc bản sao lưu trên ổ đĩa của chính máy đó. Không cần tạo collection nhật ký hoặc thay đổi quy tắc Firestore.

## Hoạt động, log máy chủ và cảnh báo

Mở **Nhật ký quản trị** trong WebAdmin IoT. Mỗi trang hiển thị tối đa 25 sự kiện theo giờ Việt Nam. Chọn 24 giờ, 7 ngày hoặc 30 ngày. Khi bật cập nhật tự động, trang đầu tải lại sau 15 giây nếu tab đang hiển thị. Trang cũ giữ nguyên vị trí trong lúc đọc.

- **Hoạt động** tại `/admin/activity` hiển thị tên, vai trò, máy, thời gian, thao tác và kết quả. Có thể lọc vai trò, nhóm, kết quả hoặc gõ một phần tên, máy, thao tác bằng tiếng Việt có dấu hoặc không dấu.
- **Log máy chủ** tại `/admin/activity#server` hiển thị thời gian, nguồn, nội dung đã lọc và mức độ. Lọc theo thông tin, thành công, cảnh báo hoặc lỗi.
- **Cảnh báo** tại `/admin/activity#alerts` tách thao tác cần xem xét khỏi cảnh báo và lỗi máy chủ. Số trên thanh điều hướng là tổng trong 24 giờ qua. Một sự cố có thể sinh nhiều bản ghi. Đây không phải số sự cố chưa giải quyết.
- Thanh trạng thái đọc kết nối MQTT, lần kiểm tra Firestore gần nhất, lần chạy lịch và trạng thái đồng bộ phiên. Kết quả đọc Firestore được dùng lại tối đa 60 giây khi thành công và 15 giây khi thất bại.

### Cách đọc một bản ghi

| Dữ liệu | Ý nghĩa |
| --- | --- |
| Tài khoản Firebase | Lấy tên từ hồ sơ chính đã đối chiếu UID hoặc thông tin tài khoản đã xác thực. Người được mời có thể thao tác trong nhà của người khác. |
| Mã chung | Không khẳng định danh tính cá nhân. Tên nhập khi đăng nhập được đánh dấu là tự khai. |
| Passkey | Dùng tên khóa đã đăng ký làm nhãn máy, kèm hệ điều hành và trình duyệt nếu nhận diện được. |
| Phiên ứng dụng | Ghi nhận lần đăng nhập gần nhất còn trong Firestore của từng máy, các lần đăng nhập mới, thay đổi trạng thái tin cậy và kết thúc phiên khi máy chủ chạy. Không tính nhịp truy cập nền là lần đăng nhập. |
| Máy | Lấy nhãn của phiên, nhóm hệ điều hành và trình duyệt hoặc mẫu máy do ứng dụng báo. Đây là thông tin hiển thị, không dùng để xác minh quyền. Bản ứng dụng cũ có thể chỉ hiện tên ứng dụng. |
| Đã tiếp nhận | Máy chủ đã nhận yêu cầu. Thiết bị hoặc tác vụ nền có thể chưa thực hiện xong. Các sự kiện phiên ứng dụng hiển thị “Ghi nhận” và không có mã HTTP. |
| Bị từ chối | Yêu cầu có ghi nhật ký đã nhận 401, 403 hoặc 429. |
| Lỗi hoặc gián đoạn | Các phản hồi khác và kết nối đóng sớm. Kiểm tra trạng thái trước khi gửi lại. |

Nhật ký bao gồm đăng nhập, phân quyền, thay đổi thành viên, thiết bị, lệnh qua API và Socket.IO, Hub, lịch, hẹn giờ, ngữ cảnh, sao lưu, phát hành, hỗ trợ và bảo trì. Hoạt động chỉ diễn ra qua LAN, BLE, MQTT trực tiếp hoặc ngoài máy chủ có thể không có tên người thao tác. Không gán các sự kiện này cho chủ nhà. Nhật ký cũ không bổ sung tên, máy hoặc thời điểm phỏng đoán.

### Dữ liệu và thời hạn lưu

- Máy chủ nâng cấp bảng `admin_activity` trong `zenhome-server/server/data/zenhome_backup.sqlite` tại chỗ. Bảng có thời điểm, mã thao tác, kết quả, thời lượng, tên hiển thị, loại tài khoản, nguồn nhận diện, nhãn máy, đối tượng và trường tìm kiếm. Dấu nhận biết trùng phiên được tạo bằng HMAC và không đưa vào API. Không ghi mật khẩu, token, chuỗi User-Agent gốc, GPS, mã thiết bị hay toàn bộ nội dung yêu cầu vào nhật ký thao tác.
- Máy chủ giữ tối đa 10.000 hoạt động trong 30 ngày. Log vận hành nằm trong bảng `server_logs` riêng, giao diện truy vấn tối đa 30 ngày. Xóa nhật ký màn hình không xóa lịch sử quản trị. Giới hạn quyền truy cập ổ đĩa, bản sao SQLite và tệp sao lưu vì chúng có thông tin cá nhân.
- Việc ghi diễn ra sau phản hồi, theo khả năng của máy chủ. Nếu SQLite bận hoặc lỗi, bảng điều khiển hiển thị số sự kiện ghi hụt từ lúc khởi động tiến trình. Bộ đếm này mất khi khởi động lại. Sự kiện chưa ghi xong có thể mất nếu tiến trình dừng đột ngột.
- Nhật ký thuộc từng máy chủ và cần ổ đĩa bền vững để tồn tại qua lần triển khai mới. Người có quyền sửa tệp SQLite vẫn có thể thay đổi dữ liệu. Không dùng bảng này làm bằng chứng chống sửa đổi.

## Kiểm tra trước khi khôi phục

1. Mở **Server Backup ZenHome**, tìm **Lịch sử sao lưu** và chọn **Xem trước khôi phục**. Có tên trong danh sách chưa đủ để xác nhận tệp còn trên máy chủ.
2. Đối chiếu thời gian, kích thước tệp, số hồ sơ, tài liệu liên quan, lịch và hẹn giờ. Bước này chỉ kiểm tra tệp và ghi nhận thao tác vào SQLite. Chưa có thay đổi trong Firestore. Nhấn **Hủy** hoặc Esc để thoát.
3. Chỉ chọn **Xác nhận khôi phục** khi đã kiểm tra đúng môi trường và muốn ghi dữ liệu. Máy chủ đối chiếu phiên bản tệp với nội dung vừa xem. Nếu tệp đã thay đổi, chọn **Kiểm tra lại** rồi quyết định lại.
4. Đọc số tài liệu được khôi phục và số đã bỏ qua. Hồ sơ thiếu UID, không còn tồn tại hoặc không khớp chủ sở hữu sẽ bị bỏ qua cùng tài liệu con. Các lịch và hẹn giờ trên máy chủ phải khớp thiết bị đã đăng ký. Hồ sơ không có trường nào được phép cập nhật cũng không tính là đã ghi.

**Phạm vi dữ liệu.** Bản sao lưu gồm các trường hồ sơ được phép, dữ liệu của `device_states`, `scenes`, `schedules`, `alerts`, tối đa 50 mục `history` gần nhất mỗi nhà, cùng `server_schedules` và `server_timers`. Quy trình này không sao lưu toàn bộ Firebase Auth hoặc mọi collection. Nếu một lượt đọc cần thiết thất bại, máy chủ dừng tạo bản mới và không xoay vòng các tệp cũ. Bản cũ thiếu nhóm dữ liệu, sai cấu trúc hoặc sai số lượng có thể bị từ chối. Kiểm tra tệp không chứng minh rằng mọi dữ liệu nguồn đều đã được sao lưu tại cùng một thời điểm.

**Giới hạn khôi phục.** Máy chủ cập nhật theo từng đợt tối đa 350 thao tác. Mỗi đợt ghi hồ sơ và tài liệu con kiểm tra lại UID trong giao dịch Firestore. Tất cả các đợt không nằm trong một giao dịch duy nhất. Nếu mất kết nối hoặc gặp lỗi giữa chừng, một phần thay đổi có thể đã được ghi. Không tự động gửi lại yêu cầu. Kiểm tra dữ liệu trước khi thử lại. Khóa chạy đồng thời chỉ áp dụng trong một tiến trình máy chủ.

## Triển khai và API

Triển khai máy chủ trước hoặc cùng lúc với WebAdmin. Máy chủ cũ thiếu API xem trước nên giao diện mới sẽ không cho xác nhận. Cả máy chủ và giao diện cần dùng cùng môi trường. Giới hạn quyền đọc thư mục dữ liệu vì tệp sao lưu JSON có thể chứa thông tin cá nhân.

| API quản trị | Hành vi |
| --- | --- |
| `GET /api/v1/system/admin-activity` | Nhận `days` bằng 1, 7 hoặc 30, `group` thuộc `access`, `home`, `device`, `automation`, `backup`, `release`, `support`, `project`, `system`, lọc `role`, `attention=1` và `outcome` thuộc `accepted`, `denied`, `error`. Dùng `nextBefore` làm `before` của trang sau. `limit` từ 1 đến 100, mặc định 25. |
| `POST /api/v1/system/admin-activity/search` | Đọc theo các bộ lọc trên, thêm `search` tối đa 80 ký tự trong JSON. Giá trị bộ lọc ở dạng chuỗi. |
| `GET /api/v1/system/server-logs` | Các tham số `days`, `limit`, `before`, `level` với `info`, `success`, `warn`, `error` hoặc `attention`. |
| `GET /api/v1/system/activity-alerts` | Tổng cảnh báo thành viên và máy chủ theo `days`. |
| `GET /api/v1/system/operations-health` | Trạng thái MQTT, Firestore, lịch tự động và bộ theo dõi phiên ứng dụng. |
| `GET /api/v1/backup/preview/{backupId}` | Trả số liệu tổng hợp và `revision` của nội dung tệp. Không trả nội dung tài liệu. |
| `POST /api/v1/backup/restore/{backupId}` | WebAdmin gửi `revision` trong JSON. Trả 409 nếu tệp đổi, 422 nếu tệp không hợp lệ, 423 nếu tiến trình đang khôi phục bản khác. Máy khách cũ thiếu `revision` vẫn được kiểm tra cấu trúc tệp nhưng không đối chiếu được với lần xem trước. |

Các đường dẫn tải xuống, xem trước và khôi phục dưới `/api/backup-server` dùng chung bộ xử lý với phiên bản v1. Không cần gọi danh sách trước khi tải xuống. Các phản hồi yêu cầu quyền quản trị dùng `Cache-Control: private, no-store`.

## Kiểm tra cục bộ

Sau khi cài thư viện theo lockfile của hai thư mục, chạy từ gốc kho mã. Bộ kiểm thử máy chủ cần có OpenSSL. Bộ `test:webadmin` đã bao gồm `test:activity`.

```sh
npm --prefix zenhome-server run build
npm --prefix zenhome-server test
npm --prefix zenhome-server run test:webadmin
```

Để chạy riêng các ca nhật ký, sao lưu và khôi phục, dùng `npm --prefix zenhome-server run test:activity`. Các bài này dùng dữ liệu tự tạo, SQLite tạm, HTTP trên loopback và mô phỏng các lượt đọc, ghi Firestore.

Đối với kiểm thử tích hợp, dùng Firestore Emulator riêng trên `127.0.0.1`, nạp `zenhome_app/firestore.rules` và đặt `FIRESTORE_EMULATOR_HOST` theo cổng của trình giả lập. Bộ thử dùng dự án `demo-zenhome-review`. Chỉ thực hiện khôi phục thử trên dữ liệu mẫu. Không dùng tài khoản dịch vụ hoặc máy chủ đang vận hành.

```sh
node scripts/test_firestore_rules.cjs
cd zenhome-server
node --import tsx tests/homeLifecycle.emulator.ts
node --import tsx --test tests/hubEnrollment.test.ts
```

## Tài liệu tham khảo

Cách giới hạn dữ liệu ghi vào nhật ký dựa trên [hướng dẫn ghi nhật ký của OWASP](https://cheatsheetseries.owasp.org/cheatsheets/Logging_Cheat_Sheet.html#data-to-exclude). WebAdmin đặt `frame-ancestors` trong phản hồi HTTP theo [tài liệu MDN](https://developer.mozilla.org/en-US/docs/Web/HTTP/Reference/Headers/Content-Security-Policy/frame-ancestors).
