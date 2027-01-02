extends RefCounted

# Chỉ duy trì dấu đường khi báo động. Các điểm lấy từ quỹ đạo thật trong quán
# và ngoài phố nên bảo vệ có thể đi qua đúng cửa mà không cần thêm navmesh.
var body=CharacterBody3D.new()
var visual
var limp=preload("res://mobile/street_rig.gd").new()
var route:Array[Vector3]=[]
var delay=0.
var target=Vector3.ZERO

func setup(plaza):
    visual=plaza.actor(false,"243a54")
    visual.identity(plaza.g,24)
    plaza.add_child(body)
    plaza.world.bind_body(body,visual,limp)
    var badge=Label3D.new()
    badge.text="BẢO VỆ"
    badge.font_size=48
    badge.pixel_size=.003
    badge.modulate=Color("ffe9a3")
    badge.billboard=BaseMaterial3D.BILLBOARD_ENABLED
    badge.position.y=1.97
    badge.visibility_range_end=18.
    body.add_child(badge)
    finish()

func begin(pos,center):
    body.position=pos+Vector3(-1.1 if pos.x>center else 1.1,0.,0.)
    body.show()
    body.collision_layer=2
    delay=3.3
    target=pos
    route.clear()

func finish():
    limp.restore()
    body.collision_layer=0
    body.hide()
    route.clear()

func chase(pos,dt,clock):
    var last=target if route.is_empty() else route.back()
    if last.distance_to(pos)>.32:
        route.append(pos)
    delay=maxf(0.,delay-dt)
    if limp.down:return false
    var speed=0.
    if delay<=0.:
        if body.position.distance_to(target)<.12:
            if !route.is_empty():target=route.pop_front()
            else:target=pos
        var delta=target-body.position
        if delta.length()>.01:
            speed=3.36
            body.position=body.position.move_toward(target,speed*dt)
            visual.rotation.y=lerp_angle(visual.rotation.y,atan2(-delta.x,-delta.z),1.-exp(-dt*16.))
    visual.pose(speed,dt,clock)
    return delay<=0. and body.position.distance_to(pos)<.81
