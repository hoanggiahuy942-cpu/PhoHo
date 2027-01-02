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

func test():
    g=load("res://Main.tscn").instantiate()
    root.add_child(g)
    root.size=Vector2i(1280,720)
    await process_frame
    await process_frame
    var h=g.hud.h
    var w=g.hud.w
    print("HUD ",w,"x",h)
    assert(g.square and g.plaza.walking and g.plaza.people.size()==16)
    assert(!g.plaza.find_children("*","MultiMeshInstance3D",false,false).is_empty())
    var initial=g.player.position
    touch(0,163,h-226,true)
    touch(1,w-111,h-119,true)
    for k in 13:g.plaza.stroll(.02)
    assert(g.speed>2. and g.player.position.z<initial.z-.2)
    touch(0,163,h-226,false)
    touch(1,w-111,h-119,false)
    await tap(w-124,h-250)
    assert(!g.plaza.walking and g.vehicle.get_parent()==g.player)
    await tap(w-122,h-285)
    assert(g.plaza.walking and g.vehicle.get_parent()==g.plaza.parked)
    g.player.position=Vector3(-7.9,.036,21.56)
    g.plaza.step(.02)
    assert(g.plaza.vendor)
    g.player.position=Vector3(0,.036,5.4)
    g.plaza.move(Vector3(0,0,-.3))
    assert(g.player.position.z>5.3)
    await tap(105,62)
    await tap(295,67)
    assert(g.tet and g.vehicle.get_parent()==g.player)
    touch(0,w-101,h-81,true)
    touch(1,228,h-126,true)
    for k in 22:g.ride(.021)
    assert(g.speed>1 and g.steering>.42 and g.player.position.x>0)
    touch(2,465,385,true)
    var e=InputEventScreenDrag.new()
    e.relative=Vector2(-w,0)
    e.index=2
    g.hud._input(e)
    for k in 27:g.follow(.027)
    assert(abs(g.orbit-TAU)<.002)
    touch(1,228,h-125,false)
    touch(2,465,385,false)
    touch(3,w-201,h-98,true)
    for k in 14:g.ride(.025)
    assert(g.speed==0)
    g.hud.clear_inputs()
    await tap(w-102,205)
    assert(g.model==1)
    await tap(w-72,60)
    assert(g.mode==1)
    await tap(105,62)
    assert(g.hud.menu)
    await tap(101,205)
    assert(!g.tet)
    await tap(w-110,195)
    await tap(w-110,195)
    assert(g.model==3)
    await tap(123,60)
    await tap(295,67)
    assert(g.tet and g.model==0)
    await tap(114,60)
    g.hud.search.text="hang dao"
    g.hud.filter_streets(g.hud.search.text)
    await process_frame
    await process_frame
    assert(!g.hud.matches.is_empty())
    await tap(96,211)
    assert(!g.tet and g.city.street.contains("Hàng Đào"))
    await tap(105,62)
    await tap(w-166,130)
    assert(g.square and g.plaza.walking and g.vehicle.get_child_count()==3)
    print("TOUCH PASS")
    quit()
