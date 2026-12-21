# Nhịp hiển thị của ZenHome trên Android

## Bản 1.9.2+215 · Thanh điều hướng dưới

Trên Redmi Note 15 5G, cả 17 thao tác trong phiên đo tới đúng tab hoặc giữ đúng màn khi cuộn. Sáu lượt có lịch sử SurfaceView liên tục và đủ 20 khoảng khung. SurfaceFlinger báo **60 Hz**, với nhịp trung bình **58,04–59,04 FPS** và P95 **16,66–16,78 ms** trong sáu lượt. [Ảnh Trang chủ với trạng thái Hub và thanh điều hướng dưới](zenhome-redmi/images/215-dashboard.jpg).

| Thao tác trên +215 | Khoảng khung | FPS trung bình | P95 (ms) | Dài nhất (ms) |
| --- | ---: | ---: | ---: | ---: |
| Vuốt nội dung từ Tiện ích về Trang chủ, lượt 1 | 56 | 59,02 | 16,69 | 33,30 |
| Kéo trên thanh dưới từ Tiện ích sang Cài đặt | 33 | 58,31 | 16,66 | 33,28 |
| Vuốt nội dung từ Trang chủ sang Tiện ích | 57 | 58,04 | 16,78 | 33,30 |
| Vuốt nội dung từ Tiện ích về Trang chủ, lượt 2 | 57 | 59,04 | 16,71 | 33,33 |
| Chạm từ Cài đặt về Trang chủ | 36 | 58,46 | 16,67 | 33,29 |
| Vuốt nội dung từ Tiện ích về Trang chủ, lượt 3 | 56 | 59,02 | 16,70 | 33,30 |

### Kiểm tra chạm nhanh và hủy thao tác trên +215 và +216

Trên +215, hai lần chạm liên tiếp trên thẻ P6 chỉ phát một lệnh bật. Hub xác nhận bật lúc 19:39:30.738. Sau khi chạm để trả lại trạng thái ban đầu, Hub xác nhận tắt lúc 19:39:49.674. Sáu kênh còn lại giữ trạng thái tắt suốt lượt đo.

Trên +216, hai lần chạm liên tiếp nút bắt đầu đếm ngược P6 lúc 19:51 tạo đúng một timer 30 phút phía máy chủ và một mục lịch sử trong Firestore. Nút hủy trên đúng mục P6 đưa trạng thái sang đã hủy. Sau kiểm tra, máy chủ xác nhận không còn timer đang chờ. Cơ sở dữ liệu còn ba mục lịch sử ban đầu.

Trong lúc dọn lịch trên +215, giao diện chuyển vị trí khi danh sách cập nhật. Một thao tác thử đã tạo nhầm timer Quạt 1 30 phút lúc 19:47. Timer này được hủy trước hạn và hồ sơ thử đã được dọn. Lượt kiểm tra cũng phát hiện việc xóa lịch đã tắt báo lỗi. Sau khi sửa backend, hai yêu cầu xóa lặp lại trên đúng lịch đã tắt đều trả HTTP 204.

## Bản 1.9.2+214 · Redmi Note 15 5G · 26/11/2026

Sau khi cài đè bản LAN +214 lên +213, ứng dụng mở lại Trang chủ với vai trò Chủ nhà, Hub trực tuyến và 7 kênh. SurfaceFlinger báo **60 Hz** trong toàn bộ lượt có dữ liệu. Tám lượt có đủ lịch sử và ít nhất 20 khoảng giữa hai khung hình mới. Nhịp trung bình của các lượt này đạt **55,21–59,04 FPS**. Chưa xác nhận mục tiêu 120 FPS trên thiết bị này.

| Thao tác trên +214 | Số khoảng | FPS trung bình | P50 (ms) | P95 (ms) | Dài nhất (ms) |
| --- | ---: | ---: | ---: | ---: | ---: |
| Chạm từ Cài đặt sang Trang chủ, lượt 1 | 36 | 58,46 | 16,64 | 16,88 | 33,35 |
| Vuốt nội dung từ Trang chủ sang Tiện ích | 57 | 58,04 | 16,64 | 16,72 | 33,32 |
| Vuốt nội dung từ Tiện ích về Trang chủ, lượt 1 | 57 | 59,04 | 16,65 | 16,74 | 33,31 |
| Chạm từ Trang chủ sang Tiện ích | 34 | 56,74 | 16,64 | 33,29 | 33,30 |
| Chạm từ Cài đặt sang Trang chủ, lượt 2 | 35 | 56,83 | 16,65 | 33,29 | 33,30 |
| Vuốt nội dung từ Tiện ích về Trang chủ, lượt 2 | 52 | 58,95 | 16,64 | 16,95 | 33,26 |
| Cuộn dọc trở lại phần trên của Trang chủ | 39 | 58,58 | 16,65 | 16,74 | 33,38 |
| Chạm từ Trang chủ sang Cài đặt | 34 | 55,21 | 16,65 | 33,29 | 33,30 |

Mười hai thao tác trong vòng chuyển tab và cuộn Trang chủ đều tới đúng đích. Bảng chỉ lấy thời điểm hiển thị thực của lớp SurfaceView Flutter khi hai lần đọc còn chung mốc gốc. Các lượt kéo trên thanh tab, trang Thông báo và Hồ sơ thiếu khoảng khung hoặc mất phần lịch sử cần đối chiếu. Trace Perfetto của phiên này thiếu mốc đánh dấu thao tác để kiểm chứng chéo.

Trong lượt mở Thành viên, tiêu đề xuất hiện nhưng nội dung vẫn hiện chỉ báo tải sau hơn 30 giây. Android chưa ghi nhận ANR tại thời điểm kiểm tra. Ảnh điều khiển Tiện ích và màn hình Thành viên đã được bổ sung vào thư viện. [Xem ảnh chụp Redmi](zenhome-redmi/index.html).

### Kiểm thử Tiện ích với Hub trực tuyến

| Chức năng trên +214 | Thao tác và kết quả |
| --- | --- |
| Ngữ cảnh | Tạo cảnh riêng `QA214Scene` với một hành động tắt Relay P6. App hiển thị một thao tác, báo kích hoạt qua mạng cục bộ, mở được trình sửa, lưu lại và xóa được cảnh thử. |
| Đếm ngược | Chọn riêng P6, nhập một phút, kiểm tra lại thời lượng rồi khởi chạy. Hub báo P6 bật lúc 19:01:56.290. Khi chạm thẻ P6 để trả về trạng thái tắt, Hub xác nhận lúc 19:06:17.367. Sau lượt thử, lịch sử hẹn giờ trong app và dữ liệu đám mây đều chỉ có ba mục cũ. |
| Lịch trình | Tạo lịch riêng bật P6 lúc 19:20 và tắt lúc 19:21. Giao diện tính đúng thời lượng một phút và báo lưu thành công. Hub xác nhận bật lúc 19:20:03.088 và tắt lúc 19:21:01.547. Cả hai phản hồi đều có chữ ký hợp lệ và cùng mã đối chiếu với lệnh, đến sau 291 ms. |

Thời gian theo giờ địa phương của thiết bị. Nhóm chỉ chọn một kênh P6 cho các thao tác trong bảng.

## Bản 1.9.1+211

Thiết bị **REDMI Note 15 5G**, Android 17. Bản cập nhật được khảo sát là **1.9.1+211**. Đã xác nhận mở **20/22 màn hình**. Có đủ dữ liệu tính FPS cho **20/22 màn hình** qua hai phương pháp. Phép đo theo từng thao tác có 65/102 lượt hợp lệ trên 20 màn hình.

Trong toàn bộ phép đo theo từng thao tác, HyperOS ở chế độ tùy chỉnh 120 Hz, đã bật lại tùy chọn riêng cho ZenHome trước khi bắt đầu.

Trong 21 lượt có ít nhất 20 khoảng khung, nhịp trung bình thấp nhất là 41,9 FPS khi mở từ quên mật khẩu trên màn hình Đăng nhập (23 khoảng, P95 49,93 ms). Nhịp cao nhất là 58,5 FPS khi cuộn đến mục hệ thống trên màn hình Cài đặt (36 khoảng, P95 16,69 ms). Tần số SurfaceFlinger báo trong các lượt này là 60 Hz.

## Kết quả theo màn hình

Mỗi dòng gộp các lượt hợp lệ của cùng một thao tác. FPS trung bình bằng tổng số khoảng khung nhân 1.000, chia tổng thời gian các khoảng tính bằng mili giây. P50 và P95 là trung vị và phân vị 95 của toàn bộ khoảng khung trong dòng. Ở 120 Hz, một chu kỳ dài khoảng 8,33 ms. Cột Hz ghi tần số màn hình do SurfaceFlinger báo tại thời điểm lấy mẫu.

| Màn hình | Thao tác | Lượt đạt/tổng | Khoảng khung | Thời gian (s) | FPS TB | P50 (ms) | P95 (ms) | Max (ms) | Hz | Ghi chú |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| Khởi động | Khởi động ứng dụng từ trạng thái đã dừng | 1/1 | 38 | 0,749 | 50,7 | 16,64 | 33,28 | 116,53 | 60 | Một lượt |
| Giới thiệu | Chưa thu mẫu | — | — | — | — | — | — | — | — | — |
| Đăng nhập | Mở sau khi đăng xuất | 0/1 | — | — | — | — | — | — | 60 | Thiếu lịch sử khung |
| Đăng nhập | Chạm ô nhập để mở bàn phím | 0/1 | — | — | — | — | — | — | 60 | Thiếu lịch sử khung |
| Đăng nhập | Thu bàn phím | 1/1 | 25 | 0,516 | 48,4 | 16,65 | 33,30 | 49,95 | 60 | Một lượt |
| Đăng nhập | Cuộn xuống | 1/1 | 28 | 0,516 | 54,3 | 16,65 | 33,32 | 33,36 | 60 | Một lượt |
| Đăng nhập | Cuộn lên | 1/1 | 26 | 0,466 | 55,8 | 16,65 | 33,29 | 33,30 | 60 | Một lượt |
| Đăng nhập | Mở từ Đăng ký | 1/1 | 19 | 0,449 | 42,3 | 16,65 | 83,23 | 83,23 | 60 | Ít hơn 20 khoảng |
| Đăng nhập | Mở từ Quên mật khẩu | 1/1 | 23 | 0,549 | 41,9 | 16,65 | 49,93 | 49,95 | 60 | Một lượt |
| Đăng ký | Mở từ Đăng nhập | 0/1 | — | — | — | — | — | — | 60 | Thiếu lịch sử khung |
| Đăng ký | Chọn đăng ký bằng điện thoại | 1/1 | 14 | 0,449 | 31,2 | 33,28 | 33,36 | 33,36 | 60 | Ít hơn 20 khoảng |
| Đăng ký | Chạm ô nhập để mở bàn phím | 0/1 | — | — | — | — | — | — | 60 | Thiếu lịch sử khung |
| Đăng ký | Thu bàn phím | 1/1 | 15 | 0,832 | 18,0 | 33,29 | 299,65 | 299,65 | 60 | Ít hơn 20 khoảng |
| Đăng ký | Chọn đăng ký bằng email | 0/1 | — | — | — | — | — | — | 60 | Thiếu lịch sử khung |
| Đăng ký | Cuộn xuống | 1/1 | 14 | 0,416 | 33,6 | 33,29 | 33,37 | 33,37 | 60 | Ít hơn 20 khoảng |
| Đăng ký | Cuộn lên | 0/1 | — | — | — | — | — | — | 60 | Thiếu lịch sử khung |
| Xác nhận Google | Chưa thu mẫu | — | — | — | — | — | — | — | — | — |
| Quên mật khẩu | Mở từ Đăng nhập | 0/1 | — | — | — | — | — | — | 60 | Thiếu lịch sử khung |
| Quên mật khẩu | Chạm ô nhập để mở bàn phím | 1/1 | 24 | 0,449 | 53,4 | 16,65 | 33,29 | 33,32 | 60 | Một lượt |
| Quên mật khẩu | Thu bàn phím | 1/1 | 26 | 0,483 | 53,9 | 16,65 | 33,27 | 33,28 | 60 | Một lượt |
| Xác minh OTP | Mở từ Quên mật khẩu | 0/1 | — | — | — | — | — | — | 60 | Thiếu lịch sử khung |
| Xác minh OTP | Chạm ô nhập để mở bàn phím | 1/1 | 27 | 0,466 | 57,9 | 16,65 | 16,69 | 33,29 | 60 | Một lượt |
| Đặt lại mật khẩu | Mở từ Xác minh OTP | 1/1 | 40 | 0,732 | 54,6 | 16,65 | 33,29 | 49,93 | 60 | Một lượt |
| Đặt lại mật khẩu | Cuộn xuống | 0/1 | — | — | — | — | — | — | 60 | Dưới 3 khung |
| Đặt lại mật khẩu | Cuộn lên | 0/1 | — | — | — | — | — | — | 60 | Dưới 3 khung |
| Trang chủ | Mở từ Cài đặt | 2/3 | 62 | 1,132 | 54,8 | 16,64 | 33,30 | 49,94 | 60 | — |
| Trang chủ | Chạm tab để quay về | 1/1 | 16 | 0,283 | 56,5 | 16,64 | 33,29 | 33,29 | 60 | Ít hơn 20 khoảng |
| Trang chủ | Cuộn xuống | 0/1 | — | — | — | — | — | — | 60 | Thiếu lịch sử khung |
| Trang chủ | Cuộn lên | 1/1 | 34 | 0,599 | 56,7 | 16,65 | 33,20 | 33,26 | 60 | Một lượt |
| Trang chủ | Mở bộ chọn nhà | 0/1 | — | — | — | — | — | — | 60 | Thiếu lịch sử khung |
| Trang chủ | Đóng bộ chọn nhà | 0/1 | — | — | — | — | — | — | 60 | Thiếu lịch sử khung |
| Trang chủ | Mở thông tin kết nối | 0/1 | — | — | — | — | — | — | 60 | Thiếu lịch sử khung |
| Trang chủ | Đóng thông tin kết nối | 1/1 | 5 | 0,150 | 33,4 | 33,26 | 49,94 | 49,94 | 60 | Ít hơn 20 khoảng |
| Trang chủ | Mở từ Lịch sử thông báo | 1/1 | 11 | 0,250 | 44,1 | 16,65 | 49,93 | 49,93 | 60 | Ít hơn 20 khoảng |
| Trang chủ | Mở từ Hồ sơ | 1/1 | 7 | 0,166 | 42,1 | 16,65 | 49,94 | 49,94 | 60 | Ít hơn 20 khoảng |
| Trang chủ | Mở từ Đăng nhập | 1/1 | 25 | 0,566 | 44,2 | 16,64 | 49,95 | 66,58 | 60 | Một lượt |
| Tiện ích | Mở từ Trang chủ | 1/1 | 2 | 0,083 | 24,1 | 8,31 | 74,83 | 74,83 | 60 | Ít hơn 20 khoảng |
| Tiện ích | Vuốt từ Trang chủ | 1/3 | 27 | 0,483 | 55,9 | 16,65 | 33,29 | 33,30 | 60 | Một lượt |
| Tiện ích | Mở lại tab đã tải | 0/1 | — | — | — | — | — | — | 60 | Thiếu lịch sử khung |
| Cài đặt | Mở từ Tiện ích | 0/1 | — | — | — | — | — | — | 60 | Dưới 3 khung |
| Cài đặt | Vuốt từ Tiện ích | 3/3 | 78 | 1,531 | 50,9 | 16,65 | 33,30 | 66,58 | 60 | — |
| Cài đặt | Mở lại tab đã tải | 1/1 | 18 | 0,383 | 47,0 | 16,65 | 66,72 | 66,72 | 60 | Ít hơn 20 khoảng |
| Cài đặt | Mở từ Thành viên | 1/1 | 35 | 0,616 | 56,8 | 16,65 | 33,27 | 33,29 | 60 | Một lượt |
| Cài đặt | Cuộn đến mục hệ thống | 1/1 | 36 | 0,616 | 58,5 | 16,64 | 16,69 | 33,23 | 60 | Một lượt |
| Cài đặt | Mở từ Xác thực quản trị | 1/1 | 10 | 0,233 | 42,9 | 16,65 | 49,90 | 49,90 | 60 | Ít hơn 20 khoảng |
| Cài đặt | Mở tùy chọn Wi-Fi | 0/1 | — | — | — | — | — | — | 60 | Thiếu lịch sử khung |
| Cài đặt | Mở bước xác thực cấu hình lại Hub | 1/1 | 4 | 0,250 | 16,0 | 49,95 | 83,22 | 83,22 | 60 | Ít hơn 20 khoảng |
| Cài đặt | Đóng xác thực quản trị | 0/1 | — | — | — | — | — | — | 60 | Thiếu lịch sử khung |
| Cài đặt | Đóng thông báo hủy | 1/1 | 9 | 0,216 | 41,6 | 16,64 | 49,94 | 49,94 | 60 | Ít hơn 20 khoảng |
| Cài đặt | Mở từ Nhật ký phiên bản | 1/1 | 9 | 0,216 | 41,6 | 16,66 | 49,95 | 49,95 | 60 | Ít hơn 20 khoảng |
| Cài đặt | Mở bảng phản hồi | 0/1 | — | — | — | — | — | — | 60 | Thiếu lịch sử khung |
| Cài đặt | Đóng bảng phản hồi | 1/1 | 6 | 0,166 | 36,0 | 16,72 | 49,93 | 49,93 | 60 | Ít hơn 20 khoảng |
| Cài đặt | Trở về sau khi thêm relay | 1/1 | 3 | 0,200 | 15,0 | 66,57 | 66,59 | 66,59 | 60 | Ít hơn 20 khoảng |
| Cài đặt | Quay lại sau khi xóa relay thử nghiệm | 1/1 | 3 | 0,183 | 16,4 | 66,55 | 66,58 | 66,58 | 60 | Ít hơn 20 khoảng |
| Cài đặt | Chọn cấu hình lại Hub | 1/1 | 9 | 0,233 | 38,6 | 16,69 | 49,93 | 49,93 | 60 | Ít hơn 20 khoảng |
| Cài đặt | Mở xác thực cấu hình lại Hub | 1/1 | 8 | 0,266 | 30,0 | 33,28 | 49,95 | 49,95 | 60 | Ít hơn 20 khoảng |
| Cài đặt | Mở từ Cấu hình lại Hub | 1/1 | 9 | 0,233 | 38,6 | 16,65 | 66,58 | 66,58 | 60 | Ít hơn 20 khoảng |
| Cài đặt | Trở về Cài đặt | 1/1 | 3 | 0,150 | 20,0 | 49,97 | 66,54 | 66,54 | 60 | Ít hơn 20 khoảng |
| Lịch sử thông báo | Mở màn hình | 0/1 | — | — | — | — | — | — | 60 | Thiếu lịch sử khung |
| Lịch sử thông báo | Cuộn | 1/1 | 32 | 0,583 | 54,9 | 16,65 | 33,30 | 33,34 | 60 | Một lượt |
| Lịch sử thông báo | Chọn bộ lọc | 1/1 | 12 | 0,233 | 51,5 | 16,65 | 33,31 | 33,31 | 60 | Ít hơn 20 khoảng |
| Hồ sơ | Mở từ Trang chủ | 1/1 | 2 | 0,233 | 8,6 | 83,23 | 149,80 | 149,80 | 60 | Ít hơn 20 khoảng |
| Hồ sơ | Mở từ Cập nhật liên hệ | 0/1 | — | — | — | — | — | — | 60 | Thiếu lịch sử khung |
| Hồ sơ | Cuộn | 0/1 | — | — | — | — | — | — | 60 | Thiếu lịch sử khung |
| Hồ sơ | Mở từ Đổi mật khẩu | 1/1 | 2 | 0,183 | 10,9 | 49,95 | 133,13 | 133,13 | 60 | Ít hơn 20 khoảng |
| Hồ sơ | Mở từ Thiết bị đăng nhập | 1/1 | 5 | 0,316 | 15,8 | 49,93 | 149,80 | 149,80 | 60 | Ít hơn 20 khoảng |
| Cập nhật liên hệ | Mở màn hình | 1/1 | 7 | 0,200 | 35,1 | 16,64 | 49,96 | 49,96 | 60 | Ít hơn 20 khoảng |
| Đổi mật khẩu | Mở màn hình | 1/1 | 7 | 0,216 | 32,4 | 33,23 | 33,31 | 33,31 | 60 | Ít hơn 20 khoảng |
| Đổi mật khẩu | Cuộn | 0/1 | — | — | — | — | — | — | 60 | Dưới 3 khung |
| Thiết bị đăng nhập | Mở màn hình | 1/1 | 8 | 0,250 | 32,0 | 16,64 | 66,58 | 66,58 | 60 | Ít hơn 20 khoảng |
| Thành viên | Mở màn hình | 1/1 | 9 | 0,266 | 33,8 | 33,24 | 66,62 | 66,62 | 60 | Ít hơn 20 khoảng |
| Cài đặt Wi-Fi Hub | Mở màn hình | 0/1 | — | — | — | — | — | — | 60 | Dưới 3 khung |
| Cài đặt Wi-Fi Hub | Cuộn | 0/1 | — | — | — | — | — | — | 60 | Thiếu lịch sử khung |
| Cài đặt Wi-Fi Hub | Kiểm tra kết nối | 0/1 | — | — | — | — | — | — | 60 | Thiếu lịch sử khung |
| Cài đặt Wi-Fi Hub | Xác nhận thông báo | 1/1 | 5 | 0,250 | 20,0 | 49,94 | 49,97 | 49,97 | 60 | Ít hơn 20 khoảng |
| Cấu hình lại Hub | Mở màn hình | 0/1 | — | — | — | — | — | — | 60 | Thiếu lịch sử khung |
| Cấu hình lại Hub | Cuộn | 1/1 | 35 | 0,633 | 55,3 | 16,65 | 33,29 | 33,31 | 60 | Một lượt |
| Cấu hình lại Hub | Mở từ Cài đặt Wi-Fi Hub | 0/1 | — | — | — | — | — | — | 60 | Thiếu lịch sử khung |
| Xác thực quản trị | Mở màn hình | 1/2 | 7 | 0,283 | 24,7 | 33,32 | 83,22 | 83,22 | 60 | Ít hơn 20 khoảng |
| Xác thực quản trị | Mở lại màn hình | 1/1 | 4 | 0,233 | 17,2 | 50,00 | 83,22 | 83,22 | 60 | Ít hơn 20 khoảng |
| Xác thực quản trị | Mở xác thực để kiểm tra kết quả xóa | 1/1 | 9 | 0,283 | 31,8 | 33,29 | 66,60 | 66,60 | 60 | Ít hơn 20 khoảng |
| Quản lý relay | Mở màn hình | 0/1 | — | — | — | — | — | — | 60 | Thiếu lịch sử khung |
| Quản lý relay | Cuộn | 0/1 | — | — | — | — | — | — | 60 | Thiếu lịch sử khung |
| Quản lý relay | Mở biểu mẫu thêm relay | 1/1 | 2 | 0,117 | 17,2 | 49,94 | 66,61 | 66,61 | 60 | Ít hơn 20 khoảng |
| Quản lý relay | Thêm relay thử nghiệm | 1/1 | 4 | 0,649 | 6,2 | 49,93 | 482,73 | 482,73 | 60 | Ít hơn 20 khoảng |
| Quản lý relay | Lưu relay vừa thêm | 1/1 | 3 | 0,150 | 20,0 | 49,95 | 49,99 | 49,99 | 60 | Ít hơn 20 khoảng |
| Quản lý relay | Mở lại danh sách đã lưu | 1/1 | 2 | 0,616 | 3,2 | 116,54 | 499,36 | 499,36 | 60 | Ít hơn 20 khoảng |
| Quản lý relay | Cuộn đến relay thử nghiệm | 1/1 | 13 | 0,533 | 24,4 | 33,30 | 50,00 | 50,00 | 60 | Ít hơn 20 khoảng |
| Quản lý relay | Mở xác nhận xóa relay thử nghiệm | 1/1 | 3 | 0,166 | 18,0 | 49,93 | 66,60 | 66,60 | 60 | Ít hơn 20 khoảng |
| Quản lý relay | Xóa relay thử nghiệm | 1/1 | 4 | 0,233 | 17,2 | 49,95 | 66,67 | 66,67 | 60 | Ít hơn 20 khoảng |
| Quản lý relay | Lưu sau khi xóa | 1/1 | 4 | 0,183 | 21,8 | 49,91 | 49,97 | 49,97 | 60 | Ít hơn 20 khoảng |
| Quản lý relay | Mở danh sách kiểm tra kết quả xóa | 0/1 | — | — | — | — | — | — | 60 | Thiếu lịch sử khung |
| Quản lý relay | Kiểm tra danh sách sau khi xóa | 1/1 | 14 | 0,549 | 25,5 | 33,29 | 50,12 | 50,12 | 60 | Ít hơn 20 khoảng |
| Nhật ký phiên bản | Mở màn hình | 0/1 | — | — | — | — | — | — | 60 | Thiếu lịch sử khung |
| Nhật ký phiên bản | Cuộn | 2/3 | 37 | 1,182 | 31,3 | 33,29 | 49,97 | 49,99 | 60 | — |

## Phạm vi các luồng đã mở

| Màn hình | Trạng thái khi thao tác |
| --- | --- |
| Tiện ích | Tab hiển thị “Hệ thống đang ngoại tuyến”. Nội dung ngữ cảnh và tự động hóa bị khóa trong phiên đo. |
| Thành viên | Sau hơn 25 giây màn hình vẫn chỉ hiển thị tiêu đề và chỉ báo tải. Chưa đo được danh sách thành viên đã tải hoặc thao tác gửi lời mời. |
| Cấu hình lại Hub | Đã mở biểu mẫu và cuộn nội dung. Chưa xác nhận việc áp dụng cấu hình trên phần cứng. |
| Cài đặt Wi-Fi Hub | Đã mở bước 1 và kiểm tra kết nối. Ứng dụng báo “Chưa kết nối với Hub”, nên các bước 2 đến 4 chưa có số đo. |
| Đặt lại mật khẩu | Đã mở sau khi xác minh OTP. Nội dung ngắn hơn chiều cao màn hình, nên hai lần vuốt dọc không cung cấp đủ khung hình để tính FPS cuộn. |
| Quản lý relay | Sau xác thực quản trị, danh sách ban đầu có 5 relay. Đã thêm relay thử nghiệm, lưu cục bộ khi ngoại tuyến và mở lại để xác nhận relay xuất hiện. Sau khi xóa và lưu, lần mở thứ ba xác nhận mục thử đã biến mất và còn đúng 5 relay ban đầu. Hub đang ngoại tuyến trong suốt phép thử. |

## Điều kiện vào các màn hình chưa quan sát

| Màn hình | Điều kiện theo luồng ứng dụng |
| --- | --- |
| Giới thiệu | Luồng giới thiệu dành cho lần mở đầu tiên. Phiên thử dùng ứng dụng đã thiết lập trên điện thoại. |
| Xác nhận Google | Cần đăng nhập Google bằng tài khoản chưa đăng ký với ZenHome. |

## So sánh khi chuyển giữa Trang chủ và Cài đặt

Mỗi cấu hình chạy tám lần chạm xen kẽ. Hai lần đầu được trình bày riêng vì việc khởi tạo có thể ảnh hưởng kết quả. Dữ liệu dùng hai ảnh chụp lịch sử SurfaceFlinger trước và sau lần chạm, có chờ khoảng 560 ms sau lệnh chạm. Khoảng chờ của ADB và cập nhật tự động trong ứng dụng có thể xuất hiện trong dãy khung. Riêng nhóm này không dùng cửa sổ giới hạn của phép đo theo từng thao tác.

| Cấu hình | Giai đoạn | Lượt | Khoảng khung | Thời gian (s) | FPS TB | P50 (ms) | P95 (ms) | Max (ms) | Hz |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| APK đã phát hành · tần số tự động | Hai lượt đầu | 2 | 63 | 1,215 | 51,8 | 16,65 | 33,29 | 49,98 | 60 |
| APK đã phát hành · tần số tự động | Các lượt lặp | 6 | 187 | 3,545 | 52,7 | 16,65 | 33,31 | 49,96 | 60 |
| APK cập nhật · tần số tự động | Hai lượt đầu | 2 | 65 | 1,232 | 52,8 | 16,64 | 33,29 | 83,22 | 60 |
| APK cập nhật · tần số tự động | Các lượt lặp | 6 | 209 | 3,645 | 57,3 | 16,65 | 16,87 | 33,33 | 60 |
| APK cập nhật · đặt 120 Hz và bật ZenHome trong HyperOS | Hai lượt đầu | 2 | 103 | 6,059 | 17,0 | 16,65 | 249,68 | 1.048,66 | 60 |
| APK cập nhật · đặt 120 Hz và bật ZenHome trong HyperOS | Các lượt lặp | 6 | 215 | 4,611 | 46,6 | 16,65 | 33,28 | 848,92 | 60 |

<details><summary>Từng lượt chạm chuyển tab</summary>

| Cấu hình | Lượt | Tab đến | Khoảng khung | Thời gian (s) | FPS TB | P50 (ms) | P95 (ms) | Max (ms) | Hz |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| APK đã phát hành · tần số tự động | 1 | Cài đặt | 32 | 0,616 | 52,0 | 16,65 | 33,34 | 49,96 | 60 |
| APK đã phát hành · tần số tự động | 2 | Trang chủ | 31 | 0,599 | 51,7 | 16,65 | 33,29 | 49,98 | 60 |
| APK đã phát hành · tần số tự động | 3 | Cài đặt | 31 | 0,583 | 53,2 | 16,65 | 33,31 | 33,36 | 60 |
| APK đã phát hành · tần số tự động | 4 | Trang chủ | 31 | 0,583 | 53,2 | 16,64 | 33,36 | 49,94 | 60 |
| APK đã phát hành · tần số tự động | 5 | Cài đặt | 32 | 0,616 | 52,0 | 16,65 | 33,33 | 49,96 | 60 |
| APK đã phát hành · tần số tự động | 6 | Trang chủ | 31 | 0,599 | 51,7 | 16,65 | 33,38 | 49,96 | 60 |
| APK đã phát hành · tần số tự động | 7 | Cài đặt | 31 | 0,583 | 53,2 | 16,65 | 33,29 | 33,31 | 60 |
| APK đã phát hành · tần số tự động | 8 | Trang chủ | 31 | 0,583 | 53,2 | 16,65 | 33,30 | 33,35 | 60 |
| APK cập nhật · tần số tự động | 1 | Cài đặt | 30 | 0,616 | 48,7 | 16,65 | 33,29 | 83,22 | 60 |
| APK cập nhật · tần số tự động | 2 | Trang chủ | 35 | 0,616 | 56,8 | 16,64 | 33,30 | 33,36 | 60 |
| APK cập nhật · tần số tự động | 3 | Cài đặt | 35 | 0,599 | 58,4 | 16,65 | 16,78 | 33,30 | 60 |
| APK cập nhật · tần số tự động | 4 | Trang chủ | 34 | 0,599 | 56,7 | 16,65 | 33,30 | 33,33 | 60 |
| APK cập nhật · tần số tự động | 5 | Cài đặt | 34 | 0,599 | 56,7 | 16,65 | 33,28 | 33,31 | 60 |
| APK cập nhật · tần số tự động | 6 | Trang chủ | 35 | 0,616 | 56,8 | 16,65 | 33,28 | 33,29 | 60 |
| APK cập nhật · tần số tự động | 7 | Cài đặt | 35 | 0,616 | 56,8 | 16,65 | 33,29 | 33,30 | 60 |
| APK cập nhật · tần số tự động | 8 | Trang chủ | 36 | 0,616 | 58,5 | 16,65 | 16,69 | 33,29 | 60 |
| APK cập nhật · đặt 120 Hz và bật ZenHome trong HyperOS | 1 | Cài đặt | 32 | 3,246 | 9,9 | 16,65 | 815,63 | 1.048,66 | 60 |
| APK cập nhật · đặt 120 Hz và bật ZenHome trong HyperOS | 2 | Trang chủ | 71 | 2,813 | 25,2 | 16,65 | 33,31 | 865,58 | 60 |
| APK cập nhật · đặt 120 Hz và bật ZenHome trong HyperOS | 3 | Cài đặt | 42 | 1,565 | 26,8 | 16,65 | 33,30 | 848,92 | 60 |
| APK cập nhật · đặt 120 Hz và bật ZenHome trong HyperOS | 4 | Trang chủ | 34 | 0,599 | 56,7 | 16,65 | 33,27 | 33,31 | 60 |
| APK cập nhật · đặt 120 Hz và bật ZenHome trong HyperOS | 5 | Cài đặt | 34 | 0,599 | 56,7 | 16,65 | 33,29 | 33,30 | 60 |
| APK cập nhật · đặt 120 Hz và bật ZenHome trong HyperOS | 6 | Trang chủ | 35 | 0,616 | 56,8 | 16,65 | 33,29 | 33,29 | 60 |
| APK cập nhật · đặt 120 Hz và bật ZenHome trong HyperOS | 7 | Cài đặt | 35 | 0,616 | 56,8 | 16,65 | 33,28 | 33,32 | 60 |
| APK cập nhật · đặt 120 Hz và bật ZenHome trong HyperOS | 8 | Trang chủ | 35 | 0,616 | 56,8 | 16,65 | 33,20 | 33,29 | 60 |

</details>

## Chi tiết từng lần thao tác

Cột thời gian trong bảng dưới là khoảng giữa khung đầu và khung cuối. Cột quan sát là thời điểm nhận lần đọc cuối, tính từ tín hiệu bắt đầu. Khi chỉ có một hoặc hai khung mới, báo cáo giữ số khung và để trống FPS.

| Màn hình | Thao tác | Lượt | Trạng thái | Khung | Khoảng khung | Thời gian (s) | FPS TB | P50 (ms) | P95 (ms) | Max (ms) | Quan sát/cửa sổ (ms) | Hz |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| Tiện ích | Mở từ Trang chủ | 1 | Hợp lệ | 3 | 2 | 0,083 | 24,1 | 8,31 | 74,83 | 74,83 | 530 / 650 | 60 |
| Cài đặt | Mở từ Tiện ích | 1 | Dưới 3 khung | 1 | — | — | — | — | — | — | 496 / 650 | 60 |
| Trang chủ | Mở từ Cài đặt | 1 | Hợp lệ | 33 | 32 | 0,599 | 53,4 | 16,64 | 33,34 | 49,94 | 551 / 650 | 60 |
| Tiện ích | Vuốt từ Trang chủ | 1 | Thiếu lịch sử khung | 29 | — | — | — | — | — | — | 811 / 960 | 60 |
| Cài đặt | Vuốt từ Tiện ích | 1 | Hợp lệ | 32 | 31 | 0,583 | 53,2 | 16,65 | 33,29 | 33,30 | 858 / 960 | 60 |
| Trang chủ | Chạm tab để quay về | 1 | Hợp lệ | 17 | 16 | 0,283 | 56,5 | 16,64 | 33,29 | 33,29 | 527 / 650 | 60 |
| Trang chủ | Cuộn xuống | 1 | Thiếu lịch sử khung | 37 | — | — | — | — | — | — | 841 / 960 | 60 |
| Trang chủ | Cuộn lên | 1 | Hợp lệ | 35 | 34 | 0,599 | 56,7 | 16,65 | 33,20 | 33,26 | 840 / 960 | 60 |
| Trang chủ | Mở bộ chọn nhà | 1 | Thiếu lịch sử khung | 7 | — | — | — | — | — | — | 555 / 650 | 60 |
| Trang chủ | Đóng bộ chọn nhà | 1 | Thiếu lịch sử khung | 9 | — | — | — | — | — | — | 537 / 650 | 60 |
| Trang chủ | Mở thông tin kết nối | 1 | Thiếu lịch sử khung | 13 | — | — | — | — | — | — | 521 / 650 | 60 |
| Trang chủ | Đóng thông tin kết nối | 1 | Hợp lệ | 6 | 5 | 0,150 | 33,4 | 33,26 | 49,94 | 49,94 | 566 / 650 | 60 |
| Lịch sử thông báo | Mở màn hình | 1 | Thiếu lịch sử khung | 6 | — | — | — | — | — | — | 523 / 650 | 60 |
| Lịch sử thông báo | Cuộn | 1 | Hợp lệ | 33 | 32 | 0,583 | 54,9 | 16,65 | 33,30 | 33,34 | 856 / 960 | 60 |
| Lịch sử thông báo | Chọn bộ lọc | 1 | Hợp lệ | 13 | 12 | 0,233 | 51,5 | 16,65 | 33,31 | 33,31 | 545 / 650 | 60 |
| Trang chủ | Mở từ Lịch sử thông báo | 1 | Hợp lệ | 12 | 11 | 0,250 | 44,1 | 16,65 | 49,93 | 49,93 | 531 / 650 | 60 |
| Hồ sơ | Mở từ Trang chủ | 1 | Hợp lệ | 3 | 2 | 0,233 | 8,6 | 83,23 | 149,80 | 149,80 | 573 / 650 | 60 |
| Cập nhật liên hệ | Mở màn hình | 1 | Hợp lệ | 8 | 7 | 0,200 | 35,1 | 16,64 | 49,96 | 49,96 | 555 / 650 | 60 |
| Hồ sơ | Mở từ Cập nhật liên hệ | 1 | Thiếu lịch sử khung | 4 | — | — | — | — | — | — | 518 / 650 | 60 |
| Hồ sơ | Cuộn | 1 | Thiếu lịch sử khung | 20 | — | — | — | — | — | — | 907 / 960 | 60 |
| Đổi mật khẩu | Mở màn hình | 1 | Hợp lệ | 8 | 7 | 0,216 | 32,4 | 33,23 | 33,31 | 33,31 | 524 / 650 | 60 |
| Đổi mật khẩu | Cuộn | 1 | Dưới 3 khung | 0 | — | — | — | — | — | — | 852 / 960 | 60 |
| Hồ sơ | Mở từ Đổi mật khẩu | 1 | Hợp lệ | 3 | 2 | 0,183 | 10,9 | 49,95 | 133,13 | 133,13 | 545 / 650 | 60 |
| Thiết bị đăng nhập | Mở màn hình | 1 | Hợp lệ | 9 | 8 | 0,250 | 32,0 | 16,64 | 66,58 | 66,58 | 559 / 650 | 60 |
| Hồ sơ | Mở từ Thiết bị đăng nhập | 1 | Hợp lệ | 6 | 5 | 0,316 | 15,8 | 49,93 | 149,80 | 149,80 | 597 / 650 | 60 |
| Trang chủ | Mở từ Hồ sơ | 1 | Hợp lệ | 8 | 7 | 0,166 | 42,1 | 16,65 | 49,94 | 49,94 | 494 / 650 | 60 |
| Tiện ích | Mở lại tab đã tải | 1 | Thiếu lịch sử khung | 15 | — | — | — | — | — | — | 514 / 650 | 60 |
| Cài đặt | Mở lại tab đã tải | 1 | Hợp lệ | 19 | 18 | 0,383 | 47,0 | 16,65 | 66,72 | 66,72 | 649 / 650 | 60 |
| Thành viên | Mở màn hình | 1 | Hợp lệ | 10 | 9 | 0,266 | 33,8 | 33,24 | 66,62 | 66,62 | 554 / 650 | 60 |
| Cài đặt | Mở từ Thành viên | 1 | Hợp lệ | 36 | 35 | 0,616 | 56,8 | 16,65 | 33,27 | 33,29 | 636 / 650 | 60 |
| Cài đặt | Cuộn đến mục hệ thống | 1 | Hợp lệ | 37 | 36 | 0,616 | 58,5 | 16,64 | 16,69 | 33,23 | 861 / 960 | 60 |
| Xác thực quản trị | Mở màn hình | 1 | Hợp lệ | 8 | 7 | 0,283 | 24,7 | 33,32 | 83,22 | 83,22 | 559 / 650 | 60 |
| Cài đặt | Mở từ Xác thực quản trị | 1 | Hợp lệ | 11 | 10 | 0,233 | 42,9 | 16,65 | 49,90 | 49,90 | 520 / 650 | 60 |
| Cài đặt | Mở tùy chọn Wi-Fi | 1 | Thiếu lịch sử khung | 9 | — | — | — | — | — | — | 519 / 650 | 60 |
| Cài đặt | Mở bước xác thực cấu hình lại Hub | 1 | Hợp lệ | 5 | 4 | 0,250 | 16,0 | 49,95 | 83,22 | 83,22 | 533 / 650 | 60 |
| Cài đặt | Đóng xác thực quản trị | 1 | Thiếu lịch sử khung | 11 | — | — | — | — | — | — | 548 / 650 | 60 |
| Cài đặt | Đóng thông báo hủy | 1 | Hợp lệ | 10 | 9 | 0,216 | 41,6 | 16,64 | 49,94 | 49,94 | 575 / 650 | 60 |
| Nhật ký phiên bản | Mở màn hình | 1 | Thiếu lịch sử khung | 15 | — | — | — | — | — | — | 623 / 650 | 60 |
| Nhật ký phiên bản | Cuộn | 1 | Thiếu lịch sử khung | 21 | — | — | — | — | — | — | 887 / 960 | 60 |
| Cài đặt | Mở từ Nhật ký phiên bản | 1 | Hợp lệ | 10 | 9 | 0,216 | 41,6 | 16,66 | 49,95 | 49,95 | 551 / 650 | 60 |
| Cài đặt | Mở bảng phản hồi | 1 | Thiếu lịch sử khung | 12 | — | — | — | — | — | — | 551 / 650 | 60 |
| Cài đặt | Đóng bảng phản hồi | 1 | Hợp lệ | 7 | 6 | 0,166 | 36,0 | 16,72 | 49,93 | 49,93 | 592 / 650 | 60 |
| Xác thực quản trị | Mở màn hình | 2 | Thiếu lịch sử khung | 11 | — | — | — | — | — | — | 542 / 650 | 60 |
| Quản lý relay | Mở màn hình | 1 | Thiếu lịch sử khung | 3 | — | — | — | — | — | — | 542 / 650 | 60 |
| Quản lý relay | Cuộn | 1 | Thiếu lịch sử khung | 16 | — | — | — | — | — | — | 881 / 960 | 60 |
| Quản lý relay | Mở biểu mẫu thêm relay | 1 | Hợp lệ | 3 | 2 | 0,117 | 17,2 | 49,94 | 66,61 | 66,61 | 590 / 650 | 60 |
| Quản lý relay | Thêm relay thử nghiệm | 1 | Hợp lệ | 5 | 4 | 0,649 | 6,2 | 49,93 | 482,73 | 482,73 | 564 / 650 | 60 |
| Quản lý relay | Lưu relay vừa thêm | 1 | Hợp lệ | 4 | 3 | 0,150 | 20,0 | 49,95 | 49,99 | 49,99 | 496 / 650 | 60 |
| Cài đặt | Trở về sau khi thêm relay | 1 | Hợp lệ | 4 | 3 | 0,200 | 15,0 | 66,57 | 66,59 | 66,59 | 542 / 650 | 60 |
| Xác thực quản trị | Mở lại màn hình | 1 | Hợp lệ | 5 | 4 | 0,233 | 17,2 | 50,00 | 83,22 | 83,22 | 493 / 650 | 60 |
| Quản lý relay | Mở lại danh sách đã lưu | 1 | Hợp lệ | 3 | 2 | 0,616 | 3,2 | 116,54 | 499,36 | 499,36 | 533 / 650 | 60 |
| Quản lý relay | Cuộn đến relay thử nghiệm | 1 | Hợp lệ | 14 | 13 | 0,533 | 24,4 | 33,30 | 50,00 | 50,00 | 879 / 960 | 60 |
| Quản lý relay | Mở xác nhận xóa relay thử nghiệm | 1 | Hợp lệ | 4 | 3 | 0,166 | 18,0 | 49,93 | 66,60 | 66,60 | 533 / 650 | 60 |
| Quản lý relay | Xóa relay thử nghiệm | 1 | Hợp lệ | 5 | 4 | 0,233 | 17,2 | 49,95 | 66,67 | 66,67 | 581 / 650 | 60 |
| Quản lý relay | Lưu sau khi xóa | 1 | Hợp lệ | 5 | 4 | 0,183 | 21,8 | 49,91 | 49,97 | 49,97 | 578 / 650 | 60 |
| Cài đặt | Quay lại sau khi xóa relay thử nghiệm | 1 | Hợp lệ | 4 | 3 | 0,183 | 16,4 | 66,55 | 66,58 | 66,58 | 543 / 650 | 60 |
| Cài đặt | Chọn cấu hình lại Hub | 1 | Hợp lệ | 10 | 9 | 0,233 | 38,6 | 16,69 | 49,93 | 49,93 | 483 / 650 | 60 |
| Cài đặt | Mở xác thực cấu hình lại Hub | 1 | Hợp lệ | 9 | 8 | 0,266 | 30,0 | 33,28 | 49,95 | 49,95 | 587 / 650 | 60 |
| Cấu hình lại Hub | Mở màn hình | 1 | Thiếu lịch sử khung | 6 | — | — | — | — | — | — | 541 / 650 | 60 |
| Cấu hình lại Hub | Cuộn | 1 | Hợp lệ | 36 | 35 | 0,633 | 55,3 | 16,65 | 33,29 | 33,31 | 937 / 960 | 60 |
| Cài đặt Wi-Fi Hub | Mở màn hình | 1 | Dưới 3 khung | 1 | — | — | — | — | — | — | 516 / 650 | 60 |
| Cài đặt Wi-Fi Hub | Cuộn | 1 | Thiếu lịch sử khung | 18 | — | — | — | — | — | — | 880 / 960 | 60 |
| Cài đặt Wi-Fi Hub | Kiểm tra kết nối | 1 | Thiếu lịch sử khung | 7 | — | — | — | — | — | — | 559 / 650 | 60 |
| Cài đặt Wi-Fi Hub | Xác nhận thông báo | 1 | Hợp lệ | 6 | 5 | 0,250 | 20,0 | 49,94 | 49,97 | 49,97 | 597 / 650 | 60 |
| Cấu hình lại Hub | Mở từ Cài đặt Wi-Fi Hub | 1 | Thiếu lịch sử khung | 6 | — | — | — | — | — | — | 573 / 650 | 60 |
| Cài đặt | Mở từ Cấu hình lại Hub | 1 | Hợp lệ | 10 | 9 | 0,233 | 38,6 | 16,65 | 66,58 | 66,58 | 619 / 650 | 60 |
| Xác thực quản trị | Mở xác thực để kiểm tra kết quả xóa | 1 | Hợp lệ | 10 | 9 | 0,283 | 31,8 | 33,29 | 66,60 | 66,60 | 562 / 650 | 60 |
| Quản lý relay | Mở danh sách kiểm tra kết quả xóa | 1 | Thiếu lịch sử khung | 5 | — | — | — | — | — | — | 498 / 650 | 60 |
| Quản lý relay | Kiểm tra danh sách sau khi xóa | 1 | Hợp lệ | 15 | 14 | 0,549 | 25,5 | 33,29 | 50,12 | 50,12 | 835 / 960 | 60 |
| Cài đặt | Trở về Cài đặt | 1 | Hợp lệ | 4 | 3 | 0,150 | 20,0 | 49,97 | 66,54 | 66,54 | 509 / 650 | 60 |
| Đăng nhập | Mở sau khi đăng xuất | 1 | Thiếu lịch sử khung | 13 | — | — | — | — | — | — | 761 / 850 | 60 |
| Đăng nhập | Chạm ô nhập để mở bàn phím | 1 | Thiếu lịch sử khung | 27 | — | — | — | — | — | — | 758 / 850 | 60 |
| Đăng nhập | Thu bàn phím | 1 | Hợp lệ | 26 | 25 | 0,516 | 48,4 | 16,65 | 33,30 | 49,95 | 818 / 850 | 60 |
| Đăng nhập | Cuộn xuống | 1 | Hợp lệ | 29 | 28 | 0,516 | 54,3 | 16,65 | 33,32 | 33,36 | 739 / 850 | 60 |
| Đăng nhập | Cuộn lên | 1 | Hợp lệ | 27 | 26 | 0,466 | 55,8 | 16,65 | 33,29 | 33,30 | 752 / 850 | 60 |
| Đăng ký | Mở từ Đăng nhập | 1 | Thiếu lịch sử khung | 14 | — | — | — | — | — | — | 783 / 850 | 60 |
| Đăng ký | Chọn đăng ký bằng điện thoại | 1 | Hợp lệ | 15 | 14 | 0,449 | 31,2 | 33,28 | 33,36 | 33,36 | 767 / 850 | 60 |
| Đăng ký | Chạm ô nhập để mở bàn phím | 1 | Thiếu lịch sử khung | 16 | — | — | — | — | — | — | 817 / 850 | 60 |
| Đăng ký | Thu bàn phím | 1 | Hợp lệ | 16 | 15 | 0,832 | 18,0 | 33,29 | 299,65 | 299,65 | 839 / 850 | 60 |
| Đăng ký | Chọn đăng ký bằng email | 1 | Thiếu lịch sử khung | 16 | — | — | — | — | — | — | 844 / 850 | 60 |
| Đăng ký | Cuộn xuống | 1 | Hợp lệ | 15 | 14 | 0,416 | 33,6 | 33,29 | 33,37 | 33,37 | 742 / 850 | 60 |
| Đăng ký | Cuộn lên | 1 | Thiếu lịch sử khung | 15 | — | — | — | — | — | — | 723 / 850 | 60 |
| Đăng nhập | Mở từ Đăng ký | 1 | Hợp lệ | 20 | 19 | 0,449 | 42,3 | 16,65 | 83,23 | 83,23 | 774 / 850 | 60 |
| Quên mật khẩu | Mở từ Đăng nhập | 1 | Thiếu lịch sử khung | 22 | — | — | — | — | — | — | 676 / 850 | 60 |
| Quên mật khẩu | Chạm ô nhập để mở bàn phím | 1 | Hợp lệ | 25 | 24 | 0,449 | 53,4 | 16,65 | 33,29 | 33,32 | 764 / 850 | 60 |
| Quên mật khẩu | Thu bàn phím | 1 | Hợp lệ | 27 | 26 | 0,483 | 53,9 | 16,65 | 33,27 | 33,28 | 843 / 850 | 60 |
| Đăng nhập | Mở từ Quên mật khẩu | 1 | Hợp lệ | 24 | 23 | 0,549 | 41,9 | 16,65 | 49,93 | 49,95 | 812 / 850 | 60 |
| Khởi động | Khởi động ứng dụng từ trạng thái đã dừng | 1 | Hợp lệ | 39 | 38 | 0,749 | 50,7 | 16,64 | 33,28 | 116,53 | 749 / 750 | 60 |
| Xác minh OTP | Mở từ Quên mật khẩu | 1 | Thiếu lịch sử khung | 32 | — | — | — | — | — | — | 815 / 950 | 60 |
| Xác minh OTP | Chạm ô nhập để mở bàn phím | 1 | Hợp lệ | 28 | 27 | 0,466 | 57,9 | 16,65 | 16,69 | 33,29 | 771 / 950 | 60 |
| Đặt lại mật khẩu | Mở từ Xác minh OTP | 1 | Hợp lệ | 41 | 40 | 0,732 | 54,6 | 16,65 | 33,29 | 49,93 | 748 / 950 | 60 |
| Đặt lại mật khẩu | Cuộn xuống | 1 | Dưới 3 khung | 0 | — | — | — | — | — | — | 741 / 950 | 60 |
| Đặt lại mật khẩu | Cuộn lên | 1 | Dưới 3 khung | 0 | — | — | — | — | — | — | 772 / 950 | 60 |
| Trang chủ | Mở từ Đăng nhập | 1 | Hợp lệ | 26 | 25 | 0,566 | 44,2 | 16,64 | 49,95 | 66,58 | 782 / 950 | 60 |
| Tiện ích | Vuốt từ Trang chủ | 2 | Hợp lệ | 28 | 27 | 0,483 | 55,9 | 16,65 | 33,29 | 33,30 | 754 / 950 | 60 |
| Cài đặt | Vuốt từ Tiện ích | 2 | Hợp lệ | 23 | 22 | 0,466 | 47,2 | 16,65 | 33,85 | 66,58 | 783 / 950 | 60 |
| Trang chủ | Mở từ Cài đặt | 2 | Hợp lệ | 31 | 30 | 0,533 | 56,3 | 16,64 | 33,30 | 33,38 | 776 / 950 | 60 |
| Tiện ích | Vuốt từ Trang chủ | 3 | Thiếu lịch sử khung | 31 | — | — | — | — | — | — | 787 / 950 | 60 |
| Cài đặt | Vuốt từ Tiện ích | 3 | Hợp lệ | 26 | 25 | 0,483 | 51,8 | 16,65 | 33,30 | 49,95 | 772 / 950 | 60 |
| Trang chủ | Mở từ Cài đặt | 3 | Thiếu lịch sử khung | 32 | — | — | — | — | — | — | 794 / 950 | 60 |
| Nhật ký phiên bản | Cuộn | 2 | Hợp lệ | 19 | 18 | 0,599 | 30,0 | 33,28 | 49,99 | 49,99 | 922 / 950 | 60 |
| Nhật ký phiên bản | Cuộn | 3 | Hợp lệ | 20 | 19 | 0,583 | 32,6 | 33,29 | 49,97 | 49,97 | 921 / 950 | 60 |

## Cách đọc

Trình thu lấy thời điểm khung của SurfaceView ZenHome thực sự xuất hiện trên màn hình. Số liệu đo từ khung mới đầu tiên đến khung mới cuối cùng. Khoảng chờ từ thao tác chạm đến khung đầu nằm ngoài phép tính. Màn hình tĩnh có thể ngừng gửi khung mới, khi đó nhiều khoảng trống là hành vi bình thường. Với ít hơn 20 khoảng, P95 thường chính là khoảng dài nhất.

Mỗi thao tác chỉ kéo dài tối đa một giây ở phương pháp thu theo màn hình. Tần số 120 Hz trong cài đặt cho biết chế độ đã chọn. FPS trong bảng phản ánh nhịp nội dung thực sự xuất hiện trên thiết bị ở đúng đoạn được lấy mẫu. Độ bền hiệu năng khi chạy lâu hoặc khi máy nóng cần một phép đo dài hơn.

Dữ liệu kèm theo giữ khoảng cách giữa các khung, trạng thái và các đại lượng phục vụ tính toán. Có thể tái tạo báo cáo từ dữ liệu đã lưu bằng `node zenhome_app/tool/report_android_performance.cjs --render`. [Dữ liệu đo](zenhome-hieu-nang-android.json) · [Danh mục màn hình](zenhome-giao-dien.html)
