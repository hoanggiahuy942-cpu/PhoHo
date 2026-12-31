# Nhà xe Phố Hồ 0.10

## Chọn xe bằng điện thoại

1. Vào phố hoặc tiếp tục chơi. Khi đi bộ ở khu hồ, chạm **NHÀ XE** cạnh nút Tháp Rùa. Nếu bạn đang ở Phố cổ, bấm **Về hồ**. Xuống xe, hoàn thành đơn giao hàng, nhiệm vụ tính giờ hoặc thoát truy đuổi trước khi mở.
2. Dùng mũi tên hoặc ba nút màu để chọn Wave Alpha xanh ngọc, Wave Alpha đen hoặc Air Blade bạc đỏ. Vuốt ngang để xoay, vuốt dọc để xem từ trên xuống. Chạm lại màu để về góc mặc định.
3. **Về phố** hủy lựa chọn và khôi phục màn chơi. **Lái xe** đưa chiếc xe đang chọn tới chỗ trống gần người chơi và đưa Nam lên xe. Nếu không có chỗ, đi bộ ra đoạn đường rộng rồi thử lại. Việc chọn xe không trừ tiền.
4. Dùng tay trái đánh lái, tay phải giữ **GA** hoặc **PHANH**. Giữ **LÙI** để lùi. Dừng hẳn và chọn **Phố cổ** để lái chính xe này trong khu Hàng Đào.

Ba lựa chọn này dùng lại xe đang đỗ trong bản đồ. Wave xanh còn có ở Hàng Đào. Bãi xe của Mai vẫn có Vision, Wave Alpha xanh, Cub 50, Exciter và Air Blade. Màu xe trong Nhà xe không mở thêm phương tiện vào tổng số 19 xe của khu hồ.

## Mô hình và hiệu năng

Hình dáng được dựng thủ công theo tỷ lệ ảnh nhìn ngang và ảnh góc chéo. Hình học và tem được tạo trong [Lite/bikes.py](../Lite/bikes.py). Các ảnh tham khảo không được đưa vào kho hoặc APK. Đây là mô hình minh họa với biển số hư cấu, không phải dữ liệu kỹ thuật của hãng.

| Chi tiết | Wave xanh / đen | Air Blade bạc đỏ |
| --- | --- | --- |
| Bánh | 36 căm đan chéo, bán kính 286 mm | 5 chấu đúc, bán kính 264 mm |
| Khoảng cách trục trong game | 1,225 m | 1,29 m |
| Thân và hai bánh ở gần | 10.270 tam giác | 10.206 tam giác |
| Bản gộp ở tầm trung | 3.024 tam giác | 3.342 tam giác |
| Tốc độ tối đa trước khi nâng cấp trong game | 18 m/s | 20 m/s |

- Bản xem xe dùng bốn lượt vẽ hình học cho sàn, thân và hai bánh, cộng nền và lớp giao diện. Ánh phản chiếu đèn phòng trên sơn, bóng sàn và bóng dưới lốp do shader tính, không dùng ray tracing.
- Xe đang lái và xe sát camera dùng hai bánh tách rời. Tốc độ quay bằng vận tốc mô phỏng chia cho bán kính. Nghiêng thân và người lái cùng chiều khi cua. Đèn phanh và đèn pha có điểm đặt riêng trên từng kiểu xe.
- Xe nền chuyển sang bản gộp sau khoảng 3,46 m ở Cân bằng và 5,48 m ở Sắc nét. Bản gộp dùng bánh tĩnh. Sau 17 m hoặc 29 m tùy cấu hình, xe máy chuyển sang mô hình xa dùng chung.
- Mở Nhà xe sẽ tạm dừng đồng hồ của thành phố. Khi ra, thời tiết và nhiệm vụ vẫn giữ nguyên. Góc camera chuyển sang gần nếu lên xe.
- Từ thư mục gốc, chạy `bash Lite/test.sh` để kiểm tra mô phỏng Java và `bash Lite/build.sh` để tạo APK. Không cần Blender hay Tripo cho bước này. Cần thử thêm trên GPU điện thoại thật để đánh giá hiệu năng.
