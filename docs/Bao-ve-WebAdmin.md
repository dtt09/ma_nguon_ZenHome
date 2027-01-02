# Bảo vệ WebAdmin và xử lý cảnh báo

Ngày kiểm tra 02/01/2027. Phạm vi là WebAdmin tích hợp và API trên máy chủ IoT ZenHome ở cổng 5000. Dịch vụ WebAdmin độc lập ở cổng 5200 có cơ chế đăng nhập riêng.

## Khi có cảnh báo

1. Mở [Chống xâm nhập](http://127.0.0.1:5000/admin/activity#security). Xem mã tham chiếu, thời gian, phạm vi và số yêu cầu đã bị chặn. Bộ đếm đầu trang tính từ khi tiến trình khởi động. Nhật ký bên dưới dùng khoảng thời gian 1, 7 hoặc 30 ngày.
2. Đối chiếu [lần đăng nhập](http://127.0.0.1:5000/admin/activity#logins), [truy vấn](http://127.0.0.1:5000/admin/activity#queries) và thao tác của admin. Một cảnh báo là tín hiệu cần kiểm tra, chưa đủ kết luận đã có xâm nhập. Nhiều máy dùng chung địa chỉ mạng có thể cùng một mã nguồn đăng nhập.
3. Nếu nghi ngờ ai đó đang dùng tài khoản admin, mở [Quản lý admin](http://127.0.0.1:5000/admin/admins) để khóa hoặc thu hồi đúng phiên. Đối chiếu tên đăng nhập cố định với người được cấp quyền. Khi cần, chủ hệ thống có thể hạ cấp admin cấp cao, cấp lại mã và kiểm tra các admin do người đó tạo. Hạ cấp không tự xóa tài khoản họ từng tạo.
4. Nếu xác nhận là nhầm lẫn, đợi hết hạn hoặc dùng **Gỡ giới hạn**. Chỉ chủ hệ thống mới gỡ được. Máy chủ yêu cầu xác thực riêng, đối chiếu mã và hạn của đúng lượt giới hạn, rồi ghi lại người gỡ. Hủy hộp xác nhận sẽ giữ giới hạn. Gỡ giới hạn không mở khóa tài khoản, không phục hồi phiên đã thu hồi và không vô hiệu hóa giới hạn tốc độ khác.
5. Kiểm tra [Đẩy mã và chạy](http://127.0.0.1:5000/admin/activity#deployments) và [Log máy chủ](http://127.0.0.1:5000/admin/activity#server) nếu có bất thường sau cập nhật. Xem [hướng dẫn phân quyền](Quan-ly-admin.md) để đối chiếu phạm vi người thao tác.

## Logic phòng vệ

| Tín hiệu | Điểm | Phạm vi |
| --- | ---: | --- |
| Chạm đường dẫn bẫy hoặc thử đăng nhập bằng tên dành riêng được giám sát | 4 | Nguồn đăng nhập |
| Đăng nhập quản trị không hợp lệ | 2 | Nguồn đăng nhập |
| Yêu cầu bị từ chối do vượt quyền sau khi đăng nhập | 2 | Riêng phiên quản trị |
| Xác nhận thao tác sai hoặc dùng mã xác nhận không hợp lệ | 3 | Riêng phiên quản trị |

- Đường dẫn bẫy kết thúc bằng phản hồi rỗng HTTP 404 trước bước đọc thân yêu cầu và truy cập tệp. Tên dành riêng không thể là tài khoản hoạt động. Không tạo tài khoản mồi có mật khẩu, tệp chứa bí mật hoặc điểm truy cập cơ sở dữ liệu.
- Điểm tính riêng cho từng nguồn hoặc phiên trong cửa sổ trượt 5 phút. Từ 10 điểm, máy chủ trả HTTP 429 và số giây chờ trong `Retry-After`. Hạn mặc định là 5 phút. Với đăng nhập từ máy cục bộ, hạn là 30 giây. Thử lại khi bị chặn không kéo dài thời hạn. Một lần chạm bẫy chỉ ghi nhận cảnh báo.
- Giới hạn nguồn chỉ ảnh hưởng đăng nhập quản trị mới. Giới hạn phiên áp dụng cho thao tác và truy vấn của phiên đó. Người dùng vẫn có thể đăng xuất. Cơ chế này không chặn toàn máy, ngắt broker, đổi quy tắc Firestore hoặc ngừng lịch IoT.
- Mã tham chiếu được tính bằng HMAC với khóa ngẫu nhiên riêng của tiến trình. Bộ phát hiện không lưu IP gốc, mật khẩu, mã xác nhận, nội dung yêu cầu hoặc chuỗi trình duyệt đầy đủ. Mã tạm không định danh một cá nhân. Khởi động lại đặt lại điểm, bộ đếm, mã và giới hạn tạm. Lịch sử đã ghi vẫn nằm trong SQLite.
- Giới hạn 2.048 nguồn và phiên trong bộ nhớ, gộp cảnh báo trùng cùng loại trong một phút và giới hạn 120 thông báo phát hiện mỗi phút. Khi đầy, các giới hạn cũ được giữ. Bảng điều khiển báo số lượt không tính được điểm. Danh sách hiển thị tối đa 50 giới hạn sắp hết hạn.
- Máy này chỉ lắng nghe tại địa chỉ loopback. Mặc định máy chủ không tin tiêu đề chuyển tiếp. Chỉ bật `TRUST_PROXY=1` khi đã có đúng một proxy tin cậy, proxy ghi lại địa chỉ nguồn và không có đường kết nối trực tiếp khác. Cần HTTPS trước khi cung cấp WebAdmin qua mạng.

## Kiểm tra bảo mật

| Hạng mục | Kết quả trên môi trường thử |
| --- | --- |
| Phân quyền | Tên đăng nhập cố định ở API và SQLite. Chủ hệ thống bổ nhiệm hoặc hạ cấp. Admin cấp cao không tự sửa, không sửa ngang cấp, không cấp vượt quyền. Tài khoản cũ không tự nâng cấp. |
| Phiên và xác nhận | Hai phiên độc lập, khóa, cấp lại mã, thay quyền, hạ cấp và thu hồi. Xác nhận hết hạn, tái sử dụng, sai phiên, sai nội dung và hai yêu cầu cùng lúc đều được kiểm tra. |
| Bẫy và phản ứng | Phân biệt nguồn đăng nhập với phiên đã xác thực. Kiểm tra ngưỡng, tự hết hạn, mã tham chiếu, hủy, gỡ có xác nhận, hoạt động của phiên khác và tình trạng dịch vụ. |
| Nhật ký | Kiểm tra tổng hợp đăng nhập, truy vấn, một lần đẩy Git so với commit và lần chạy, trùng lặp, cảnh báo, tải trang tiếp theo và xử lý khi SQLite tạm lỗi. |
| Dữ liệu ứng dụng | Kiểm tra quyền tạo nhà, lời mời đồng thời, phạm vi chia sẻ, đình chỉ và gỡ quyền trên Firestore Emulator. Không thử tấn công vào cơ sở dữ liệu thật. |
| Thư viện | Sau cập nhật, npm báo 0 cảnh báo ở mỗi dự án cho cả gói phát hành và toàn bộ cây phụ thuộc, tại thời điểm kiểm tra. |
| Tương thích | Dựng bằng Node 24.24.0 trên Windows. Kiểm tra SQLite, TypeScript, giao diện Edge ở độ rộng 320, 390 và 1.440 pixel. |

Để kiểm tra lại, cài bằng `npm ci` trong `zenhome-server` và `zenhome-web`. Chạy `npm run test:webadmin` và `npm test` trong thư mục server. Chạy `npm run build` trong thư mục web. Chạy `npm audit` và `npm audit --omit=dev` riêng cho mỗi dự án. Chỉ chạy kịch bản quy tắc Firestore trên dự án giả lập.

## Giới hạn và căn cứ

Đây là lớp phòng vệ ở ứng dụng. Nó không theo dõi mọi kết nối mạng, đăng nhập Windows, hoạt động trực tiếp trong bảng điều khiển Firebase hoặc mọi lần đẩy Git từ máy khác. Nhật ký cục bộ có giới hạn dung lượng và người có quyền quản trị máy có thể thay đổi tệp. Mã chủ hệ thống dùng chung không xác minh duy nhất người nhập tên. Hãy dùng tài khoản riêng cho từng admin. Kiểm thử bằng bộ xác minh Passkey giả lập chưa kiểm tra thiết bị Windows Hello thật.

Thiết kế tham khảo hướng dẫn OWASP về [xác thực](https://cheatsheetseries.owasp.org/cheatsheets/Authentication_Cheat_Sheet.html), [xác nhận giao dịch](https://cheatsheetseries.owasp.org/cheatsheets/Transaction_Authorization_Cheat_Sheet.html), [giới hạn tài nguyên](https://cheatsheetseries.owasp.org/cheatsheets/Denial_of_Service_Cheat_Sheet.html) và [ghi nhật ký](https://cheatsheetseries.owasp.org/cheatsheets/Logging_Cheat_Sheet.html). Các ngưỡng điểm do ZenHome lựa chọn và cần được đánh giá theo cảnh báo thực tế. Kết quả [npm audit](https://docs.npmjs.com/cli/v11/commands/npm-audit/) chỉ phản ánh các cảnh báo đã công bố trong phạm vi kiểm tra. Không có kết luận hệ thống an toàn tuyệt đối.
