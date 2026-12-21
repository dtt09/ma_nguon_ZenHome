# Kiểm tra ZenHome trên ESP32 và Redmi ngày 26/11/2026

## Nhật ký USB của Hub

Đọc trực tiếp UART qua CH340 tại COM5, 115200 baud. Các giờ bên dưới là giờ địa phương UTC+7 ghi trên máy đọc log.

| Giờ | ESP32 ghi nhận |
| --- | --- |
| 18:20:40 → 18:20:48 | Mất MQTT khi Hub vẫn còn nguồn. Kết nối lại qua TLS, đồng bộ trạng thái. |
| 18:21:25 → 18:21:31 | Mất MQTT lần nữa và kết nối lại sau 6 giây. |
| 18:23:30 → 18:23:36 | Nhận cấu hình 7 relay từ app, ghi cấu hình rồi khởi động lại. Khi khởi động, Hub tìm được PCF8574 ở `0x27`, đọc `0xFF`, cảnh báo tệp cấu hình và kết nối lại Wi-Fi. |
| 18:26:47 | Watchdog báo `loopTask (CPU 1)` không phản hồi rồi khởi động lại ESP32. Lỗi xuất hiện khi Hub đang thử kết nối lại MQTT. Backtrace bị hỏng nên không xác định được lệnh gây treo trực tiếp từ dấu vết này. |
| 18:26:49 → 18:27:36 | Sau lần khởi động lại trên, Hub đọc PCF8574 ở `0x27` với giá trị `0xFF`, trở lại mạng LAN rồi kết nối MQTT qua TLS. |

Với relay kích mức thấp, `0xFF` nghĩa là cả tám chân của bộ mở rộng đều HIGH lúc đọc. Trạng thái tiếp điểm và tải điện cần quan sát hoặc đo riêng tại mạch.

## Điện thoại và liên kết Hub

Bản LAN +213 trên Redmi đã ghép lại với Hub qua điểm phát cài đặt. Ứng dụng chuyển sang màn quản lý relay. Trang Cài đặt hiển thị Hub đã liên kết, API LAN trên ESP32 báo `provisioned` và `secured`. Chủ nhà giữ năm ánh xạ P0–P4 và thêm P5, P6 vào phòng khách. Bảy bản tin trạng thái MQTT có chữ ký hợp lệ của Hub xác nhận cả bảy kênh tắt sau lượt thử ban đầu.

Trên Redmi, chế độ DNS riêng và tên nhà cung cấp đã được so với bản lưu trước khi thay đổi. Cả hai giá trị khớp sau khi khôi phục.

## Kết quả sau khi sửa firmware LAN

Hub trước đây dùng 512 byte để kiểm tra cấu hình khi khởi động, trong khi hàm đọc cấp 2.048 byte. Kiểm thử bằng cùng thư viện ArduinoJson tái hiện trường hợp một cấu hình hợp lệ vượt dung lượng bộ kiểm tra. Bản sửa dùng cùng dung lượng 8.192 byte cho bước đọc và xác thực, đồng thời kiểm tra bản ghi tạm trước khi thay tệp chính. Các trường hợp 0, 1, 7 và 16 relay giữ nguyên danh sách cùng thông tin liên kết sau chu trình lưu và đọc lại. Ca tệp chính hỏng khôi phục được từ tệp tạm hoặc tệp dự phòng.

Khi bắt tay MQTT, firmware sử dụng DNS của router, giới hạn thời gian chờ TCP/TLS và gửi từng bản tin Home Assistant qua các vòng lặp riêng. Watchdog tiếp tục hoạt động với ngưỡng 45 giây. Chỉ phân vùng ứng dụng được nạp qua USB. Mã SHA-256 của ảnh LAN là `0d64c9c4ce97c9266077971a0ee0e961e62016abdd8bbe374f26b69e630a8d0a`.

Trong 280 giây quan sát sau khi nạp, ESP32 đọc lại `0xFF` từ PCF8574 tại `0x27` ở giây 1, nạp thông tin liên kết, kết nối MQTT TLS ở giây 55 và hoàn tất công bố thiết bị ở giây 57. Trong 225 giây tiếp theo, bộ thu UART không ghi nhận lần mất MQTT, bắt tay lại hoặc khởi động lại.

### Lệnh bật và tắt trên bảy kênh

Lượt kiểm hoàn tất lúc 18:46:02. Máy chủ lần lượt yêu cầu bật rồi tắt từng kênh P0–P6. Cả 14 lệnh đều nhận được phản hồi của Hub có chữ ký hợp lệ, đúng trạng thái và mã yêu cầu. Sáu kênh còn lại giữ trạng thái tắt trong từng lượt. Cuối phép thử, cả bảy kênh đều báo tắt. Bằng chứng ở đây là bản tin phản hồi phần cứng cùng kết quả đọc cổng của firmware.

### Bảo vệ khi gửi lệnh liên tiếp

Trên máy kiểm thử, hàm điều khiển relay và bộ phát hiện đóng ngắt của firmware được biên dịch với đồng hồ và cổng I²C mô phỏng. Mỗi lần gửi đều yêu cầu đảo trạng thái hiện tại. Trong 100 lần gửi cách nhau 25 ms, firmware chấp nhận 4 lần đổi trạng thái, chặn 96 lần theo giới hạn 800 ms và kết thúc ở trạng thái tắt. Hai mươi lệnh tắt lặp lại không tạo thêm lượt ghi. Phép thử tại biên từ chối ở 799 ms và chấp nhận ở 800 ms.

Thử riêng bộ phát hiện với bảy sự kiện trong 1,2 giây đã kích hoạt đầu ra tắt và khóa kênh ở sự kiện thứ bảy. Kênh còn khóa ở 29.999 ms và được mở lại ở 30.000 ms. Trong luồng điều khiển đầy đủ, giới hạn 800 ms chặn các yêu cầu sớm trước khi chúng tới bộ phát hiện này.

### Theo dõi khi thao tác ứng dụng

Lúc 19:01:56.067, bộ thu MQTT thấy lệnh hẹn giờ bật P6. Phản hồi từ Hub tới lúc 19:01:56.290, cùng mã yêu cầu và có chữ ký hợp lệ. Hai bản tin cách nhau 223 ms tại máy thu. Sau thao tác tắt trên Trang chủ, Hub báo P6 tắt lúc 19:06:17.367.

Lịch đặt trên Redmi để bật P6 lúc 19:20 và tắt lúc 19:21 đã thực thi ở cả hai mốc. Bộ thu nhận lệnh bật lúc 19:20:02.797, phản hồi lúc 19:20:03.088, lệnh tắt lúc 19:21:01.256 và phản hồi lúc 19:21:01.547. Cả hai phản hồi khớp chữ ký và mã yêu cầu, cách lệnh tương ứng 291 ms.

Quan sát dài hơn ghi nhận một lần ngắt MQTT ở 19:10:55.170 với mã `-1`, rồi kết nối lại ở 19:11:01.128. Heartbeat sau đó cho thấy Hub đã chạy liên tục hơn 31 phút. Mã `-1` của PubSubClient phù hợp với thao tác ngắt chủ động. Firmware có đường ngắt này khi kiểm tra lại liên kết HTTPS thất bại. Nhật ký ở mốc đó chưa ghi mã phản hồi HTTPS để xác định nguyên nhân trực tiếp.

Lúc 19:15:58.961, UART ghi thêm mã `-4` của PubSubClient, tương ứng hết thời gian chờ phản hồi ping trong phiên. Kết nối được thiết lập lại lúc 19:16:02.674, sau khoảng 3,7 giây. Uptime tiếp tục tăng qua lần kết nối lại này.

UART tiếp tục ghi mã `-1` lúc 19:25:59.117 và 19:35:59.391. Hai lần cách nhau 600,274 giây. Firmware kiểm tra lại liên kết theo chu kỳ 600 giây.

Hai lần chạm nhanh trên thẻ P6 ở bản Redmi +215 bắt đầu lúc 19:39:28.555 khi P6 đang tắt. Bộ thu độc lập ghi đúng một lệnh bật lúc 19:39:29.977 và một phản hồi bật lúc 19:39:30.738, cách nhau 761 ms. Sau khi giao diện hiện BẬT, một lần chạm riêng để trả về phát lệnh tắt lúc 19:39:47.949, nhận phản hồi tắt lúc 19:39:49.674, cách nhau 1.725 ms. Cả hai cặp đều khớp chữ ký và mã yêu cầu. Sáu kênh còn lại không chuyển trạng thái trong cửa sổ đo.

### Xác định nguyên nhân ngắt kết nối định kỳ

Ảnh chẩn đoán ghi lại kết quả HTTPS và bộ nhớ trống khi kiểm tra liên kết tài khoản. Khi MQTT còn mở, ở giây 622, ESP32 có 51.104 byte heap trống, khối liên tục lớn nhất 28.660 byte. Bắt tay HTTPS thất bại sau 110 ms với mã mbedTLS `-0x7F00` (cấp phát bộ nhớ thất bại). Firmware đóng MQTT. Lần kiểm tra kế tiếp có 92.604 byte heap trống, nhận HTTP 200 sau 1.193 ms.

Một bản trung gian thử dừng toàn bộ NimBLE khi Wi-Fi trở lại đã có một lần khởi động ngoài dự kiến. Bản tiếp theo khởi động Wi-Fi trước, chỉ khởi tạo BLE khi cần điều khiển dự phòng. Khi BLE đã được dùng sau lần mất Wi-Fi, Hub giữ đối tượng GATT và thực hiện hai phiên TLS tuần tự tại lần xác thực sau. Mọi kết nối MQTT mới vẫn phải qua xác minh liên kết HTTPS.

Ảnh LAN cuối khởi động với cổng `0xFF`. Lần xác minh ban đầu trả HTTP 200 với 131.404 byte heap trống. Ở giây 434, MQTT mất kết nối với mã `-3` rồi trở lại ở giây 442 trong cùng lần khởi động. Sau chu kỳ xác thực 600 giây tiếp theo, HTTPS trả HTTP 200 ở giây 1.038 khi phiên MQTT vẫn mở. Tại lần kiểm tra này, ESP32 có 86.708 byte heap trống, khối liên tục lớn nhất 61.428 byte, thời gian 4.158 ms.

Tệp cho phân vùng ứng dụng dài 1.401.888 byte. Esptool đã kiểm tra vùng nạp ở `0x10000`. Bản lưu có SHA-256 khớp tệp nguồn dùng để nạp là `9f97c33930e408f32b5ea21e07896baf3a73d028cf0fd720d59d362549f6ee3f`. [Firmware ESP32 cho mạng LAN](../build_output/ZenHome-ESP32-LAN.bin)

### Thử điều khiển theo nhóm trên ảnh cuối

Ở lượt đầu, cả bảy kênh xác nhận bật. Chỉ hai trong bảy phản hồi tắt khớp mã yêu cầu trong cửa sổ chờ khoảng 10 giây. Lệnh khôi phục nhận đủ bảy phản hồi tắt. Chưa xác định nguyên nhân năm phản hồi thiếu trong cửa sổ đầu. Lượt chạy lại đạt 28/28 phản hồi cho các thao tác nhóm.

Sáu lệnh liên tiếp trên P6 tạo bốn phản hồi đúng trạng thái yêu cầu và hai phản hồi mang trạng thái thực khi firmware chặn đóng/ngắt sớm. Cả sáu phản hồi đều khớp mã yêu cầu. UART ghi một lần chặn ở khoảng cách 310 ms. Firmware giới hạn tần suất in dòng này, nên số dòng UART có thể thấp hơn số lần chặn. Cả bảy kênh trở lại trạng thái tắt.

Sau lần xác minh HTTPS khi MQTT đang mở ở giây 1.038, thử lại theo nhóm đạt 28/28 phản hồi trong cùng lần khởi động. Khoảng từ phản hồi đầu đến phản hồi cuối là 543 ms khi bật cả bảy kênh, 746 ms khi tắt cả bảy, 611 ms cho nhóm P0/P3/P6, 614 ms cho nhóm trạng thái hỗn hợp và 649 ms khi khôi phục. Kết thúc phép đo, P0–P6 đều tắt.

## Điều khiển đồng thời trên mạch P0–P6

Sau khi ngắt điện thoại, máy tính gửi lệnh qua API ZenHome đang chạy. Bộ thu MQTT kiểm tra chữ ký, mã yêu cầu và trạng thái của từng kênh. Hai lượt đầu sử dụng một yêu cầu điều khiển hàng loạt cho cả nhà. Hai lượt tiếp gửi song song các yêu cầu điều khiển cho từng thiết bị trong nhóm.

| Lượt trên Hub lúc 20:13 | Kênh bật sau lượt | Xác nhận theo yêu cầu | Khoảng từ phản hồi đầu tới phản hồi cuối |
| --- | --- | ---: | ---: |
| Bật toàn bộ | P0–P6 | 7/7 | 1.212 ms |
| Tắt toàn bộ | Không có | 7/7 | 611 ms |
| Bật đồng thời P0, P3, P6 | P0, P3, P6 | 3/3 | 393 ms |
| Tắt P0, P3, đồng thời bật P1, P5 | P1, P5, P6 | 4/4 | 1.411 ms |
| Trả toàn bộ về tắt | Không có | 7/7 | 669 ms |

Tổng cộng 28/28 phản hồi đúng. Mã phiên khởi động đọc trực tiếp từ Hub trùng nhau trước và sau lượt thử. Cột thời gian đo tại bộ thu MQTT. Phép thử không đo thời điểm đóng/ngắt cơ học của tiếp điểm.

Lúc 20:14, máy tính gửi sáu yêu cầu đảo trạng thái P6 cách nhau 250 ms. Hub gửi lại đúng mã yêu cầu cả sáu lần. Bốn phản hồi báo đúng trạng thái yêu cầu và hai phản hồi báo mức đầu ra được giữ nguyên khi lệnh tới quá sớm. Sáu kênh còn lại giữ mức tắt, lệnh tắt riêng ở cuối cũng nhận được xác nhận.
