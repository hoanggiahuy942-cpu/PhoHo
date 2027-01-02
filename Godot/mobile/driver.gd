extends CharacterBody3D
## Gắn vào scene GLB kế thừa. Nhân vật nhìn về -Z, hướng nằm ở Visual.
@export var visual: Node3D
@export var capsule: CollisionShape3D
@export var boom: SpringArm3D
@export var camera: Camera3D
@export var clips: AnimationPlayer
@export var tree: AnimationTree
@export var ragdoll: Node
@export var combat: Node
@export var names:=PackedStringArray(["Idle","Walk","Run","Sprint"])
var car
var yaw:=0.
var pitch:=-.13
var axis:=Vector2.ZERO
var buttons:={}
var blend:=Vector2.ZERO
var aim:=0.
var camera_pos:=Vector3.ZERO
var base_layer:int
var base_mask:int
var shoulder:=Vector3.ZERO
var wants_use:=false

func _ready():
    base_layer=collision_layer
    base_mask=collision_mask
    shoulder=boom.position
    boom.add_excluded_object(get_rid())
    camera.top_level=true
    camera.global_transform=boom.global_transform.translated_local(Vector3.BACK*boom.spring_length)
    camera_pos=camera.global_position
    camera.make_current()
    if clips and tree:configure_blend()

func configure_blend():
    var space:=AnimationNodeBlendSpace2D.new()
    space.min_space=Vector2.ZERO
    space.max_space=Vector2.ONE
    space.auto_triangles=false
    var points:=[Vector2.ZERO,Vector2.RIGHT,Vector2.ONE,Vector2.DOWN]
    for i in 4:
        if !clips.has_animation(names[i]):
            push_error("Thiếu chuyển động "+names[i])
            return
        var anim:=AnimationNodeAnimation.new()
        anim.animation=names[i]
        # 4.3 có chữ ký ba tham số. 4.7 cho phép đặt tên điểm.
        if Engine.get_version_info().hex>=0x040700:
            space.call("add_blend_point",anim,points[i],-1,names[i])
        else:space.add_blend_point(anim,points[i])
    space.add_triangle(0,1,2)
    space.add_triangle(0,2,3)
    tree.anim_player=tree.get_path_to(clips)
    tree.tree_root=space
    tree.set("parameters/blend_position",Vector2.ZERO)
    tree.active=true

func look(delta:Vector2):
    yaw-=delta.x*TAU/get_viewport().get_visible_rect().size.x
    pitch=clampf(pitch-delta.y*2.3/get_viewport().get_visible_rect().size.y,-1.05,.7)

func command(id:String,pressed:bool):
    buttons[id]=pressed
    if !pressed:return
    if id=="use":wants_use=true
    if id=="fall" and !car and ragdoll:ragdoll.hit(-visual.global_basis.z*16.)

func _unhandled_input(event):
    if event is InputEventKey and !event.echo and event.pressed:
        if event.keycode==KEY_F:command("use",true)
        if event.keycode==KEY_R:command("fall",true)
    if event is InputEventMouseMotion and event.device!=-1 and (Input.mouse_mode==Input.MOUSE_MODE_CAPTURED or event.button_mask!=0):
        look(event.relative)
    if event is InputEventMouseButton and event.device!=-1:
        if event.button_index==MOUSE_BUTTON_RIGHT:command("aim",event.pressed)
        if event.button_index==MOUSE_BUTTON_LEFT:command("fire",event.pressed)

func interact():
    if ragdoll and ragdoll.down:return
    if car:
        if car.linear_velocity.length()>.65:return
        var p:Vector3=car.door.global_position
        var space:=get_world_3d().direct_space_state
        var ray:=PhysicsRayQueryParameters3D.create(p+Vector3.UP*1.3,p+Vector3.DOWN*1.5,1)
        var hit:=space.intersect_ray(ray)
        if hit.is_empty() or hit.normal.y<.65:return
        p=hit.position+Vector3.UP*.045
        var test:=PhysicsShapeQueryParameters3D.new()
        test.shape=capsule.shape
        test.transform=Transform3D(global_basis,p)*capsule.transform
        test.collision_mask=base_mask
        test.exclude=[get_rid()]
        if !space.intersect_shape(test,1).is_empty():return
        global_position=p
        car.driver=null
        car.throttle=0.
        car.turn=0.
        car=null
        collision_layer=base_layer
        collision_mask=base_mask
        capsule.set_deferred("disabled",false)
        visual.show()
        return
    var best:=2.05
    for candidate in get_tree().get_nodes_in_group("cars"):
        var dist:=global_position.distance_to(candidate.door.global_position)
        if !candidate.driver and candidate.linear_velocity.length()<1. and dist<best:
            best=dist
            car=candidate
    if car:
        car.driver=self
        if combat:combat.tick(.25,false,false)
        velocity=Vector3.ZERO
        visual.hide()
        collision_layer=0
        collision_mask=0
        capsule.set_deferred("disabled",true)

func vehicle_hit(v:Vector3):
    if !car and ragdoll and v.length()>=ragdoll.impact_speed:ragdoll.hit(v.limit_length(18.)*3.)

func _physics_process(dt):
    if wants_use:
        wants_use=false
        interact()
    var move:=axis+Input.get_vector("ui_left","ui_right","ui_up","ui_down")
    move+=Vector2(float(Input.is_key_pressed(KEY_D))-float(Input.is_key_pressed(KEY_A)),float(Input.is_key_pressed(KEY_S))-float(Input.is_key_pressed(KEY_W)))
    move=move.limit_length()
    if car:
        global_position=car.global_position
        car.turn=move.x
        car.throttle=clampf(-move.y+float(buttons.get("gas",false))-float(buttons.get("reverse",false)),-1.,1.)
        car.braking=buttons.get("brake",false) or Input.is_key_pressed(KEY_SPACE)
        car.handbrake=buttons.get("drift",false) or Input.is_key_pressed(KEY_SHIFT)
        return
    if ragdoll and ragdoll.down:return
    var aiming:bool=buttons.get("aim",false)
    var running:bool=buttons.get("run",false) or Input.is_key_pressed(KEY_SHIFT)
    var speed:=1.7 if aiming else 7. if running else 4.3
    var dir:=Basis(Vector3.UP,yaw)*Vector3(move.x,0,move.y)
    velocity.x=move_toward(velocity.x,dir.x*speed,dt*16.)
    velocity.z=move_toward(velocity.z,dir.z*speed,dt*16.)
    velocity.y=-.5 if is_on_floor() else velocity.y-19.6*dt
    if aiming or move.length()>.05:
        var angle:=yaw if aiming else atan2(-dir.x,-dir.z)
        visual.rotation.y=lerp_angle(visual.rotation.y,angle,1.-exp(-14.*dt))
    var incoming:=velocity
    move_and_slide()
    for i in get_slide_collision_count():
        var impact:=get_slide_collision(i)
        var relative:=impact.get_collider_velocity()-incoming
        if ragdoll and relative.dot(impact.get_normal())>ragdoll.impact_speed:
            ragdoll.hit(impact.get_normal()*minf(relative.length()*1.8,35.))
            return
    var rate:=Vector2(velocity.x,velocity.z).length()
    var p:=Vector2(minf(1.,rate/1.7),0.)
    if rate>1.7:p=Vector2(1.,(rate-1.7)/2.6)
    if rate>4.3:p=Vector2(clampf(1.-(rate-4.3)/2.7,0.,1.),1.)
    blend=blend.lerp(p,1.-exp(-dt*13.))
    if tree:tree.set("parameters/blend_position",blend)
    if combat:combat.tick(dt,aiming,buttons.get("fire",false))

func _process(dt):
    var weight:=1.-exp(-10.*dt)
    var aiming:bool=!car and buttons.get("aim",false) and !(ragdoll and ragdoll.down)
    aim=lerpf(aim,1. if aiming else 0.,weight)
    boom.rotation=Vector3(pitch,yaw,0.)
    boom.position=shoulder+boom.basis.x*.48*aim
    boom.spring_length=lerpf(4.,1.38,aim)
    var arm:SpringArm3D=car.boom if car else boom
    if car:
        arm.rotation=Vector3(pitch,PI+yaw,0.)
    var dest:=arm.global_position+arm.global_basis.z*arm.get_hit_length()
    camera_pos=camera_pos.lerp(dest,weight)
    camera.global_position=camera_pos
    camera.global_basis=camera.global_basis.orthonormalized().slerp(arm.global_basis.orthonormalized(),weight)
    camera.fov=lerpf(62.,39.,aim)
