extends Node3D
const PAINT=preload("res://mobile/paint.gd")

const CITY = preload("res://city.gd")
const HUD = preload("res://hud.gd")
const LUCK = [-.95, .94, -.45, 1.06, -.94, .85, -.74, .05]
const FINISH = 218.0
const BIKES = [1,4,5]
var bank := {}
var art := ShaderMaterial.new()
var wet := ShaderMaterial.new()
var camera := Camera3D.new()
var lens := ColorRect.new()
var last_distance=0.
var sun := DirectionalLight3D.new()
var env := Environment.new()
var mirror := SubViewport.new()
var reflected := Camera3D.new()
var alley := Node3D.new()
var city
var plaza=preload("res://plaza.gd").new()
var square=false
var jobs=preload("res://dispatch.gd").new()
var hud
var lane
var petals
var player := Node3D.new()
var vehicle := Node3D.new()
var model := 0
var wheels := []
var shops := []
var coins := []
var hits := 0
var next := 0
var money := 60
var speed := 0.0
var steering := 0.0
var power := 0.0
var yaw := 0.0
var mode := 0
var orbit := 0.0
var pitch := 0.0
var drag := Vector2.ZERO
var held := 0.0
var tet := true
var hd := true
var crisp := true
var elapsed := 0.0
var finished := false
var notice := ""
var timer := 0.0
var preset := 0
var storage := ConfigFile.new()

var initialized:=false

func _ready():
    storage.load("user://lantern.cfg")
    money=storage.get_value("game","wallet",60)
    hd=storage.get_value("game","cinema",false)
    crisp=storage.get_value("game","crisp",true)
    Engine.max_fps=60
    if bank.is_empty() and !load_meshes():
        push_error("Không đọc được lưới 3D")
        return
    light()
    add_child(alley)
    city=CITY.new()
    add_child(city)
    city.setup(self)
    add_child(jobs)
    jobs.setup(self)
    add_child(plaza)
    add_child(player)
    player.add_child(vehicle)
    add_child(camera)
    camera.make_current()
    hud=HUD.new()
    var layer=CanvasLayer.new()
    add_child(layer)
    layer.add_child(lens)
    lens.mouse_filter=Control.MOUSE_FILTER_IGNORE
    lens.material=ShaderMaterial.new()
    lens.material.shader=preload("res://polish.gdshader")
    lens.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    layer.add_child(hud)
    hud.setup(self)
    start(-2)
    initialized=true
    if OS.is_debug_build():
        if "--legacy" in OS.get_cmdline_user_args():
            start(-1)
            verify_legacy()
        elif "--action" in OS.get_cmdline_user_args():verify_action()
        elif "--verify" in OS.get_cmdline_user_args():verify()
        elif "--smoke" in OS.get_cmdline_user_args():smoke()

func save():
    storage.set_value("game","wallet",money)
    storage.set_value("game","cinema",hd)
    storage.set_value("game","crisp",crisp)
    if plaza.loaded:plaza.life.store_state()
    storage.save("user://lantern.cfg")

func load_meshes() -> bool:
    art.shader=preload("res://street.gdshader")
    for pair in [["skin_map","Skin.webp"],["features","Details.webp"],["stones","pavers.jpg"],["pavement","road.jpg"],["flowers","Mai.png"],["sign_atlas","Hoi.png"],["leaf","foliage.webp"],["plaster","plaster.jpg"],["bounce","Nang.png"]]:
        var tex=load("res://data/"+pair[1])
        if !tex:return false
        art.set_shader_parameter(pair[0],tex)
    wet.shader=preload("res://wet.gdshader")
    wet.set_shader_parameter("grit",preload("res://data/Ngo.png"))
    var smooth_art=art.duplicate()
    smooth_art.set_shader_parameter("smooth_body",true)
    smooth_art.set_shader_parameter("tet",false)
    # Tóc dùng lại khe sampler của mắt, không tăng số texture unit trên GLES.
    var hair_art=smooth_art.duplicate()
    hair_art.set_shader_parameter("features",load("res://data/Hair.webp"))
    var normals={}
    var data=FileAccess.open("res://data/smooth.dat",FileAccess.READ)
    if !data:return false
    while data.get_position()<data.get_length():
        var label=data.get_buffer(data.get_8()).get_string_from_utf8()
        var count=data.get_32()
        if label.is_empty() or count<1 or count*12>data.get_length()-data.get_position():return false
        normals[label]=data.get_buffer(count*12).to_vector3_array()
        if normals[label].size()!=count:return false
    var stream=FileAccess.open("res://data/scene.meshdata",FileAccess.READ)
    if !stream:return false
    while stream.get_position()<stream.get_length():
        var label=stream.get_buffer(stream.get_8()).get_string_from_utf8()
        var n=stream.get_32()
        if label.is_empty() or n<1 or n%3 or n*16>stream.get_length()-stream.get_position():return false
        var points=stream.get_buffer(n*12).to_vector3_array()
        var colors=stream.get_buffer(n*4)
        if points.size()!=n or colors.size()!=n*4:return false
        bank[label]=make_mesh(points,colors,normals.get(label),hair_art if label.begins_with("Hair") else smooth_art)

    return bank.has_all(["Square","Fountain","SleeveL","PortraitM","Car0","Rim"])

func make_mesh(points,colors,normals=null,mat=null):
    var arrays=[]
    arrays.resize(Mesh.ARRAY_MAX)
    arrays[Mesh.ARRAY_VERTEX]=points
    if normals!=null:arrays[Mesh.ARRAY_NORMAL]=normals
    if RenderingServer.get_current_rendering_method()!="gl_compatibility":
        arrays[Mesh.ARRAY_CUSTOM0]=colors
        return finish_mesh(arrays,Mesh.ARRAY_CUSTOM_RGBA8_UNORM,mat if normals!=null else art)
    # GLES đọc kênh CUSTOM0 dạng số thực. Chuyển RGBA8 bằng mã native
    # để giữ nguyên mã vật liệu trong alpha, kể cả các lưới lớn.
    var count=points.size()
    var w=mini(count,1024)
    var h=ceili(float(count)/w)
    colors.resize(w*h*4)
    var img=Image.create_from_data(w,h,false,Image.FORMAT_RGBA8,colors)
    img.convert(Image.FORMAT_RGBAF)
    var floats=img.get_data().to_float32_array()
    floats.resize(count*4)
    arrays[Mesh.ARRAY_CUSTOM0]=floats
    return finish_mesh(arrays,Mesh.ARRAY_CUSTOM_RGBA_FLOAT,mat if normals!=null else art)

func finish_mesh(arrays,format,material):
    var mesh=ArrayMesh.new()
    mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays,[],{},format<<Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT)
    mesh.surface_set_material(0,material)
    return mesh

func spawn(parent,label,x=0.,y=0.,z=0.,a=0.):
    var item=MeshInstance3D.new()
    item.mesh=bank[label]
    item.position=Vector3(x,y,-z)
    item.rotation.y=-a
    item.name=label
    if label.begins_with("Tree") or label in ["Lamp","Bench"]:item.set_meta("batchable",true)
    parent.add_child(item)
    return item

func light():
    var world=WorldEnvironment.new()
    world.environment=env
    add_child(world)
    env.background_mode=Environment.BG_SKY
    env.sky=Sky.new()
    var sky=ShaderMaterial.new()
    sky.shader=preload("res://sky.gdshader")
    env.sky.sky_material=sky
    env.sky.radiance_size=Sky.RADIANCE_SIZE_128
    env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
    env.ambient_light_color=Color("c6cbef")
    env.ambient_light_energy=.76
    env.tonemap_mode=Environment.TONE_MAPPER_ACES
    env.tonemap_exposure=.91
    env.fog_enabled=true
    env.fog_light_color=Color("ffdbb9")
    env.fog_light_energy=.48
    env.fog_sun_scatter=.062
    env.adjustment_enabled=true
    env.adjustment_saturation=1.13
    env.adjustment_contrast=1.05
    env.glow_intensity=.35
    env.glow_hdr_threshold=1.18
    sun.light_color=Color("ffcf96")
    sun.light_energy=1.68
    sun.shadow_enabled=hd
    sun.shadow_normal_bias=.65
    sun.shadow_bias=.045
    sun.directional_shadow_max_distance=36
    sun.directional_shadow_mode=DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
    sun.shadow_blur=1.55
    add_child(sun)
    sun.look_at(Vector3(.62,-.82,.92))
    camera.near=.13
    camera.far=153
    mirror.size=Vector2i(432,243)
    mirror.render_target_update_mode=SubViewport.UPDATE_DISABLED
    add_child(mirror)
    mirror.add_child(reflected)
    reflected.cull_mask=1
    reflected.near=.16
    reflected.far=42
    reflected.make_current()
    wet.set_shader_parameter("mirror",mirror.get_texture())

func quality():
    env.glow_enabled=hd
    lens.visible=hd
    # Tách độ nét khỏi bóng và bloom. Không làm mờ hậu cảnh khi ngắm.
    camera.attributes=null
    get_viewport().msaa_3d=Viewport.MSAA_2X if hd else Viewport.MSAA_DISABLED
    var ceiling=1920. if crisp else 1056.
    get_viewport().scaling_3d_scale=clampf(ceiling/maxf(get_window().size.x,1.),.45,1.)
    # Giữ bóng gần trên Vulkan. GLES tiết kiệm bỏ lượt vẽ đổ bóng.
    sun.shadow_enabled=hd or RenderingServer.get_current_rendering_method()=="mobile"
    sun.directional_shadow_max_distance=24 if hd else 17
    wet.set_shader_parameter("reflected",hd and tet)
    if !hd or !tet: mirror.render_target_update_mode=SubViewport.UPDATE_DISABLED

func build_alley():
    lane=spawn(alley,"Lane")
    lane.material_override=wet
    lane.layers=2
    var blooms=[]
    for k in range(-5,43):
        var z=k*6+3
        for i in [-1,1]:
            var a=-i*PI/2
            var house=spawn(alley,"Nha"+str(posmod(k+(2 if i>0 else 0),8)),i*4,0,z,a)
            house.visibility_range_end=48
            blooms.append(Vector3(i*2.78,.045,-z+(1.77 if i>0 else -2.36)))
            if (k+i+3)%3==0:
                var cart=spawn(alley,"Banh",i*2.96,.055,z,a)
                cart.visibility_range_end=32
                var seller=person(alley,i*3.58,z-.74,a,2)
                shops.append(seller)
            elif (k+i)%4==0:
                spawn(alley,"Street1",i*2.8,.055,z,i*.37).visibility_range_end=26
            elif (k-i)%5==0:
                person(alley,3.03*i,z,a,0)
        if blooms.size()>=6 or k==42:
            var garden=MultiMeshInstance3D.new()
            var multi=MultiMesh.new()
            multi.transform_format=MultiMesh.TRANSFORM_3D
            multi.mesh=bank["Mai"]
            multi.instance_count=blooms.size()
            for j in blooms.size():
                var b=Basis(Vector3.UP,j*1.83).scaled(Vector3.ONE*(.82+.09*(j%4)))
                multi.set_instance_transform(j,Transform3D(b,blooms[j]))
            garden.multimesh=multi
            garden.visibility_range_end=32
            alley.add_child(garden)
            blooms.clear()
    for k in range(-4,29):
        var z=5+k*9
        spawn(alley,"PhoTet",0,0,z).visibility_range_end=44
        if k%3==0:spawn(alley,"Chuc" if k%6==0 else "Cho",0,0,z+5).visibility_range_end=48
    for k in LUCK.size():
        var red=spawn(alley,"Loc",LUCK[k],0,19+k*25)
        red.visibility_range_end=36
        coins.append(red)
    petals=CPUParticles3D.new()
    petals.amount=86
    petals.lifetime=4.
    petals.emission_shape=CPUParticles3D.EMISSION_SHAPE_BOX
    petals.emission_box_extents=Vector3(3.,1.,6.)
    petals.gravity=Vector3(.18,-.62,.06)
    petals.direction=Vector3(1,0,0)
    petals.initial_velocity_min=.14
    petals.initial_velocity_max=.42
    petals.angular_velocity_min=-230
    petals.angular_velocity_max=170
    petals.local_coords=true
    var flower=QuadMesh.new()
    flower.size=Vector2(.046,.025)
    var mat=StandardMaterial3D.new()
    mat.billboard_mode=BaseMaterial3D.BILLBOARD_ENABLED
    mat.billboard_keep_scale=true
    mat.albedo_color=Color("ffbd24")
    mat.emission_enabled=true
    mat.emission=Color("e6770a")
    flower.material=mat
    petals.mesh=flower
    alley.add_child(petals)

func person(parent,x,z,a,kind):
    var person_model=preload("res://cast.gd").new()
    parent.add_child(person_model)
    var seed_value=posmod(roundi(z*7+x*5),31)+1
    person_model.setup(self,kind==0 or seed_value%3==0,Color(plaza.COLORS[seed_value%8]))
    person_model.identity(self,seed_value)
    person_model.position=Vector3(x,.058,-z)
    person_model.rotation.y=-a
    for mesh in [person_model.body]+person_model.arms+person_model.legs:
        mesh.visibility_range_end=16.
    if kind==2:person_model.arms[1].rotation.x=.48
    return person_model

func rebike():
    if square:plaza.world.motor()
    for child in vehicle.get_children():
        vehicle.remove_child(child)
        child.queue_free()
    wheels.clear()
    if model==3:
        if square:
            spawn(vehicle,("Chassis" if plaza.world.car else "Car")+str(plaza.world.variant))
        else:spawn(vehicle,"Car0")
        return
    var id=BIKES[model]
    var blade=id==4
    spawn(vehicle,"Scooter"+str(id))
    for i in [-1,1]:
        var tyre=spawn(vehicle,("TireBlade" if blade else "TireWave")+("Back" if i<0 else "Front"),0,.264 if blade else .286,i*(.645 if blade else .6125))
        wheels.append(tyre)
    if square and plaza.walking:return
    var rider=preload("res://cast.gd").new()
    vehicle.add_child(rider)
    var style=plaza.life
    rider.setup(self,style.female,Color(style.STYLE[style.equipped]),true)
    rider.identity(self,0)
    rider.dress(self,style.female,style.cut,style.equipped,Color(style.STYLE[style.equipped]))
    rider.position.z=.306 if blade else .292
    rider.ride_pose(self,blade)
    if tet:spawn(vehicle,"Qua")

func start(id):
    get_tree().paused=false
    if id>=0 and !city.open_map():
        hud.menu=false
        hud.search.hide()
        message("Không đọc được bản đồ • M01")
        return
    if id==-1 and !lane:build_alley()
    jobs.cancel()
    preset=id
    timer=0
    square=id==-2
    plaza.visible=square
    if !square:plaza.leave()
    tet=id==-1
    alley.visible=tet
    city.visible=!tet and !square
    if tet and model==3:model=0
    hud.clear_inputs()
    hud.menu=false
    finished=false
    hits=0
    next=0
    mode=0
    steering=0
    power=0
    speed=0
    vehicle.rotation=Vector3.ZERO
    reset_view()
    if tet:
        for coin in coins:coin.show()
        player.position=Vector3(0,.045,0)
        yaw=0
    elif square:
        plaza.enter()
    else:city.arrive(id)
    sun.light_color=Color("ffdfbe" if square else "ffcf96")
    env.sky.sky_material.set_shader_parameter("day",square)
    env.fog_sky_affect=.21 if square else .74
    env.tonemap_exposure=.75 if square else .91
    env.ambient_light_energy=.46 if square else .76
    env.fog_light_energy=.28 if square else .48
    sun.light_energy=.93 if square else 1.68
    env.fog_light_color=Color("e1c8b8" if square else "ffdbb9")
    env.ambient_light_color=Color("c1cade" if square else "c6cbef")
    env.adjustment_saturation=.99 if square else 1.13
    if RenderingServer.get_current_rendering_method()=="gl_compatibility":
        env.ambient_light_color=Color("cad8ed")
        env.ambient_light_energy=.72
        env.adjustment_contrast=1.0
        env.adjustment_saturation=.94
    env.fog_density=.012 if tet else .0075
    art.set_shader_parameter("tet",tet)
    art.set_shader_parameter("sign_atlas",load("res://data/Hoi.png" if tet else "res://data/signs.jpg"))
    quality()
    rebike()
    follow(0.)

func reset_view():
    last_distance=0
    orbit=0
    pitch=0
    drag=Vector2.ZERO
    held=0

func message(s):
    notice=s
    timer=1.9

func ride(dt):
    var braking=hud.down("brake") or Input.is_key_pressed(KEY_SPACE)
    var target=float(hud.down("gas") or Input.is_key_pressed(KEY_W))-float(hud.down("reverse") or Input.is_key_pressed(KEY_S))
    var stick=clampf(hud.axis+float(Input.is_key_pressed(KEY_D))-float(Input.is_key_pressed(KEY_A)),-1,1)
    steering=lerpf(steering,stick*(.56+.44*absf(stick)),1-exp(-dt*10.))
    power=lerpf(power,target,1-exp(-dt*15.))
    if square and plaza.world.car:
        plaza.world.drive(dt,power,steering,braking)
        return
    if braking:
        speed=move_toward(speed,0,dt*22)
        power=0
    else:
        var accel=15 if speed*power<0 else 9
        speed=clampf(speed+(power*accel-speed*(.95 if absf(target)<.05 else .32))*dt,-5,14 if tet else 22)
    if tet:
        yaw=lerp_angle(yaw,steering*.55,1-exp(-dt*9))
    else:
        yaw+=steering*clampf(speed/2.8,-1,1)*dt*(2.42-.054*absf(speed))
    var move=Vector3(sin(yaw),0,-cos(yaw))*speed*dt
    if tet:
        player.position+=move
        player.position.x=clampf(player.position.x,-1.93,1.93)
        if player.position.z>0:
            player.position.z=0
            speed=0
        var distance=-player.position.z
        if next<8 and distance>=19+25*next:
            if absf(player.position.x-LUCK[next])<.84:
                hits+=1
                message("Lì xì  +8.000 ₫")
            else:message("Lỡ một bao lì xì")
            coins[next].hide()
            next+=1
        if distance>=FINISH:
            money+=20+8*hits
            speed=0
            finished=true
            hud.clear_inputs()
            save()
    elif square:
        plaza.move(move)
        plaza.step(dt)
    else:city.drive(move,dt)
    vehicle.rotation.z=lerpf(vehicle.rotation.z,-steering*clampf(speed/8.,-1,1)*(.045 if model==3 else .23),1-exp(-dt*8))
    PAINT.apply(vehicle.get_child(0),"brake",1. if braking else 0.)
    for wheel in wheels:wheel.rotation.x-=speed*dt/(.264 if model==1 else .286)

func follow(dt):
    if hd:lens.material.set_shader_parameter("motion",0. if crisp else clampf(absf(speed)/32.,0.,.38))
    var step=drag*(1-exp(-dt*25.))
    drag-=step
    orbit+=step.x
    pitch=clampf(pitch+step.y,-.29,.72)
    if hud.looking():held=1.45
    else:held=maxf(0,held-dt)
    var foot=square and plaza.walking
    if !foot and held<=0 and absf(speed)>1.2:orbit=lerp_angle(orbit,0.,1-exp(-dt*2.7))
    player.rotation.y=-yaw
    var theta=orbit+(yaw*.17 if tet else yaw)+(PI if mode==2 else 0.)
    var d=[3.85,3.42,3.98,5.85,2.56][mode]+(2.45 if model==3 else 0.)
    var h=[1.55,.62,1.49,4.12,1.75][mode]+(.73 if model==3 else 0.)
    if foot:
        d=[4.46,2.45,1.79,6.21,1.34][mode]
        h=[1.89,.89,1.62,4.95,1.69][mode]
        if mode==2:theta=PI+orbit+yaw
    var dir=Vector3(-sin(theta),0,cos(theta))
    if tet and absf(dir.x)>.001:d=minf(d,(3.01-signf(dir.x)*player.position.x)/absf(dir.x))
    if square:
        d=plaza.arm(dir,d)
        if plaza.world.car and absf(wrapf(orbit,-PI,PI))<.04 and mode==0:
            var length=plaza.world.car.boom.get_hit_length()
            if length>.2:d=minf(d,length)
    elif !tet:d=city.arm(dir,d)
    if last_distance>0 and dt>0:d=minf(d,lerpf(last_distance,d,1-exp(-dt*8.)))
    last_distance=d
    var target=player.position+Vector3.UP*(1.3 if mode==4 else 1.08)
    if foot:target.y=[1.64,1.07,1.39,1.15,1.47][mode]
    camera.position=player.position+dir*d+Vector3.UP*maxf(.33,h+d*pitch)
    camera.look_at(target)
    camera.fov=54+absf(speed)*.42
    if square:
        if foot:plaza.world.combat.frame(dt,dir,d)
        plaza.world.blend(dt)
        if plaza.life.seated:plaza.life.table_camera()
    if tet:
        lane.position.z=player.position.z
        petals.position=player.position+Vector3(0,3.18,-2.4)
        if hd:
            reflected.position=camera.position
            reflected.position.y=.086-camera.position.y
            target.y=.086-target.y
            reflected.look_at(target)
            reflected.fov=camera.fov
            mirror.render_target_update_mode=SubViewport.UPDATE_ONCE

func _process(dt):
    if !initialized:return
    dt=minf(.08,dt)
    if hud.menu or finished or jobs.status==jobs.OFFER:return
    elapsed+=dt
    timer-=dt
    if square and plaza.life.panel!="":return
    if square and plaza.walking:plaza.stroll(dt)
    else:ride(dt)
    if square:plaza.life.tick(dt)
    jobs.update_trip(dt)
    follow(dt)
    if tet:
        for coin in coins:
            coin.position.y=.12*sin(elapsed*4)
            coin.rotation.y=.91*sin(elapsed*3)
        for seller in shops:
            if absf(seller.position.z-player.position.z)<22:
                seller.arms[0].rotation.x=.62+.28*sin(elapsed*3+seller.position.z)
    hud.queue_redraw()

func smoke():
    var start_time=Time.get_ticks_msec()
    for i in 18:
        start(i)
        assert(!city.roads.is_empty() and city.nearest>=0)
        print("Start ",i," ",city.street," • ",city.roads.size()," segments")
        hud.held[1]="gas"
        for t in 100:ride(.025)
        hud.held[2]="brake"
        for t in 40:ride(.025)
        assert(absf(speed)<.01)
    hud.filter_streets("Hàng Đào")
    assert(!hud.matches.is_empty())
    start(hud.matches[0]+100)
    print("Search ",city.street)
    assert(city.street.contains("Hàng Đào"))
    var cash=money
    start(-1)
    for i in 5:
        mode=i
        follow(.016)
    hud.held[1]="gas"
    for t in 950:
        if next<8:player.position.x=LUCK[next]
        ride(.025)
        if finished:break
    assert(finished and hits==8 and money==cash+84)
    money=cash
    save()
    print("SMOKE PASS ",Time.get_ticks_msec()-start_time," ms")
    get_tree().quit()

func snapshot(title):
    await get_tree().process_frame
    await RenderingServer.frame_post_draw
    get_viewport().get_texture().get_image().save_jpg("/workspace/godot-"+title+".jpg",.94)

func verify():
    hud.clean=true
    await RenderingServer.frame_post_draw
    await RenderingServer.frame_post_draw
    await snapshot("square")
    mode=2
    orbit=.35
    last_distance=0.
    await snapshot("portrait")
    mode=0
    player.position=Vector3(7.2,.036,28.)
    yaw=3.33
    plaza.facing=yaw
    reset_view()
    await snapshot("shore")
    start(-2)
    hud.clean=false
    await snapshot("play141")
    plaza.mount()
    await snapshot("mounted")
    jobs.offer()
    await snapshot("offer")
    jobs.accept()
    player.position=jobs.at(jobs.pickup)
    jobs.stop()
    await snapshot("trip")
    jobs.cancel()
    model=3
    rebike()
    jobs.offer()
    jobs.accept()
    await snapshot("taxi")
    hud.toggle()
    await snapshot("map")
    get_tree().quit()

func verify_action():
    for k in 4:await get_tree().process_frame
    await snapshot("play141")
    plaza.world.combat.toggle()
    for k in 22:await get_tree().physics_frame
    await snapshot("aim14")
    plaza.world.stumble()
    for k in 74:await get_tree().physics_frame
    await snapshot("fall14")
    start(-2)
    plaza.mount()
    model=3
    rebike()
    orbit=-.93
    for k in 38:await get_tree().physics_frame
    await snapshot("car14")
    get_tree().quit()

func verify_legacy():
    hud.clean=true
    player.position.z=-6
    speed=8
    await snapshot("gold")
    hud.clean=false
    start(1)
    await snapshot("lake")
    hud.toggle()
    await snapshot("map")
    get_tree().quit()


func _notification(what):
    if what==NOTIFICATION_APPLICATION_FOCUS_OUT and is_instance_valid(hud):
        hud.clear_inputs()
        power=0
        speed=0
