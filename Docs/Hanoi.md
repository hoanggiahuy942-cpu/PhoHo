# Phố Hồ 0.9 · Phố cổ

## Cách vào

Chọn **Vào phố → Phố cổ** khi đang đứng yên ở khu hồ. Nếu đi bộ, có một chiếc Wave Alpha bên phải điểm xuất phát. Từ khu hồ bạn cũng có thể dừng xe rồi chuyển khu để mang xe đó theo. Nút **Về hồ** trả lại vị trí ban đầu. Nhiệm vụ có giờ, giao hàng và truy đuổi phải kết thúc trước khi đổi khu. Đổi khu không làm mất tiến độ truyện chính.

Khi đang đi bộ tự do, chọn **Tạ Hiện** ở Phố cổ hoặc **Tháp Rùa** ở khu hồ. Vuốt ngang để nhìn quanh. **Quay lại** khôi phục vị trí cũ. **Đi bộ ở đây** giữ vị trí máy ảnh làm điểm xuất phát mới. Các góc ngắm cảnh không cộng điểm cho nhiệm vụ.

**Năm góc phố** bắt đầu tại Hàng Đào. Đi qua năm điểm vàng theo thứ tự Hàng Bạc, Tạ Hiện, ngã tư bia, Hàng Buồm và Hàng Ngang để nhận 75.000 đồng trong game. Cột mốc đặt trên nút giao, tên hiển thị trên HUD có thể là một trong hai đường cắt nhau. Nhiệm vụ có thể lặp lại.

Trong APK, chạm bản đồ tròn ở góc trên trái để mở bản đồ lớn. Chạm đường muốn đến để ghim. Nét vàng tính đường theo các đoạn liên thông, khoảng cách cạnh mục tiêu tính theo đường thẳng. Chọn **Theo nhiệm vụ** để hủy ghim. Khi đến ghim, game tự quay lại điểm vàng còn dang dở. Đường dẫn dùng cả lối đi bộ. Ngõ hẹp có thể cần xuống xe. Đây là bản đồ dùng trong trò chơi, không dùng để chỉ đường ngoài đời.

## Dữ liệu và phạm vi

© [OpenStreetMap contributors](https://www.openstreetmap.org/copyright). Cơ sở dữ liệu phái sinh [Art/hoankiem.json](../Art/hoankiem.json) và thông tin địa lý trong [quarter.bytes](../Assets/Resources/quarter.bytes) được cung cấp theo [Open Database License 1.0](https://opendatacommons.org/licenses/odbl/1-0/). Khi phân phối lại bản đồ, giữ ghi công và cung cấp dữ liệu phái sinh theo ODbL. Hình khối và hoạt động do game dựng bổ sung.

Nguồn là [trích đoạn API OpenStreetMap](https://api.openstreetmap.org/api/0.6/map?bbox=105.846,21.032,105.855,21.041) tại khu vực Hoàn Kiếm. Tâm 105,8505° Đông và 21,0365° Bắc được đặt tại x = 1024 m và z = 0. Tọa độ dùng phép chiếu cục bộ gần đúng. Phạm vi cắt mạng đường rộng 930 m, dài 990 m. Có 1.148 đoạn, tổng chiều dài xấp xỉ 26,47 km tính cả các đoạn đường song song. Có 117 tên phân biệt, 28 tên bắt đầu bằng Ngõ hoặc Ngách. 6.833 mã công trình cho ra 6.840 khối sau khi cắt hành lang đường. Một số lối đi không có tên.

Phần này chỉ giữ mạng liên thông với Hàng Đào. Mặt bằng đã đơn giản hóa, bề rộng được ước lượng nếu thiếu dữ liệu. Thiếu số tầng thì chọn theo hạt giống cố định từ mã công trình. Có đường trên cao được chiếu xuống mặt phẳng. Mặt tiền, cửa hàng, mái hiên, vị trí cây, cột điện, xe và người là minh họa. Một số bức tường trống. Xe máy và ô tô chạy nền có giảm tốc, chưa có va chạm vật lý đầy đủ. Va chạm người chơi dựa trên khoảng cách đến tim đường. Không mô phỏng luật một chiều, đèn tín hiệu hoặc nội thất. Khu hồ phục vụ cốt truyện là cảnh cách điệu, Bãi Hạ là bãi biển hư cấu. Các khu có nút chuyển riêng.

## Tái tạo dữ liệu

Không cần tải lại OSM để build APK. Khi cập nhật khu vực, lưu trích đoạn XML cùng phạm vi thành hanoi.osm, cài Shapely từ 2.1 rồi chạy ở thư mục gốc.

```sh
python3 Art/oldquarter.py hanoi.osm
python3 Art/tiles.py
bash Lite/test.sh
bash Lite/build.sh
```

Kiểm tra lại điểm xuất phát, tên đường và tọa độ nhiệm vụ sau khi cập nhật. Trong JSON, mỗi hàng roads gồm chỉ số tên, bề rộng, x đầu, z đầu, x cuối, z cuối. Mỗi hàng blocks gồm số tầng, chỉ số bảng màu, đường bao, tam giác mái và mã OSM. Dữ liệu đóng gói trong quarter.bytes dùng chung cho Unity và APK. Các ô cảnh rộng 48 m. Mặt tiền chi tiết, tầng trên và cây bị ẩn ở khoảng cách xa hơn tùy cấu hình. Phần mô phỏng dùng lưới không gian tra cứu va chạm. APK dựng bóng đổ nền từ dữ liệu công trình khi build. Nhân vật Nam gồm 10.657 tam giác tính cả hai tay, hai chân.
