# ZenHome · Kế hoạch giao diện và độ mượt

**Ưu tiên đầu tiên là đặt đúng công tắc trong tầm nhìn và giúp người dùng phân biệt từng lệnh bằng hình lẫn chữ.** Bản thử áp dụng trước cho Trang chủ, Ngữ cảnh, Tạo ngữ cảnh, Hẹn giờ và phần chọn thiết bị của Lịch trình.

[11 cặp ảnh](anh.md) · [Quy tắc bố trí và biểu tượng](bo-tri-va-bieu-tuong.md) · [Đối chiếu 9 ứng dụng](doi-chieu.md) · [Số đo](do-luong.md) · [Hướng dẫn giả lập](gia-lap.md)

Khi xem trên máy, mở [xem.html](xem.html) cùng thư mục `images` để đổi màn hình, cỡ chữ hoặc nền tối. GitHub hiển thị mã nguồn HTML. [Bộ 26 ảnh](anh.md) xem trực tiếp được trên GitHub, gồm 11 cặp trước và sau, ba ảnh khi chọn thao tác và một ảnh khi ngắt kết nối.

## 1. Đưa công tắc lên trước

| Bản gốc · 360 dp | Bản thử · 360 dp |
| --- | --- |
| <img src="images/main-home.png" alt="Tên nhà lặp lại, mỗi thẻ ghi lại Phòng khách, cạnh phải của ngữ cảnh thứ hai bị khuất" width="306"> | <img src="images/new-home.png" alt="Phòng khách là tiêu đề, hai công tắc nằm ngay phía dưới, hai ngữ cảnh có hình riêng" width="306"> |

- Trên cùng màn hình 720 × 1520 px, tâm công tắc quạt đi từ khoảng y = 560 px lên 370 px. Với mật độ 2 px/dp, công tắc **cao hơn 95 dp**. Đây là thay đổi vị trí trên màn hình mẫu. Cần thử với người dùng để biết họ tìm nhanh hơn bao nhiêu.
- Bộ chọn nhà giữ vị trí trên cùng. Với một phòng, dùng tên phòng làm tiêu đề, đặt số thiết bị và vai trò ngay dưới. Với nhiều phòng, giữ dải lọc phòng. Chuông thông báo và hồ sơ nằm cùng hàng khi đủ chỗ.
- Hai thẻ ngữ cảnh hiện trọn hàng. Hình sách mở và nút nguồn phân biệt Đọc sách với Tắt tất cả. Chữ trạng thái và vị trí công tắc giúp phân biệt bật, tắt dù thiếu màu.
- Thẻ thời tiết nằm sau các điều khiển. Khi chưa có quyền vị trí, thẻ hiển thị lý do và giữ nút làm mới. Chỉ yêu cầu quyền khi người dùng bấm nút này. Nếu hệ thống không trả lời bước kiểm tra trong 5 giây, thẻ hiện “Không rõ vị trí” và cho thử lại. Khi đã có quyền, thẻ tự cập nhật.

## 2. Giữ đúng biểu tượng từ lúc chọn đến lúc ra lệnh

| Tạo ngữ cảnh · Bản gốc | Tạo ngữ cảnh · Bản thử |
| --- | --- |
| <img src="images/main-create.png" alt="Dải biểu tượng cuộn ngang và tên Phòng khách ghi hai lần ở dòng quạt" width="282"> | <img src="images/new-create.png" alt="Lưới biểu tượng có tên hình được chọn và vùng chọn lệnh theo thiết bị" width="282"> |

**Quy ước hình.** Hình thiết bị trả lời câu hỏi “điều khiển cái gì”. Hình trên nút trả lời “làm gì”. Quạt giữ cùng hình ở Trang chủ, lúc tạo cảnh và khi hẹn giờ. Nút tắt có gạch chéo, nút bật có dấu nguồn và cả hai có nhãn. Mã phòng được so khớp đầy đủ để hành lang và gara không bị nhận nhầm thành phòng khách.

**Thao tác nhóm.** Chạm vào thân thẻ để chạy, chạm dấu ba chấm để quản lý, nhấn giữ để sắp xếp. Mỗi cảnh cho biết số thao tác và phạm vi chia sẻ. Khi tạo cảnh, người dùng chọn trong 14 hình và thấy tên hình đang chọn. Với từng thiết bị, **Bỏ qua** giữ nguyên thiết bị đó khi chạy cảnh. [Xem ba trạng thái sau khi chạm](anh.md#thao-tac).

## 3. Hẹn giờ cần ít bước đọc hơn

| Hẹn giờ · Bản gốc | Hẹn giờ · Bản thử |
| --- | --- |
| <img src="images/main-timer.png" alt="Quạt có hình máy tính và hai hàng mốc thời lượng trùng nhau" width="282"> | <img src="images/new-timer.png" alt="Đúng hình quạt, hai hành động rõ ràng và hàng mốc 5, 15, 30 phút, 1 giờ" width="282"> |

Bản gốc dùng hình máy tính cho Quạt bàn, hiện đồng thời hai dòng mốc có giá trị trùng và gắn chữ trạng thái vào cả hai lựa chọn đối lập. Bản thử đặt một câu hỏi ở mỗi bước, theo thứ tự **thiết bị → bật hoặc tắt → sau bao lâu → bắt đầu**. Có bốn lựa chọn nhanh, chín mốc mở rộng và ô nhập tùy chỉnh tới 24 giờ. Tên thiết bị kèm phòng được phép xuống dòng.

Giá trị thời lượng là số phút người dùng đã chọn. Chỉ phần chọn thời lượng lắng nghe thay đổi này. Đã bỏ thao tác dựng lại toàn bộ khu vực hẹn giờ theo từng bước của hiệu ứng chuyển số. [Xem ảnh ở 320 dp, chữ 200%](anh.md#chu-lon).

## 4. Học gì từ đối thủ

| Quyết định | Quan sát được dùng để thiết kế |
| --- | --- |
| Giữ nhà, phòng và công tắc theo cùng thứ tự đọc | Tuya Smart và Aqara Home giúp định hướng cách phân cấp. Với ZenHome, nhà một phòng có thể bỏ hẳn một hàng chọn. |
| Phân biệt cảnh và hành động | Lumi Life+ gợi ý dùng hình riêng cho ngữ cảnh. eWeLink gợi ý tách lệnh chạm chạy và tự động hóa. |
| Phân biệt thiết bị với chức năng theo giờ | Smart Life, RalliSmart và Shelly gợi ý cách ghép nhãn, hình thiết bị và hành động. |
| Chưa thêm một hàng chức năng cố định | Từ Hunonic và FPT Life, ưu tiên thử ghim điều khiển khi nhà có nhiều thiết bị, chỉ đưa nội dung an ninh lên khi thật sự liên quan. |

[Đối chiếu từng ứng dụng, nguồn và bài thử](doi-chieu.md) dựa trên ảnh công khai cùng tài liệu hãng. Chưa chạy trực tiếp chín ứng dụng hoặc so sánh hiệu năng giữa các hãng.

## 5. Độ mượt và điều kiện phát hành

Trên giả lập Android 14 ở 60 Hz, đã kiểm tra **240 thao tác, 8.622 khung hình**. Mỗi số phần trăm dưới đây là tỷ lệ khung có khâu dựng hoặc vẽ vượt chu kỳ 16,67 ms. Càng thấp càng tốt.

| Thao tác | Bản gốc | Bản thử | Điều cần làm |
| --- | ---: | ---: | --- |
| Chọn 5 hoặc 30 phút | 61,2% | **18,4%** | Giữ bộ chọn mới, đo thêm phản hồi khi chạm nhanh liên tiếp. |
| Kéo thanh thời lượng | 50,6% | **22,2%** | Kiểm tra chi phí vẽ nút kéo, bóng và vùng vẽ lại khi tay di chuyển. |
| Chạm tab | 26,9% | **17,6%** | Tỷ lệ vượt chu kỳ giảm nhưng p95 khâu vẽ gần như cũ. Kiểm tra độ trễ lần chạm đầu. |
| Vuốt trang | 23,1% | **24,4%** | Chưa có bằng chứng vuốt mượt hơn. Ưu tiên kiểm tra riêng thao tác này trước khi phát hành. |

**Ưu tiên kỹ thuật tiếp theo là vuốt trang.** Trong phép đo chính, p95 khâu vẽ khi vuốt tăng từ 17,96 lên 23,63 ms. Khi [đảo thứ tự chạy ở 64 lần vuốt bổ sung](do-luong.md#dao-thu-tu), bản chạy sau có p95 vẽ thấp hơn ở cả bốn cặp. Chưa thể kết luận giao diện nào vuốt mượt hơn. Hẹn giờ cải thiện rõ hơn, nhưng cả bốn thao tác đều còn vượt mục tiêu. [Xem từng lượt, điều kiện chạy và cách tính](do-luong.md). Kết quả chỉ áp dụng cho cấu hình giả lập này.

## 6. Thứ tự thực hiện tiếp

**Cần xử lý trước khi phát hành.** Khi ngắt luồng báo trạng thái, nhãn Hub chuyển sang Ngoại tuyến nhưng hai thẻ vẫn hiện quạt BẬT, đèn TẮT. [Ảnh kiểm tra mất kết nối](anh.md#ngoai-tuyen) cho thấy vì sao phải phân biệt giá trị gần nhất với trạng thái vừa được xác nhận.

| Ưu tiên | Phạm vi | Điều kiện để đi tiếp |
| --- | --- | --- |
| **P0 · Đã có bản thử** | Trang chủ, ngữ cảnh, chọn hình, hẹn giờ và trạng thái quyền vị trí | Duyệt [11 cặp ảnh](anh.md) với nhóm sản phẩm. Giữ các kiểm thử về menu, kéo thả, đổi tab, cỡ chữ và mốc giờ khi chỉnh tiếp. |
| **P0 · Trước khi phát lệnh thật** | Làm rõ trạng thái chờ, mất mạng và dữ liệu cũ | Khi Hub ngắt, phân biệt giá trị cuối với trạng thái hiện tại. Khi gửi, hiển thị đang chờ, chỉ xác nhận khi nhận phản hồi. Thử mất mạng giữa lệnh, phản hồi muộn và người dùng chạm liên tiếp. Không để một thao tác tạo hai lệnh. |
| **P1 · Độ mượt** | Đo lại thao tác tốn thời gian nhất bằng Flutter DevTools trên điện thoại Android thật | Thử ít nhất một máy phổ thông 60 Hz và một máy 90 hoặc 120 Hz. Mỗi thao tác có 3 lượt đã làm nóng. Mục tiêu cho từng khâu dựng và vẽ là p95 nằm trong chu kỳ màn hình, dưới 5% khung vượt chu kỳ ở bất kỳ khâu nào. Đo riêng độ trễ chạm đến phản hồi đầu tiên, mục tiêu p95 dưới 100 ms. |
| **P1 · Dễ nhận biết** | Năm người dùng thử các tác vụ tìm quạt, đặt 30 phút, sửa hình và tạo cảnh chỉ tắt đèn | Ít nhất 4/5 người hoàn thành từng việc không cần gợi ý. Nếu có lần gửi nhầm lệnh, sửa trước khi thử rộng hơn. Kiểm tra với TalkBack, thang xám, giảm chuyển động, tên gần giống nhau, vai trò chủ nhà và thành viên. |
| **P2 · Nhà nhiều thiết bị** | Dùng 8, 24 rồi 80 thiết bị ở nhiều phòng, thử 1, 2, 3 và 12 ngữ cảnh | Đo cuộn dọc, vuốt nhóm, chuyển phòng và cập nhật đồng thời. Thử hàng ghim tối đa 4 mục. Chỉ giữ nếu thời gian tìm giảm và số lần chạm nhầm không tăng. |
| **P2 · Mở rộng** | Áp dụng quy tắc hình và nhãn cho cài đặt, cảnh báo và màn chi tiết | Kiểm tra tên trợ năng, vùng chạm, tên rất dài, bàn phím, bản tiếng Anh, nền tối và phiên bản cũ đọc mã hình mới. |

## Phạm vi nhánh

Nền so sánh là `main` tại [c086803](https://github.com/dtt09/ma_nguon_ZenHome/commit/c0868035cfc1283552aff8a1d682bea16da2769f), ứng dụng `1.9.2+217`. Bản thử nằm trên `feature/app-ui-smoothness`. Mọi ảnh và phép đo chính dùng giao diện trên hai mốc của cùng nền này. Bản Dev cục bộ mới hơn từng dùng để thăm dò và khởi tạo phiên nhà mẫu không được dùng làm mốc so sánh. Không đưa cấu hình máy thử, APK hay tài khoản vào Git.

**Kiểm tra đã thực hiện** gồm 61/61 kiểm thử Flutter và 4/4 kiểm thử công cụ đo. Phân tích tĩnh trên phần giao diện, mã đo và kiểm thử đã sửa không có lỗi hoặc cảnh báo. Còn 118 thông báo mức thông tin về API cũ, trong đó 106 liên quan đến `withOpacity`. [Hướng dẫn chạy lại](gia-lap.md).

Chưa phát hành, chưa gộp vào `main`, chưa đo trên điện thoại thật, chưa xác nhận điều khiển phần cứng và chưa có kết quả thử nghiệm với người dùng. Các ngưỡng trong kế hoạch là tiêu chí đề xuất.
