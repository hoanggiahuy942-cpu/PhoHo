extends SceneTree
var g
func _initialize():
    call_deferred("test")

func touch(i,x,y,pressed):
    var t=InputEventScreenTouch.new()
    t.index=i
    t.position=Vector2(x,y)
    t.pressed=pressed
    g.hud._input(t)

func tap(x,y):
    touch(0,x,y,true)
    touch(0,x,y,false)
    await process_frame
    await process_frame

func frames(n):
    for k in n:await physics_frame

func test():
    seed(1401)
    g=load("res://Main.tscn").instantiate()
    root.add_child(g)
    root.size=Vector2i(1280,720)
    await frames(8)
    assert(g.initialized and !g.city.stream and g.city.names.is_empty() and !g.lane)
    var p=g.plaza
    var w=p.world
    var ui=g.hud
    var c=w.combat
    var h=ui.h
    var width=ui.w
    var npc=w.crowd[0]
    var origin=npc.position
    npc.last_waypoint=npc.points[0]
    npc.wait=0.
    await frames(42)
    print("Walk ",npc.position," ",origin)
    assert(npc.position.slide(Vector3.UP).distance_to(origin.slide(Vector3.UP))>.1)
    g.orbit=1.4
    g.pitch=.117
    await tap(width-300,h-125)
    await frames(26)
    print("Aim ",c.aiming," fov ",g.camera.fov)
    assert(c.aiming and g.camera.fov<41.)
    npc.idle()
    npc.position=g.camera.position-g.camera.basis.z*4.2
    npc.position.y=.03
    await frames(3)
    touch(1,width-110,h-115,true)
    await frames(5)
    touch(1,width-110,h-115,false)
    print("Hit ",npc.ragdoll.down," nearby ",w.crowd[1].state," marks ",c.gun.cursor)
    assert(npc.ragdoll.down and w.crowd[1].state==2)
    await frames(60)
    print("Lying ",npc.ragdoll.hips.global_position," torso ",npc.visual.body.global_position," axis ",npc.visual.body.global_basis.y)
    assert(npc.ragdoll.hips.global_position.y<.85)
    g.pitch=.63
    await frames(4)
    touch(1,width-110,h-115,true)
    touch(1,width-110,h-115,false)
    await frames(4)
    assert(c.gun.cursor>0)
    await frames(165)
    assert(!npc.ragdoll.down and npc.collision_layer==2)
    await tap(width-300,h-125)
    await tap(80,147)
    await frames(65)
    print("Fall ",w.fall.hips.global_position," torso axis ",p.walker.body.global_basis.y)
    for arm in p.walker.arms:
        assert(arm.global_position.distance_to(w.fall.hips.global_position)<.42)
    assert(absf(p.walker.body.global_basis.y.y)<.7)
    assert(w.fall.down and w.fall.hips.global_position.y<.8)
    await frames(162)
    assert(!w.fall.down and !w.fall.capsule.disabled)
    g.start(-2)
    await frames(3)
    await tap(width-121,h-251)
    for i in 3:await tap(width-123,208)
    await frames(26)
    var car=w.car
    print("Car ",car," speed ",g.speed," y ",car.position.y," wheel ",car.front_left.is_in_contact())
    assert(!p.walking and car.front_left.is_in_contact())
    var pos=g.player.position
    var yaw=g.yaw
    touch(2,width-94,h-114,true)
    await frames(82)
    print("Gas ",g.speed," pos ",g.player.position," yaw ",g.yaw)
    assert(g.speed>2. and pos.distance_to(g.player.position)>1.)
    touch(0,240,h-133,true)
    await frames(26)
    print("Right ",g.yaw," delta ",wrapf(g.yaw-yaw,-PI,PI))
    assert(wrapf(g.yaw-yaw,-PI,PI)>.05)
    touch(0,240,h-133,false)
    touch(0,width-324,h-272,true)
    await frames(12)
    assert(car.handbrake and car.rear_left.wheel_friction_slip<3.)
    touch(0,width-324,h-272,false)
    touch(2,width-94,h-114,false)
    touch(2,width-221,h-118,true)
    await frames(96)
    print("Brake ",g.speed)
    assert(absf(g.speed)<.45)
    touch(2,width-221,h-118,false)
    touch(2,width-334,h-101,true)
    await frames(60)
    print("Reverse ",g.speed)
    assert(g.speed<-.5)
    touch(2,width-334,h-101,false)
    touch(2,width-221,h-118,true)
    await frames(74)
    touch(2,width-221,h-118,false)
    await tap(width-109,h-280)
    assert(p.walking and !w.car)
    g.player.position=Vector3(-31,.036,-14.3)
    await frames(3)
    await tap(width-121,h-251)
    await frames(22)
    assert(w.variant==3 and w.car and !p.roadside[0][0].visible)
    assert(w.car.front_left.get_child_count()>0 and w.car.rear_left.is_in_contact())
    g.jobs.offer()
    assert(g.jobs.status==g.jobs.OFFER)
    g.jobs.accept()
    assert(is_instance_valid(g.jobs.taxi_sign))
    g.jobs.cancel()
    g.start(-2)
    g.model=0
    g.rebike()
    p.mount()
    npc.position=g.player.position+Vector3(.42,0.,0.)
    g.speed=8.
    p.step(.016)
    await frames(4)
    assert(npc.ragdoll.down)
    g.start(-1)
    assert(!w.can_process() and !npc.ragdoll.down)
    g.start(-2)
    assert(w.can_process() and w.car==null and p.roadside[0][0].visible)
    print("ACTION PASS")
    quit()
