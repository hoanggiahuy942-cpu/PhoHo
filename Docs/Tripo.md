# Nam chính · Sơ mi nhiệt đới

## Prompt tạo ảnh cho Tripo3D

Full-body front view of an original Vietnamese man in his late twenties, athletic build, short black hair, neutral expression. Fitted teal tropical shirt with subtle coral palm prints, tailored beige shorts, white sneakers. Relaxed A-pose, arms 40 degrees away from torso, empty hands, straight legs, feet shoulder-width apart. Realistic proportions, visible fingers and shoes, flat neutral studio lighting, no hard shadows, solid light gray background, no props or logos.

## Thiết lập

- Smart Mesh, nhắm khoảng 20.000 tam giác sau khi triangulate. Giữ trong khoảng 15.000–25.000 cho nhân vật chính. Kiểm tra số tam giác trong Unity vì poly và triangle có thể khác nhau.
- Bật PBR Texture. Dùng Albedo 2K, Normal và Roughness 1K nếu có thể chọn riêng. Nếu chỉ có một mức, chọn 1K cho máy yếu hoặc 2K cho cận cảnh. Lưu Albedo ở sRGB, Normal dạng Normal Map, Roughness dạng dữ liệu tuyến tính. Trong URP, Smoothness bằng 1 trừ Roughness.
- Chạy Auto-Rig & Animate, chọn bộ xương người hai chân. Xem trước Idle, Walk và Run tại chỗ, kiểm tra vai, đầu gối và bàn chân. Xuất FBX có xương, texture và animation cho Unity. Dùng GLB khi cần một tệp để xem thử.
- Trong Unity, đặt Rig thành Humanoid và kiểm tra Avatar trước khi gắn Animator. Tạo ba LOD khoảng 20k, 10k, 4k tam giác. Giữ chung tên xương, tư thế gốc và skin weights khi tạo LOD.
- Màu hoàng hôn do môi trường và đèn trong Unity tạo. Kiểm tra ánh sáng trên mặt, sống mũi và vai khi quay nhân vật. Ngân sách mục tiêu 60 FPS tương ứng 16,67 ms mỗi khung hình, cần đo trên máy thật.
