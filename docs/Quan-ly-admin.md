# Quản lý admin ZenHome

Mở [Quản lý admin](http://127.0.0.1:5000/admin/admins) trên máy chủ Windows. Đây là WebAdmin của server IoT. Dữ liệu tài khoản admin riêng nằm trong SQLite trên máy chạy server. Phân quyền này không thay đổi thành viên Firebase, quyền của chủ nhà, Passkey hay thiết bị IoT.

## Cấp quyền lần đầu

1. Chủ hệ thống chọn **Master Secret**, nhập tên người thao tác và mã quản trị hiện có của server. Tên nhập khi dùng mã chung là tên tự khai. Chỉ chủ hệ thống được bổ nhiệm và hạ cấp admin cấp cao. Người được chỉ định đăng nhập bằng tài khoản riêng, có thể quản lý admin thường trong phạm vi được giao.
2. Mở **Quản lý admin → Tạo admin**. Nhập tên đăng nhập, tên hiển thị và chọn vai trò. Dùng tài khoản riêng cho từng người. Tên đăng nhập có 3–23 ký tự, bắt đầu bằng chữ a–z, có thể dùng số, dấu chấm, gạch dưới và gạch ngang. Tên đăng nhập cố định. Chỉ chủ hệ thống hoặc admin cấp cao được đặt tên khi tạo. Sau đó cả hai đều không thể đổi tên đăng nhập.
3. Rà lại các ô quyền chi tiết, chọn **Tạo và cấp mã** và xác thực lại. Gửi riêng mã một lần và tên đăng nhập cho đúng người. Mã có hiệu lực 24 giờ. Đóng hộp thoại sẽ ẩn mã. Nếu thất lạc, chọn **Cấp lại mã**.
4. Người nhận mở WebAdmin, chọn **Tài khoản admin**, nhập tên đăng nhập và mã ở ô mật khẩu. Có thể đặt tên ngắn cho máy, chẳng hạn “Quầy số 2”. Đặt mật khẩu riêng từ 12 đến 128 ký tự và nhập lại để kích hoạt. Mã kích hoạt không còn hiệu lực sau bước này.
5. Những lần sau dùng tên đăng nhập và mật khẩu riêng. Không chuyển mã chủ hệ thống cho thành viên.

## Bổ nhiệm admin cấp cao

- Chủ hệ thống chọn **Tạo admin** hoặc **Sửa quyền**, chọn vai trò, quyền chi tiết và đánh dấu **Admin cấp cao**. Chỉ đánh dấu khi người này cần quản lý tài khoản khác. Tài khoản từ bản cũ mặc định giữ vai trò hiện tại và không được tự nâng cấp.
- Khi bổ nhiệm tài khoản đang có, chọn **Bổ nhiệm và cấp mã**. Gửi mã mới trực tiếp cho người được bổ nhiệm. Mật khẩu, mã cũ và mọi phiên trước đây đều mất hiệu lực. Người nhận phải kích hoạt lại. Tài khoản đang khóa cần được mở khóa trước.
- Admin cấp cao chỉ thấy và quản lý admin thường có vai trò không cao hơn và có toàn bộ quyền nằm trong phạm vi họ được giao. Họ được tạo, sửa tên hiển thị, đổi quyền trong giới hạn, khóa, cấp lại mã và thu hồi phiên. Họ không thể quản lý chính mình, chủ hệ thống hoặc admin cấp cao khác.
- Để hạ cấp, chủ hệ thống bỏ dấu **Admin cấp cao** trong **Sửa quyền** và xác nhận. Phiên cũ bị thu hồi. Nếu cần ngăn đăng nhập lại, dùng **Khóa**. Tìm các lần bổ nhiệm và thu hồi quyền trong nhóm **Quản lý admin**.

## Phạm vi công việc

| Quyền | Công việc được phép |
| --- | --- |
| Giám sát | Xem hoạt động, log máy chủ, cảnh báo và tình trạng dịch vụ |
| Hỗ trợ | Có quyền Giám sát, xem tối đa 50 phản hồi gần nhất và thay đổi trạng thái |
| Vận hành | Có quyền Hỗ trợ, liệt kê, tạo và kiểm tra bản sao lưu Firestore |
| Chủ hệ thống | Quản lý các tài khoản admin riêng và sử dụng các tính năng quản trị hiện có |

Bảng mô tả mức quyền tối đa. Mọi admin có nhật ký hoạt động, cảnh báo hoạt động và tình trạng dịch vụ. Có thể bỏ từng quyền xem log, xem hoặc đổi trạng thái phản hồi, xem hoặc tạo sao lưu. Bỏ quyền đọc sẽ bỏ cả quyền thay đổi phụ thuộc. Ba vai trò cấp riêng không được tải xuống hoặc khôi phục bản sao lưu, duyệt dữ liệu Firestore gốc, điều khiển thiết bị, phát hành firmware hay quản lý Passkey. Quyền quản lý tài khoản được cấp riêng bằng ô **Admin cấp cao**. Server kiểm tra từng yêu cầu trên danh sách cho phép. API mới mặc định không cấp cho các vai trò này.

Khi tạo bản sao lưu, server đọc Firestore và giữ tối đa 15 tệp sao lưu theo chính sách hiện tại. Mỗi tài khoản Vận hành có thể yêu cầu tạo tối đa hai lần trong 10 phút. Bản sao lưu Firestore không chứa tài khoản admin riêng.

## Quản lý phiên

- Nhấn **số phiên đang mở** trong hàng của admin. Đối chiếu hệ điều hành, trình duyệt, tên máy trong ngoặc kép, giờ đăng nhập và mã phiên ngắn với thông tin trên màn hình của người đang dùng. Tên máy do người đăng nhập tự đặt. Mã phiên chỉ giúp đối chiếu và không dùng để đăng nhập.
- **Thu hồi** kết thúc một phiên. **Thu hồi tất cả** kết thúc mọi phiên của tài khoản. Người dùng có thể đăng nhập lại với mật khẩu đang dùng.
- **Khóa** kết thúc mọi phiên và ngăn đăng nhập. **Mở khóa** cho phép đăng nhập lại, các phiên đã thu hồi vẫn mất hiệu lực. Nếu cần ngăn đăng nhập, hãy khóa tài khoản.
- **Sửa quyền** có thể đổi tên hiển thị và vai trò. Sau khi lưu, mọi phiên cũ sẽ kết thúc. **Cấp lại mã** vô hiệu hóa cả mật khẩu hiện tại và mã kích hoạt cũ. Tài khoản đang khóa cần được mở khóa trước khi cấp mã mới.
- Admin có thể tự **Đổi mật khẩu**. Thao tác này yêu cầu mật khẩu hiện tại và kết thúc mọi phiên.
- Mỗi phiên admin riêng có hiệu lực 15 phút kể từ khi đăng nhập, tối đa 8 phiên mỗi tài khoản. Khi vượt giới hạn, phiên cũ nhất bị loại. Sau khi thu hồi, server từ chối yêu cầu tiếp theo. Tab đang mở kiểm tra lại mỗi 15 giây khi hiển thị và lúc trở về tab. Tác vụ đã được server chấp nhận trước đó có thể vẫn hoàn tất.
- Nếu hai chủ phiên cùng sửa một tài khoản, người lưu sau sẽ nhận thông báo tải lại. Hãy kiểm tra dữ liệu mới trước khi tiếp tục.

## Xác thực lại

Truy vấn quan trọng yêu cầu phiên vừa đăng nhập hoặc xác thực trong 5 phút. Tự tải lại dữ liệu không kéo dài khoảng này. Hủy yêu cầu đọc sẽ khóa giao diện. Thay đổi quyền, cấp mã, khóa, thu hồi, cập nhật dữ liệu, tải hoặc khôi phục sao lưu và thao tác quản trị có ảnh hưởng phải được xác nhận từng lần. Đổi mật khẩu sử dụng mật khẩu hiện tại. Kiểm tra tên tài khoản và nội dung trước khi xác nhận.

Mã xác nhận gắn với phiên, phương thức HTTP, địa chỉ và nội dung yêu cầu. Hộp xác nhận có hiệu lực 120 giây. Khi xác nhận thành công, mã thao tác dùng một lần có hiệu lực 45 giây. Không tự gửi lại một yêu cầu ghi bị mất kết nối. Kiểm tra kết quả trong nhật ký trước. Xác nhận lại cùng loại mật khẩu không phải xác thực đa yếu tố.

## Nhật ký và cảnh báo

Mở [Chống xâm nhập](http://127.0.0.1:5000/admin/activity#security) để kiểm tra nguồn hoặc phiên bị giới hạn. Xem [cách tính điểm và xử lý cảnh báo](Bao-ve-WebAdmin.md).

Trong [Nhật ký quản trị](http://127.0.0.1:5000/admin/activity), lọc nhóm **Quản lý admin** hoặc tìm theo tên, tài khoản, máy hay thao tác. Nhật ký ghi tên hiển thị kèm tên đăng nhập sau khi xác thực. Với đăng nhập không thành công, danh tính vẫn là chưa xác thực. Thời gian hiển thị theo giờ Việt Nam. Thay đổi quyền, cấp mã, khóa, mở khóa, thu hồi phiên và yêu cầu bị từ chối xuất hiện trong [Cảnh báo](http://127.0.0.1:5000/admin/activity#alerts).

- [Đăng nhập](http://127.0.0.1:5000/admin/activity#logins) tổng hợp các lần đăng nhập được máy chủ ghi nhận. [Truy vấn](http://127.0.0.1:5000/admin/activity#queries) gộp lượt đọc tự động theo nhóm, phiên và khoảng 5 phút. Kiểm tra đồng bộ thủ công được ghi riêng.
- [Đẩy mã và chạy](http://127.0.0.1:5000/admin/activity#deployments) hiển thị mã commit, đẩy mã từ máy này, khởi động, dừng và thoát bất thường mà trình chạy ghi nhận. Tên Git do người dùng cấu hình. Reflog cục bộ không đại diện cho mọi lần đẩy từ máy khác. Nhật ký giữ tối đa 10.000 sự kiện trong 30 ngày.
- Cấu hình máy chủ bằng `ZENHOME_AUDIT_REPO` trỏ tới thư mục làm việc Git, `ZENHOME_RUN_LOG_DIR` trỏ tới thư mục nhật ký trình chạy và `ZENHOME_RELEASE` là mã commit. Trình chạy có thể truyền `ZENHOME_RUN_ID` dạng `run-ABC123` để đối chiếu lần chạy. Mỗi 5 phút, server kiểm tra tối đa 150 commit, 150 dòng reflog của `origin/main` và 100 tệp trình chạy. Không đọc nội dung commit, không tải lịch sử Git qua mạng.

## Vận hành

- Duy trì thư mục dữ liệu SQLite qua các lần nâng cấp. Hạn chế truy cập tệp cơ sở dữ liệu và các bản sao của nó. Khôi phục tệp SQLite cũ có thể đưa thông tin đăng nhập về trạng thái trước đây. Kiểm tra lại quyền và thu hồi các phiên sau khi phục hồi.
- Không lưu khóa chủ hệ thống, mã kích hoạt, mật khẩu hoặc token trong tài liệu vận hành và Git. Khi triển khai qua mạng, dùng HTTPS. Các liên kết trên dùng địa chỉ máy cục bộ.
- Dùng Node.js 24 LTS (tối thiểu 22.12), chạy `npm ci` trong cả hai thư mục. Chạy `npm run test:webadmin` trong thư mục `zenhome-server` để kiểm tra API, phân quyền, luồng kích hoạt và nhật ký bằng dữ liệu thử. Dựng giao diện bằng `npm run build` trong thư mục `zenhome-web`.
