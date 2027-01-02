# Tích hợp GLB và vật lý cho Phố Hồ trên Android

[Bản Android 0.14](Godot.md) đã tích hợp bốn hệ thống dưới đây ở Quảng trường. Các mục tiếp theo hướng dẫn cách chuyển sang nhân vật GLB tùy chỉnh.

- [square_world.gd](../Godot/mobile/square_world.gd) tạo lớp va chạm cho cảnh tĩnh (1), NPC (2), ô tô (4), xương (8) và ranh giới ô tô (16). Ba vùng dẫn đường phục vụ 16 [khách bộ hành](../Godot/mobile/pedestrian.gd). Bộ tránh nhau bật trong phạm vi 22 m cho NPC hoạt động. Ngoài khung hình, chỉ xử lý người ở gần hoặc đang chạy trốn trong bán kính 34 m.
- [street_rig.gd](../Godot/mobile/street_rig.gd) nối các lưới MakeHuman đã nướng với năm xương vật lý qua [limp.gd](../Godot/mobile/limp.gd). Chỉ cấp phát khung xương khi ngã lần đầu, tái sử dụng sau khi hồi phục. Đây là mô hình đơn giản, khuỷu và gối chưa có thân vật lý riêng.
- [shoulder.gd](../Godot/mobile/shoulder.gd) thu góc nhìn từ 54° xuống 39°, dịch ngang 0,51 m, tính vị trí hai tay bằng độ dài hai đoạn và góc uốn shader. [aim.gd](../Godot/mobile/aim.gd) kiểm tra tia từ camera và đoạn từ nòng đến đích, dùng lại tối đa 20 dấu đạn.
- [car.gd](../Godot/mobile/car.gd) dùng VehicleBody3D, bốn bánh và SpringArm3D. [quay.py](../Godot/quay.py) tách vành, lốp và vỏ khi đóng gói. [plaza.gd](../Godot/plaza.gd) chuyển camera trong 0,4 giây, ưu tiên cửa trái. Xe máy và chế độ đường OSM dùng điều khiển giản lược.

Chưa có tệp GLB của bạn để xác nhận tên xương, lớp hoạt ảnh, trục tay và tỉ lệ. Đã thử bằng Godot 4.7.2 Mobile, Vulkan, khung ngang 1280 × 720, stretch canvas_items, aspect expand.

## 1. Dựng nhân vật và bộ điều khiển trước

Tạo scene riêng để không thay phần chơi hiện tại. Lưu model tại `res://characters/player.glb`. Tạo scene kế thừa và thêm các node như dưới. Mỗi tên bên trái là tên gợi ý. Tên **Limp** cần giữ nguyên. Thiết lập các biến export bằng cách kéo node tương ứng vào Inspector.

```text
World (Node3D)
  WorldEnvironment
  Sun (DirectionalLight3D)
  Floor (StaticBody3D + CollisionShape3D)
  Player (CharacterBody3D, mobile/driver.gd)
    Capsule (CollisionShape3D)
    Visual (Node3D)
      PlayerGLB
        AnimationPlayer
        Armature
          Skeleton3D
            PhysicalBoneSimulator3D
              PhysicalBone3D × 11
            SpineIK (SkeletonIK3D)
            LeftIK (SkeletonIK3D)
            RightIK (SkeletonIK3D)
            Hand (BoneAttachment3D)
              Prop (Node3D)
                Muzzle (Marker3D)
                  Flash (GPUParticles3D)
    AnimationTree
    Limp (Node, mobile/limp.gd)
    Boom (SpringArm3D)
    Camera3D
    Combat (Node, mobile/aim.gd)
      RayCast3D
      ChestGoal, LeftGoal, RightGoal (Marker3D)
  CanvasLayer
    Pad (Control, mobile/pad.gd)
  NavigationRegion3D
  Waypoints (Node3D + các Marker3D)
  NPC (CharacterBody3D, mobile/pedestrian.gd)
  Taxi (VehicleBody3D, mobile/car.gd)
  Stream (Node3D, mobile/stream.gd)
```

- Đặt 1 đơn vị bằng 1 m. Gốc Player ở chân. CapsuleShape3D radius 0,31 m, height 1,78 m, tâm Y 0,89 m. Floor nằm trên **layer số 1**, Player và NPC layer 2, xe layer 3, xương layer 4. Mask nhân vật chọn 1, 2, 3. Xe chọn 1, 2, 3, 4. Xương chọn 1 và 3, loại trừ cặp xương sát nhau. Giữ scale node vật lý bằng 1.
- Nhân vật nhìn dọc −Z. Nếu ngược, xoay PlayerGLB 180° quanh Y, giữ Visual ở 0°. Đặt Boom tại (0, 1.48, 0), mask 1, sphere bán kính 0,17 m, margin 0,08 m. Đặt camera làm con trực tiếp của Player. Script dùng hit_length của cần và một camera duy nhất để chuyển cảnh. Gán **actor** của Pad tới Player. Pad xử lý từng ID ngón tay nên có thể giữ cần, ngắm, bắn và vuốt cùng lúc.
- Trong [driver.gd](../Godot/mobile/driver.gd), gán visual, capsule, boom, camera, clips, tree, ragdoll và combat. Tắt autoplay của AnimationPlayer. Bật vòng lặp cho bốn clip, chuyển về in-place, loại bỏ chuyển vị ngang của root để tránh di chuyển hai lần. Sửa **names** nếu clip có tiền tố thư viện.
- Mã tự tạo AnimationTree với gốc AnimationNodeBlendSpace2D. Các điểm theo thứ tự Idle (0,0), Walk (1,0), Run (1,1), Sprint (0,1). Hai tam giác 012 và 023. Vận tốc ngang đi qua các mốc 0, 1,7, 4,3 và 7 m/s dọc theo ba cạnh. Tốc độ ở đây không biểu diễn hướng bước ngang. Kéo cần nhẹ để đi bộ, hết cần để chạy, giữ thêm CHẠY để nước rút. Hệ số xoay là 1 − exp(−14 × dt), tránh lệ thuộc tốc độ khung hình. Nếu chỉ có bốn clip tiến, lúc ngắm và đi ngang chân có thể trượt. Thêm clip trái, phải và lùi trước khi chuyển sang blend định hướng.

## 2. Ragdoll, đứng lại và bàn tay

1. Chọn Skeleton3D, dùng menu tạo Physical Skeleton. Giữ hông, thân dưới, đầu và hai cặp tay trên, tay dưới, đùi, cẳng chân. Xóa xương vật lý ở tóc và ngón. Căn capsule theo chiều xương, tránh xuyên nhau ngay ở pose nghỉ. Đặt hông khoảng 10 kg, thân 16 kg, đầu 4 kg, đùi 6 kg, cẳng chân 4 kg, cánh tay 2,5 kg, cẳng tay 1,5 kg.
2. Dùng ConeTwist ở vai và hông, Hinge ở đầu gối và khuỷu. Đặt trục bản lề theo model. Bắt đầu với gối 0–125°, khuỷu 0–135°, đảo dấu nếu khớp gập ngược. Giới hạn swing vai 55° và twist 30°. Chỉ bật mô phỏng khi ngã, giới hạn khoảng hai người gần camera cùng lúc trên máy yếu.
3. Trong [limp.gd](../Godot/mobile/limp.gd), gán actor, capsule, simulator, hips và tree. Với NPC dùng AnimationPlayer, để tree trống. Nút NGÃ hoặc R, lực bắn và va chạm có vận tốc theo pháp tuyến ≥ 8,5 m/s kích hoạt mô phỏng. Sau 3 giây mã dò sàn dưới hông và trộn ảnh hưởng vật lý về 0 trong 0,55 giây. Có thể gán recover_clip với GetUp không lặp. Nếu chỉ có bốn clip ban đầu thì đây là chuyển dần về dáng đứng, chưa có động tác chống tay đứng dậy. Kiểm tra riêng khi nằm sấp, sát tường và trên dốc.
4. Với [aim.gd](../Godot/mobile/aim.gd), gán actor, camera, ray, muzzle, flash cùng ba IK và ba goal. Đặt ba SkeletonIK3D dưới Skeleton3D, theo thứ tự cột sống trước rồi hai tay. Root/tip tương ứng là spine_01 → chest, upper_arm.L → hand.L và upper_arm.R → hand.R. Chọn đúng tên thực tế. Đặt target_node từng IK trỏ tới Marker3D tương ứng ở Combat, ngoài nhánh xương. Dùng magnet phía sau và ra ngoài 0,3 m để ổn định khuỷu. Khởi đầu tắt Override Tip Basis nếu trục tay khác trục camera. Căn lại offset mục tiêu để hai bàn tay bám báng và thân đạo cụ. Dùng SkeletonIK3D để hỗ trợ 4.3, API này đã bị đánh dấu deprecated ở các bản mới.
5. Gắn Prop vào xương tay phải bằng BoneAttachment3D. Flash dùng One Shot, Amount 6, Lifetime 0,055 s, Explosiveness 1, draw pass QuadMesh 4 cm billboard, unshaded màu cam #FFBD72 và additive. Đặt RayCast3D mask 1–4. Giữ NGẮM rồi chạm BẮN, hoặc chuột phải và trái khi thử. Ray tâm màn hình chọn đích, ray thứ hai từ nòng kiểm tra tường chắn. Mã xoay nhân vật khi ngắm, giảm FOV 62° xuống 39°, giữ tối đa 20 vết trúng và dùng apply_impulse với rigid body hoặc xương. Pool hiện chỉ đánh dấu tường tĩnh. Không dùng raycast mỗi khung khi không ngắm.

## 3. Taxi vật lý và chuyển điều khiển

Tạo VehicleBody3D với CollisionShape3D là hộp 1,76 × 1,12 × 3,8 m, tâm Y 0,51 m, model và bốn VehicleWheel3D làm con trực tiếp. Bánh không đặt dưới mesh. [car.gd](../Godot/mobile/car.gd) coi đầu xe là +Z. Đặt gốc xe cao khoảng 0,43 m so với sàn.

| Node | Vị trí khởi điểm (m) |
| --- | --- |
| FrontLeft, FrontRight | (−0,80 / +0,80, 0,12, +1,25) |
| RearLeft, RearRight | (−0,80 / +0,80, 0,12, −1,25) |
| Door (Marker3D) | (−1,41, 0,05, 0) cạnh cửa người lái, đổi dấu X nếu model ngược |
| Boom (SpringArm3D) | (0, 1,55, 0), dài 5,6 m, mask 1 |

Gán bốn bánh, door và boom. Khối lượng 1.280 kg, bán kính bánh 0,335 m, rest length 0,19 m, travel 0,16 m, stiffness 38, damping 2,8/3,9, max force 8.500 N mỗi bánh. Hai bánh trước lái, hai bánh sau truyền lực. Gia tốc được điều khiển qua engine_force tới 3.650, lùi 2.100, phanh 32, phanh tay 46 ở bánh sau. Độ bám sau chuyển 3,8 → 1,48 khi giữ TRƯỢT và phục hồi dần khi nhả. Đây là cấu hình thử, cần đo quãng phanh và bán kính quay theo khối lượng thật của model.

Đến cách cửa dưới 2,05 m khi xe gần dừng rồi bấm LÊN XE hoặc F. Camera chuyển sang cần xe, Player ẩn và tắt va chạm. Bấm XUỐNG hoặc F khi vận tốc dưới 0,65 m/s. Nếu ngay cửa thiếu sàn hoặc bị chặn, nhân vật ở lại. Đưa xe ra chỗ thoáng và thử lại. Chỉ xử lý xe trống. VehicleBody3D bốn bánh không dùng làm xe máy hai bánh.

## 4. NPC, né nhau và phản ứng

- Bake NavigationMesh trên vỉa hè tĩnh. Bán kính agent 0,32 m, height 1,8 m, step 0,22 m, max slope 37°. Để lề rộng ít nhất 1,5 m nếu hai người đi ngược chiều. Nối lối sang đường bằng NavigationLink3D. Không bake lại cả phố khi xe đi qua.
- NPC gồm Capsule, Visual với AnimationPlayer, NavigationAgent3D, VisibleOnScreenNotifier3D và Limp tùy chọn. AABB của notifier khoảng (−0,5,0,−0,5) cỡ (1,2,1). Gán points là Marker3D cùng vùng liên thông. Trong [pedestrian.gd](../Godot/mobile/pedestrian.gd), IDLE phát Phone hoặc Talk, thiếu thì dùng Idle. WALK chọn điểm khác, tốc độ 1,1–1,65 m/s. PANIC chọn phía xa mối nguy, tốc độ 4,8 m/s trong tối đa 4 s.
- Nhóm pedestrians nhận sự kiện gunshot trong 32 m. Kiểm tra hướng và khoảng cách dự kiến của xe mỗi 0,23 s. Né động trong 22 m, tối đa 5 láng giềng. Ngoài màn hình và xa hơn 15 m giảm xử lý. Ngoài 55 m dừng điều hướng. Giữ notifier hoạt động để nhận sự kiện hiện lại. Dùng animation LOD cho NPC nền và không mô phỏng ragdoll ngoài vùng gần.

## 5. Da, mắt, tóc và ánh sáng

Dùng [materials.gd](../Godot/mobile/materials.gd) khi nhập GLB, truyền false trên Android. Giữ lại albedo, normal và roughness. Gán theo từng surface, tránh sửa chung tất cả vật liệu dùng chung một tài nguyên.

```gdscript
var tools = preload("res://mobile/materials.gd")
var source = mesh_node.get_active_material(surface_index) as StandardMaterial3D
if source:
    var skin = tools.tune(source, "skin", false)
    mesh_node.set_surface_override_material(surface_index, skin)
```

| Vật liệu | Thiết lập ban đầu |
| --- | --- |
| skin | Metallic 0, specular 0,29, roughness 0,68 hoặc hệ số 0,96 khi có bản đồ, normal 0,62. Mobile dùng rim 0,09 để bắt sáng nhẹ. |
| iris và cornea | Iris ở dưới, roughness 0,39. Giác mạc là lớp cong phía trên, giữ alpha gốc. Roughness 0,075, clearcoat 0,86, độ nhám lớp phủ 0,06. Nếu một mesh chung, chỉ dùng lớp phủ nhẹ, tránh tròng mắt trắng đục. |
| hair | Hai mặt, roughness 0,78, specular 0,27. Android ưu tiên Alpha Scissor 0,43, mipmap và alpha coverage nếu có MSAA. Forward+ có thể thử Alpha Hash Scale 1. Cần texture có alpha. |
| cloth | Roughness 0,93, metallic 0, specular 0,22. |

Dùng sRGB cho albedo, dữ liệu tuyến tính cho roughness và normal. Roughness map gần đen sẽ vẫn bóng dù tăng hệ số, cần nâng mức tối trong map. Không đưa gloss vào kênh roughness khi chưa đảo. Kiểm tra bằng ánh sáng xiên với bloom tắt trước.

Trên **Mobile**, đặt WorldEnvironment → Sky, phản xạ từ Sky, ACES exposure 0,75–1,0. Bắt đầu với nắng #FFDFBE mức 0,93, bóng 2 cascade trong 25–33 m, ambient #C1CADE mức 0,46. Dùng LightmapGI cho kiến trúc tĩnh có UV2. Đặt bake mode Static cho nhà, Dynamic cho nhân vật, tạo điểm lấy mẫu gián tiếp trong ngõ, bake lại sau đổi hình học. Đặt ReflectionProbe loại Once quanh cửa hàng, cỡ 20 × 8 × 20 m, tránh cập nhật liên tục và chồng quá nhiều probe. Không bật SDFGI, VoxelGI hay SSS màn hình trên Android Mobile.

Trên **Forward+** để đối chiếu, truyền true để thử skin mode SSS 0,16. Dùng SDFGI 4 cascade, min cell 0,3–0,5 m cho cảnh ngoài trời, hoặc bake VoxelGI subdivision 128 cho phòng nhỏ. Chỉ thử một phương án mỗi lần. So sánh màu da dưới ánh sáng trắng trước khi áp LUT. Các thông số này không tự bật trong APK.

## 6. Đặt ngân sách theo khung hình

1. Mốc 60 FPS là 16,67 ms. Đo máy thật trong ít nhất 10 phút sau khi máy nóng, ghi cả 1% khung chậm. So cùng một đường qua phố đông, ven hồ và lúc lên xe. Nếu GPU chậm, hạ scale 3D từ 0,85 xuống 0,7 trước rồi thử tắt MSAA, glow và giảm shadow distance. Nếu CPU chậm, đo script và physics trước khi đổi texture.
2. Với GLB, chọn Import → Meshes → Generate LOD rồi Reimport. Đặt Viewport mesh_lod_threshold khoảng 1–2 px và mesh_instance.lod_bias = 1 lúc đầu. LOD tam giác không tự tắt Skeleton3D hay AnimationTree. Để mesh gần visibility_range_end 20 m, bản nhẹ begin 20 m, end 45 m, đặt margin 2–4 m, chọn Fade Mode Disabled để có hysteresis. Xe có thể chia 35/85 m. Tránh crossfade alpha diện rộng.
3. Dùng [batch.gd](../Godot/mobile/batch.gd) cho cây, cột đèn và ghế theo ô 32 m. Một MultiMesh cùng mesh một surface, một vật liệu và một pass có thể vẽ hàng nghìn bản trong một draw call cho pass đó. Bóng, nhiều surface và camera phụ tạo thêm lượt vẽ. Chia ô để culling có tác dụng. Không gom cả thành phố vào một AABB.
4. Đặt [stream.gd](../Godot/mobile/stream.gd) tại gốc thế giới với focus = Player. Tạo các tệp `res://chunks/0_0.tscn`, `1_0.tscn`, `-1_0.tscn` theo ô 96 m, tọa độ cục bộ trong ô. Chọn Export all resources. Bắt đầu với 3 × 3 ô, 2 request đồng thời. Chỉ gọi load_threaded_get khi trạng thái LOADED. Mỗi frame gắn nhiều nhất một scene, dỡ một ô ngoài biên. Instantiate, shader lần đầu và tải GPU vẫn có thể gây giật. Chia nhỏ scene nếu từng ô vượt ngân sách, tải trước va chạm và đừng cho xe chạy vào ô chưa sẵn sàng.
5. Bản 0.14 dùng chỉ mục đường nhị phân riêng. Không đổi tên .dat thành .tscn. Stream này dành cho khu có PackedScene thật, không tự thay bộ đọc OSM. [check_kit.gd](../Godot/check_kit.gd) kiểm tra blend, camera, bắn trúng tường, vật liệu và chuyển xe trên scene tối thiểu với clip trống. Chưa kiểm tra IK, ragdoll, điều hướng trên navmesh riêng của bạn hay hiệu năng máy thật.
