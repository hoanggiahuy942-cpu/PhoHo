extends Node3D
const PAINT=preload("res://mobile/paint.gd")
## Dùng chung tia ngắm và tia kiểm tra nòng với bộ điều khiển nhân vật có rig.
var world
var g
var gun=preload("res://mobile/aim.gd").new()
var prop:=Node3D.new()
var aiming:=false
var pending:=false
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

func reset():
    aiming=false
    pending=false
    recoil=0.
    gun.weight=0.
    prop.hide()
    shine.hide()
    for mark in gun.marks:mark.hide()

func toggle():
    if !world.plaza.walking or world.fall.down:return
    aiming=!aiming
    pending=false
    if aiming:
        if g.mode==2:g.orbit+=PI
        g.mode=0
        g.pitch=clampf(g.pitch,-.29,.46)

func _physics_process(dt):
    if !g.square or g.hud.menu or !world.plaza.walking or world.fall.down:return
    var trigger=aiming and (pending or g.hud.down("fire"))
    if trigger and gun.cooldown<=dt:recoil=1.
    gun.tick(dt,aiming,trigger)
    pending=false
    recoil=maxf(0.,recoil-dt*10.)
    shine.visible=recoil>.45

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
    var grip=g.player.position+Vector3.UP*1.34+right*.113+(-dir*cos(pitch)+Vector3.UP*sin(pitch))*(.57-recoil*.05)
    prop.global_position=grip
    prop.look_at(grip+toward,Vector3.UP)
    # Giải hai đoạn cánh tay, uốn khuỷu trong shader tay áo.
    for i in 2:
        var arm=actor.arms[i]
        var offset=actor.to_local(grip-right*.043*(1-i))-arm.position
        var reach=clampf(offset.length(),.12,.646)
        var bend=acos(clampf((reach*reach-.3*.3-.35*.35)/(.6*.35),-1.,1.))
        var lift=atan2(.35*sin(bend),.3+.35*cos(bend))
        arm.rotation=Vector3(acos(-offset.y/offset.length())-lift,atan2(-offset.x,-offset.z),0.)
        PAINT.apply(arm,"flex",Vector2(.3,bend))
