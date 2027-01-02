# Phố Hồ · Hồ Gươm trên Android

## Bản 0.16.0 – Phòng thử đồ May An

Vào **NHIỆM VỤ → MAY AN**, đi thẳng qua cửa và chạm **MAY AN**. Chạm **Nam ⇄** hoặc **Nữ ⇄** để đổi dáng người. Nút **Tóc** chuyển qua bốn kiểu tóc của mỗi dáng. **Xoay** quay 90° mỗi lần. Dáng người và tóc lưu ngay, miễn phí. Thử áo rồi chạm **Mua và mặc** để trả 18k tiền trong game. Mặc lại đồ đã mua không mất tiền. Áo thêu hoa đào lấy cảm hứng từ kiểu cổ đứng, không phải áo dài truyền thống.

![Xem sau lưng trong phòng thử](MayAn.png)

- Người đi bộ, người bán hàng, khách trong quán và người chơi dùng cùng bộ phận cơ thể. Nam cao tham chiếu 1,76 m và nữ 1,64 m trước khi thay đổi chiều cao của NPC. Dữ liệu là hai mẫu HM08, không phải số đo trung bình của người Việt.
- [tailor.py](../Godot/tailor.py) căn đỉnh theo trục đứng từ lòng bàn chân. Mốc nam và nữ lần lượt là mắt 1,644 / 1,532 m, vai 1,389 / 1,301 m, hông 0,922 / 0,838 m, gối 0,494 / 0,461 m và cổ chân 0,072 / 0,070 m. Các mốc lấy từ tâm nhóm joint của MakeHuman sau khi cộng target và chuẩn hóa chiều cao. [cast.gd](../Godot/cast.gd) điều khiển dáng, khớp uốn mềm ở tay chân và tư thế ngồi. Vật lý ngã dùng bộ xương đơn giản năm phần. Đây là mô hình cách điệu, chưa dùng mô phỏng vải hoặc tóc động.
- Dùng `python3 Art/people.py THU_MUC_NGUON --hair` để tạo lại tám lưới tóc CC0 và atlas 1024 × 512 từ [bộ nguồn](Assets09.md). Tóc và áo ngoài tắt khi NPC đi xa quá 19 m, hiện lại dưới 16 m. Xe máy do người chơi điều khiển dùng cùng diện mạo và có thêm mũ bảo hiểm. Tài xế nền và hành khách ngồi sau dùng lưới đơn giản.

### Quán ven hồ

Khi chưa có khóa ký cố định, GitHub tạo mã ứng dụng riêng cho mỗi lần build. Bạn có thể giữ game cũ và dữ liệu của game đó. Không tự chép tiến độ giữa hai ứng dụng.

- Chọn **NHIỆM VỤ** khi đi bộ ở quảng trường. Chạm điểm đến để tới trước cửa rồi bước vào. Bạn cũng có thể tự đi bộ tới sáu quán ở bờ hồ.
- Phở Mai và Cơm Nhà có thực đơn sáng và tối riêng, mỗi quán ba món. Ngồi vào bàn, gọi món rồi ăn. Ăn xong sẽ chạy nhanh hơn trong 150 giây. Chợ bán rau và cam. May An cho mua và mặc lại áo. Cửa hàng vũ khí bán K9 bắn nhanh và cho đổi lại M9 miễn phí.
- Nhiệm vụ đi từ quán phở tới chợ, giao hàng, mua áo rồi chọn một trong hai kết thúc tại ngân hàng. Nhánh cướp ngân hàng có báo động 35 giây. Chạy về điểm hẹn bên đài phun nước để nhận tiền. Nếu bị bảo vệ bắt, ngã hoặc hết giờ, bạn mất túi. Tính năng này là thử thách trong game. Tiền, chương truyện, đồ đã mua và lựa chọn kết thúc lưu trên máy.
- Để bắn khi đi bộ, chạm NGẮM rồi chạm hoặc giữ BẮN. Số cạnh tên súng là số phát đã bắn trong phiên. Vệt sáng, âm thanh và dấu trúng hỗ trợ nhận biết trên màn hình nhỏ. Độ nét cao giới hạn chiều ngang ở 1920 px và tắt nhòe chuyển động. Độ nét vừa giới hạn ở 1056 px. Hai mức độc lập với hiệu ứng Điện ảnh.
- Các cửa hàng và tình tiết là hư cấu trong khu quảng trường. Bản đồ OSM, phố Tết và dự án Unity riêng chưa có các tính năng mới này.

## Bản 0.14.1

[Bản thử nghiệm 0.14.1](https://github.com/hoanggiahuy942-cpu/PhoHo/releases/tag/godot-0.14.1) dùng Godot 4.7.2, cho Android ARM64 và máy ảo x86_64. Mỗi APK có tên gói riêng để giữ lại dữ liệu 0.14. Chỉ bản vượt qua kiểm tra hình ảnh và cảm ứng trên máy ảo Android 12 mới được đưa vào Release.

| Tệp | Biểu tượng trên máy | Đồ họa |
| --- | --- | --- |
| PhoHo-Godot.apk | Phố Hồ GL 0.14.1 | OpenGL ES 3, ưu tiên cho Vivo Y21. Tắt bóng đổ ở mức Tiết kiệm. |
| PhoHo-Vulkan.apk | Phố Hồ VK 0.14.1 | Vulkan Mobile, giữ bóng ở gần. Chọn Điện ảnh nếu tốc độ và nhiệt độ cho phép. |

Sau biểu tượng, màn hình tải hiển thị B01 (mở cảnh), B02 (đọc mô hình), B03 (dựng quảng trường) và B04 (bật điều khiển). Khi báo lỗi hãy ghi mã và bấm Thử lại. Nếu máy đen ngay trước B01, thử bản GL nếu đang dùng Vulkan và giữ nguyên dữ liệu bản cũ. Cài đặt riêng không tự chuyển dữ liệu.

Quảng trường mở trước. Mạng đường chỉ nạp khi chọn một địa điểm OSM và Phố Tết chỉ được dựng khi vào chặng. GL dùng thuộc tính đỉnh số thực để giữ màu, UV và mã vật liệu. Vulkan dùng RGBA8. Hai bản dùng chung vật liệu tĩnh, chỉ cấp bản riêng cho các bộ phận cần đổi màu, uốn khớp hoặc điều khiển đèn.

## Quảng trường và bờ hồ

![Góc nhìn khi bắt đầu](Play14.jpg)

- Dùng cần bên trái để đi theo hướng camera. Giữ thêm **CHẠY** để chạy. Vuốt phần trống để xoay 360°. Chạm **C1** hai lần để xem mặt nhân vật. **ẨN** giấu điều khiển, **NÚT** hiện lại.
- Đến gần người đi đường rồi bấm **CHÀO**. Đi về phía hàng cây sau lưng lúc bắt đầu để tới quầy bánh mì, ghế nghỉ và bờ hồ.
- Tới gần xe màu xanh và chọn **LÊN XE**. Khi đi xa, chỉ báo mét và mũi tên bên phải chỉ về xe. Dừng hẳn để **XUỐNG XE** hoặc **ĐỔI XE**. Nếu đang ở chỗ chật, hãy di chuyển ra đường rộng.
- Vào **HÀ NỘI → QUẢNG TRƯỜNG** để trở về điểm bắt đầu. Nút **Hồ Gươm** trong lưới 18 địa điểm mở đường phố trên bản đồ OSM, là chế độ lái xe riêng.

## Ngắm, va chạm và lái xe trong Quảng trường

| Ngắm qua vai | Ô tô vật lý |
| --- | --- |
| ![Tâm ngắm và nút bắn](Aim14.jpg) | ![Ga, phanh, lùi và phanh tay](Car14.jpg) |

- Chạm **NGẮM** để đổi sang góc qua vai. Giữ **BẮN** và kéo để rê tâm, đồng thời dùng ngón trái di chuyển. Chọn **HẠ SÚNG** để trở lại. Cảnh có chớp sáng ngắn khi bắn.
- NPC có thể đứng nghỉ, đi dạo, né nhau, chạy khi nghe tiếng súng hoặc gặp xe lao tới. Khi trúng đạn hoặc bị xe người chơi đâm mạnh, NPC ngã rồi đứng dậy. Chạm **NGÃ** để thử với nhân vật chính. Lúc đang nằm, có thể vuốt xoay máy quay. Quá trình hồi phục bắt đầu sau khoảng 3 giây và trộn về tư thế đứng trong 0,55 giây.
- Tới cạnh một trong ba ô tô trống bên dãy phố rồi chọn **LÁI Ô TÔ**. Hoặc lên xe máy xanh, bấm **ĐỔI XE** ba lần khi dừng. Giữ **GA**, kéo cần trái để lái, **PHANH** để dừng, giữ **LÙI** để lùi. Giữ **PHANH TAY** khi đang cua để trượt bánh sau rồi nhả. Dừng hẳn trước khi **XUỐNG XE**. Xe sẽ đỗ lại, nhân vật xuống phía trái nếu đủ chỗ.
- Mạng đường OSM và Phố Tết giữ điều khiển cũ. Quay lại **HÀ NỘI → QUẢNG TRƯỜNG** để dùng các tính năng trên và đặt lại vị trí xe.

## Chạy xe ôm và taxi

1. Bấm **LÊN XE**, dừng xe máy rồi nhấn **XE ÔM**. Để chạy **TAXI**, dừng và bấm **ĐỔI XE** đến ô tô. Cả hai nghề có trong quảng trường và trên bản đồ đường phố.
2. Kiểm tra điểm đón, đích và giá báo trước, bấm **NHẬN CUỐC**. Mũi tên chỉ chặng tiếp theo. Số mét là khoảng cách thẳng tới điểm đón hoặc trả. Khách chờ 120 giây trong thời gian chơi.
3. Phanh trong khoảng 4,2 m, tốc độ không quá 0,32 m/s. Chạm **ĐÓN KHÁCH**, lái tới vòng vàng, dừng và bấm **TRẢ KHÁCH**. Khách xe máy có mũ bảo hiểm. Ô tô kính tối chỉ biểu thị cuốc trên HUD. **HỦY CUỐC** hoặc chuyển khu vực sẽ kết thúc cuốc mà không trả tiền.
4. Xe ôm mở cửa 8.000 ₫, taxi 12.000 ₫, bao gồm 400 m. Phần vượt mức tính lần lượt 5.000 và 14.000 ₫/km, làm tròn nghìn và giới hạn ở giá báo ban đầu. Đây là tiền và giá giả lập. Tiền và số cuốc hoàn thành lưu cục bộ.

![Cuốc xe ôm](Trip13.jpg)

[dispatch.gd](../Godot/dispatch.gd) tìm đường liên thông trên 9 × 9 ô lân cận. Chưa xử lý chiều lưu thông, biển cấm, phân tầng cầu, giá theo thời gian hoặc tự tính lại toàn tuyến. Khi thiếu đường liên thông, chọn một phố lớn. Quảng trường dùng sáu vị trí mô phỏng, quãng đường ngắn nên thường chỉ tính phí mở cửa.

## Phố Tết và bản đồ

- Trong **Phố Tết**, giữ **GA**, kéo cần bên trái để lách qua tám bao lì xì. Phanh trước khi vào cua hoặc đổi xe. Chặng dài 218 m, về đích nhận 20.000 ₫ và thêm 8.000 ₫ mỗi bao. Dừng cạnh xe hàng để mua bánh mì giá 12.000 ₫.
- Vuốt vùng trống để xoay máy quay, vuốt dọc để nâng hạ. Khi buông tay, camera chờ 1,45 giây trước khi bám theo xe đang chạy. Nhấn **C1** để đổi góc thấp, trước mặt, trên cao và cận cảnh. **ẨN** giấu bàn đạp nhưng vẫn nhận chạm tại chỗ cũ.
- Nhấn **HÀ NỘI** để dừng và chọn điểm đến. Thử tìm `hang dao` hoặc `Quảng An`. Có 18 điểm xuất phát. Mỗi tên có một gợi ý vị trí, các đường trùng tên được gộp. Nhấn **ĐỔI XE** khi dừng để chuyển giữa hai màu xe số, xe tay ga và ô tô. Có thể đổi sang ô tô ở quảng trường và trên bản đồ.
- Nhấn **HÀ NỘI** rồi chạm nút mức đồ họa. **Tiết kiệm** tắt MSAA, bóng phản chiếu qua camera phụ, hiệu ứng ống kính và bloom. Hãy thử mức này khi máy nóng hoặc FPS giảm.

![Chọn điểm đến](DiaDiemGodot.png)

## Phạm vi mô phỏng

Khu quảng trường là một cảnh riêng lấy cảm hứng từ Đông Kinh Nghĩa Thục. Vị trí, tỉ lệ, tên hiệu, cầu và đường bờ hồ được cách điệu để đi bộ được trong một cảnh nhỏ. Có 16 khách bộ hành, sáu nhân viên trong dãy quán, hai thực khách, một người bán bánh mì và 10 xe chạy vòng. Xe nền chạy vòng theo đường định sẵn và có thể làm người chơi ngã. Chưa mô phỏng va chạm giữa các xe nền, hư hỏng xe hoặc tử vong. Các nhân vật dùng chung một số khuôn mặt và trang phục. Cử động khuôn mặt còn hạn chế. Chỉ sáu địa điểm của dãy ven hồ có nội thất vào được. Bảo vệ chỉ đuổi khi có báo động ở ngân hàng. Không dùng credit Tripo. Ảnh chụp từ Godot Mobile chạy Vulkan trên Mesa máy tính. Chưa đo 60 FPS trên điện thoại.

| Thành phần | Cách triển khai |
| --- | --- |
| Ánh sáng | Sky shader hồng cam, mặt trời #FFCF96 năng lượng 1,68, môi trường #C6CBEF mức 0,76, ACES phơi sáng 0,91. Sương ngõ Tết 0,012 và thành phố 0,0075. |
| Công trình | Vữa cũ lấy mẫu nhiều tỷ lệ. Atlas Nang chứa nắng, ánh sáng hắt một lần và che khuất bầu trời gần chân tường. Ánh sáng môi trường nướng có dùng dữ liệu HDRI CC0. |
| Xe và nền đường | Sơn metallic 0,44, roughness 0,19, clearcoat 0,94. Đường ướt trong ngõ dùng nhiễu bề mặt, mặt nạ vết nứt, độ nhám 0,096 tại vũng và camera đối xứng 432 × 243 ở mức Điện ảnh. |
| Ngõ Tết | Dây đèn võng, cờ, xe hàng, ghế, chậu mai theo nhóm MultiMesh. 86 hạt cánh hoa, ánh xuyên cánh giả lập, bloom theo ngưỡng 1,18. |
| Ống kính | Tắt mờ chiều sâu. Hiệu ứng mờ nhẹ khi chạy chỉ dùng khi chọn đồng thời Nét vừa và Điện ảnh. Ánh sáng trong sương dùng tán xạ gần đúng. |
| Tải cảnh | Các ô OSM cạnh 128 m, đổi cụm quanh xe sau khoảng 35 m. Khi mở lần đầu Android lưu riêng khoảng 25 MB chỉ mục và dữ liệu ô để đọc ngẫu nhiên. Tám xe nền được tái sử dụng. |

## Mô hình và chuyển động 0.14

- [quay.py](../Godot/quay.py) tạo sẵn đài phun nước, mặt tiền, dãy ban công, quần áo và phụ kiện. [people.py](../Art/people.py) dùng MakeHuman HM08 CC0, tệp hình thể nam/nữ, da young_asian, tóc short02 và bob02, mắt nâu cùng lông mày eyebrow001. Lưới đầu, cổ và cẳng tay được nướng trước, hai atlas WebP lưu màu da và phụ kiện. Tệp đầu vào cho bước đóng gói đã nằm trong kho.
- [cast.gd](../Godot/cast.gd) dùng chung lưới giữa các NPC. Lưới thân đơn giản thay mẫu cận cảnh ở 19 m, trở lại ở 16 m để tránh đổi liên tục. Tầm hiển thị NPC là 34 m. [street.gdshader](../Godot/street.gdshader) uốn đỉnh quanh khuỷu, đầu gối và cổ chân. Màu áo là tham số theo từng nhân vật.
- [plaza.gd](../Godot/plaza.gd) quản lý khách bộ hành, chào hỏi, xe, lên xuống và va chạm với các vùng chặn. Ánh sáng riêng ở quảng trường dùng nắng #FFDFBE mức 0,93, môi trường #C1CADE mức 0,46 và ACES exposure 0,75.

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
godot --headless --path Godot --script res://check_rides.gd
godot --headless --path Godot --script res://check_kit.gd
godot --headless --path Godot --fixed-fps 60 --script res://check_action.gd
```

Bài thử thứ nhất kiểm tra điểm xuất phát, Hàng Đào, phanh và phần thưởng. Bài thử thứ hai kiểm tra đi bộ, lên xuống xe, quầy hàng, va chạm bồn phun, chuyển cảnh, chạm đa điểm, ga, lái, phanh, xoay 360°, đổi xe và chọn kết quả tìm không dấu. Hai bài tiếp theo kiểm tra tính cước và [bộ mã GLB riêng](MobileRig.md) trên scene tối thiểu. Bài thứ năm kiểm tra chuyển động NPC, ngắm, trúng đích, dấu trên bề mặt, xương vật lý, hồi phục, bốn bánh, đổi xe và trở lại sau khi chuyển cảnh. Cần thấy `SMOKE PASS`, `TOUCH PASS`, `RIDES PASS`, `KIT PASS` và `ACTION PASS`. Tham số fixed-fps đặt bước thời gian mô phỏng, không đo tốc độ khung hình. Sau đó có thể mở Godot/project.godot. Preset Android xuất APK chưa ký, workflow dùng apksigner để ký, kiểm tra và xuất SHA256SUMS. Nếu kho chưa có khóa thử nghiệm cố định, CI tạo khóa tạm cho từng bản.

## Kiểm tra Android 12

Ảnh chụp từ [lần kiểm tra OpenGL ES trên máy ảo API 31](https://github.com/hoanggiahuy942-cpu/PhoHo/actions/runs/53277511243) ở độ phân giải 1280 × 640. Cảnh đã lên hình và nút HÀ NỘI nhận thao tác chạm. Bản Vulkan chưa qua kiểm tra trong lần chạy này. Tốc độ khung hình trên Vivo Y21 cần đo trên thiết bị.

| Quảng trường | Sau khi chạm HÀ NỘI |
| --- | --- |
| ![Vào game](Test141.png) | ![Chọn điểm đến](Menu141.png) |
