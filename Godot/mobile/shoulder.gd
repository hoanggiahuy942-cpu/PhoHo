extends Node3D
const PAINT=preload("res://mobile/paint.gd")
## Dùng chung tia ngắm và tia kiểm tra nòng với bộ điều khiển nhân vật có rig.
var world
var g
var gun=preload("res://mobile/aim.gd").new()
var prop:=Node3D.new()
var aiming:=false
var pending:=false
var flash_time:=0.
var sound:=AudioStreamPlayer.new()
var extension:=Node3D.new()
var weapon:=0
var ready_pose:=false
var recoil:=0.
var shine:=OmniLight3D.new()

func part(size,pos,color):
    var mesh=BoxMesh.new()
    mesh.size=size
    var paint=StandardMaterial3D.new()
    paint.albedo_color=Color(color)
    paint.metallic=.56
    paint.roughness=.32
    mesh.material=paint
    var node=MeshInstance3D.new()
    node.mesh=mesh
    node.position=pos
    prop.add_child(node)
    return node

func setup(stage):
    world=stage
    g=stage.g
    add_child(prop)
    part(Vector3(.058,.065,.255),Vector3(0,.05,-.078),"222734")
    part(Vector3(.052,.124,.069),Vector3.ZERO,"343032").rotation.x=-.21
    part(Vector3(.016,.014,.027),Vector3(0,.089,-.177),"c27439")
    prop.add_child(extension)
    part(Vector3(.064,.081,.28),Vector3(0,.054,-.327),"333b47").reparent(extension,false)
    part(Vector3(.047,.152,.072),Vector3(0,-.051,-.161),"151825").reparent(extension,false)
    part(Vector3(.035,.042,.14),Vector3(0,.055,-.53),"1e2229").reparent(extension,false)
    extension.hide()
    # Tiếng nổ ngắn được tổng hợp một lần, dùng chung khi giữ nút.
    add_child(sound)
    var wav=AudioStreamWAV.new()
    wav.format=AudioStreamWAV.FORMAT_16_BITS
    wav.mix_rate=22050
    var buf=PackedByteArray()
    buf.resize(11024)
    var rng=RandomNumberGenerator.new()
    rng.seed=95
    var low=0.
    for i in 5512:
        var t=i/22050.
        var noise=rng.randf_range(-1.,1.)
        low=lerpf(low,noise,.24)
        var burst=noise*exp(-t*96.)+.88*low*exp(-t*21.)+.5*sin(520*t)*exp(-t*27.)
        buf.encode_s16(i*2,clampi(int(burst*14200.),-32767,32767))
    wav.data=buf
    sound.stream=wav
    sound.max_polyphony=3
    gun.camera=g.camera
    gun.actor=stage.hero
    gun.ray=stage.child(self,RayCast3D.new())
    gun.ray.collision_mask=1|2|8
    gun.muzzle=stage.child(prop,Marker3D.new())
    gun.muzzle.position=Vector3(0,.051,-.224)
    gun.flash=stage.child(gun.muzzle,GPUParticles3D.new())
    var fx=gun.flash
    fx.emitting=false
    fx.one_shot=true
    fx.amount=7
    fx.lifetime=.085
    fx.explosiveness=.97
    var mat=ParticleProcessMaterial.new()
    mat.direction=Vector3.FORWARD
    mat.spread=26.
    mat.initial_velocity_min=1.4
    mat.initial_velocity_max=4.1
    fx.process_material=mat
    var spark=SphereMesh.new()
    spark.radius=.024
    spark.height=.048
    spark.radial_segments=6
    spark.rings=3
    var m=StandardMaterial3D.new()
    m.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
    m.albedo_color=Color("ffcf62")*2.
    spark.material=m
    fx.draw_pass_1=spark
    gun.muzzle.add_child(shine)
    shine.light_color=Color("ffad47")
    shine.omni_range=1.6
    gun.chest_goal=stage.child(self,Marker3D.new())
    gun.left_goal=stage.child(self,Marker3D.new())
    gun.right_goal=stage.child(self,Marker3D.new())
    add_child(gun)
    reset()

func equip(index):
    weapon=index
    extension.visible=index==1
    gun.interval=.093 if index==1 else .21
    gun.muzzle.position.z=-.606 if index==1 else -.224
    sound.pitch_scale=1.24 if index==1 else 1.

func reset():
    aiming=false
    pending=false
    recoil=0.
    ready_pose=false
    flash_time=0.
    gun.weight=0.
    prop.hide()
    shine.hide()
    for mark in gun.marks:mark.hide()

func toggle():
    if !world.plaza.walking or world.fall.down:return
    aiming=!aiming
    ready_pose=false
    flash_time=0.
    print("PHOHO_AIM ",aiming)
    pending=false
    if aiming:
        if g.mode==2:g.orbit+=PI
        g.mode=0
        g.pitch=clampf(g.pitch,-.29,.46)

func _physics_process(dt):
    if !g.square or g.hud.menu or !world.plaza.walking or world.fall.down:return
    # Chờ nòng vào vị trí và hồi cò trước khi lấy lần chạm ra khỏi hàng đợi.
    var trigger=aiming and ready_pose and (pending or g.hud.down("fire"))
    var before=gun.shots
    gun.tick(dt,aiming,trigger)
    flash_time=maxf(0.,flash_time-dt)
    recoil=maxf(0.,recoil-dt*7.)
    if gun.shots!=before:
        pending=false
        recoil=1.
        flash_time=.115
        sound.play()
        if gun.shots==1:print("PHOHO_FIRE ",gun.shots)
    shine.visible=aiming and recoil>.45

func feedback(ui,center):
    ui.label(("M9" if weapon==0 else "K9")+"   •   "+str(gun.shots),ui.w-111,ui.h-214,19,ui.SUN,.5)
    if flash_time<=0.:return
    var start=gun.muzzle.global_position
    if !g.camera.is_position_behind(start):
        var a=g.camera.unproject_position(start)
        var b=center if g.camera.is_position_behind(gun.endpoint) else g.camera.unproject_position(gun.endpoint)
        ui.draw_line(a,a.lerp(b,.87),Color(1,.8,.33,flash_time*5.),2.,true)
        ui.draw_circle(a,flash_time*148.,Color(1,.48,.11,.65))
        ui.draw_circle(a,flash_time*71.,Color("fffad4"))
    if gun.impacted:
        for v in [Vector2(1,1),Vector2(1,-1),Vector2(-1,1),Vector2(-1,-1)]:
            ui.draw_line(center+v*7,center+v*15,Color("ff664b"),4.,true)

func frame(_dt,dir,d):
    var w=gun.weight
    prop.visible=aiming
    if w<.001:return
    var right=Vector3(dir.z,0,-dir.x)
    var eye=g.player.position+Vector3.UP*1.54+right*.51
    var toward=(-dir-Vector3.UP*g.pitch).normalized()
    var from=eye-toward*minf(1.22,d)
    var aim=Transform3D(Basis.looking_at(toward,Vector3.UP),from)
    g.camera.transform=g.camera.transform.interpolate_with(aim,w)
    g.camera.fov=lerpf(g.camera.fov,39.,w)
    if !aiming:return
    var actor=world.plaza.walker
    var pitch=-atan(g.pitch)+recoil*.09
    actor.body.rotation.x=pitch*.13
    actor.body.position.z=-1.23*sin(actor.body.rotation.x)
    actor.body.rotation.y=-.095
    var grip=g.player.position+Vector3.UP*(actor.shoulder-.04)+right*.113+(-dir*cos(pitch)+Vector3.UP*sin(pitch))*(actor.wrist+.019-recoil*.05)
    prop.global_position=grip
    prop.look_at(grip+toward,Vector3.UP)
    ready_pose=true
    # Giải hai đoạn cánh tay, uốn khuỷu trong shader tay áo.
    for i in 2:
        var arm=actor.arms[i]
        var offset=actor.to_local(grip-right*.043*(1-i))-arm.position
        var a=actor.elbow
        var b=actor.wrist-a+.089
        var reach=clampf(offset.length(),.12,a+b-.001)
        var bend=acos(clampf((reach*reach-a*a-b*b)/(2.*a*b),-1.,1.))
        var lift=atan2(b*sin(bend),a+b*cos(bend))
        arm.rotation=Vector3(acos(-offset.y/offset.length())-lift,atan2(-offset.x,-offset.z),0.)
        PAINT.apply(arm,"flex",Vector2(a,bend))
