extends Node
## SkeletonIK3D vẫn dùng được ở Godot 4.3. Hai tay giải sau khớp thân.
@export var camera: Camera3D
@export var actor: CharacterBody3D
@export var ray: RayCast3D
@export var muzzle: Node3D
@export var flash: GPUParticles3D
@export var torso: SkeletonIK3D
@export var left: SkeletonIK3D
@export var right: SkeletonIK3D
@export var chest_goal: Node3D
@export var left_goal: Node3D
@export var right_goal: Node3D
var weight:=0.
var cooldown:=0.
var interval:=.17
var shots:=0
var impacted:=false
var endpoint:=Vector3.ZERO
var marks: Array[MeshInstance3D]=[]
var cursor:=0

func _ready():
    ray.enabled=false
    ray.add_exception(actor)
    for ik in [torso,left,right]:
        if ik:
            ik.influence=0.
            ik.start()
    var shape:=QuadMesh.new()
    shape.size=Vector2(.062,.062)
    var m:=StandardMaterial3D.new()
    m.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
    m.albedo_color=Color("251f19")
    m.cull_mode=BaseMaterial3D.CULL_DISABLED
    shape.material=m
    for i in 20:
        var hole:=MeshInstance3D.new()
        hole.mesh=shape
        hole.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
        actor.add_child.call_deferred(hole)
        hole.top_level=true
        hole.hide()
        marks.append(hole)

func tick(dt:float,aiming:bool,fire:bool):
    weight=lerpf(weight,1. if aiming else 0.,1.-exp(-14.*dt))
    cooldown-=dt
    for ik in [torso,left,right]:
        if ik:ik.influence=weight
    if !aiming:return
    var center:=camera.get_viewport().get_visible_rect().size*.5
    var start:=camera.project_ray_origin(center)
    var dir:=camera.project_ray_normal(center)
    ray.global_position=start
    ray.target_position=ray.to_local(start+dir*110.)
    ray.force_raycast_update()
    var point:=ray.get_collision_point() if ray.is_colliding() else start+dir*110.
    var basis:=camera.global_basis
    var pivot:=actor.global_position+Vector3.UP*1.42
    var forward:=(point-pivot).normalized()
    chest_goal.global_position=pivot+forward*.26
    right_goal.global_position=pivot+basis.x*.17+forward*.41
    left_goal.global_position=pivot+basis.x*.065+forward*.61
    for target in [chest_goal,right_goal,left_goal]:target.global_basis=basis
    if !fire or cooldown>0.:return
    cooldown=interval
    shots+=1
    impacted=false
    endpoint=point
    flash.restart()
    flash.emitting=true
    get_tree().call_group("pedestrians","gunshot",actor.global_position)
    # Tia thứ hai kiểm tra vật cản giữa nòng và đích khi đứng sát tường.
    var offset:=point-muzzle.global_position
    if offset.dot(dir)<0.:return
    var shot:=PhysicsRayQueryParameters3D.create(muzzle.global_position,point+offset.normalized()*.05,ray.collision_mask,[actor.get_rid()])
    var hit:=actor.get_world_3d().direct_space_state.intersect_ray(shot)
    if hit.is_empty():return
    endpoint=hit.position
    var obj:Node=hit.collider
    var impulse:=offset.normalized()*25.
    var parent:=obj
    while parent:
        var limp:=parent.get_node_or_null("Limp")
        if limp and limp.has_method("hit"):
            impacted=true
            limp.hit(impulse,obj as PhysicalBone3D)
            return
        parent=parent.get_parent()
    if obj is RigidBody3D:
        obj.apply_impulse(impulse,hit.position-obj.global_position)
    elif obj is StaticBody3D:
        var mark:=marks[cursor]
        cursor=(cursor+1)%marks.size()
        mark.show()
        var normal:Vector3=hit.normal
        if normal.is_zero_approx():normal=-dir
        mark.global_position=hit.position+normal*.005
        mark.look_at(mark.global_position+normal,Vector3.RIGHT if absf(normal.y)>.95 else Vector3.UP)
