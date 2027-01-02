extends "res://mobile/limp.gd"
const PAINT=preload("res://mobile/paint.gd")
## Lưới Phố Hồ có thân và bốn chi tách sẵn. Chỉ tạo xương khi ngã lần đầu.
var visual
var rig: Skeleton3D
var pieces: Array
var neutral: Array[Transform3D]=[]
var scale_factor: float
var ready_again:=0.

func bind(body,shape,model):
    name="Limp"
    actor=body
    capsule=shape
    visual=model
    impact_speed=4.7
    pieces=[model.body]+model.arms+model.legs
    scale_factor=absf(model.scale.y)
    body.add_child(self)
    set_process(false)

func refit():
    capsule.shape.height=visual.stature*scale_factor
    capsule.position.y=capsule.shape.height*.5
    if rig:
        rig.queue_free()
        rig=null
        simulator=null
        hips=null

func build():
    rig=Skeleton3D.new()
    actor.add_child(rig)
    simulator=PhysicalBoneSimulator3D.new()
    var anchors=[Vector3.UP*(visual.hip+visual.stature)*.5]
    for side in [-1,1]:anchors.append(Vector3(side*visual.shoulder_width,visual.shoulder,0))
    for side in [-1,1]:anchors.append(Vector3(side*visual.hip_width,visual.hip,0))
    for i in 5:
        rig.add_bone(["Torso","ArmL","ArmR","LegL","LegR"][i])
        if i:rig.set_bone_parent(i,0)
        var p:Vector3=anchors[i] if i==0 else anchors[i]-anchors[0]
        rig.set_bone_rest(i,Transform3D(Basis.IDENTITY,p*scale_factor))
    rig.reset_bone_poses()
    rig.add_child(simulator)
    for i in 5:
        var part=PhysicalBone3D.new()
        part.bone_name=rig.get_bone_name(i)
        part.mass=11. if i==0 else 2. if i<3 else 4.
        part.collision_layer=8
        part.collision_mask=1
        var col=CollisionShape3D.new()
        var shape=CapsuleShape3D.new()
        shape.radius=(.195 if i==0 else .069 if i<3 else .092)*scale_factor
        shape.height=(visual.stature-visual.hip if i==0 else visual.wrist+.15 if i<3 else visual.hip)*scale_factor
        col.shape=shape
        part.add_child(col)
        simulator.add_child(part)
        if i==0:hips=part
        else:
            part.body_offset=Transform3D(Basis.IDENTITY,Vector3.DOWN*shape.height*.5)
            part.joint_type=PhysicalBone3D.JOINT_TYPE_PIN
    simulator.physical_bones_stop_simulation()

func hit(impulse: Vector3, bone: PhysicalBone3D=null):
    if down or ready_again>0.:return
    if !rig:build()
    rig.rotation.y=visual.rotation.y
    rig.reset_bone_poses()
    visual.stride=0.
    visual.pose(0.,0.,0.)
    neutral.clear()
    for piece in pieces:
        neutral.append(piece.transform)
        PAINT.apply(piece,"flex",Vector2.ZERO)
        PAINT.apply(piece,"ankle",0.)
    set_process(true)
    super.hit(impulse,bone)

func _process(dt):
    if !down:
        ready_again=maxf(0.,ready_again-dt)
        if ready_again==0.:set_process(false)
        return
    # Đọc thân vật lý trực tiếp vì Skeleton3D đã trả pose về trạng thái nghỉ
    # sau mỗi lần chạy modifier. Trộn quanh khớp, không nội suy lưới đối xứng.
    for i in 5:
        var part: PhysicalBone3D=simulator.get_child(i)
        var rest=rig.global_transform*rig.get_bone_global_rest(i)
        var pose=part.global_transform*part.body_offset.affine_inverse()
        var joint=rest.interpolate_with(pose,simulator.influence)
        pieces[i].global_transform=joint*rest.affine_inverse()*visual.global_transform*neutral[i]

func restore():
    if down:
        for i in 5:pieces[i].transform=neutral[i]
        ready_again=1.2
    super.restore()
