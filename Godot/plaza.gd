extends Node3D
# Không gian dựng tay, X dọc bờ hồ. +Z trong Godot hướng về hồ.
const ACTOR=preload("res://cast.gd")
const COLORS=["db6262","398477","f2d499","577e9b","e988be","ece1ce","765269","333745"]
var g
var people=[]
var cars=[]
var obstacles=[]
var stops=[]
var fountain
var parked
var walker
var walking=true
var facing=0.
var time=0.
var hello=0.
var near=-1
var vendor=false
var loaded=false
var npc_lines=["Qua hàng cây là tới hồ đấy!","Chào bạn, trời đẹp nhỉ!","Hôm nay phố đông quá.","Ra bờ hồ ngắm Tháp Rùa nhé!"]

func add_prop(label,x,z,a=0.,limit=0.):
    var obj=g.spawn(self,label,x,.03,z,a)
    obj.visibility_range_end=limit
    return obj

func obstacle(x,z,r):
    obstacles.append(Vector3(x,r,-z))

func actor(female,tint,hero=false):
    var unit=ACTOR.new()
    add_child(unit)
    unit.setup(g,female,Color(tint),hero)
    return unit

func setup(game):
    g=game
    loaded=true
    g.spawn(self,"Square")
    fountain=g.spawn(self,"Fountain")
    obstacle(0,0,5.08)
    g.spawn(self,"Terrace",9,0,34.25,-.18)
    g.spawn(self,"Turtle",-16,-.24,-88,.12)
    for i in 11:
        var tree=add_prop("Tree"+str(i%3),18.+sin(i*2.3)*(3.+i*.08) if i<5 else 43+i*1.3,-69.+cos(i*2.3)*3.)
        tree.scale=Vector3.ONE*(.86+i*.039)
    for k in 28:
        var x=k*5.7-77
        var z=-111+sin(k)*3+absf(x)*.35
        var block=add_prop("Toa",x,z)
        block.scale=Vector3(6.,1.8+posmod(k*13,7)*.52,9.)
        var tree=add_prop("Tree"+str(k%3),x,z+6)
        tree.scale=Vector3.ONE*(1.04+.33*sin(k))
        tree.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    for k in range(-11,12):
        var x=k*7.
        if x< -4 or x>23:
            shop(x,23.+sin(k)*.4,PI,k+11)
        if absi(k)>2:shop(x,36.,PI,k+11)
    for i in range(-8,9):
        var tree=add_prop("Tree"+str(absi(i)%3),i*9.,-101.+5.*sin(i)+absf(i)*3.1,i)
        tree.scale=Vector3.ONE*(1.65+.43*sin(i))
        tree.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    for i in range(-9,10):
        var tree=add_prop("Tree"+str(posmod(i,3)),i*7.8,-97.+absf(i)*3.05,sin(i))
        tree.scale=Vector3.ONE*(1.24+.34*cos(i))
        tree.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    for s in [-1,1]:
        for i in 4:shop(s*54,13-i*7.,-s*PI/2,i+7)
        for i in 7:
            shop(s*65,13-i*7.,-s*PI/2,i+1)
            var tree=add_prop("Tree"+str(i%3),s*59,16-i*7.,i)
            tree.scale=Vector3.ONE*1.47
    for i in 16:
        var x=i*7.5-56.
        for j in 2:
            var z=-20.2-j*12
            var dx=x+j*3.4
            if (i+j)%6==0:continue
            var tree=add_prop("Tree"+str((i+j)%3),dx,z,i*2.41,73)
            tree.scale=Vector3.ONE*(1.3+.26*cos(x*.83+j))
            obstacle(dx,z,.57)
            if j==0:
                var b=add_prop("Bench",dx+2,z-1,PI,42)
                obstacle(dx+2,z-1,1.19)
                if i%2==1:add_prop("Lamp",dx-1.55,z+1.,1.,50)
            else:
                for n in [-1,1]:
                    var bush=add_prop("Tree"+str(i%3),dx+n*1.24,z-.36,i,46)
                    bush.position.y=-.87
                    bush.scale=Vector3(.53,.27,.5)
        if i%2==0:
            add_prop("Lamp",x,19,PI,50)
            if x< -3 or x>23:
                var tree=add_prop("Tree1",x-2.,19.,x,61)
                obstacle(x-2,19,.49)
    for i in 9:
        var bike=add_prop(["Street1","Street4","Street5"][i%3],-8-i*1.31,19.8,2.46+.14*sin(i),38)
        obstacle(bike.position.x,19.8,.81)
    for x in [-31,27,37]:
        add_prop("Car"+str(abs(x)%4),x,16,PI/2,54)
        obstacle(x,16,1.88)
    add_prop("Bus",33,-15.9,-PI/2,68)
    stops.append(Rect2(28.,14.25,10.,3.3))
    add_prop("Banh",-6,-20.7,0,42)
    obstacle(-6,-20.7,1.5)
    g.person(self,-7.85,-20.33,0,2)
    for i in 16:
        var npc=actor(i%2==0,COLORS[i%8])
        npc.scale=Vector3.ONE*(.89+.025*(i%6))
        var pos=Vector3(0,.034,0)
        var length=11.+i%4
        if i<3:
            pos=Vector3.ZERO
        elif i<10:
            pos.x=-33+(i-3)*10
            pos.z=23.+i%4*1.93
        else:
            pos.x=-36+(i-10)*13
            pos.z=-18.66-(i%2)*2.27
        people.append([npc,pos,length,2.82 if i==4 or i==8 else .93+.14*(i%4),0.])
    for i in 10:
        var bike=i%2==0
        var car=add_prop(["Street1","Street5","Street4"][i%3] if bike else "Car"+str((i>>1)%4),0,0,0,57)
        if bike:
            var rider=g.spawn(car,"Resident3",0,0,-.3)
            var tint=Color(COLORS[(i+1)%8])
            rider.set_instance_shader_parameter("palette",tint)
            for s in [-1,1]:
                g.spawn(rider,"RideLegNPC",.215*s,.84)
                g.spawn(rider,"RideArmNPC",.222*s,1.32).set_instance_shader_parameter("palette",tint)
        cars.append(car)
    preload("res://mobile/batch.gd").group(self)
    walker=actor(false,"fff9f2",true)
    parked=Node3D.new()
    add_child(parked)

func shop(x,z,a,index):
    var dir=Vector2(sin(a),cos(a))
    var main=add_prop("Toa",x-dir.x*3.51,z-dir.y*3.51,a)
    var style=posmod(index*7,4)
    main.scale=Vector3(7.03,(6.54+3.24*(1+style%3))/3.1,7.)
    add_prop("Facade"+str(style),x,z,a,67)
    add_prop("Front"+str(index%12),x,z,a,62)
    if absf(a)>2:
        stops.append(Rect2(x-3.52,-z-7.,7.04,7.34))
    else:stops.append(Rect2(x-3.51-dir.x*3.43,-z-3.5,7.02,7.))

func enter():
    if !loaded:setup(get_parent())
    g.player.position=Vector3(1.87,.037,7.35)
    g.yaw=.054
    facing=g.yaw
    g.vehicle.reparent(parked,false)
    parked.position=Vector3(4.,.035,7.34)
    parked.rotation.y=-1.1
    walking=true
    for person in people:person[4]=0.
    time=1.13
    hello=0.
    g.rebike()
    step(0.)

func leave():
    if loaded and g.vehicle.get_parent()==parked:g.vehicle.reparent(g.player,false)
    walking=false

func distance():return g.player.position.distance_to(parked.position)
func mount():
    if walking:
        if distance()>3.3:
            g.message("Đến gần xe để lên xe")
            return
        g.player.position=parked.position
        g.yaw=-parked.rotation.y
        g.vehicle.reparent(g.player,false)
    else:
        if absf(g.speed)>.45:
            g.message("Phanh để xuống xe")
            return
        var normal=Vector3(cos(g.yaw),0,sin(g.yaw))*(1.57 if g.model==3 else .97)
        var target=g.player.position+normal
        if blocked(target,.32):target=g.player.position-normal
        if blocked(target,.32):
            g.message("Hãy đỗ ở chỗ thoáng hơn")
            return
        parked.position=g.player.position
        parked.rotation.y=-g.yaw
        g.vehicle.reparent(parked,false)
        g.player.position=target
        facing=g.yaw
    walking=!walking
    g.hud.clear_inputs()
    g.steering=0.
    g.speed=0.
    g.power=0.
    g.mode=0
    g.reset_view()
    g.rebike()
    step(0.)

func blocked(p,pad):
    if absf(p.x)>51.-pad or p.z>33.74-pad or p.z< -21.7+pad:return true
    for c in obstacles:
        if (p.x-c.x)**2+(p.z-c.z)**2<(c.y+pad)**2:return true
    for rect in stops:
        if rect.grow(pad).has_point(Vector2(p.x,p.z)):return true
    return false

func move(delta):
    var pad=.25 if walking else 1.15 if g.model==3 else .55
    var origin=g.player.position
    if !blocked(origin+delta,pad):
        g.player.position+=delta
    elif walking:
        for axis in [Vector3.RIGHT,Vector3.BACK]:
            if !blocked(g.player.position+axis*delta,pad):g.player.position+=axis*delta
    else:g.speed=0.

func stroll(dt):
    var stick=(g.hud.stick+Input.get_vector("ui_left","ui_right","ui_up","ui_down")).limit_length()
    var fast=g.hud.down("run") or Input.is_key_pressed(KEY_SHIFT)
    g.speed=move_toward(g.speed,stick.length()*(4.58 if fast else 1.65),dt*11.)
    if stick.length()>.06:
        var target=g.yaw+g.orbit+(PI if g.mode==2 else 0.)+atan2(stick.x,-stick.y)
        facing=lerp_angle(facing,target,1.-exp(-dt*14.))
    var delta=Vector3(sin(facing),0,-cos(facing))*g.speed*dt
    move(delta)
    step(dt)

func step(dt):
    time+=dt
    hello-=dt
    walker.visible=walking
    if walking:
        walker.position=g.player.position
        walker.rotation.y=-facing
        walker.pose(g.speed,dt,time)
    near=-1
    vendor=walking and g.player.position.distance_to(Vector3(-7.85,0,20.33))<3.05
    var best=3.1
    for i in people.size():
        var entry=people[i]
        var npc=entry[0]
        var origin=entry[1]
        var radius=entry[2]
        var speed=entry[3]
        var wave=hello>0 and i==greeted
        if wave:entry[4]+=dt
        var t=(time-entry[4])*speed+i*2.67
        var angle
        if i<3:
            var r=6.1+i*.89
            var a=t/r+2.19*i+1.
            npc.position=Vector3(sin(a)*r,.038,cos(a)*r)
            angle=a-PI*.5
        else:
            var k=fposmod(t,4*radius)
            npc.position=origin+Vector3.RIGHT*(absf(2*radius-k)-radius)
            angle=PI*.5 if k<2*radius else -PI*.5
        var dist=npc.position.distance_to(g.player.position)
        if walking and dist<best:
            near=i
            best=dist
        if dist>34:continue
        if wave:
            var gap=g.player.position-npc.position
            angle=-atan2(gap.x,-gap.z)
        npc.rotation.y=angle if dt==0 else lerp_angle(npc.rotation.y,angle,1.-exp(-9.*dt))
        npc.pose(0. if wave else speed,dt,time+i,wave,dist)
    for i in cars.size():
        var car=cars[i]
        var lane=i%2
        var r=11.35+lane*2.27
        var a=time*(.49-lane*.088)+floori(i*.5)*TAU/5+lane*.42
        car.position=Vector3(sin(a)*r,.008,cos(a)*r)
        car.rotation.y=a-PI*.5
        car.rotation.z=.112 if lane==0 else .016
        car.set_instance_shader_parameter("brake",smoothstep(.77,1.,sin(a*2.)))

var greeted=-1
func greet():
    if near<0:return
    greeted=near
    hello=1.85
    g.message(npc_lines[near%4])

func arm(dir,d):
    var origin=g.player.position
    var step=.84
    while step<d:
        var p=origin+dir*step
        if Vector2(p.x,p.z).length()<1.84:return step
        for rect in stops:
            if rect.grow(.25).has_point(Vector2(p.x,p.z)):return step
        step+=.34
    return d
