extends SceneTree
# Test tối thiểu không phụ thuộc GLB bên ngoài.
func _initialize():call_deferred("test")
func child(parent,node):
    parent.add_child(node)
    return node
func solid(parent,size,pos):
    var col=child(parent,CollisionShape3D.new())
    col.shape=BoxShape3D.new()
    col.shape.size=size
    col.position=pos
    return col
func test():
    var stage=child(root,Node3D.new())
    var mat=preload("res://mobile/materials.gd")
    for name in ["hair","skin","cornea","cloth","iris"]:
        for desktop in [true,false]:
            var result=mat.tune(StandardMaterial3D.new(),name,desktop)
            assert(result.metallic==0)
    var ground=child(stage,StaticBody3D.new())
    solid(ground,Vector3(40,.4,40),Vector3(0,-.2,0))
    var player=preload("res://mobile/driver.gd").new()
    player.visual=child(player,Node3D.new())
    player.capsule=solid(player,Vector3(.55,1.78,.55),Vector3(0,.89,0))
    player.collision_layer=2
    player.collision_mask=5
    player.boom=child(player,SpringArm3D.new())
    player.boom.position.y=1.48
    player.camera=child(player,Camera3D.new())
    player.clips=child(player,AnimationPlayer.new())
    var lib=AnimationLibrary.new()
    for key in player.names:
        var clip=Animation.new()
        clip.loop_mode=Animation.LOOP_LINEAR
        lib.add_animation(key,clip)
    player.clips.add_animation_library("",lib)
    player.tree=child(player,AnimationTree.new())
    var gun=preload("res://mobile/aim.gd").new()
    gun.camera=player.camera
    gun.actor=player
    gun.muzzle=child(player,Marker3D.new())
    gun.muzzle.position=Vector3(.3,1.4,-.5)
    gun.ray=child(player,RayCast3D.new())
    gun.flash=child(gun.muzzle,GPUParticles3D.new())
    gun.flash.one_shot=true
    gun.flash.emitting=false
    gun.left_goal=child(player,Marker3D.new())
    gun.right_goal=child(player,Marker3D.new())
    gun.chest_goal=child(player,Marker3D.new())
    player.combat=child(player,gun)
    child(stage,player)
    var wall=child(stage,StaticBody3D.new())
    solid(wall,Vector3(10,8,1),Vector3(0,3,-8))
    var pad=preload("res://mobile/pad.gd").new()
    pad.actor=player
    child(stage,pad)
    var car=preload("res://mobile/car.gd").new()
    car.position=Vector3(2,.43,0)
    car.collision_layer=4
    solid(car,Vector3(1.76,1.12,3.8),Vector3(0,.51,0))
    var i=0
    for name in ["front_left","front_right","rear_left","rear_right"]:
        var wheel=child(car,VehicleWheel3D.new())
        wheel.position=Vector3(.8 if i%2==0 else -.8,.12,1.25 if i<2 else -1.25)
        car.set(name,wheel)
        i+=1
    car.door=child(car,Marker3D.new())
    car.door.position=Vector3(-1.41,.05,0)
    car.boom=child(car,SpringArm3D.new())
    car.boom.spring_length=5.
    child(stage,car)
    for k in 20:await physics_frame
    assert(player.tree.tree_root.get_blend_point_count()==4)
    player.command("aim",true)
    player.command("fire",true)
    for k in 5:await physics_frame
    assert(gun.cursor>0)
    player.command("aim",false)
    player.command("fire",false)
    car.freeze=true
    car.linear_velocity=Vector3.ZERO
    player.command("use",true)
    await physics_frame
    await physics_frame
    assert(player.car==car and !player.visual.visible)
    for k in 6:await physics_frame
    player.command("use",true)
    await physics_frame
    await physics_frame
    assert(!player.car and player.visual.visible)
    player.axis=Vector2(0,-1)
    for k in 16:await physics_frame
    assert(player.blend.length()>.1)
    print("KIT PASS")
    quit()
