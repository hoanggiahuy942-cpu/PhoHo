# Phố Hồ cho Unity 6.7 LTS

1. Giải nén PhoHo-Unity67.zip vào thư mục mới. Ví dụ C:\Games\PhoHo-Unity67.
2. Trong Unity Hub chọn Projects → Add → Add project from disk. Chọn đúng thư mục chứa đồng thời Assets, Packages và ProjectSettings. Nếu thấy một thư mục PhoHo-Unity67 lồng bên trong, vào tiếp một cấp.
3. Chọn Editor 6000.7.x đã cài. Dự án ghi 6000.7.0f1 và dùng URP 17.7.0. Nếu dùng bản vá mới hơn cùng dòng, chọn mở bằng bản đã cài. Cần Internet để tải các gói ở lần đầu.
4. Khi Unity biên dịch xong, chọn File → Open Scene → Assets → PhoHo.unity. Nhấn Play rồi mở tab Game và nhấn Enter. Thành phố và camera được dựng lúc chạy nên cửa sổ Scene có thể trống trước khi nhấn Play.
5. Di chuyển bằng WASD, kéo chuột để xoay góc nhìn, E để lên xe, C đổi góc nhìn, F trò chuyện, J mở nhật ký. Trên điện thoại dùng các nút cảm ứng.

## Nếu gặp lỗi

- Đang ở một dự án khác trong Editor thì quay về Hub để thêm dự án. Open Scene chỉ dùng sau khi mở đúng dự án.
- Nếu Console báo Input System khi đọc UnityEngine.Input, vào Edit → Project Settings → Player → Other Settings → Active Input Handling, chọn Input Manager (Old) rồi khởi động lại Editor.
- Nếu hình bị hồng, kiểm tra Window → Package Management → Package Manager đã tải Universal RP 17.7 rồi chọn Pho Ho → 1 - Configure mobile URP.
- Khi báo lỗi biên dịch, vào Safe Mode và xem dòng đỏ đầu tiên trong Window → General → Console. Không chép DLL từ gói Unity 5 vào Assets.

## Android

Để thử trong Editor chỉ cần Editor. Để xuất APK cài thêm Android Build Support cùng SDK, NDK và OpenJDK cho đúng bản Editor, chọn File → Build Profiles → Android → Switch Platform, sau đó Pho Ho → Build Android APK.

Đây là dự án Unity, có bản đồ rút gọn và quầy cô Hạnh. Bản Godot 0.14.1 có nội dung khác. Dữ liệu bản đồ © OpenStreetMap contributors, ODbL 1.0. https://www.openstreetmap.org/copyright
