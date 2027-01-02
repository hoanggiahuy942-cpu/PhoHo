extends Node3D
const PAINT=preload("res://mobile/paint.gd")
## Lớp va chạm 1 cảnh, 2 khách bộ hành, 4 xe, 8 xương, 16 giới hạn xe.
const RIG=preload("res://mobile/street_rig.gd")
const PED=preload("res://mobile/pedestrian.gd")
var g
var plaza
var hero:=CharacterBody3D.new()
var fall=RIG.new()
var crowd=[]
var car
var variant:=0
const LENGTH=[1.604,2.362,2.269,2.39]
const WIDTH=[.857,.967,.915,.962]
var combat=preload("res://mobile/shoulder.gd").new()
var transition:=0.
var source: Transform3D

func child(parent,node):
    parent.add_child(node)
    return node

func shape(parent,resource,pos):
    var c=CollisionShape3D.new()
    c.position=pos
    c.shape=resource
    return child(parent,c)

func box(parent,size,pos):
    var res=BoxShape3D.new()
    res.size=size
    return shape(parent,res,pos)

func bind_body(actor,visual,limp):
    actor.collision_layer=2
    actor.collision_mask=1
    var cap=CapsuleShape3D.new()
    cap.radius=.266
    cap.height=visual.stature*visual.scale.y
    var col=shape(actor,cap,Vector3.UP*cap.height*.5)
    visual.reparent(actor,false)
    visual.position=Vector3.ZERO
    limp.bind(actor,col,visual)

func setup(square):
    plaza=square
    g=plaza.g
    var ground=child(self,StaticBody3D.new())
    box(ground,Vector3(130,.6,85),Vector3(0,-.27,4))
    for r in plaza.stops:
        var center=r.get_center()
        var bus=r.size.x>9.
        var h=3.2 if bus else 11.
        if center.y>23.:h=1. if r.size.x>4. and r.size.y>.4 else 3.35
        box(ground,Vector3(r.size.x,h,r.size.y),Vector3(center.x,h*.5,center.y))
    for p in plaza.obstacles:
        var cyl=CylinderShape3D.new()
        cyl.radius=p.y
        cyl.height=.82 if p.y>5. else 4. if p.y<.7 else 1.22
        shape(ground,cyl,Vector3(p.x,cyl.height*.5,p.z))
    for item in plaza.roadside:
        var size=Vector3(LENGTH[item[1]]*2.,1.5,WIDTH[item[1]]*2.)
        item.append(box(ground,size,item[0].position+Vector3.UP*.75))
    var rail=child(self,StaticBody3D.new())
    rail.collision_layer=16
    for x in [-51.5,51.5]:box(rail,Vector3(1,3,60),Vector3(x,1,6))
    for z in [-22.2,34.24]:box(rail,Vector3(110,3,1),Vector3(0,1,z))
    make_paths()
    for i in plaza.people.size():
        var ped=PED.new()
        var mesh=plaza.people[i]
        ped.visual=mesh
        ped.agent=child(ped,NavigationAgent3D.new())
        ped.notifier=child(ped,VisibleOnScreenNotifier3D.new())
        ped.notifier.aabb=AABB(Vector3(-.55,0,-.55),Vector3(1.1,1.9,1.1))
        ped.ragdoll=RIG.new()
        bind_body(ped,mesh,ped.ragdoll)
        for j in 6:
            var marker=child(self,Marker3D.new())
            marker.position=waypoint(i,j)
            ped.points.append(marker)
        ped.position=ped.points[0].position
        mesh.rotation.y=i*1.83
        add_child(ped)
        ped.wait=.15+i*.12
        ped.last_waypoint=ped.points[0]
        crowd.append(ped)
    bind_body(hero,plaza.walker,fall)
    hero.collision_layer=0
    hero.collision_mask=0
    add_child(hero)
    child(self,combat).setup(self)

func waypoint(i,j):
    if i<3:
        var a=i*TAU/3.+j*.95+.91
        return Vector3(sin(a),0.,cos(a))*(6.22+i*1.16)+Vector3.UP*.04
    var x=-38.+(i-3)*12.5 if i<10 else -36.+(i-10)*14.
    var z=22.55+i%4*.39 if i<10 else -17.34-i%2*.8
    return Vector3(clampf(x+sin(j*2.47)*12.,-47.,47.),.04,z+sin(j)*.25)

func make_paths():
    # Hai vỉa hè và vành khăn liên thông vòng quanh đài phun nước.
    var nav=child(self,NavigationRegion3D.new())
    var m=NavigationMesh.new()
    var v=PackedVector3Array()
    for i in 32:
        var a=i*TAU/32
        for r in [5.72,9.48]:v.append(Vector3(r*sin(a),.03,r*cos(a)))
    for pair in [[22.35,24.04],[-18.44,-16.82]]:
        for sign_x in [-1,1]:
            for z in pair:v.append(Vector3(48.*sign_x,.03,z))
    m.vertices=v
    for i in 32:
        var k=i*2
        m.add_polygon(PackedInt32Array([k,k+1,(k+3)%64,(k+2)%64]))
    for k in [64,68]:m.add_polygon(PackedInt32Array([k,k+2,k+3,k+1]))
    nav.navigation_mesh=m

func reset():
    remove_car()
    combat.reset()
    variant=0
    for item in plaza.roadside:
        item[0].show()
        item[2].disabled=false
    transition=0.
    fall.restore()
    fall.ready_again=0.
    for ped in crowd:
        ped.ragdoll.restore()
        ped.agent.avoidance_enabled=false
        ped.active=false
        ped.interval=0.
        ped.idle()
        ped.position=ped.points[0].position
        ped.last_waypoint=ped.points[0]
        ped.velocity=Vector3.ZERO

func stumble(v=Vector3.ZERO):
    if !plaza.walking or fall.down or fall.ready_again>0.:return
    combat.reset()
    g.hud.clear_inputs()
    g.speed=0.
    fall.hit(v if !v.is_zero_approx() else -plaza.walker.global_basis.z*26.+Vector3.RIGHT*6.)

func pedestrian_step(dt):
    for i in crowd.size():
        var ped=crowd[i]
        if ped.ragdoll.down:continue
        var gap=ped.position-g.player.position
        var d=gap.length()
        if !plaza.walking and d<11. and absf(g.speed)>3.:
            var v=Vector3(sin(g.yaw),0,-cos(g.yaw))*g.speed
            var rel=gap.rotated(Vector3.UP,g.yaw)
            if absf(rel.x)<(WIDTH[variant]+.17 if car else .59) and absf(rel.z)<(LENGTH[variant]+.18 if car else 1.06):
                ped.vehicle_hit(v)
                continue
            elif !car and gap.dot(v)>0. and absf(rel.x)<1.87:ped.panic(g.player.position)
        if d>34.:continue
        if plaza.walking and !fall.down and d<3.1 and (plaza.near<0 or d<g.player.position.distance_to(crowd[plaza.near].position)):
            plaza.near=i
        var wave=plaza.hello>0 and i==plaza.greeted and ped.state!=PED.State.PANIC
        var npc=ped.visual
        if wave:
            ped.desired=Vector3.ZERO
            npc.rotation.y=lerp_angle(npc.rotation.y,atan2(gap.x,gap.z),1.-exp(-dt*9.))
        if !ped.active and d>15. and dt>0.:continue
        npc.pose(0. if wave else ped.velocity.slide(Vector3.UP).length(),dt,plaza.time+i,wave,d)
        if !wave and ped.state==PED.State.IDLE:
            npc.arms[1].rotation.x=.47+.08*sin(plaza.time*3.+i)
            PAINT.apply(npc.arms[1],"flex",Vector2(npc.elbow,1.68))

func remove_car():
    if car:
        remove_child(car)
        car.queue_free()
        car=null

func motor():
    remove_car()
    g.vehicle.rotation=Vector3.ZERO
    if plaza.walking or g.model!=3:return
    car=preload("res://mobile/car.gd").new()
    car.driver=hero
    car.position=g.player.position
    car.position.y=.46
    car.rotation.y=PI-g.yaw
    car.collision_layer=4
    car.collision_mask=1|16
    car.can_sleep=false
    box(car,Vector3(2.*WIDTH[variant],1.12,2.*LENGTH[variant]),Vector3(0,.44,0))
    var wheelbase=LENGTH[variant]*(.62 if variant==0 else .646)
    var half=WIDTH[variant]*.949
    var radius=.307 if variant==2 else .337
    var i=0
    for key in ["front_left","front_right","rear_left","rear_right"]:
        var wheel=child(car,VehicleWheel3D.new())
        var side=1 if i%2==0 else -1
        wheel.position=Vector3(half*side,.12,wheelbase if i<2 else -wheelbase)
        var rim=g.spawn(wheel,"RimLow" if variant==2 else "Rim")
        rim.scale.x=side
        car.set(key,wheel)
        i+=1
    car.boom=child(car,SpringArm3D.new())
    car.boom.rotation.y=PI
    car.boom.position.y=1.2
    car.boom.collision_mask=1
    car.boom.spring_length=6.3
    car.door=child(car,Marker3D.new())
    car.door.position=Vector3(1.58,0,.21)
    add_child(car)
    for wheel in [car.front_left,car.front_right,car.rear_left,car.rear_right]:
        wheel.wheel_radius=radius

func drive(dt,throttle,turn,braking):
    car.throttle=throttle
    car.turn=turn
    car.braking=braking
    car.handbrake=g.hud.down("drift")
    g.speed=car.linear_velocity.dot(car.basis.z)
    g.yaw=atan2(car.basis.z.x,-car.basis.z.z)
    g.player.position=Vector3(car.position.x,.034,car.position.z)
    g.vehicle.rotation.z=-car.rotation.z
    g.vehicle.rotation.x=-car.rotation.x
    PAINT.apply(g.vehicle.get_child(0),"brake",1. if braking or car.handbrake else 0.)
    plaza.step(dt)

func blend(dt):
    if transition<=0.:return
    transition=maxf(0.,transition-dt)
    g.camera.global_transform=g.camera.global_transform.interpolate_with(source,smoothstep(0.,.4,transition))
