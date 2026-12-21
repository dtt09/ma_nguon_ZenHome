# Độ mượt khi chuyển tab trên Android

Trên **REDMI Note 15 5G chạy Android 17**, ZenHome **1.9.2+212** đạt trung bình **54,24 FPS** khi chạm giữa Trang chủ và Cài đặt, so với **56,57 FPS** trên bản 1.9.1+211. P95 gần như bằng nhau, khoảng **33,3 ms**. SurfaceFlinger báo **60 Hz** trong cả 30 lượt lấy mẫu của hai bản. Phép đo này chưa xác nhận mức cải thiện hay khả năng duy trì 120 FPS.

## Thời gian giữa các khung hình

| Thao tác trên bản 1.9.1+211 | Lượt đủ dữ liệu | Khoảng khung | FPS trung bình | P50 (ms) | P95 (ms) | Dài nhất (ms) | Khoảng ≥25 ms |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| Chạm từ Trang chủ sang Cài đặt | 3/3 | 68 | 56,74 | 16,65 | 33,27 | 33,29 | 4 |
| Chạm từ Cài đặt về Trang chủ | 4/6 | 93 | 56,44 | 16,64 | 33,29 | 33,39 | 6 |
| **Gộp hai hướng chạm** | **7/9** | **161** | **56,57** | **16,65** | **33,27** | **33,39** | **10** |
| Kéo qua các nút trên thanh tab | 0/6 | — | — | — | — | — | — |
| Vuốt ngang vùng nội dung | Chưa có mẫu SurfaceView | — | — | — | — | — | — |

Mười trong 161 khoảng giữa hai khung liên tiếp dài xấp xỉ 33 ms, tương đương hai chu kỳ ở 60 Hz. Chu kỳ mục tiêu ở 120 Hz là 8,33 ms. Hai lượt chạm và một lượt kéo có lịch sử khung bị ngắt quãng. Năm lượt kéo còn lại có quá ít khung để tính nhịp.

| Thao tác trên bản 1.9.2+212 | Lượt đủ dữ liệu | Khoảng khung | FPS trung bình | P50 (ms) | P95 (ms) | Dài nhất (ms) | Khoảng ≥25 ms |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| Chạm từ Trang chủ sang Cài đặt | 2/3 | 34 | 55,21 | 16,65 | 33,28 | 33,31 | 3 |
| Chạm từ Cài đặt về Trang chủ | 2/6 | 31 | 53,22 | 16,64 | 33,30 | 33,30 | 4 |
| **Gộp hai hướng chạm** | **4/9** | **65** | **54,24** | **16,64** | **33,29** | **33,31** | **7** |
| Kéo qua các nút trên thanh tab | 2/6 | 42 | 57,34 | 16,64 | 16,75 | 33,29 | 2 |
| Vuốt ngang vùng nội dung | Chưa có mẫu SurfaceView trong đợt đo này | — | — | — | — | — | — |

Bản 1.9.2+212 có bốn lượt chạm bị ngắt lịch sử khung. Một lượt chạm và bốn lượt kéo có quá ít khung để tính nhịp. Trong 42 khoảng giữa các khung khi kéo, hai khoảng kéo dài xấp xỉ 33 ms. Hai bản có số lượt hợp lệ khác nhau, và mỗi lượt lấy mẫu kéo dài chưa đến một giây.

## Chuyển đúng tab

Trong một lần chạy riêng trên bản 1.9.1+211, cả **24/24** thao tác dẫn đến đúng tab đã chọn. Mỗi nhóm có tám lượt qua bốn vòng.

| Thao tác | Hướng di chuyển | Đúng tab |
| --- | --- | ---: |
| Chạm vào nút tab | Cài đặt → Trang chủ và Trang chủ → Cài đặt | 8/8 |
| Kéo trên thanh tab trong 360 ms | Trang chủ → Tiện ích và Tiện ích → Cài đặt | 8/8 |
| Vuốt ngang vùng nội dung trong 360 ms | Cài đặt → Tiện ích và Tiện ích → Trang chủ | 8/8 |

Trong lần đo SurfaceView trên 1.9.2+212, nội dung của tab đích xuất hiện sau **15/15** thao tác, gồm chín lượt chạm và sáu lượt kéo trên thanh tab. Một lần kiểm tra riêng trên cùng bản đã xác nhận thao tác vuốt ngang vùng nội dung theo cả hai hướng.

## Cách đo và giới hạn

Ngày 26/11/2026, trình đo đọc cột thời điểm hiển thị thực tế của SurfaceView ZenHome từ Android. Cửa sổ lấy mẫu dài 750 ms cho mỗi thao tác. FPS trung bình bằng số khoảng khung chia cho tổng thời gian các khoảng, từ khung mới đầu đến khung mới cuối của mỗi lượt hợp lệ. P50 và P95 lấy theo thứ hạng trên toàn bộ các khoảng trong từng dòng. Khoảng giữa hai khung có thể bao gồm lúc nội dung đã đứng yên. Phép đo không xác định độ trễ từ lúc chạm đến khung đầu. [Trình đo](../zenhome_app/tool/measure_android_tabs.cjs) · [Mã nguồn Android FrameTracker](https://android.googlesource.com/platform/frameworks/native/%2B/master/services/surfaceflinger/FrameTracker.cpp)

Trong tệp Perfetto của lần kiểm tra 24 thao tác, SurfaceFlinger xuất các khung tổng hợp của màn hình. Dữ liệu thiếu cả dòng thời gian riêng cho SurfaceView Flutter lẫn các mốc bắt đầu và kết thúc thao tác. Vì vậy chưa thể quy số lần trễ hạn cho từng động tác kéo hoặc vuốt. Các khoảng khung gốc, trạng thái lấy mẫu và kết quả kiểm tra từng lần chuyển tab được lưu kèm. [Dữ liệu đo](zenhome-thanh-tab-hieu-nang.json) · [Tài liệu FrameTimeline](https://perfetto.dev/docs/data-sources/frametimeline)
