# Nhật ký quản trị và kiểm tra bản sao lưu

Tính năng này dành cho WebAdmin của máy chủ IoT ZenHome. Máy chủ lưu nhật ký trong SQLite và đọc bản sao lưu trên ổ đĩa của chính máy đó. Không cần tạo collection nhật ký hoặc thay đổi quy tắc Firestore.

## Xem hoạt động

Mở **Nhật ký quản trị** ở thanh bên hoặc vào `/admin/activity` sau khi đăng nhập. Chọn 24 giờ, 7 ngày hoặc 30 ngày gần nhất, rồi chọn nhóm thao tác. Các ô số liệu cho biết tổng số yêu cầu trong khoảng thời gian và nhóm đang chọn. Bấm một ô để lọc danh sách theo kết quả.

| Kết quả | Ý nghĩa |
| --- | --- |
| Đã tiếp nhận | API trả mã HTTP 2xx. Với tác vụ nền như yêu cầu xóa tài khoản, cần kiểm tra riêng việc hoàn tất. |
| Bị từ chối | Máy chủ trả 401, 403 hoặc 429 tại bước có ghi nhận sự kiện. |
| Lỗi hoặc gián đoạn | Mã phản hồi khác hoặc kết nối đã đóng trước khi gửi xong. Nếu mất kết nối, hãy kiểm tra dữ liệu trước khi gửi lại lệnh. |

Danh sách sắp theo thứ tự ghi, mới nhất trước. Mỗi trang hiển thị tối đa 25 mục. **Làm mới** quay về trang đầu. Giờ hiển thị theo múi giờ Việt Nam. Bộ đếm có thể thay đổi giữa hai lần xem. Khi tải lại thất bại, trang báo lỗi và giữ kết quả trước nếu bộ lọc và quyền đọc vẫn phù hợp.

Nhật ký bao gồm các thao tác đăng nhập, Passkey, đăng xuất quản trị, yêu cầu xóa tài khoản, sao lưu, kiểm tra tệp, tải xuống, khôi phục, cập nhật ứng dụng và firmware, xử lý phản hồi và sự cố, một số thao tác bảo trì. Các nhịp đồng bộ, kiểm tra phiên và yêu cầu không đi tới bước ghi nhận sẽ không có trong danh sách. Nhật ký không xác định cá nhân đã thao tác.

### Dữ liệu và thời hạn lưu

- Bảng `admin_activity` trong `zenhome-server/server/data/zenhome_backup.sqlite` được tạo tự động. Bảng chỉ chứa số thứ tự, thời điểm, mã thao tác cố định, mã HTTP và thời lượng. Không ghi nội dung yêu cầu, đường dẫn, mã phiên, mật khẩu, UID, IP, email hay dữ liệu bản sao lưu vào bảng này.
- Máy chủ giữ tối đa 10.000 bản ghi và chỉ trả dữ liệu trong 30 ngày. Máy chủ dọn bản ghi quá hạn khi thêm sự kiện, lúc khởi tạo SQLite và theo chu kỳ bảo trì 15 phút. Xóa nhật ký màn hình không xóa bảng này.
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
| `GET /api/v1/system/admin-activity` | Nhận `days` bằng 1, 7 hoặc 30, `group` thuộc `access`, `backup`, `release`, `support`, `system`, và `outcome` thuộc `accepted`, `denied`, `error`. Dùng `nextBefore` làm `before` của trang sau. `limit` từ 1 đến 100, mặc định 25. |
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
