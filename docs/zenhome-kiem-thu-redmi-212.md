# Kiểm thử ZenHome 1.9.2+212 trên REDMI Note 15 5G

## Kiểm thử Flutter

Lệnh `flutter test --no-pub --reporter expanded` chạy thành công **30/30 bài** trên mã nguồn 1.9.2+212. Các bài kiểm tra bố cục màn hình OTP ở chiều rộng 320 dp với chữ 200%, giới thiệu và thiết lập Wi-Fi ở cả hai hướng, thanh tab khi cuộn và ngắt cử chỉ, lưới thiết bị, thẻ thời tiết và biểu mẫu đăng nhập khi mở bàn phím. Các bài còn lại kiểm tra cập nhật trạng thái thiết bị, quyền của người dùng, thông tin xác thực Hub và xác minh gói APK.

## Kiểm tra trực tiếp

Điện thoại đang ở bước ghép nối Hub. Bảng dưới ghi những thao tác cần xác minh trên bản 1.9.2+212 và những điều kiện để mở từng màn hình.

| Màn hình | Thao tác cần kiểm tra | Trạng thái |
| --- | --- | --- |
| Khởi động | Mở lại ứng dụng và vào đúng nhà đã chọn | Chờ kiểm tra |
| Giới thiệu | Xem ba trang và hoàn tất | Cần trạng thái cài mới |
| Đăng nhập | Bàn phím, điều hướng tới đăng ký, quên mật khẩu | Cần phiên chưa đăng nhập |
| Đăng ký | Đổi giữa số điện thoại và email, kiểm tra trường bắt buộc | Cần mở luồng đăng ký |
| Xác nhận Google | Mở xác nhận với tài khoản Google mới | Cần tài khoản chưa đăng ký |
| Quên mật khẩu | Mở biểu mẫu, nhập liệu và quay lại | Chờ kiểm tra lối vào từ hồ sơ |
| Xác minh OTP | Nhập mã, xác nhận | Cần số điện thoại thử nghiệm và mã hợp lệ |
| Đặt lại mật khẩu | Kiểm tra mật khẩu mới và hoàn tất | Cần xác minh OTP của tài khoản thử nghiệm |
| Trang chủ | Chọn phòng, xem kết nối, chọn nhà, trạng thái thiết bị | Đã vào tab bằng chạm, đã thử vuốt vùng nội dung theo hai hướng. Điều khiển thiết bị chờ Hub |
| Tiện ích | Chạm và vuốt tab, thao tác với ngữ cảnh, hẹn giờ và lịch | Đã chuyển vào tab bằng cách kéo trên thanh tab. Chờ kiểm tra các chức năng tự động hóa |
| Cài đặt | Cuộn, đổi tùy chọn giao diện và khôi phục | Đã chuyển vào bằng chạm và kéo trên thanh tab. Chờ kiểm tra tùy chọn |
| Lịch sử thông báo | Mở hộp thư, chọn bộ lọc, quay lại | Đã mở trên điện thoại, chờ xác minh bộ lọc |
| Hồ sơ | Mở hồ sơ, xem và đóng biểu mẫu chỉnh sửa | Đã mở trên điện thoại, chờ xác minh chỉnh sửa |
| Cập nhật liên hệ | Mở màn hình và kiểm tra nhập liệu | Chờ kiểm tra |
| Đổi mật khẩu | Mở biểu mẫu và kiểm tra ô nhập | Chờ kiểm tra |
| Thiết bị đăng nhập | Kiểm tra danh sách và phiên hiện tại | Chờ kiểm tra |
| Thành viên | Mở danh sách, kiểm tra biểu mẫu mời | Chờ kiểm tra với quyền của nhà đang ghép |
| Cài đặt Wi-Fi Hub | Theo dõi kết quả ghép thông qua ứng dụng | Đang ghép nối |
| Cấu hình lại Hub | Mở phần cấu hình, xem các trường và quay lại | Cần Hub đã ghép và xác thực quản trị |
| Xác thực quản trị | Mở màn hình và kiểm tra phản hồi | Cần nhà đã ghép Hub |
| Quản lý relay | Mở danh sách, kiểm tra biểu mẫu tạo và quay lại | Cần quyền quản trị |
| Nhật ký phiên bản | Mở, xem phiên bản và cuộn lịch sử | Chờ kiểm tra |

## Độ mượt của thanh tab

Trong 15 lần kiểm tra trên bản 1.9.2+212, cả 15 lần chuyển đến đúng tab. Bốn lượt chạm đủ dữ liệu cho trung bình 54,24 FPS, so với 56,57 FPS ở bản 1.9.1+211. Hai lượt kéo đủ dữ liệu cho trung bình 57,34 FPS. SurfaceFlinger báo 60 Hz. [Báo cáo nhịp khung](zenhome-thanh-tab-hieu-nang.md)

## Xác thực và gỡ Hub trên bản 1.9.2+213

Ngày 26/11/2026, bản +213 cài đè thành công và giữ được phiên chủ nhà trên Redmi. Từ **Cài đặt → Thiết lập Wi-Fi thiết bị → Hủy liên kết Hub**, ứng dụng cảnh báo Hub ngoại tuyến và yêu cầu mật khẩu quản trị. Sau khi nhập đúng mật khẩu, Google Play Services mở được danh sách tài khoản. Google trả về lỗi sau khi chọn tài khoản đã liên kết. Mã lỗi cụ thể chưa xác định được.

Chủ nhà chọn phương thức mật khẩu Firebase trong hộp thoại xác thực lại. Sau khi xác thực thành công, ứng dụng hiển thị bước xác nhận cuối, báo đã gỡ liên kết trên đám mây và mở được bước **Chuẩn bị** của trình cài Wi-Fi. Phiên kiểm tra này kết thúc trước bước quét điểm phát của Hub. Chưa kiểm tra phương thức SMS trong luồng gỡ này.

## Quản lý thành viên trên bản 1.9.2+215

Trên bản +214, sau khi mở Quản lý thành viên bằng phiên chủ nhà, Redmi vẫn hiện vòng tải sau 30 giây. Trong mã cũ, việc hiển thị chờ một thao tác ghi tài khoản trên Firestore. Bản +215 lấy danh sách từ phiên đã xác thực. Khi lần tải đầu vượt 20 giây, giao diện đưa ra nút **Thử lại**. Máy chủ LAN đã trả HTTP 200 cho phiên chủ nhà và danh sách có 0 thành viên.

Ba bài kiểm thử widget đã đạt. Bài thứ nhất mô phỏng hết thời gian chờ, bấm Thử lại và xác nhận danh sách rỗng. Bài thứ hai cuộn qua lời mời đến, lời mời đã gửi và thành viên trên màn hình rộng 320 dp với cỡ chữ 200%. Khi thử, nút thu hồi từng tràn ngang 116 px. Sau khi đổi sang nút biểu tượng có nhãn trợ năng, cùng kịch bản đã hiển thị đủ các mục. Bài thứ ba xác nhận tài khoản thành viên xem được lời mời của mình và biểu mẫu mời chỉ dành cho chủ nhà.

Trên Redmi, đã đối chiếu SHA-256 của APK cài trong máy với bản +215 cuối. Mở **Cài đặt → Quản lý thành viên** bằng phiên chủ nhà đã ghép Hub cho thấy ô tên người dùng, nút Thêm và dòng “Chưa có thành viên nào”. Kéo làm mới đã trả lại cùng danh sách. [Ảnh chụp trên Redmi](zenhome-redmi/images/215-members.jpg)

## Google và DNS trên bản 1.9.2+215

Từ màn Đăng nhập, Redmi mở trình chọn tài khoản của Google. Sau khi chọn đúng tài khoản chủ nhà, ứng dụng chuyển sang vòng tải toàn màn hình ở bước kiểm tra hồ sơ sau xác thực và vẫn chờ sau hơn một phút. Với cấu hình DNS riêng ban đầu, hệ thống phân giải được các địa chỉ tài khoản Google, OAuth và Firebase Auth. Khi tạm chuyển sang DNS tự động, hệ thống cũng phân giải được Google, Firestore và Firebase Auth. Trong cả hai trường hợp không xuất hiện trang báo lỗi DNS. Sau khi thử, đã kiểm tra chế độ DNS và tên máy chủ riêng trùng với cấu hình ban đầu.

Widget test mô phỏng một mạng đang kết nối nhưng không tra được tên miền Google. Nút Google mở trang báo lỗi DNS, nút mở cài đặt gọi Android, thao tác kiểm tra lại nhận diện được khi tên miền phân giải trở lại, và thao tác quay lại giữ nội dung đã nhập. [Ảnh màn DNS kết xuất từ widget test](zenhome-redmi/images/dns-widget.png)

## Khôi phục phiên sau xác thực trên các bản +216 và +217

Trên Redmi với DNS riêng ban đầu, bản +216 mở trình chọn tài khoản và Firebase báo thay đổi trạng thái xác thực sau khi chọn chủ nhà. Ứng dụng quay lại biểu mẫu đăng nhập. Nhật ký thiết bị ghi nhận Firestore từ chối truy vấn danh sách tài liệu `users` từ ứng dụng. Luồng mật khẩu gặp cùng trở ngại ở bước lấy hồ sơ.

Bản +217 lấy danh sách nhà qua kết nối HTTPS tới máy chủ ZenHome bằng token Firebase của phiên vừa đăng nhập. Máy chủ xác định tài khoản chính từ UID, trả cấu hình của các nhà thuộc sở hữu và kiểm tra từng quyền chia sẻ. 37 bài kiểm thử Flutter trên máy phát triển đã đạt. Điện thoại đã ngắt kết nối trước khi kiểm tra đăng nhập đầu cuối bằng bản +217.
