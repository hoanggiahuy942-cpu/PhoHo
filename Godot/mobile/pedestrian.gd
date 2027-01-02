extends CharacterBody3D
enum State {IDLE,WALK,PANIC}
@export var agent: NavigationAgent3D
@export var visual: Node3D
@export var notifier: VisibleOnScreenNotifier3D
@export var animation: AnimationPlayer
@export var ragdoll: Node
@export var points: Array[Marker3D]
var state:=State.IDLE
var wait:=0.
var visible_now:=false
var threat:=Vector3.ZERO
var active:=false
var interval:=0.
var desired:=Vector3.ZERO
var pace:=1.25
var last_waypoint: Marker3D

func _ready():
    add_to_group("pedestrians")
    pace=randf_range(1.1,1.65)
    interval=randf_range(0.,.23)
    agent.path_desired_distance=.45
    agent.target_desired_distance=.6
    agent.radius=.31
    agent.neighbor_distance=4.
    agent.max_neighbors=5
    agent.avoidance_enabled=false
    agent.velocity_computed.connect(_safe)
    notifier.screen_entered.connect(func():visible_now=true)
    notifier.screen_exited.connect(func():visible_now=false)
    idle()

func play(clip:String):
    if animation and animation.has_animation(clip):animation.play(clip,.21)

func idle():
    state=State.IDLE
    wait=randf_range(1.8,5.2)
    desired=Vector3.ZERO
    var action: String=["Phone","Talk"].pick_random()
    play(action if animation and animation.has_animation(action) else "Idle")

func wander():
    if points.is_empty():
        idle()
        return
    var options:=points.duplicate()
    if options.size()>1:options.erase(last_waypoint)
    last_waypoint=options.pick_random()
    agent.target_position=last_waypoint.global_position
    state=State.WALK
    wait=18.
    play("Walk")

func gunshot(origin:Vector3):
    if global_position.distance_squared_to(origin)<32.*32.:panic(origin)

func panic(origin:Vector3):
    if ragdoll and ragdoll.down:return
    if state==State.PANIC and wait>2.7:return
    var map:=agent.get_navigation_map()
    if !map.is_valid() or NavigationServer3D.map_get_iteration_id(map)==0:return
    var away:=(global_position-origin).slide(Vector3.UP).normalized()
    if away.is_zero_approx():away=global_basis.x
    threat=origin
    var best:=-INF
    # Chỉ chọn điểm cùng tuyến để không chạy từ vỉa hè sang đảo giao thông.
    if !points.is_empty():
        for point in points:
            var offset=point.global_position-global_position
            var score=offset.dot(away)-.15*offset.length()
            if score>best:
                best=score
                agent.target_position=point.global_position
    else:
        agent.target_position=NavigationServer3D.map_get_closest_point(map,global_position+away*14.)
    state=State.PANIC
    wait=4.
    play("Run")

func vehicle_hit(v:Vector3):
    if ragdoll and v.length()>=ragdoll.impact_speed:ragdoll.hit(v.limit_length(18.)*3.)
    else:panic(global_position-v)

func _physics_process(dt):
    if ragdoll and ragdoll.down:
        agent.avoidance_enabled=false
        active=false
        interval=0.
        return
    interval-=dt
    if interval<=0.:
        interval=.23
        var cam:=get_viewport().get_camera_3d()
        var dist:=global_position.distance_squared_to(cam.global_position) if cam else 0.
        active=dist<34.*34. and (visible_now or dist<15.*15. or state==State.PANIC)
        agent.avoidance_enabled=active and dist<22.*22.
        if active:
            for car in get_tree().get_nodes_in_group("cars"):
                var gap:Vector3=global_position-car.global_position
                var v:Vector3=car.linear_velocity
                if v.length_squared()>20. and gap.length_squared()<169. and gap.dot(v)>0. and gap.distance_to(v*clampf(gap.dot(v)/v.length_squared(),0.,1.4))<2.6:
                    panic(car.global_position)
    if !active:return
    var map:=agent.get_navigation_map()
    if !map.is_valid() or NavigationServer3D.map_get_iteration_id(map)==0:return
    wait-=dt
    if state==State.IDLE:
        if wait<=0.:wander()
    elif wait<=0. or agent.is_navigation_finished():
        idle()
    else:
        var forward:=(agent.get_next_path_position()-global_position).slide(Vector3.UP).normalized()
        agent.max_speed=4.8 if state==State.PANIC else pace
        desired=forward*agent.max_speed
    if agent.avoidance_enabled:agent.velocity=desired
    else:_safe(desired)

func _safe(v:Vector3):
    if !can_process() or !active or (ragdoll and ragdoll.down):return
    var dt:=get_physics_process_delta_time()
    velocity.x=v.x
    velocity.z=v.z
    velocity.y=0. if is_on_floor() else velocity.y-19.*dt
    if v.length_squared()>.02:visual.rotation.y=lerp_angle(visual.rotation.y,atan2(-v.x,-v.z),1.-exp(-9.*dt))
    move_and_slide()
