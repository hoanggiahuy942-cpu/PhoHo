# Phố Hồ 0.10 trên Android 11 trở lên

Bản APK dùng Java, GLSurfaceView và OpenGL ES 2.0. Chỉ cần điện thoại để tải bản thử hoặc chạy lại workflow **Android APK** trên GitHub. Dự án Unity URP dùng chung một phần tài nguyên nhưng có trình kết xuất riêng.

## Chơi và kiểm tra

Chọn **Vào phố → Nhà xe** để xem và lái Wave Alpha xanh, đen hoặc Air Blade bạc đỏ. Xem [hướng dẫn Nhà xe 360°](Bikes.md).

1. Ở bờ hồ, kéo cần trái theo hướng camera để đi. Vuốt vùng trống để quay. Chạm **Lên xe** khi thấy tên xe. Phạm vi nhận xe là 7 m và đường tới xe phải thông. **Gọi xe** tìm khoảng trống cách bạn 3 m và dùng lại xe đỗ. Chạm **Lên xe** lần nữa khi xe đến.
2. Giữ **GA**, rê ở thanh trái hoặc giữ mũi tên để rẽ. Nhả ga để trôi, giữ **PHANH** để dừng, giữ **LÙI** để lùi. Phanh ưu tiên cao nhất. Để xuống xe, giảm tốc xuống tối đa 1 m/s rồi chọn **XUỐNG**. Khi đi bộ, nút **CHẠY** dùng đồng thời với cần trái.
3. Chọn **Phố cổ**, chạm bản đồ để ghim đường. Đến chấm cam cạnh quầy có đèn lồng và dừng lại. Chọn **Mua hàng**. Giá và món theo biển hiệu. Bánh mì của nhiệm vụ vẫn mua ở quầy cô Hạnh trong khu hồ.
4. Chạm biểu tượng dưới máy ảnh để chuyển từ ban ngày sang đêm mưa, sang chiều vàng rồi về ban ngày. Đèn xe đang hoạt động bật sau khoảng 0,7 giây. Đèn hậu sáng rõ hơn khi phanh.
5. Khi người chơi lái xe, va vào người đi bộ từ 2,5 m/s làm họ ngã trong 4 giây. Từ 9 m/s, game tính là tai nạn chết người, kích hoạt truy đuổi, hiển thị người nằm trong 8 giây và tạm ngắt hội thoại 32 giây. Sau đó vị trí NPC được dùng lại để không khóa nhiệm vụ. Không có máu hay mô phỏng ragdoll. Thân quầy chặn xe. Xe chạy nền giảm tốc trước người chơi, chưa mô phỏng tai nạn với mọi NPC.
6. Nếu máy nóng, chuyển **Đồ họa** sang **Cân bằng**. Mục tiêu 60 FPS tương ứng 16,67 ms/khung. Đọc chỉ số trong game khi chạy cùng một lộ trình vài phút ở cả ba thời điểm. Cần đo trên điện thoại thật để tính cả nhiệt, pin và thời gian hiển thị.

Xem [góc Tháp Rùa và Tạ Hiện](Hanoi.md) cùng [thông số tài nguyên, chất liệu, ảnh môi trường và số lệnh vẽ](Assets09.md).

## Chỉnh đồ họa trong Lite

| Tệp | Thông số | Tác dụng |
| --- | --- | --- |
| sky.frag | #E3E6E0 đến #649AC1 | Bầu trời mặc định ban ngày. Sương chuyển sang #D0DBDE. |
| sky.frag | #FF8F5B, #E24E87, #3C358A, #0B225C | Chân trời cam qua hồng, tím tới xanh. Ban đêm chuyển từ #362A59 sang #06091F. |
| street.frag | ACES fitted, phơi sáng 1,15, tương phản 1,055, bão hòa 0,94 | Đường cong xấp xỉ trên màu đỉnh. Ban ngày pha 81% màu trung tính. Sương có hệ số 1,56 ban ngày và 3,7 vào chiều tối theo bình phương khoảng cách chuẩn hóa, bắt đầu sau 7 m. |
| surfaces.py | RGBA 128² lặp mỗi 7,52 m, độ nhám 0,09–0,87 | RG là pháp tuyến, B là độ nhám, A là hạt nhựa. Ban đêm trừ 0,24, chặn dưới ở 0,085. Vũng nước dưới ngưỡng 0,68. |
| street.vert, street.frag | metallic 0,63, độ nhám lớp phủ 0,14 | Pháp tuyến lượng tử hóa theo 16 góc và 7 độ cao. Phản chiếu Fresnel từ cubemap RGB 6 × 64². Đốm nắng có hệ số 1,28. |
| Effects.java | đèn đường #FFB461, biển #FF6345, cụm đèn 0,22–0,80 | Cường độ cộng màu tương đối. Đèn pha #FFE2AC ở 0,82. Đèn phanh #FF210A ở 0,97. |
| lights.vert, lights.frag | tối đa 192 tứ giác, 24 hoặc 60 hạt | Giả lập bloom chọn lọc bằng quầng sáng cộng màu, kiểm tra chiều sâu. Vệt dưới xe là tứ giác nằm trên đường. |
| Game.java | hệ số chuyển 0,52/giây | Chuyển cảnh khoảng 1,92 giây. Đèn pha bật khi mức tối vượt 0,36. |

Chỉnh màu trời ở cả sky.frag và street.frag để đường chân trời liền mạch. Đổi hướng nắng cần sửa vector tương ứng ở hai shader, và street.vert. Khi build, bake.py tạo texture vào Lite/out/assets. Hình phản chiếu trên xe là môi trường minh họa tĩnh, không thể hiện từng tòa nhà hoặc xe đang di chuyển. Màu đèn động được vẽ thêm trong Effects. Không dùng ray tracing, bóng thời gian thực hay chuỗi làm mờ toàn màn hình.

## Chi phí mô phỏng

- **Quarter.java** giữ 10 vị trí xe nền dùng lại giữa hồ và Phố cổ. Xe Phố cổ tìm đường trong ô 48 m khi đổi đoạn, tìm lại chỗ sau 78 m. Xe xa trên 32 m cập nhật khoảng 5 Hz. 20 người ở phố tái sử dụng mảng vị trí. Người ở xa trong Phố cổ cập nhật khoảng 4 Hz. Xe và NPC được lọc theo hướng nhìn trước khi vẽ.
- **Frame.java** chuyển xe sang mesh đơn sau 17/29 m và người đi đường sau 13/22 m tương ứng Cân bằng/Sắc nét. **Market.java** chọn tối đa 10 quầy trong 32 m sau mỗi 6 m di chuyển. Chỉ hiện quầy trong bán kính 18/27 m. Đổi màu áo bằng uniform trên cùng mesh. Đây là cách tránh tạo thêm vật liệu và lượt vẽ cho màu, mỗi nhân vật gần vẫn có lượt vẽ riêng cho tay và chân.
- **Performance.java** đếm số khung gửi sang OpenGL. Ở Cân bằng, sau ba lần đo dưới 51 FPS, giảm lần lượt từ 960 × 540 xuống 840 × 472 rồi 720 × 405 hoặc thấp hơn tùy tỉ lệ màn hình. Sau 18 lần đạt 59 FPS, thử nâng một mức. HUD giữ độ phân giải màn hình.
- **Lite/test.sh** kiểm tra mô phỏng và ghi số tam giác, lệnh vẽ hình học. Thêm tối đa hai lượt vẽ cho trời và hiệu ứng. Đây là số liệu theo góc nhìn mẫu.

## Chuẩn bị quầy hàng GLB

Bản này dùng Blender và hình học dựng bằng Python. Có thể thay riêng quầy ăn, đồ uống, hàng khô bằng mô hình có quyền sử dụng. Dùng GLB tĩnh, không chứa người hay đèn lồng gắn rời, không xương, tối đa 4.000 tam giác, texture màu nhúng tối đa 2K, mặt trước nhìn về −Y trong Blender. Kiểm tra quyền đăng công khai trước khi đưa tài nguyên lên kho. Ví dụ chuyển quầy ăn từ thư mục gốc

```sh
blender -b --python-exit-code 2 -P Art/convert_prop.py -- /path/to/stall.glb Art/Props/Stand0.bin
bash Lite/test.sh
bash Lite/build.sh
```

Stand1 dùng cho đồ uống, Stand2 cho hàng khô. Bộ chuyển lấy màu ở tâm tam giác từ Base Color có liên kết trực tiếp tới Image Texture hoặc dùng màu vật liệu. Giới hạn kích thước 2,24 × 1,09 × 2,34 m. Mỗi tệp .bin tối đa 120.000 byte. Chỉ đưa .bin và thông tin giấy phép vào kho. Bộ chuyển này chưa hỗ trợ rig, animation hay toàn bộ vật liệu PBR của Tripo. Khi thiếu tệp, trình build tự dùng quầy mặc định.
