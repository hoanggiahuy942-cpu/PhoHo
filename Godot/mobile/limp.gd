extends Node
## Dùng chung cho nhân vật chính và NPC. Collision layer 1 = môi trường tĩnh.
@export var actor: CharacterBody3D
@export var capsule: CollisionShape3D
@export var tree: AnimationTree
@export var simulator: PhysicalBoneSimulator3D
@export var hips: PhysicalBone3D
@export var recover_clip: AnimationPlayer
@export var impact_speed := 8.5
var down := false
var layer: int
var mask: int
var generation:=0
var recovery: Tween

func _ready():
    if simulator:
        simulator.physical_bones_stop_simulation()
        simulator.influence=0.

func hit(impulse: Vector3, bone: PhysicalBone3D=null):
    if !is_instance_valid(simulator) or !is_instance_valid(hips):return
    if down:
        if is_instance_valid(bone):bone.apply_impulse(impulse)
        return
    var ticket:=generation
    down=true
    layer=actor.collision_layer
    mask=actor.collision_mask
    actor.velocity=Vector3.ZERO
    actor.collision_layer=0
    actor.collision_mask=0
    capsule.set_deferred("disabled",true)
    if tree:tree.active=false
    simulator.influence=1.
    simulator.physical_bones_start_simulation()
    await get_tree().physics_frame
    if !is_inside_tree() or generation!=ticket:return
    var part:=bone if is_instance_valid(bone) else hips
    part.apply_impulse(impulse)
    await get_tree().create_timer(3.,false,true).timeout
    if !is_inside_tree() or generation!=ticket:return
    # Tìm mặt đất dưới hông và kiểm tra khoảng trống trước khi bật lại capsule.
    var space:=actor.get_world_3d().direct_space_state
    var p:=hips.global_position
    var query:=PhysicsRayQueryParameters3D.create(p+Vector3.UP*.75,p+Vector3.DOWN*3.,1)
    var ground:=space.intersect_ray(query)
    if ground and ground.normal.y>.6:
        var test:=PhysicsShapeQueryParameters3D.new()
        test.shape=capsule.shape
        test.collision_mask=1
        var t:=capsule.global_transform
        t.origin+=ground.position+Vector3.UP*.04-actor.global_position
        test.transform=t
        if space.intersect_shape(test,1).is_empty():
            actor.global_position=ground.position+Vector3.UP*.04
    if recover_clip and recover_clip.has_animation("GetUp"):
        recover_clip.play("GetUp",.1)
    elif tree:tree.active=true
    recovery=create_tween()
    recovery.tween_property(simulator,"influence",0.,.55).set_trans(Tween.TRANS_SINE)
    await recovery.finished
    if generation!=ticket:return
    simulator.physical_bones_stop_simulation()
    if recover_clip and recover_clip.is_playing() and recover_clip.current_animation=="GetUp":
        await get_tree().create_timer(maxf(0.,recover_clip.current_animation_length-recover_clip.current_animation_position),false).timeout
    if tree:tree.active=true
    if generation==ticket:restore()

func restore():
    if !down:return
    generation+=1
    if recovery and recovery.is_running():recovery.kill()
    simulator.physical_bones_stop_simulation()
    simulator.influence=0.
    actor.collision_layer=layer
    actor.collision_mask=mask
    capsule.set_deferred("disabled",false)
    down=false
