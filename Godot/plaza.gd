extends Node3D
const PAINT=preload("res://mobile/paint.gd")
# Không gian dựng tay, X dọc bờ hồ. +Z trong Godot hướng về hồ.
const ACTOR=preload("res://cast.gd")
const COLORS=["db6262","398477","f2d499","577e9b","e988be","ece1ce","765269","333745"]
var g
var life=preload("res://mobile/lakeside.gd").new()
var people=[]
var world=preload("res://mobile/square_world.gd").new()
var cars=[]
var roadside=[]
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
        var variant=absi(x)%4
        var auto=add_prop("Car"+str(variant),x,16,PI/2,54)
        roadside.append([auto,variant])
    add_prop("Bus",33,-15.9,-PI/2,68)
    stops.append(Rect2(28.,14.25,10.,3.3))
    add_prop("Banh",-6,-20.7,0,42)
    obstacle(-6,-20.7,1.5)
    g.person(self,-7.85,-20.33,0,2)
    for i in 16:
        var npc=actor(i%2==0,COLORS[i%8])
        npc.scale=Vector3.ONE*(.956+.017*(i%6))
        npc.identity(g,i+1)
        people.append(npc)
    for i in 10:
        var bike=i%2==0
        var car=add_prop(["Street1","Street5","Street4"][i%3] if bike else "Car"+str((i>>1)%4),0,0,0,57)
        if bike:
            var rider=g.spawn(car,"Resident3",0,0,-.3)
            var tint=Color(COLORS[(i+1)%8])
            PAINT.apply(rider,"palette",tint)
            for s in [-1,1]:
                g.spawn(rider,"RideLegNPC",.215*s,.84)
                PAINT.apply(g.spawn(rider,"RideArmNPC",.222*s,1.32),"palette",tint)
        cars.append(car)
    preload("res://mobile/batch.gd").group(self)
    walker=actor(false,"fff9f2",true)
    walker.identity(g,0)
    life.setup(self)
    parked=Node3D.new()
    add_child(parked)
    add_child(world)
    world.setup(self)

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
    process_mode=Node.PROCESS_MODE_INHERIT
    if !loaded:setup(get_parent())
    else:world.reset()
    g.player.position=Vector3(1.87,.037,7.35)
    g.yaw=.054
    facing=g.yaw
    if g.vehicle.get_parent()!=parked:g.vehicle.reparent(parked,false)
    parked.position=Vector3(4.,.035,7.34)
    parked.rotation.y=-1.1
    walking=true
    life.reset()
    greeted=-1
    time=1.13
    hello=0.
    g.rebike()
    step(0.)

func leave():
    if loaded:
        life.reset()
        world.reset()
    process_mode=Node.PROCESS_MODE_DISABLED
    if loaded and g.vehicle.get_parent()==parked:g.vehicle.reparent(g.player,false)
    walking=false

func nearby_auto():
    for item in roadside:
        if !item[0].visible:continue
        var offset=item[0].to_local(g.player.position)
        if absf(offset.x)<2.78 and absf(offset.z)<1.96:return item
    return []

func distance():
    return 0. if nearby_auto() else g.player.position.distance_to(parked.position)
func mount():
    if life.seated or life.remaining>0.:return
    if world.fall.down:return
    if walking:
        if distance()>3.3:
            g.message("Đến gần xe để lên xe")
            return
        var option=nearby_auto()
        if option:
            option[0].hide()
            option[2].disabled=true
            parked.transform=option[0].transform
            world.variant=option[1]
            g.model=3
        g.player.position=parked.position
        g.yaw=-parked.rotation.y
        g.vehicle.reparent(g.player,false)
    else:
        if absf(g.speed)>.45 or (world.car and world.car.linear_velocity.length()>.55):
            g.message("Phanh để xuống xe")
            return
        var normal=Vector3(cos(g.yaw),0,sin(g.yaw))*(1.57 if g.model==3 else .97)
        var target=g.player.position-normal
        if blocked(target,.32):target=g.player.position+normal
        if blocked(target,.32):
            g.message("Hãy đỗ ở chỗ thoáng hơn")
            return
        parked.position=g.player.position
        parked.rotation.y=-g.yaw
        if g.vehicle.get_parent()!=parked:g.vehicle.reparent(parked,false)
        g.player.position=target
        facing=g.yaw
    world.combat.reset()
    world.source=g.camera.global_transform
    world.transition=.4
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
    for item in roadside:
        if !item[0].visible:continue
        var local=item[0].to_local(p)
        if absf(local.x)<1.+pad and absf(local.z)<world.LENGTH[item[1]]+pad:return true
    for c in obstacles:
        if (p.x-c.x)**2+(p.z-c.z)**2<(c.y+pad)**2:return true
    for rect in stops:
        if rect.grow(pad).has_point(Vector2(p.x,p.z)):return true
    return false

func move(delta):
    var pad=.25 if walking else 1.15 if g.model==3 else .55
    var origin=g.player.position
    if walking and g.model==3:
        var before=parked.to_local(origin)
        var after=parked.to_local(origin+delta)
        if absf(after.x)<1.1 and absf(after.z)<world.LENGTH[world.variant]+.2 and after.length()<before.length():return
    if !blocked(origin+delta,pad):
        g.player.position+=delta
    elif walking:
        for axis in [Vector3.RIGHT,Vector3.BACK]:
            if !blocked(g.player.position+axis*delta,pad):g.player.position+=axis*delta
    else:g.speed=0.

func stroll(dt):
    if life.seated:
        step(dt)
        walker.sit_pose(life.eating,time)
        return
    if world.fall.down:
        g.player.position=world.hero.position
        step(dt)
        return
    var stick=(g.hud.stick+Input.get_vector("ui_left","ui_right","ui_up","ui_down")).limit_length()
    var fast=g.hud.down("run") or Input.is_key_pressed(KEY_SHIFT)
    g.speed=move_toward(g.speed,stick.length()*((5.2 if life.fed>0. else 4.58) if fast else 1.65),dt*11.)
    if stick.length()>.06:
        var target=g.yaw+g.orbit+(PI if g.mode==2 else 0.)+atan2(stick.x,-stick.y)
        facing=lerp_angle(facing,target,1.-exp(-dt*14.))
    var heading=facing
    if world.combat.aiming:
        facing=g.yaw+g.orbit
        heading=facing+atan2(stick.x,-stick.y)
    var delta=Vector3(sin(heading),0,-cos(heading))*g.speed*dt
    move(delta)
    step(dt)

func step(dt):
    time+=dt
    hello-=dt
    walker.visible=walking
    if walking and !world.fall.down:
        world.hero.position=g.player.position
        walker.rotation.y=-facing
        walker.pose(g.speed,dt,time)
    near=-1
    vendor=walking and g.player.position.distance_to(Vector3(-7.85,0,20.33))<3.05
    world.pedestrian_step(dt)
    for i in cars.size():
        var car=cars[i]
        var lane=i%2
        var r=11.35+lane*2.27
        var a=time*(.49-lane*.088)+floori(i*.5)*TAU/5+lane*.42
        car.position=Vector3(sin(a)*r,.008,cos(a)*r)
        car.rotation.y=a-PI*.5
        if dt>0. and walking and !world.fall.down:
            var rel=car.to_local(g.player.position)
            if absf(rel.x)<(.53 if lane==0 else 1.03) and absf(rel.z)<(1.13 if lane==0 else 2.12):
                world.stumble(-car.basis.z*41.)
        car.rotation.z=.112 if lane==0 else .016
        PAINT.apply(car,"brake",smoothstep(.77,1.,sin(a*2.)))

var greeted=-1
func greet():
    if near<0:return
    world.crowd[near].idle()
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
