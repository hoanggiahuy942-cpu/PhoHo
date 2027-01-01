# Phố Hồ · Tết Hà Nội trên Android

[Bản thử nghiệm 0.12.1](https://github.com/hoanggiahuy942-cpu/PhoHo/releases/tag/godot-0.12.1) dùng Godot 4.7.2 Mobile. Tệp cần tải là **PhoHo-Godot.apk**. Kiến trúc ARM64, ưu tiên Android 11 trở lên và GPU hỗ trợ Vulkan. Bản này có tên gói `vn.phoho.mobile`, cài song song với Phố Hồ Lite. Tiền và thiết lập đồ họa lưu riêng trên thiết bị. Khi cài bản thử nghiệm, chữ ký có thể thay đổi giữa các lần build. Đừng gỡ ứng dụng nếu vẫn cần dữ liệu đã lưu.

## Lượt chơi đầu

- Trong **Phố Tết**, giữ **GA**, kéo cần bên trái để lách qua tám bao lì xì. Phanh trước khi vào cua hoặc đổi xe. Chặng dài 218 m, về đích nhận 20.000 ₫ và thêm 8.000 ₫ mỗi bao. Dừng cạnh xe hàng để mua bánh mì giá 12.000 ₫.
- Vuốt vùng trống để xoay máy quay, vuốt dọc để nâng hạ. Khi buông tay, camera chờ 1,45 giây trước khi bám theo xe đang chạy. Nhấn **C1** để đổi góc thấp, trước mặt, trên cao và cận cảnh. **ẨN** giấu bàn đạp nhưng vẫn nhận chạm tại chỗ cũ.
- Nhấn **HÀ NỘI** để dừng và chọn điểm đến. Thử tìm `hang dao` hoặc `Quảng An`. Có 18 điểm xuất phát. Mỗi tên có một gợi ý vị trí, các đường trùng tên được gộp. Nhấn **ĐỔI XE** khi dừng để chuyển giữa hai màu xe số, xe tay ga và ô tô. Ô tô chỉ có trong chuyến đi Hà Nội.
- Nhấn **HÀ NỘI** rồi chạm nút mức đồ họa. **Tiết kiệm** giảm độ phân giải, tắt MSAA, bóng phản chiếu qua camera phụ, hiệu ứng ống kính và bloom. Hãy thử mức này khi máy nóng hoặc FPS giảm.

![Chọn điểm đến](DiaDiemGodot.png)

## Phạm vi mô phỏng

Bản Godot tập trung vào lái xe, đua nhặt lì xì, người bán bánh mì và khám phá đường. Người đi bộ và xe nền có chuyển động đơn giản. Chưa chuyển các chương truyện, xuống xe đi bộ, giao hàng, truy đuổi và hệ tương tác NPC của Lite sang Godot. Bóng dáng, quần áo, nhà cửa, ngõ Tết và xe là mô hình cách điệu. Không dùng credit Tripo. Ảnh chụp từ renderer Vulkan Mobile trên máy tính dùng Mesa, không đo hiệu năng điện thoại. Mục tiêu 60 FPS tương đương 16,7 ms mỗi khung hình.

| Thành phần | Cách triển khai |
| --- | --- |
| Ánh sáng | Sky shader hồng cam, mặt trời #FFCF96 năng lượng 1,68, môi trường #C6CBEF mức 0,76, ACES phơi sáng 0,91. Sương ngõ Tết 0,012 và thành phố 0,0075. |
| Công trình | Vữa cũ lấy mẫu nhiều tỷ lệ. Atlas Nang chứa nắng, ánh sáng hắt một lần và che khuất bầu trời gần chân tường. Ánh sáng môi trường nướng có dùng dữ liệu HDRI CC0. |
| Xe và nền đường | Sơn metallic 0,44, roughness 0,19, clearcoat 0,94. Đường ướt trong ngõ dùng nhiễu bề mặt, mặt nạ vết nứt, độ nhám 0,096 tại vũng và camera đối xứng 432 × 243 ở mức Điện ảnh. |
| Ngõ Tết | Dây đèn võng, cờ, xe hàng, ghế, chậu mai theo nhóm MultiMesh. 86 hạt cánh hoa, ánh xuyên cánh giả lập, bloom theo ngưỡng 1,18. |
| Ống kính | Mức Điện ảnh có độ sâu trường ảnh xa từ 15 m và mờ hướng tâm ở mép theo tốc độ. Kỹ thuật này mô phỏng cảm giác tốc độ. Ánh sáng trong sương dùng tán xạ gần đúng. |
| Tải cảnh | Các ô OSM cạnh 128 m, đổi cụm quanh xe sau khoảng 35 m. Khi mở lần đầu Android lưu riêng khoảng 25 MB chỉ mục và dữ liệu ô để đọc ngẫu nhiên. Tám xe nền được tái sử dụng. |

## Dữ liệu mở

© [OpenStreetMap contributors](https://www.openstreetmap.org/copyright), trích từ [Geofabrik Việt Nam](https://download.geofabrik.de/asia/vietnam.html) bản 261230. Cơ sở dữ liệu phái sinh [hanoi.dat.gz](../Art/hanoi.dat.gz), [blocks.dat](../Art/blocks.dat), [starts.dat](../Art/starts.dat), cùng các tệp địa lý sinh ra bởi [prepare.py](../Godot/prepare.py) được cung cấp theo [ODbL 1.0](https://opendatacommons.org/licenses/odbl/1-0/).

Bộ lọc lấy đường theo ranh giới hành chính Hà Nội, quan hệ 1903516. Khoảng 31.330 km tính cả làn song song và lối đi, 1.428.725 đoạn nhỏ, 20.487 chuỗi tên, 221.025 mặt bằng công trình. Chỉ 10.584 công trình có thông tin chiều cao hoặc số tầng. Độ rộng đường thiếu dữ liệu, chiều cao nhà còn lại và các mặt tiền được ước tính. Có khối công trình bị lược bỏ và nhà mô phỏng bổ sung. Nước được giản lược từ các vùng lớn. Bản đồ phẳng, có thể có đoạn rời, chân cầu, đường chồng nhau, cây và nhà sai vị trí. Không dùng game để chỉ đường ngoài thực tế.

Dữ liệu được tạo bằng `Art/hanoi_network.py`, `Art/hanoi_blocks.py` với đối số tệp PBF, rồi `Art/addresses.py`. Khi tạo lại dữ liệu mới, nén `Art/hanoi.dat` thành `Art/hanoi.dat.gz`. Cần PyOsmium và Shapely 2.1 trở lên. Xem [nguồn mô hình và vật liệu CC0](Assets09.md). `Art/wardrobe.py` dùng bộ quần áo và giày MakeHuman từ gói system assets CC0. Godot được phát hành theo [giấy phép MIT và thông báo thư viện](https://godotengine.org/license/).

## Build và kiểm tra

[GitHub Actions](../.github/workflows/mobile.yml) tự dựng tài nguyên trước khi xuất APK. Từ thư mục gốc có thể kiểm tra với Python 3, JDK 17 và Godot 4.7.2.

```sh
bash Lite/test.sh
python3 Godot/prepare.py
godot --headless --path Godot --import
godot --headless --path Godot -- --smoke
godot --headless --path Godot --script res://check_mobile.gd
```

Bài thử thứ nhất kiểm tra điểm xuất phát, Hàng Đào, phanh và phần thưởng. Bài thử thứ hai phát sự kiện chạm đa điểm, ga, lái, phanh, xoay 360°, đổi xe và chọn kết quả tìm không dấu. Cần cả hai thông báo `SMOKE PASS` và `TOUCH PASS`. Sau đó có thể mở Godot/project.godot. Preset Android xuất APK chưa ký, workflow dùng apksigner để ký, kiểm tra và xuất SHA256SUMS. Nếu kho chưa có khóa thử nghiệm cố định, CI tạo khóa tạm cho từng bản.
