# Phố Hồ 0.9 · Tài nguyên bản Android

Bản này chạy ngoại tuyến bằng OpenGL ES 2.0. Các tệp đã rút gọn nằm trong `Art/Faces` và `Art/Materials`. GitHub Actions chỉ cần Python tiêu chuẩn để đóng gói chúng. Không cần tài khoản Tripo, token, tải mô hình hay mua credit.

## Từ ảnh tham khảo đến cảnh 3D

- Tạ Hiện có cửa gỗ xanh, tường trát ố, cửa chớp, máy điều hòa, mái hiên, thực đơn, ghế nhựa và bàn thấp. Người bán có thể giao dịch. Các cặp khách ngồi ăn là chi tiết tĩnh của bàn. Tên quán và thực đơn là hư cấu.
- Khu hồ có đảo cỏ, ba tầng tháp, cửa vòm, lan can, bóng tháp, tán cây ở tiền cảnh và dải cây xa. Hình ảnh trên hồ dùng một lượt vẽ tháp đối xứng với nhiễu gợn nước. Ở mức Cân bằng, bóng tháp chỉ xuất hiện trong góc **Tháp Rùa**.
- Hai góc nhìn được dựng trong thế giới chơi được. Ảnh tham khảo không được dùng làm hình nền, đưa vào APK hay đăng lên kho. Bố cục, tỷ lệ và mô hình là ước lệ. Xem [phạm vi OSM](Hanoi.md).
- `Lite/cast.py` ráp đầu, tóc, cổ áo, tay và trang phục. Nam có 10.657 tam giác khi đi bộ. `Lite/motors.py` dựng thân xe theo mặt cắt, kính, cột kính, gương, vành, lốp và cụm đèn. Xe và biển số trong game chỉ mang tính minh họa.
- `Lite/scenery.py` ghép hình học tĩnh trước khi xuất. `Lite/Frame.java` chọn chi tiết theo khoảng cách. `Lite/street.vert` chuyển mã vật liệu ở byte cuối mỗi đỉnh sang thuộc tính cho `Lite/street.frag`. Tám bộ lấy mẫu dùng cho bóng nền, độ nhám và pháp tuyến, cubemap, đường, đá lát, tường, tán lá và biển. Trên thiết bị chỉ hỗ trợ tám bộ lấy mẫu fragment, muốn thêm texture cần ghép atlas hoặc thay một texture sẵn có.

## Nguồn và quyền sử dụng

### MakeHuman Community

Đầu nhân vật dùng dữ liệu [base.obj](https://github.com/makehumancommunity/makehuman/blob/master/makehuman/data/3dobjs/base.obj), [asian-male-young.target](https://github.com/makehumancommunity/makehuman/blob/master/makehuman/data/targets/macrodetails/asian-male-young.target), [asian-female-young.target](https://github.com/makehumancommunity/makehuman/blob/master/makehuman/data/targets/macrodetails/asian-female-young.target) và màu da từ [MakeHuman System Assets CC0](https://static.makehumancommunity.org/assets/assetpacks/makehuman_system_assets.html). Cảm ơn Manuel Bastioni, Data Collection AB, Joel Palmius, Jonas Hauquier và cộng đồng MakeHuman. Giấy phép dữ liệu [CC0](https://creativecommons.org/publicdomain/zero/1.0/).

Đặt các tệp trên lần lượt thành `base.obj`, `male.target`, `female.target` cùng [gói dữ liệu](https://files.makehumancommunity.org/asset_packs/makehuman_system_assets/makehuman_system_assets_cc0.zip) tên `sys.zip` trong thư mục nguồn ngoài kho. Blender 4.3 cắt riêng phần đầu, giảm tam giác, đọc UV trong bộ da young_asian, nướng màu và ánh sáng lên đỉnh. Kết quả là Nam 2.759, Man 651, Woman 711 tam giác trước khi thêm tóc, mắt và phụ kiện. Không đóng gói tệp gốc hoặc phần mềm MakeHuman.

### Poly Haven

Các tài nguyên dưới đây dùng [CC0 của Poly Haven](https://polyhaven.com/license). Dùng bản 1K, đổi tên tệp nguồn trước khi chạy script.

| Trang tài nguyên | Tệp cục bộ | Cách dùng |
| --- | --- | --- |
| [Asphalt 02](https://polyhaven.com/a/asphalt_02) | asphalt_02.jpg | Màu nhựa đường |
| [Cobblestone Floor 05](https://polyhaven.com/a/cobblestone_floor_05) | cobblestone_floor_05.jpg | Màu đá lát Tạ Hiện |
| [Worn Mossy Plasterwall](https://polyhaven.com/a/worn_mossy_plasterwall) | worn_mossy_plasterwall.jpg | Bề mặt tường, đá cũ |
| [Jacaranda Tree](https://polyhaven.com/a/jacaranda_tree) | leaves_diff.jpg, leaves_alpha.jpg | Chỉ màu lá và mặt nạ alpha |
| [Modern Evening Street](https://polyhaven.com/a/modern_evening_street) | light.hdr | Ảnh môi trường tĩnh, 6 mặt RGB 64 × 64 |

Các ảnh bề mặt được thu về 512 × 512. Biển chữ Việt do `Art/signs.py` vẽ lên một atlas 1024 × 1024 bằng DejaVu Sans Bold, xem [giấy phép phông](../Art/Font-license.txt).

## Tạo lại tài nguyên khi cần

Chạy từ thư mục gốc với Blender, ImageMagick và Pillow. Thay đường dẫn ví dụ bằng thư mục nguồn. Có thể đặt biến PHO_FONT để chọn đường dẫn tệp DejaVuSans-Bold.ttf.

```sh
blender -b --python-exit-code 2 -P Art/faces.py -- /path/to/source
python3 Art/materials.py /path/to/source
python3 Art/signs.py
bash Lite/test.sh
bash Lite/build.sh
```

Trong kiểm thử 16:9, điểm đầu ở hồ có 76 lượt vẽ hình học và 65.785 tam giác ở mức Cân bằng, 124 lượt và 106.060 tam giác ở mức Sắc nét. Hàng Đào lần lượt là 78 lượt và 39.751 tam giác, 124 lượt và 58.097 tam giác. Đây là số đếm từ danh sách vẽ, chưa gồm trời, hiệu ứng và HUD. Tốc độ thực tế cần đo trên thiết bị.
