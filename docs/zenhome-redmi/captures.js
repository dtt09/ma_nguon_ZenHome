const captures = [
  {
    "src": "images/215-dashboard.jpg",
    "title": "Trang chủ với thanh điều hướng dưới · +215",
    "group": "Trang chủ",
    "note": "Nhãn Hub trực tuyến dùng màu xanh ở góc trên phải. Ba tab nằm dưới danh sách thiết bị. Tên nhà, tên và ảnh đại diện đã được che."
  },
  {
    "src": "images/dns-widget.png",
    "title": "Lỗi phân giải DNS · mô phỏng",
    "group": "Tài khoản",
    "note": "Widget test mở màn hình qua nút Google của biểu mẫu đăng nhập. Bài kiểm thử mô phỏng mạng vẫn kết nối nhưng không tra được tên miền Google. Hình được kết xuất từ Flutter."
  },
  {
    "src": "images/215-members.jpg",
    "title": "Quản lý thành viên · +215",
    "group": "Cài đặt",
    "note": "Phiên chủ nhà trên Redmi. Biểu mẫu mời, số thành viên và danh sách trống hiển thị sau khi mở và sau khi kéo làm mới."
  },
  {
    "src": "images/214-utilities.jpg",
    "title": "Tiện ích với Hub trực tuyến · +214",
    "group": "Tiện ích",
    "note": "Màn ngữ cảnh khi danh sách trống. Nút Thêm mở trình tạo. Tên nhà ở góc trên trái đã được che."
  },
  {
    "src": "images/214-members-loading.jpg",
    "title": "Quản lý thành viên · +214",
    "group": "Cài đặt",
    "note": "Phiên chủ nhà vẫn hiển thị chỉ báo tải sau hơn 30 giây. Android chưa ghi nhận ANR trong phiên."
  },
  {
    "src": "images/login.jpg",
    "title": "Đăng nhập",
    "group": "Tài khoản",
    "note": "Nền tối, biểu mẫu tài khoản và hai lựa chọn Google, điện thoại nằm trong cùng một thẻ."
  },
  {
    "src": "images/register.jpg",
    "title": "Đăng ký bằng email",
    "group": "Tài khoản",
    "note": "Yêu cầu mật khẩu nằm dưới các trường thông tin. Biểu mẫu tiếp tục khi cuộn."
  },
  {
    "src": "images/register-phone.jpg",
    "title": "Đăng ký bằng điện thoại",
    "group": "Tài khoản",
    "note": "Thẻ điện thoại hiển thị một ô số điện thoại và nút tiếp tục nhận mã OTP."
  },
  {
    "src": "images/forgot_password.jpg",
    "title": "Quên mật khẩu",
    "group": "Tài khoản",
    "note": "Ô số điện thoại hoặc email và nút gửi nằm bên dưới phần hướng dẫn khôi phục."
  },
  {
    "src": "images/otp_verification.jpg",
    "title": "Xác minh OTP qua SMS",
    "group": "Tài khoản",
    "note": "Biểu mẫu chờ nhập mã. Vùng đã che gồm cả phần hướng dẫn có số điện thoại nhận mã."
  },
  {
    "src": "images/reset_password.jpg",
    "title": "Đặt lại mật khẩu",
    "group": "Tài khoản",
    "note": "Biểu mẫu sau bước xác minh điện thoại hiển thị hai ô mật khẩu trống và danh sách yêu cầu."
  },
  {
    "src": "images/dashboard.jpg",
    "title": "Trang chủ",
    "group": "Điều khiển",
    "note": "Thẻ thời tiết và ngữ cảnh trống nằm trước danh sách thiết bị. Hai công tắc đầu tiên xuất hiện ở nửa dưới màn hình."
  },
  {
    "src": "images/dashboard--connection.jpg",
    "title": "Trạng thái kết nối Hub",
    "group": "Điều khiển",
    "note": "Bảng dưới cùng trình bày LAN, Bluetooth và đám mây, kèm nút chẩn đoán."
  },
  {
    "src": "images/dashboard--home-picker.jpg",
    "title": "Chuyển đổi nhà",
    "group": "Điều khiển",
    "note": "Nút thêm nhà và nút đóng nằm cạnh tiêu đề của bảng chọn nhà."
  },
  {
    "src": "images/scenes.jpg",
    "title": "Tiện ích khi Hub ngoại tuyến",
    "group": "Điều khiển",
    "note": "Lớp phủ làm tối hai thẻ Ngữ cảnh và Tự động hóa. Nút thử kết nối lại nằm giữa màn hình."
  },
  {
    "src": "images/settings.jpg",
    "title": "Cài đặt",
    "group": "Cài đặt",
    "note": "Hồ sơ, quản lý nhà, thành viên, chế độ sáng/tối, ngôn ngữ và màu xuất hiện trong cùng danh sách."
  },
  {
    "src": "images/settings--system.jpg",
    "title": "Cài đặt hệ thống",
    "group": "Cài đặt",
    "note": "Wi-Fi, khởi động lại Hub, firmware và khu vực kỹ thuật nằm dưới phần giao diện."
  },
  {
    "src": "images/settings--wifi-options.jpg",
    "title": "Tùy chọn Wi-Fi Hub",
    "group": "Cài đặt",
    "note": "Hộp thoại đặt cấu hình Wi-Fi/MQTT và hủy liên kết cạnh nhau. Hai hành động cần độ nhấn thị giác khác nhau."
  },
  {
    "src": "images/settings--admin-check.jpg",
    "title": "Nhập mật khẩu quản trị Hub",
    "group": "Cài đặt",
    "note": "Bàn phím mở bên dưới bảng xác nhận. Cần giữ ô nhập và nút xác nhận trong vùng nhìn thấy khi tăng cỡ chữ."
  },
  {
    "src": "images/settings--feedback.jpg",
    "title": "Báo cáo sự cố và góp ý",
    "group": "Cài đặt",
    "note": "Bảng dưới có ba loại phản hồi, hai trường văn bản và hành động gửi."
  },
  {
    "src": "images/settings--admin-canceled.jpg",
    "title": "Hủy xác thực quản trị",
    "group": "Cài đặt",
    "note": "Hộp thông báo hiển thị sau khi đóng bước xác thực cấu hình Hub."
  },
  {
    "src": "images/notification_history.jpg",
    "title": "Lịch sử thông báo",
    "group": "Thông báo",
    "note": "Số thông báo, bộ lọc và nút xóa ở trên danh sách thẻ. Nội dung từng thông báo đã được che."
  },
  {
    "src": "images/notification_history--filter.jpg",
    "title": "Bộ lọc thông báo trống",
    "group": "Thông báo",
    "note": "Bộ lọc Cập nhật đang chọn. Khi danh sách trống, nút xóa vẫn xuất hiện ở đầu màn hình."
  },
  {
    "src": "images/profile.jpg",
    "title": "Hồ sơ của tôi",
    "group": "Tài khoản",
    "note": "Thẻ ảnh đại diện, vai trò, thông tin tài khoản và liên kết bảo mật xếp dọc."
  },
  {
    "src": "images/profile--security.jpg",
    "title": "Bảo mật và thiết bị",
    "group": "Tài khoản",
    "note": "Cuộn xuống để thấy đổi mật khẩu, thiết bị đăng nhập và khu vực xóa tài khoản."
  },
  {
    "src": "images/update_email_phone.jpg",
    "title": "Cập nhật số điện thoại",
    "group": "Tài khoản",
    "note": "Trường số điện thoại và nút gửi mã nằm trong một thẻ giữa màn hình."
  },
  {
    "src": "images/logged_devices.jpg",
    "title": "Thiết bị đăng nhập",
    "group": "Tài khoản",
    "note": "Danh sách phiên nằm dưới tiêu đề. Thông tin riêng của phiên đã được che."
  },
  {
    "src": "images/member--loading.jpg",
    "title": "Thành viên đang tải",
    "group": "Tài khoản",
    "note": "Ảnh ghi nhận biểu tượng chờ bên dưới tiêu đề quản lý thành viên."
  },
  {
    "src": "images/version_changelog.jpg",
    "title": "Nhật ký cập nhật",
    "group": "Cài đặt",
    "note": "Phiên bản ứng dụng, firmware Hub và thông tin thay đổi xuất hiện trên nhiều thẻ."
  },
  {
    "src": "images/version_changelog--history.jpg",
    "title": "Lịch sử các phiên bản",
    "group": "Cài đặt",
    "note": "Khi cuộn, từng phiên bản hiển thị số hiệu, ngày và mô tả nhiều dòng."
  },
  {
    "src": "images/device_mapping.jpg",
    "title": "Quản lý relay",
    "group": "Thiết bị và Hub",
    "note": "Thanh trên có nút sắp xếp và lưu. Danh sách bên dưới chứa các thiết bị đã cấu hình."
  },
  {
    "src": "images/device_mapping--add.jpg",
    "title": "Biểu mẫu thêm thiết bị",
    "group": "Thiết bị và Hub",
    "note": "Bảng thêm relay gồm tên thiết bị, chân GPIO, phòng và biểu tượng. Nút thêm nằm cuối bảng."
  },
  {
    "src": "images/device_mapping--temporary.jpg",
    "title": "Thiết bị thử trong danh sách",
    "group": "Thiết bị và Hub",
    "note": "Trạng thái kiểm tra sau khi thêm một relay tạm bằng giao diện quản trị."
  },
  {
    "src": "images/device_mapping--offline-saved.jpg",
    "title": "Lưu cấu hình khi Hub ngoại tuyến",
    "group": "Thiết bị và Hub",
    "note": "Ứng dụng báo kết quả lưu trong khi Hub ngoại tuyến. Cần phân biệt việc lưu cấu hình và việc Hub đã nhận cấu hình."
  },
  {
    "src": "images/device_mapping--delete-test.jpg",
    "title": "Xác nhận xóa relay thử nghiệm",
    "group": "Thiết bị và Hub",
    "note": "Hai lựa chọn Hủy và Xóa nằm dưới phần mô tả của hộp xác nhận."
  },
  {
    "src": "images/hub_reconfig.jpg",
    "title": "Cấu hình lại Wi-Fi và MQTT",
    "group": "Thiết bị và Hub",
    "note": "Thông báo Hub ngoại tuyến ở trên. Phần thông tin Wi-Fi và cấu hình MQTT nối tiếp bên dưới."
  },
  {
    "src": "images/hub_reconfig--channels.jpg",
    "title": "Kênh truyền và lưu cấu hình Hub",
    "group": "Thiết bị và Hub",
    "note": "Sau khi cuộn, màn hình hiển thị kênh truyền, vùng bảo mật và nút lưu cấu hình."
  }
];
