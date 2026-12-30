# Học từ chín ứng dụng nhà thông minh

Mục tiêu là để người đang cầm điện thoại biết ngay **đang ở nhà nào, đang xem phòng nào, thiết bị nào đang bật và chạm vào đâu để làm việc tiếp theo**. Hai thao tác cần phân biệt rõ nhất là đổi trạng thái một thiết bị và chạy cả nhóm lệnh.

Bộ đối chiếu gồm 10 ảnh đại diện của 9 ứng dụng, chọn từ ảnh giới thiệu trên Google Play đã lưu ngày 29/12/2026. Tên ứng dụng mở trang cửa hàng. Các liên kết theo chỉ số ảnh mở đúng ảnh gốc đã xem. Nếu hãng đổi bộ ảnh, dùng trang cửa hàng để xem phiên bản mới. Một số luồng được đối chiếu thêm với tài liệu hãng. Đây là nhận xét về các màn hình nhìn thấy trong bộ ảnh. Phiên bản, ngôn ngữ và thiết bị có thể ảnh hưởng đến cách trình bày. Chưa đo độ mượt, số lần chạm hay tỷ lệ hoàn thành tác vụ trong ứng dụng của hãng khác. Ảnh lưu trong nhánh chỉ chụp ZenHome với dữ liệu mẫu. Biểu tượng trong app dùng thư viện Lucide của dự án.

## Những quyết định đã đưa vào bản thử

| Giao diện tham khảo | Chi tiết đáng học | Áp dụng vào ZenHome | Cách kiểm tra |
| --- | --- | --- | --- |
| [Tuya Smart](https://play.google.com/store/apps/details?id=com.tuya.smart&hl=vi&gl=VN) · [Ảnh 3](https://play-lh.googleusercontent.com/pcsb/AEecphZkk1wsPNtT2zj8rVb73VsIX7rs6foVyDZxSlxH1ecYU57j4Jmmumb3C-e4eWG-TmV3TryTX3sRbLtADAi3jjw_fjJjE84=w2560-h1440) | Bộ chọn nhà, hàng lọc phòng và các thẻ thiết bị có công tắc nằm cùng một luồng đọc. | Một phòng dùng tiêu đề tĩnh. Nhiều phòng giữ dải chọn. Tên phòng chỉ xuất hiện một lần trong phạm vi đã chọn. | Khi đổi phòng, đối chiếu đúng danh sách và đúng tên thiết bị, kể cả hai đèn trùng tên ở hai phòng. |
| [Aqara Home](https://play.google.com/store/apps/details?id=com.lumiunited.aqarahome.play&hl=vi&gl=VN) · [Ảnh 2](https://play-lh.googleusercontent.com/yD7dDFSK4HE-Y306OjKejLP0VVo0mDM6t85cS1wTXzyb-UdqSfXEs8hhR-UqVlsBFywURKC2W9RbcJ4JjwYW=w2560-h1440) | Lối tắt có hình riêng, người dùng có thể nhận ra chức năng trước khi đọc hết tên. | Ưu tiên thiết bị ở đầu, đặt ngữ cảnh kế tiếp, tách nhóm ít thao tác như thời tiết xuống dưới. | Ở 360 dp, nhà mẫu hiển thị cả hai công tắc và hai ngữ cảnh trước khi cuộn. |
| [Lumi Life+](https://play.google.com/store/apps/details?id=com.lumi.lumilife&hl=vi&gl=VN) · [Ảnh 1](https://play-lh.googleusercontent.com/py6F07ON0PSST5cz1AwweE-nwUo9Mxy0LiiHA67ch9dGJtAvmSaZYGR7P47tdspHleHIS7QpK1W6ESgsJxNN=w2560-h1440) | Các cảnh sinh hoạt có biểu tượng riêng và nút thêm đặt cạnh tiêu đề. [Lumi hướng dẫn cá nhân hóa ngữ cảnh](https://lumi.vn/su-dung-lumi-life-ca-nhan-hoa-trai-nghiem-ngu-canh-song-theo-so-thich.html). | Nút **Thêm** nhỏ hơn, vẫn giữ nhãn. Sách mở cho Đọc sách, nút nguồn cho Tắt tất cả. Trong trình tạo, hiển thị 14 lựa chọn theo lưới và tên biểu tượng đang chọn. | Nhấn menu không chạy cảnh. Khi mở rồi lưu cảnh cũ mà chưa thay hình, mã biểu tượng cũ được giữ lại. |
| [eWeLink](https://play.google.com/store/apps/details?id=com.coolkit&hl=vi&gl=VN) · [Ảnh 2](https://play-lh.googleusercontent.com/VN3G4w4j1ZGUENcFaY4zCRAdZhw8GmExqvQMOivX4MfinHqZeQa3QLTCep9TqAL2RO0Pzu_SrSagEx2yB1Xsdg=w2560-h1440) | Tách nhóm chạy thủ công với nhóm tự chạy bằng nhãn và vị trí cố định. | Giữ Ngữ cảnh và Tự động hóa ở cùng đầu trang Tiện ích. Khi chữ lớn thì xếp hai lựa chọn thành hai hàng. | 320 dp, cỡ chữ 200%, hai nhãn phải hiện đủ và vùng chọn có trạng thái được chọn. |
| [RalliSmart](https://play.google.com/store/apps/details?id=vn.com.rangdong.rallismartv3dev&hl=vi&gl=VN) · [Ảnh 4](https://play-lh.googleusercontent.com/UhHBzvfnwEUCz9KHOoizgZ8qpr_axYZsyCdO6HmohFxzSfPMMSea2q-sGpEDRrtED6ndwqXSqq8yDremEP4Q-_k=w2560-h1440) | Hình đồng hồ và đếm ngược giúp phân biệt chức năng theo thời gian. | Dùng đồng hồ bấm giờ cho khoảng chờ, lịch có kim đồng hồ cho lịch chạy theo giờ. Giữ đơn vị phút, giờ ngay trong lựa chọn. | Phân biệt được “tắt sau 30 phút” và “tắt lúc 22 giờ” khi chỉ xem tiêu đề cùng điều khiển. |
| [Smart Life](https://play.google.com/store/apps/details?id=com.tuya.smartlife&hl=vi&gl=VN) · [Ảnh 2](https://play-lh.googleusercontent.com/pcsb/AEecphZrXSwRugj51eVCVLmgjnYPP5oJ__-irJkrnpmz3p0fprI4R1kmJLaJ8jmq9LF1V9bPMbMGLm5WEdxWz-8DlVTxRKFF5-3j=w2560-h1440) | Hình và nhãn động từ đi cùng nhau ở các loại hành động. [Tài liệu SmartLife của Tuya](https://developer.tuya.com/en/docs/iot/user-manual-for-tuya-smart-v3177?id=K9obrofrfk4sk) mô tả phòng, cảnh chạm chạy và tự động hóa. | Mỗi thiết bị có một ký hiệu nhất quán ở thẻ, trình tạo cảnh và bộ chọn thiết bị. Trạng thái có chữ bên cạnh tín hiệu màu. | Tìm quạt, đèn và ổ cắm khi bật chế độ thang xám. Kiểm tra riêng từng bề mặt bằng cùng một cấu hình. |
| [Shelly Smart Control](https://play.google.com/store/apps/details?id=cloud.shelly.smartcontrol&hl=vi&gl=VN) · [Ảnh 2](https://play-lh.googleusercontent.com/HbWpVxu_rbA3BJR8Kj503Peoi2Y7LudUJPKhhCLnIaZAGq1p-LxQRAVr-IHLHxe5eVwJEI-cWChgaUW70dbvrw=w2560-h1440) | Điều khiển trực tiếp ở cấp thiết bị. Có thể tổ chức các thành phần cần dùng trên [bảng điều khiển Shelly](https://kb.shelly.cloud/knowledge-base/dashboard-page). | Hẹn giờ có **Tắt sau** và **Bật sau** riêng. Bảng lệnh của từng thiết bị khi tạo cảnh có **Bỏ qua**, **BẬT**, **TẮT**. | Chọn Bỏ qua phải xóa lựa chọn lệnh cho thiết bị ấy và cập nhật số đếm. Chữ và đường viền giúp nhận biết cả khi thiếu màu. |

Smart Life và Tuya Smart có cùng hệ sinh thái. Hai bộ ảnh minh họa hai quyết định thiết kế khác nhau và không được tính như hai bằng chứng độc lập về hiệu quả.

## Những mẫu chỉ nên triển khai sau khi thử với nhà nhiều thiết bị

| Tham khảo | Điều có ích | Quyết định tiếp theo |
| --- | --- | --- |
| [Hunonic](https://play.google.com/store/apps/details?id=com.iot.hunonic&hl=vi&gl=VN) · [Ảnh 2](https://play-lh.googleusercontent.com/bJD-e_y8QVdZEhjYFUwMcp_qQt_eK5cDZbIBffztnR2ZchD8FB4SI3e1ElPHHjT56o8JJdijC_iFlpLKjvVp=w2560-h1440) | Phân khu thiết bị và mục hay dùng giúp rút ngắn đường tìm kiếm. | Thử một hàng ghim tối đa bốn thiết bị khi có ít nhất tám thiết bị ở nhiều phòng. Đo thời gian tìm và tỷ lệ chọn nhầm trước khi bật mặc định. Ẩn hẳn khu vực này nếu chưa ghim gì. |
| [FPT Life](https://play.google.com/store/apps/details?id=vn.fpt.fptlife&hl=vi&gl=VN) · [Ảnh 1](https://play-lh.googleusercontent.com/CfLuSf-FUeYPN7HtSfD6jwtuFhJkK3FGbZN-p3sXAMPaAWJzlCAOvQr-pn_xa7bSJZWVmjj5SdT9zXLYRDL6=w2560-h1440) · [Ảnh 2](https://play-lh.googleusercontent.com/1AI6EBV-Xcq6XYRQrA-iI-PpeFuvyLLxn8QTwG-Em_IaNigrYBfpRUdB7Qi-8-kztYp2gsLZk9sC1MtBphbUkg=w2560-h1440) | Nội dung camera và an ninh có trọng tâm riêng. | Giữ cảnh báo khóa an toàn phía trên công tắc. Chỉ hiện nội dung camera khi có phần cứng tương ứng và được cấp quyền. Tránh lấy mất chỗ điều khiển ở nhà chỉ có công tắc. |

## Kiểm chứng với người dùng

Cho mỗi người lần lượt dùng hai bản, đổi thứ tự A/B giữa người tham gia. Bắt đầu từ cùng trạng thái. Dùng dữ liệu thử và nhờ họ thực hiện bốn việc sau.

1. Tìm đúng quạt phòng khách và cho biết quạt đang bật hay tắt.
2. Tắt quạt sau 30 phút. Sau đó giải thích sự khác nhau giữa hẹn giờ và lịch trình.
3. Tìm cảnh Đọc sách, mở phần chỉnh sửa và đổi hình mà không kích hoạt cảnh.
4. Tạo một cảnh chỉ tắt đèn, giữ nguyên quạt. Quan sát họ hiểu nút Bỏ qua thế nào.

Ghi lại thời gian đến lần chạm đúng đầu tiên, số lần chạm nhầm, thao tác phải cuộn để tìm và việc người dùng có nhận ra trạng thái đang chờ hay không. Với 5 người thử đầu tiên, coi bất kỳ lần gửi nhầm lệnh nào là vấn đề cần sửa trước khi mở rộng. Mốc 4/5 người hoàn thành từng việc không cần gợi ý là mục tiêu thăm dò, chưa phải kết quả đã đo.

[Quay về kế hoạch và ảnh so sánh](README.md)
