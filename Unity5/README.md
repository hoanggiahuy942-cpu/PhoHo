# Phố Hồ cho Unity 5.6.7f1

Dự án dùng Built-in Render Pipeline, OpenGL ES 3 và mô hình Blender từ Phố Hồ. Nó có nhân vật Nam, mô tô, ô tô, nhiệm vụ của Mai, mua bánh mì ở quầy cô Hạnh, giao hàng và bản đồ Phố cổ rút gọn. Các hệ thống vật lý và bắn súng trong bản Godot thuộc dự án khác.

## Chơi hoặc xuất Android trên máy có Unity 5.6

1. Giải nén artifact **PhoHo-Unity5-Project**, mở thư mục có Assets và ProjectSettings bằng Unity 5.6.7f1 đã kích hoạt. Chờ nhập tài nguyên rồi nhấn Play trong scene trống.
2. Chọn bắt đầu, kéo cần trái để đi, vuốt xoay camera, gặp Mai để nhận nhiệm vụ. Tới xe rồi chọn LÊN XE. Kéo cần trái để lái và giữ GA, PHANH hoặc LÙI.
3. Để xuất APK thử nghiệm, cần Android Build Support cùng bản Editor, JDK 8 và bộ Android SDK tương thích Unity 5.6. Đặt đường dẫn trong External Tools, chuyển Build Settings sang Android rồi chọn **Pho Ho → Android 5.6**. APK nằm ở thư mục dự án.
4. Unity 5.6 là bản cũ dùng ARMv7. Cần điện thoại hỗ trợ ứng dụng 32 bit. Chưa xác nhận khả năng chạy của bản Unity trên Vivo Y21.

## Dựng lại từ kho

- Mã nguồn nằm trong Assets/Scripts ở gốc kho, dùng ký hiệu UNITY56_PORT. Dự án gốc vẫn dùng Unity 6 và URP. Không mở trực tiếp thư mục gốc bằng Unity 5.
- Dùng Blender 4.3 chạy `blender -b Art/PhoHo.blend --python-exit-code 1 -P Art/export.py` và `blender -b --python-exit-code 1 -P Unity5/cart.py` từ gốc kho khi cần dựng lại thành phố và quầy hàng. Tệp riêng của quầy nằm ở build/Hanh.blend.
- Trên Windows có Visual Studio Build Tools và Python 3, chạy `./Unity5/compile.ps1 -Editor C:\Unity56\Editor` trong PowerShell. Kết quả ở build/Unity56. Roslyn biên dịch C# theo thư viện Mono của Unity 5.6, không cần đổi dự án URP.
- Workflow Unity 5 Android tạo artifact dự án và kiểm tra C#. Xuất APK cần Editor được kích hoạt hợp lệ trên máy build. Không đưa tệp giấy phép vào kho mã nguồn.

Dữ liệu địa lý © OpenStreetMap contributors, ODbL 1.0. https://www.openstreetmap.org/copyright
Giấy phép phông chữ kèm theo trong Font-license.txt.
