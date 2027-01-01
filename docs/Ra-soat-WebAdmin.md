# Rà soát WebAdmin ZenHome

Phạm vi gồm giao diện `zenhome-web` và các API quản trị tương ứng trong `zenhome-server`. Bản sửa dựa trên `main` tại `c086803`. Các thay đổi chưa commit ở thư mục phát triển ban đầu nằm ngoài đợt rà soát này.

## Kết quả theo luồng thao tác

| Luồng | Vấn đề đã xác nhận | Hành vi sau khi sửa |
| --- | --- | --- |
| Mở trang quản trị | Đường dẫn trực tiếp như `/admin/overview` có thể trả HTTP 404 khi bản dựng nằm dưới thư mục ẩn. | Express phục vụ `index.html` từ thư mục gốc của bản dựng. Tải lại các trang quản trị vẫn giữ nguyên trang đã chọn. |
| Đọc dữ liệu | Các mục lỗi có thể trông giống danh sách trống. Nguồn dữ liệu giả lập từng được ghi là dữ liệu đám mây. | Trang Tổng quan và Dữ liệu có nút **Kiểm tra dữ liệu**, tên nguồn khi xác định được, giờ cập nhật và số nhà, thiết bị, tài liệu. Khi tải thất bại, giao diện giữ lại kết quả trước và báo lỗi. |
| Phát hành phiên bản | Biểu mẫu có thể dùng giá trị mẫu khi tải lỗi. API từng báo thành công kể cả khi lưu thất bại. | Chỉ cho phát hành sau khi đọc thành công. Hiển thị rõ trường hợp tạo lần đầu. Máy chủ kiểm tra phiên bản đang sửa trong giao dịch Firestore, rồi mới gửi thông báo sau khi lưu. |
| Sửa cùng lúc | Hai người có thể ghi đè thông tin của nhau từ hai biểu mẫu mở trước đó. | Biểu mẫu gửi `revision`. Nếu tài liệu đã thay đổi, máy chủ trả HTTP 409. Người dùng có thể xem lại nội dung đang nhập trước khi tải lại. |
| Xử lý sự cố hàng loạt | Sau khi máy chủ xử lý, giao diện còn ghi và đồng bộ lại từng dòng. Bộ lọc Socket ở hai nơi lưu dữ liệu cho ra kết quả khác nhau. | Mỗi lần xác nhận gửi một yêu cầu ghi và tải lại một lần. Tìm chữ “socket” trong tiêu đề hoặc nội dung, bỏ qua lỗi đã xử lý. Nếu một đợt ghi sau thất bại, báo số bản ghi đã xác nhận. |
| Đồng bộ dữ liệu | Lần đọc cũ có thể điền lại bộ nhớ đệm sau một thay đổi. Tự làm mới có thể hủy liên tục kết nối chậm. | Khi có thay đổi, máy chủ tách lần đọc đang chạy khỏi bộ nhớ đệm mới. Trình duyệt bỏ qua nhịp tự làm mới nếu đang đọc và loại kết quả đã bị hủy. |
| Tìm kiếm khách hàng | Nhấn Enter ở trang tổng quan chưa mở danh sách kết quả. | Enter và nút mở danh sách dùng cùng từ khóa đã bỏ khoảng trắng. Chọn gợi ý vẫn mở trực tiếp hồ sơ. |
| Xem và sao chép tài liệu | Sau khi lọc, phần chi tiết có thể còn trỏ đến tài liệu ngoài kết quả. | Chỉ hiển thị và sao chép tài liệu đang có trong danh sách. Vô hiệu hóa nút nếu trống và báo lỗi nếu trình duyệt từ chối sao chép. |
| Báo cáo của người dùng | Lỗi khi đổi trạng thái hoặc xóa có thể bị bỏ qua. | Giữ bản ghi, hiện lỗi và cho phép thử lại. Kiểm tra cả mã HTTP lẫn nội dung xác nhận. |
| Yêu cầu xóa tài khoản | Giao diện từng coi việc tiếp nhận yêu cầu là hoàn tất và có thể ẩn nhầm hồ sơ có ID cùng tiền tố. | Báo đang chờ xử lý kèm mã giao dịch. Danh sách tiếp tục phản ánh dữ liệu máy chủ. Ô xác nhận được đặt lại mỗi lần mở. |
| Đổi phiên quản trị | Hộp thoại và dữ liệu cũ có thể còn trong bộ nhớ giao diện khi đăng nhập lại. | Khi khóa hoặc đăng xuất, giao diện đóng các hộp thoại, hủy lần tải đang chạy và tạo lại bảng quản trị ở phiên tiếp theo. |

## Kiểm tra lại

Mở `/admin/database` và bấm **Kiểm tra dữ liệu** để yêu cầu một lần đồng bộ mới. Số tài liệu chỉ tính các hồ sơ, phiên đăng nhập và báo cáo mà API quản trị trả về. Bản Dev chạy với Firestore giả lập và không tự chuyển sang dữ liệu đám mây. Nếu một phần dữ liệu bị thiếu, giao diện nêu nhóm chưa tải được. Kết quả thiếu không được lưu vào bộ nhớ đệm. Nếu chờ quá 25 giây, trình duyệt dừng lần đọc và cho thử lại.

Từ thư mục gốc sau khi cài các phụ thuộc của cả hai dự án, chạy các lệnh sau. Bộ kiểm thử máy chủ có sẵn dùng OpenSSL để tạo chứng chỉ tạm cho bài kiểm thử.

```sh
npm --prefix zenhome-server run build
npm --prefix zenhome-server test
npm --prefix zenhome-server run test:webadmin
```

Bộ `test:webadmin` dùng Firestore và phản hồi HTTP giả lập. Các ca giao diện đã được kiểm tra riêng trên Edge với dữ liệu mô phỏng, gồm từ khóa có khoảng trắng, danh sách rỗng, từ chối sao chép, lỗi lưu, yêu cầu xóa đang chờ và đăng nhập lại. Có thể lặp lại các tình huống trong bảng trên ở môi trường thử nghiệm bằng dữ liệu mẫu.

## Lưu ý triển khai

- Triển khai máy chủ trước hoặc cùng lúc với WebAdmin. Giao diện mới cần `revision` từ API phiên bản. Các máy khách cũ vẫn có thể gửi cập nhật từng phần thiếu `revision` và sẽ không có kiểm tra xung đột này.
- Khi Firestore không đọc được phiên bản, API trả HTTP 503. Cần kiểm tra hành vi của các máy khách dùng API dự phòng trong đợt thử nghiệm tích hợp.
- Thao tác hàng loạt yêu cầu chỉ định `filterType`. Bộ lọc áp dụng trên toàn bộ nhật ký, kể cả ngoài danh sách đang hiển thị. Mỗi đợt ghi có tối đa 400 tài liệu. Nhiều đợt không tạo thành một giao dịch duy nhất.
- Bản kiểm tra cục bộ chưa xác minh việc giao thông báo FCM, tiến trình xóa nền hoặc tải thực tế trên dữ liệu lớn. Không sử dụng tài khoản, thiết bị hoặc dữ liệu sản xuất.
