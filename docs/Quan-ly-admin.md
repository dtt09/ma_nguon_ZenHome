# Quản lý admin ZenHome

Mở [Quản lý admin](http://127.0.0.1:5000/admin/admins) trên máy chủ Windows. Đây là WebAdmin của server IoT. Dữ liệu tài khoản admin riêng nằm trong SQLite trên máy chạy server. Phân quyền này không thay đổi thành viên Firebase, quyền của chủ nhà, Passkey hay thiết bị IoT.

## Cấp quyền lần đầu

1. Chủ hệ thống chọn **Master Secret**, nhập tên người thao tác và mã quản trị hiện có của server. Tên nhập khi dùng mã chung là tên tự khai. Chỉ phiên chủ hệ thống mới được tạo, sửa và thu hồi quyền admin.
2. Mở **Quản lý admin → Tạo admin**. Nhập tên đăng nhập, tên hiển thị và chọn vai trò. Dùng tài khoản riêng cho từng người. Tên đăng nhập có 3–23 ký tự, bắt đầu bằng chữ a–z, có thể dùng số, dấu chấm, gạch dưới và gạch ngang. Tên đăng nhập cố định.
3. Chọn **Tạo và cấp mã**. Gửi riêng mã một lần và tên đăng nhập cho đúng người. Mã có hiệu lực 24 giờ. Đóng hộp thoại sẽ ẩn mã. Nếu thất lạc, chọn **Cấp lại mã**.
4. Người nhận mở WebAdmin, chọn **Tài khoản admin**, nhập tên đăng nhập và mã ở ô mật khẩu. Có thể đặt tên ngắn cho máy, chẳng hạn “Quầy số 2”. Đặt mật khẩu riêng từ 12 đến 128 ký tự và nhập lại để kích hoạt. Mã kích hoạt không còn hiệu lực sau bước này.
5. Những lần sau dùng tên đăng nhập và mật khẩu riêng. Không chuyển mã chủ hệ thống cho thành viên.

## Phạm vi công việc

| Quyền | Công việc được phép |
| --- | --- |
| Giám sát | Xem hoạt động, log máy chủ, cảnh báo và tình trạng dịch vụ |
| Hỗ trợ | Có quyền Giám sát, xem tối đa 50 phản hồi gần nhất và thay đổi trạng thái |
| Vận hành | Có quyền Hỗ trợ, liệt kê, tạo và kiểm tra bản sao lưu Firestore |
| Chủ hệ thống | Quản lý các tài khoản admin riêng và sử dụng các tính năng quản trị hiện có |

Ba vai trò cấp riêng không được tải xuống hoặc khôi phục bản sao lưu, duyệt dữ liệu Firestore gốc, điều khiển thiết bị, phát hành firmware, quản lý Passkey hay cấp quyền admin. Server kiểm tra từng yêu cầu trên danh sách cho phép. API mới mặc định không cấp cho các vai trò này.

Khi tạo bản sao lưu, server đọc Firestore và giữ tối đa 15 tệp sao lưu theo chính sách hiện tại. Mỗi tài khoản Vận hành có thể yêu cầu tạo tối đa hai lần trong 10 phút. Bản sao lưu Firestore không chứa tài khoản admin riêng.

## Quản lý phiên

- Nhấn **số phiên đang mở** trong hàng của admin. Đối chiếu hệ điều hành, trình duyệt, tên máy trong ngoặc kép, giờ đăng nhập và mã phiên ngắn với thông tin trên màn hình của người đang dùng. Tên máy do người đăng nhập tự đặt. Mã phiên chỉ giúp đối chiếu và không dùng để đăng nhập.
- **Thu hồi** kết thúc một phiên. **Thu hồi tất cả** kết thúc mọi phiên của tài khoản. Người dùng có thể đăng nhập lại với mật khẩu đang dùng.
- **Khóa** kết thúc mọi phiên và ngăn đăng nhập. **Mở khóa** cho phép đăng nhập lại, các phiên đã thu hồi vẫn mất hiệu lực. Nếu cần ngăn đăng nhập, hãy khóa tài khoản.
- **Sửa quyền** có thể đổi tên hiển thị và vai trò. Sau khi lưu, mọi phiên cũ sẽ kết thúc. **Cấp lại mã** vô hiệu hóa cả mật khẩu hiện tại và mã kích hoạt cũ. Tài khoản đang khóa cần được mở khóa trước khi cấp mã mới.
- Admin có thể tự **Đổi mật khẩu**. Thao tác này yêu cầu mật khẩu hiện tại và kết thúc mọi phiên.
- Mỗi phiên admin riêng có hiệu lực 15 phút kể từ khi đăng nhập, tối đa 8 phiên mỗi tài khoản. Khi vượt giới hạn, phiên cũ nhất bị loại. Sau khi thu hồi, server từ chối yêu cầu tiếp theo. Tab đang mở kiểm tra lại mỗi 15 giây khi hiển thị và lúc trở về tab. Tác vụ đã được server chấp nhận trước đó có thể vẫn hoàn tất.
- Nếu hai chủ phiên cùng sửa một tài khoản, người lưu sau sẽ nhận thông báo tải lại. Hãy kiểm tra dữ liệu mới trước khi tiếp tục.

## Nhật ký và cảnh báo

Trong [Nhật ký quản trị](http://127.0.0.1:5000/admin/activity), lọc nhóm **Quản lý admin** hoặc tìm theo tên, tài khoản, máy hay thao tác. Nhật ký ghi tên hiển thị kèm tên đăng nhập sau khi xác thực. Với đăng nhập không thành công, danh tính vẫn là chưa xác thực. Thời gian hiển thị theo giờ Việt Nam. Thay đổi quyền, cấp mã, khóa, mở khóa, thu hồi phiên và yêu cầu bị từ chối xuất hiện trong [Cảnh báo](http://127.0.0.1:5000/admin/activity#alerts).

## Vận hành

- Duy trì thư mục dữ liệu SQLite qua các lần nâng cấp. Hạn chế truy cập tệp cơ sở dữ liệu và các bản sao của nó. Khôi phục tệp SQLite cũ có thể đưa thông tin đăng nhập về trạng thái trước đây. Kiểm tra lại quyền và thu hồi các phiên sau khi phục hồi.
- Không lưu khóa chủ hệ thống, mã kích hoạt, mật khẩu hoặc token trong tài liệu vận hành và Git. Khi triển khai qua mạng, dùng HTTPS. Các liên kết trên dùng địa chỉ máy cục bộ.
- Chạy `npm run test:webadmin` trong thư mục `zenhome-server` để kiểm tra API, phân quyền, luồng kích hoạt và nhật ký bằng dữ liệu thử. Dựng giao diện bằng `npm run build` trong thư mục `zenhome-web`.
