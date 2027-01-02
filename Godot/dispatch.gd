extends Node3D
# Toạ độ 2D theo mặt phẳng XZ của Godot. Khoảng cách trong game tính bằng mét.
enum {FREE, OFFER, PICKUP, TRIP}
const PAX=["Linh","Minh","Huyền","Khánh","Mai","Quân"]
const POINTS=[
    ["Bến xe buýt",Vector2(23,15)],["Cà phê góc phố",Vector2(-22,-14)],
    ["Bờ Hồ",Vector2(-13,17)],["Hiệu sách",Vector2(12,-17)],
    ["Lối đi ven hồ",Vector2(-37,16)],["Nhà hàng",Vector2(32,-10)]]
var status=FREE
var g
var guest
var pin
var rider
var taxi_sign
var serial=0
var from_name=""
var to_name=""
var pickup:=Vector2.ZERO
var target:=Vector2.ZERO
var route=PackedVector2Array()
var next=1
var meters=0.
var quoted=0
var last=Vector2.ZERO
var wait=0.
var linger=0.
var taxi=false
var turn=Vector2.ZERO

func setup(game):
    g=game
    serial=int(g.storage.get_value("game","jobs",0))
    guest=preload("res://cast.gd").new()
    add_child(guest)
    guest.setup(g,true,Color("e66b63"))
    guest.scale=Vector3.ONE*.93
    pin=MeshInstance3D.new()
    var ring=TorusMesh.new()
    ring.inner_radius=2.85
    ring.outer_radius=3.
    ring.rings=48
    ring.ring_segments=6
    ring.material=StandardMaterial3D.new()
    ring.material.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
    pin.mesh=ring
    pin.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    add_child(pin)
    cancel()

func pos():return Vector2(g.player.position.x,g.player.position.z)
func at(p):return Vector3(p.x,.05,p.y)
func goal():return target if status==TRIP else pickup
func busy():return status!=FREE
func fare(d):
    var base=12 if taxi else 8
    var rate=14. if taxi else 5.
    return base+roundi(maxf(0.,d-400.)*.001*rate)

func cancel():
    status=FREE
    linger=0.
    pin.hide()
    guest.hide()
    for item in [rider,taxi_sign]:
        if is_instance_valid(item):item.queue_free()
    rider=null
    taxi_sign=null

func offer():
    if absf(g.speed)>.6:
        g.message("Dừng xe để xem cuốc")
        return
    taxi=g.model==3
    route.clear()
    route.append(pos())
    if g.square:
        var i=(serial*5+2)%POINTS.size()
        if pos().distance_to(POINTS[i][1])<7:i=(i+1)%POINTS.size()
        var j=(i+2+serial%3)%POINTS.size()
        from_name=POINTS[i][0]
        to_name=POINTS[j][0]
        pickup=POINTS[i][1]
        target=POINTS[j][1]
        around_pool(pickup)
        around_pool(target)
    elif !plan_city():
        g.message("Đoạn đường ngắn, hãy thử phố khác")
        return
    var distance=0.
    var boarded=false
    for i in range(1,route.size()):
        if route[i-1]==pickup:boarded=true
        if boarded:distance+=route[i-1].distance_to(route[i])
    quoted=fare(distance)
    if g.square and g.plaza.world.car:
        g.plaza.world.car.throttle=0.
        g.plaza.world.car.braking=true
    status=OFFER
    g.hud.clear_inputs()
    g.speed=0
    g.power=0
    g.timer=0
    g.hud.queue_redraw()

func around_pool(end):
    var a=route[-1]
    if Geometry2D.get_closest_point_to_segment(Vector2.ZERO,a,end).length()<7.2:
        var delta=wrapf(end.angle()-a.angle(),-PI,PI)
        var n=ceili(absf(delta)/.63)
        for k in range(1,n):
            route.append(Vector2.from_angle(a.angle()+delta*k/n)*9.35)
    route.append(end)

# Chỉ đọc các đoạn đường khi mở bảng cuốc. Chọn một nhánh liên thông,
# không đổi ô hiển thị và không dịch chuyển xe đến địa chỉ đón.
func plan_city():
    var c=g.city
    var origin=Vector2(pos().x,-pos().y)
    var chunk=((c.anchor+origin)/128.).floor()
    var edges=[]
    for i in range(-4,5):
        for j in range(-4,5):c.tile(int(chunk.x)+i,int(chunk.y)+j,origin,null,edges)
    var graph={}
    var names={}
    var start
    var best=81.
    for e in edges:
        var a=(e[0]*Vector2(10,-10)).round()*.1
        var b=(e[1]*Vector2(10,-10)).round()*.1
        if a==b:continue
        if !graph.has(a):graph[a]=[]
        if !graph.has(b):graph[b]=[]
        graph[a].append(b)
        graph[b].append(a)
        if e[3]>0 or !names.has(a):names[a]=c.names[e[3]]
        if e[3]>0 or !names.has(b):names[b]=c.names[e[3]]
        var cost=Geometry2D.get_closest_point_to_segment(pos(),a,b).distance_squared_to(pos())
        if cost<best:
            best=cost
            start=a if a.distance_to(pos())<b.distance_to(pos()) else b
    if start==null:return false
    var q=[start]
    var index=0
    var back={}
    back[start]=start
    var max_score=0.
    var best_end=start
    var dir=Vector2.from_angle(serial*2.4+g.yaw-PI*.5)
    while index<q.size():
        var a=q[index]
        index+=1
        var d=a-pos()
        var score=d.length()+.35*d.dot(dir)+(90. if names[a]!="Đường không tên" else 0.)
        if score>max_score:
            max_score=score
            best_end=a
        for b in graph[a]:
            if !back.has(b):
                back[b]=a
                q.append(b)
    if pos().distance_to(best_end)<48:return false
    var path=[best_end]
    while path[-1]!=start:path.append(back[path[-1]])
    path.reverse()
    var dist=0.
    var found=false
    for b in path:
        var a=route[-1]
        var length=a.distance_to(b)
        if !found and dist+length>=24.:
            pickup=a.lerp(b,(24.-dist)/length)
            from_name=names[b]
            route.append(pickup)
            found=true
        if route[-1].distance_to(b)>.02:route.append(b)
        dist+=length
    target=best_end
    to_name=names[best_end]
    return found

func accept():
    if status!=OFFER:return
    status=PICKUP
    next=1
    wait=120.
    meters=0.
    linger=0.
    guest.position=at(pickup)
    guest.show()
    pin.position=at(pickup)
    pin.mesh.material.albedo_color=Color("41e0bf")
    pin.show()
    if taxi:
        taxi_sign=Label3D.new()
        taxi_sign.text=" TAXI "
        taxi_sign.font_size=60
        taxi_sign.pixel_size=.003
        taxi_sign.modulate=Color("ffcc2d")
        taxi_sign.outline_size=13
        taxi_sign.billboard=BaseMaterial3D.BILLBOARD_ENABLED
        taxi_sign.position.y=1.82
        g.vehicle.add_child(taxi_sign)
    update_trip(0.)

func stop():
    if status!=PICKUP and status!=TRIP:return
    if pos().distance_to(goal())>4.2 or absf(g.speed)>.32:
        g.message("Phanh dừng trong vòng đón trả")
        return
    if status==PICKUP:
        status=TRIP
        guest.hide()
        last=pos()
        while next<route.size()-1 and !route[next].is_equal_approx(pickup):next+=1
        next=mini(next+1,route.size()-1)
        pin.position=at(target)
        pin.mesh.material.albedo_color=Color("ffcc66")
        if !taxi:
            rider=g.spawn(g.vehicle,"RideGuest",0,.057,-.691)
            rider.scale=Vector3.ONE*.88
            rider.set_instance_shader_parameter("palette",Color("e66b63"))
            for side in [-1,1]:
                g.spawn(rider,"RideLegNPC",.225*side,.84)
                var arm=g.spawn(rider,"SleeveL" if side<0 else "SleeveR",.21*side,1.29)
                arm.scale=Vector3(side*.85,.84,.83)
                arm.rotation.x=.27
                arm.set_instance_shader_parameter("flex",Vector2(.3,1.07))
                arm.set_instance_shader_parameter("palette",Color("e66b63"))
        g.message("Đã đón "+PAX[serial%6]+"  •  "+to_name)
        update_trip(0.)
    else:
        # Không khuyến khích đi vòng để tăng cước.
        var paid=mini(fare(meters),quoted)
        g.money+=paid
        serial+=1
        g.storage.set_value("game","jobs",serial)
        g.save()
        cancel()
        guest.position=g.player.position+Vector3(cos(g.yaw),0,sin(g.yaw))*1.9
        guest.show()
        linger=3.
        g.message("Đã trả khách  •  %d m  +%d.000 ₫"%[roundi(meters),paid])

func update_trip(dt):
    if status==FREE:
        if linger>0.:
            linger-=dt
            guest.pose(0.,dt,g.elapsed,true)
            if linger<=0.:guest.hide()
        return
    if status==OFFER:return
    var p=pos()
    if status==PICKUP:
        wait-=dt
        if wait<=0.:
            cancel()
            g.message("Khách đã hủy cuốc")
            return
        guest.rotation.y=-atan2(p.x-pickup.x,pickup.y-p.y)
        guest.pose(0.,dt,g.elapsed,true)
    else:
        meters+=last.distance_to(p)
        last=p
    while next<route.size()-1 and p.distance_to(route[next])<5.:
        if status==PICKUP and route[next].is_equal_approx(pickup):break
        next+=1
    turn=route[next]
    # Xác định lại vị trí dọc tuyến sau khi rẽ sớm hoặc lỡ một ngã rẽ.
    var best=INF
    for i in range(next,route.size()):
        var d=p.distance_squared_to(Geometry2D.get_closest_point_to_segment(p,route[i-1],route[i]))
        if d<best:
            best=d
            next=i
            turn=route[i]
        if status==PICKUP and route[i]==pickup:break
    if p.distance_to(goal())<10.:turn=goal()

func draw(ui):
    var x=ui.w*.5
    if status==OFFER:
        ui.box(Rect2(x-280,145,560,324),Color("0b1a25fa"),28)
        ui.label(("TAXI" if taxi else "XE ÔM")+"    •    "+PAX[serial%6],x,189,26,ui.MINT,.5)
        ui.label("Đón    "+from_name.left(29),x,248,24,Color.WHITE,.5)
        ui.label("Đến    "+to_name.left(29),x,295,24,Color.WHITE,.5)
        ui.label("Dự kiến   %d.000 ₫"%quoted,x,348,24,ui.SUN,.5)
        ui.button("decline","BỎ QUA",x-248,384,218,62)
        ui.button("accept","NHẬN CUỐC",x-8,384,254,62,ui.MINT)
        return
    if !busy():
        ui.button("offer","TAXI" if g.model==3 else "XE ÔM",32,ui.h-306,184,66,ui.SUN)
        return
    var dist=pos().distance_to(goal())
    var diff=turn-pos()
    var a=atan2(diff.x,-diff.y)-g.yaw-g.orbit-(PI if g.mode==2 else 0.)
    var dir=Vector2(sin(a),-cos(a))
    var mid=Vector2(x-182,186)
    var color=ui.MINT if status==PICKUP else ui.SUN
    ui.box(Rect2(x-228,143,456,87),Color("0b1a25e6"),28)
    ui.draw_colored_polygon(PackedVector2Array([mid+dir*24,mid-dir*17+dir.orthogonal()*18,mid-dir*8,mid-dir*17-dir.orthogonal()*18]),color)
    ui.label(("Đón  •  "+from_name if status==PICKUP else "Trả  •  "+to_name).left(27),x+27,168,21,color,.5)
    var line="Chờ %d s"%ceili(wait) if status==PICKUP else "%d.000 ₫"%mini(quoted,fare(meters))
    ui.label("Còn %d m   •   "%roundi(dist)+line,x+27,203,20,Color.WHITE,.5)
    if dist<=4.2:
        ui.button("stop","DỪNG XE" if absf(g.speed)>.32 else ("ĐÓN KHÁCH" if status==PICKUP else "TRẢ KHÁCH"),x-128,244,256,67,color)
    ui.button("cancel","HỦY CUỐC",32,ui.h-306,184,66,ui.SUN)
