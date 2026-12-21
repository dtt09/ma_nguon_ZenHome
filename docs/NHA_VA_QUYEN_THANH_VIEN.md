# Tạo nhà, ghép Hub và chia sẻ quyền trong ZenHome

Một người có thể sở hữu nhiều nhà và đồng thời là thành viên ở nhà của người khác. Ví dụ, An có nhà chính và nhà vườn. Nếu An mời Bình vào nhà vườn và chỉ chọn đèn sân, Bình được gửi lệnh đến đèn sân của nhà vườn. Tên đăng nhập của An, tên hiển thị của nhà và quyền của Bình ở một nhà khác đều không cấp thêm quyền cho lệnh đó.

## Các định danh trong hệ thống

| Đối tượng | Dữ liệu có thẩm quyền | Mục đích |
| --- | --- | --- |
| Tài khoản | Firebase Auth UID, liên kết với tên tài khoản chính tại `membership_identities/{uid}` | Xác thực người gọi, nhận lời mời, quản lý phiên đăng nhập. |
| Nhà chính | `users/{username}`, có UID của chủ và `isSubHome` bằng false hoặc vắng trên hồ sơ cũ | Hồ sơ này đồng thời là tài khoản chính và cấu hình của nhà đầu tiên. |
| Nhà phụ | `users/{homeId}`, cùng UID chủ, `isSubHome: true` | Có danh sách thiết bị, thành viên, lịch và Hub riêng. Nhà mới dùng ID ngẫu nhiên ổn định khi đổi tên. |
| Nhà được chia sẻ | Trên nhà đích, `sharedWith` chứa tên tài khoản chính và `memberUids` ánh xạ đúng tên sang UID | Đây là quan hệ giữa tài khoản và nhà. `sharedHomeIds` ở phía người nhận phục vụ tìm nhà trong ứng dụng. |
| Hub ESP32 | `hub_bindings/{MAC}`, liên kết với ID nhà, UID chủ và lần ghép | Server đối chiếu liên kết khi xử lý thiết bị. Trạng thái online và nhiệt độ được tách theo lần ghép. |
| Thiết bị | Danh sách `devices` của nhà và topic `{homeId}/{MAC}/{room}/{deviceId}` | Server kiểm tra nhà, MAC, phòng, thiết bị đã đăng ký và phạm vi quyền trước khi gửi lệnh. |

`homeName`, `homeType`, màu, biểu tượng và nội quy phục vụ hiển thị. Hai nhà trùng tên vẫn điều khiển hai tập thiết bị riêng. Trong dữ liệu cũ, `ownerUsername` trên nhà phụ chỉ về tài khoản sở hữu, còn trên hồ sơ chính có thể chỉ về nhà đã nhận chia sẻ. Quyết định cấp quyền dựa vào UID và liên kết thành viên ở nhà đích.

## Những xung đột đã xử lý

```mermaid
flowchart LR
    A[Ứng dụng của thành viên] -->|HTTPS với Firebase ID token| B[Server]
    B -->|Đọc nhà, UID và quyền thiết bị| C[(Firestore)]
    B -->|Lệnh đã xác thực theo nhà và Hub| D[MQTT broker]
    D -->|Topic của thiết bị| E[ESP32]
    E -->|Phản hồi trạng thái đã ký| D
    D --> B
```

1. **Hai điện thoại cùng tạo nhà.** Server kiểm tra các nhà cùng UID rồi tạo tài liệu nhà phụ và cập nhật danh sách của tài khoản chính trong một giao dịch. Quy tắc sẵn có của ứng dụng cho phép tối đa một nhà sở hữu đang chờ ghép Hub. Yêu cầu thứ hai với ID khác nhận xung đột. Gửi lại cùng ID sau khi mất phản hồi thu được nhà đã tạo. [Giao dịch Firestore](https://firebase.google.com/docs/firestore/manage-data/transactions)
2. **Chia sẻ nhầm nhà chính.** Thao tác mời, hủy, chấp nhận, từ chối, rời và gỡ thành viên đều mang ID nhà cụ thể. Server cập nhật hai phía trong một giao dịch. Lời mời mới gắn với UID người nhận. Khi tái gia nhập, thành viên nhận quyền mặc định hiện hành. Vai trò và quyền riêng của lần tham gia trước được dọn.
3. **Hai nhà cùng ghép một Hub.** Sau khi chủ nhà lấy vé có thời hạn, Hub xác minh vé qua HTTPS. Giao dịch chỉ cho một nhà giữ liên kết với MAC. Lệnh tháo liên kết cũ phải còn khớp lần ghép. Server tách dữ liệu online và nhiệt độ giữa các lần sử dụng lại cùng MAC.
4. **Sửa tự động hóa vượt phạm vi.** API dùng cùng phép kiểm tra thiết bị cho lệnh đơn, ngữ cảnh, lịch và hẹn giờ. Với dữ liệu tự động hóa dùng chung do Flutter ghi, server kiểm tra cả thiết bị trong bản ghi hiện có và trong bản ghi đề xuất. Thành viên không thể bỏ thiết bị bị giới hạn khỏi bản ghi để giành quyền sửa hoặc xóa nó.
5. **Nhầm xóa nhà với xóa tài khoản.** Xóa một nhà phụ thu hồi ghép nối và xóa dữ liệu của riêng nhà đó. Yêu cầu xóa tài khoản phải nhắm đúng hồ sơ chính. Server dọn các nhà cùng UID trước khi xóa Firebase Auth, giữ yêu cầu đang dở để tiếp tục khi xử lý lại. Mã nhà đã xóa được đánh dấu để tránh tái sử dụng nhầm dữ liệu và lệnh cũ. Firestore cần dọn riêng các tài liệu con. [Hành vi xóa dữ liệu của Firestore](https://firebase.google.com/docs/firestore/manage-data/delete-data)

## Quyền theo từng nhà

| Người dùng | Thiết bị | Lịch, hẹn giờ, ngữ cảnh | Quản trị |
| --- | --- | --- | --- |
| Chủ nhà | Toàn bộ thiết bị của nhà | Tạo, sửa, chạy, xóa | Mời, gỡ, khóa thành viên, cấp quyền, ghép hoặc tháo Hub, cấu hình thiết bị và xóa nhà phụ. |
| Phó chủ nhà (`co_owner`) | Theo danh sách chủ nhà cấp | Được sửa tự động hóa trong phạm vi thiết bị được cấp | Chủ sở hữu giữ quyền quản lý thành viên, phần cứng và thông tin đăng nhập. |
| Thành viên được cấp quyền tự động hóa | Theo danh sách được cấp | Có thể chỉnh sửa các bản ghi dùng chung thuộc phạm vi được cấp, kể cả bản ghi của người khác | Có thể tự rời nhà. Việc phân quyền cho người khác cần chủ sở hữu. |
| Thành viên thông thường | Điều khiển các thiết bị được cấp và chạy tác vụ trên các thiết bị đó | Xem dữ liệu dùng chung. Muốn sửa lịch, hẹn giờ hoặc ngữ cảnh dùng chung cần được cấp quyền | Có thể tự rời nhà. |
| Mới được mời, bị tạm khóa hoặc đã rời nhà | Server từ chối lệnh điều khiển | Server từ chối truy cập và chỉnh sửa dùng quyền thành viên | Người được mời có thể nhận hoặc từ chối. Người bị khóa có thể rời nhà. |

Để tương thích với nhà hiện có, khi chủ nhà chưa đặt giới hạn thiết bị thì thành viên dùng được toàn bộ thiết bị, gồm thiết bị mới thêm. Danh sách rỗng có nghĩa là không được điều khiển thiết bị nào. Danh sách chứa ID cụ thể chỉ cấp các ID đó. Vai trò quản trị hệ thống của dashboard là quyền riêng ở cấp server.

Giới hạn trên là **quyền điều khiển và chỉnh sửa**. Thành viên đang hoạt động vẫn có thể đọc lịch sử chung và thông tin của các lịch, hẹn giờ, ngữ cảnh dùng chung trong nhà. Danh sách thiết bị cho màn hình điều khiển được lọc theo quyền. Hồ sơ đầy đủ, cảnh báo tài khoản, phiên đăng nhập và tài liệu chứa mật khẩu được giữ riêng. Khi thu hồi quyền, các yêu cầu mới được kiểm tra lại. Tác vụ đã tạo hợp lệ có thể tiếp tục chạy cho nhà cho đến khi người có quyền hủy nó.

## Phạm vi kiểm chứng và đưa vào sử dụng

- Các bài kiểm tra cục bộ bao phủ tạo đồng thời, gửi lại cùng ID, mời và rời đúng nhà, tạm khóa theo UID, phó chủ nhà bị giới hạn thiết bị, hai nhà tranh một MAC, xóa nhà phụ và chạy lại sau khi xóa tài khoản bị gián đoạn. Các ca Firestore dùng emulator và dữ liệu thử.
- Đợt kiểm tra này đạt 8 bài server và 27 bài Flutter. TypeScript và web build thành công, firmware ESP32 đã biên dịch và liên kết.
- Khi triển khai, ứng dụng mới cần các API nhà và thành viên mới. Phối hợp phiên bản backend, ứng dụng, Firestore Rules và firmware. Dữ liệu cũ có công cụ `zenhome-server/migrate_home_security.ts` để kiểm tra trước khi ghi. Lời mời cũ thiếu UID người nhận cần chủ nhà gửi lại. Hồ sơ có nhiều tài liệu chính cho một UID cần đối chiếu trước khi thao tác theo tài khoản.
- Thành viên điều khiển từ xa qua HTTPS có Firebase ID token. ESP32 dùng MQTT/TLS và thông tin ghép nối. ACL là danh sách quyền đọc/ghi topic tại broker. Mã nguồn tạo mẫu ACL riêng cho mỗi Hub. Hiệu lực của ACL, thu hồi tài khoản MQTT cũ và hành vi rơ-le trên thiết bị thật cần được xác nhận trên hạ tầng triển khai.
