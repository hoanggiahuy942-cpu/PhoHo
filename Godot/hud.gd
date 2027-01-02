extends Control

const INK=Color("101e28da")
const MINT=Color("6df5de")
const SUN=Color("ffce71")
var g
var menu=false
var clean=false
var held={}
var axis=0.
var stick=Vector2.ZERO
var w=1280.
var h=720.
var font=ThemeDB.fallback_font
var search:LineEdit
var matches=[]
var labels=[]

func setup(game):
    process_mode=Node.PROCESS_MODE_ALWAYS
    g=game
    set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    mouse_filter=Control.MOUSE_FILTER_IGNORE
    search=LineEdit.new()
    add_child(search)
    search.placeholder_text="Tìm tên phố hoặc ngõ…"
    search.add_theme_font_size_override("font_size",24)
    search.max_length=54
    search.text_changed.connect(filter_streets)
    search.hide()
    resized.connect(layout)
    layout()

func layout():
    w=size.x
    h=size.y
    search.position=Vector2(w-422,34)
    search.size=Vector2(376,64)
    queue_redraw()

func filter_streets(s):
    if !s.strip_edges().is_empty():g.city.load_names()
    matches.clear()
    var key=s.strip_edges().to_lower()
    if key!="":
        for i in g.city.names.size():
            if i>0 and (g.city.simple[i].contains(key) or g.city.names[i].to_lower().contains(key)):
                matches.append(i)
                if matches.size()==18:break
    queue_redraw()

func down(action):return held.values().has(action)
func looking():return down("look")
func clear_inputs():
    held.clear()
    axis=0.
    stick=Vector2.ZERO

func toggle():
    clear_inputs()
    menu=!menu
    if g.square:g.plaza.world.combat.pending=false
    print("PHOHO_MENU ",menu)
    get_tree().paused=menu
    search.visible=menu
    search.clear()
    matches=[]
    queue_redraw()

func use(id):
    if id is int:
        search.hide()
        g.start(id)
        return
    if id.begins_with("life:"):
        g.plaza.life.select(id.trim_prefix("life:"))
    elif id=="menu":
        toggle()
    elif id=="crisp":
        g.crisp=!g.crisp
        g.quality()
        g.save()
        queue_redraw()
    elif id=="quality":
        g.hd=!g.hd
        g.quality()
        g.save()
        queue_redraw()
    elif id=="aim":g.plaza.world.combat.toggle()
    elif id=="fall":g.plaza.world.stumble()
    elif id=="mount":
        if g.jobs.busy():g.message("Hoàn thành hoặc hủy cuốc trước")
        else:g.plaza.mount()
    elif id=="offer":g.jobs.offer()
    elif id=="decline" or id=="cancel":
        g.jobs.cancel()
        g.message("Đã bỏ cuốc")
    elif id=="accept":g.jobs.accept()
    elif id=="stop":g.jobs.stop()
    elif id=="greet":g.plaza.greet()
    elif id=="camera":
        if g.square and g.plaza.world.combat.aiming:g.plaza.world.combat.toggle()
        g.mode=(g.mode+1)%5
        g.reset_view()
    elif id=="ride":
        if g.jobs.busy():g.message("Hoàn thành hoặc hủy cuốc trước")
        elif g.square and g.model==2 and g.plaza.blocked(g.player.position,1.15):g.message("Ra chỗ rộng để đổi ô tô")
        elif absf(g.speed)>.7:g.message("Phanh để đổi xe")
        else:
            if g.square:g.plaza.world.variant=0
            g.model=(g.model+1)%(3 if g.tet else 4)
            g.rebike()
            g.message(["Wave xanh","Air Blade","Wave đen","Ô tô điện"][g.model])
    elif id=="buy":
        if g.money>=12:
            g.money-=12
            g.save()
            g.message("Bánh mì nóng đây!   −12.000 ₫")
        else:g.message("Cần 12.000 ₫")
    elif id=="clean":clean=!clean
    elif id=="reset" or id=="tet":
        search.hide()
        g.start(-1 if id=="tet" else g.preset)

func _input(e):
    if g.square and g.plaza.life.panel!="":
        if e is InputEventKey and e.pressed and e.keycode==KEY_ESCAPE:g.plaza.life.close()
        elif (e is InputEventScreenTouch or (e is InputEventMouseButton and e.device!=-1)) and e.pressed:
            for entry in labels:
                if entry[0].has_point(e.position) and entry[1] is String and entry[1].begins_with("life:"):
                    g.plaza.life.select(entry[1].trim_prefix("life:"))
                    break
        return
    if e is InputEventKey and e.pressed and e.keycode==KEY_ESCAPE:toggle()
    if !menu and g.square and g.plaza.life.seated:
        if (e is InputEventScreenTouch or (e is InputEventMouseButton and e.device!=-1)) and e.pressed:
            for entry in labels:
                if entry[0].has_point(e.position):use(entry[1]);break
        return
    if !menu and g.square and g.jobs.status!=g.jobs.OFFER:
        if e is InputEventKey and e.pressed and !e.echo:
            if e.keycode==KEY_F:use("mount")
            if e.keycode==KEY_R:use("fall")
        if e is InputEventMouseButton and e.button_index==MOUSE_BUTTON_RIGHT:
            if g.plaza.world.combat.aiming!=e.pressed:use("aim")
            return
    var touch=e is InputEventScreenTouch or e is InputEventScreenDrag
    if !touch and !(e is InputEventMouseButton or e is InputEventMouseMotion):return
    if !touch and e.device==-1:return
    var id=e.index if touch else -1
    var p=e.position
    if e is InputEventScreenDrag or e is InputEventMouseMotion:
        if held.get(id)=="walk":set_stick(p)
        if held.get(id) in ["look","fire"]:
            var scale_look=.46 if g.square and g.plaza.world.combat.aiming else 1.
            g.drag+=Vector2(-TAU*e.relative.x/w,1.95*e.relative.y/h)*scale_look
        if held.get(id)=="steer":axis=clampf((p.x-163.)/82.,-1,1)
        return
    if !e.pressed or (touch and e.canceled):
        if held.get(id)=="steer":axis=0.
        if held.get(id)=="walk":stick=Vector2.ZERO
        held.erase(id)
        return
    for entry in labels:
        if entry[0].has_point(p):
            if entry[1] is String and entry[1]=="drift":held[id]="drift"
            else:use(entry[1])
            return
    if menu or g.finished or g.jobs.status==g.jobs.OFFER:return
    if g.square and g.plaza.walking:
        if g.plaza.world.fall.down:
            held[id]="look"
        elif g.plaza.world.combat.aiming and ((p.y>h-206 and p.x>w-202) or (!touch and e.button_index==MOUSE_BUTTON_LEFT)):
            held[id]="fire"
            g.plaza.world.combat.pending=true
        elif p.y>h-262 and p.x<331:
            held[id]="walk"
            set_stick(p)
        elif p.y>h-196 and p.x>w-189:held[id]="run"
        else:held[id]="look"
    elif p.y>h-228 and p.x<330:
        held[id]="steer"
        axis=clampf((p.x-163.)/82.,-1,1)
    elif p.y>h-222 and p.x>w-391:
        held[id]="gas" if p.x>w-158 else "brake" if p.x>w-285 else "reverse"
    else:held[id]="look"

func set_stick(p):
    var v=(p-Vector2(163,h-145))/86.
    stick=Vector2.ZERO if v.length()<.11 else v.limit_length()

func box(rect,color,radius=20):
    var style=StyleBoxFlat.new()
    style.bg_color=color
    style.set_corner_radius_all(radius)
    style.set_border_width_all(1)
    style.border_color=Color(1,1,1,.23)
    draw_style_box(style,rect)

func label(s,x,y,sz=22,col=Color.WHITE,align=0):
    var m=font.get_string_size(s,HORIZONTAL_ALIGNMENT_LEFT,-1,sz)
    var p=Vector2(x-m.x*align,y+sz*.34)
    draw_string_outline(font,p,s,HORIZONTAL_ALIGNMENT_LEFT,-1,sz,4,Color(0,0,0,.45))
    draw_string(font,p,s,HORIZONTAL_ALIGNMENT_LEFT,-1,sz,col)

func button(id,s,x,y,width,height,col=Color.WHITE,fill=INK):
    var rect=Rect2(x,y,width,height)
    labels.append([rect,id])
    box(rect,fill,24)
    label(s,x+width*.5,y+height*.5,21,col,.5)

func _draw():
    if !g:return
    labels.clear()
    if menu:
        draw_rect(Rect2(0,0,w,h),Color("0a1822f6"))
        button("menu","‹   TRỞ LẠI",38,34,166,64)
        button("tet","PHỐ TẾT",226,34,165,64,SUN,Color("98392d"))
        button("quality","ĐIỆN ẢNH" if g.hd else "TIẾT KIỆM",416,34,180,64,MINT)
        button("crisp","NÉT CAO" if g.crisp else "NÉT VỪA",610,34,172,64,SUN)
        label("HÀ NỘI    /    CHỌN ĐIỂM ĐẾN",48,142,26,SUN)
        button(-2,"QUẢNG TRƯỜNG",w-300,108,254,58,MINT)
        var any=search.text.strip_edges()!=""
        var dx=(w-85)/3
        var dy=(h-239)/6
        for k in (matches.size() if any else 18):
            var id=matches[k]+100 if any else k
            var text=g.city.names[id-100] if any else g.city.PLACES[k][0]
            button(id,text.left(26),44+k%3*dx,183+floori(k/3.)*dy,dx-14,dy-11,Color.WHITE,Color("213846"))
        label("© OpenStreetMap contributors   •   ODbL 1.0",w*.5,h-32,18,Color.LIGHT_GRAY,.5)
        return
    if g.finished:
        box(Rect2(w*.5-299,h*.5-150,598,300),Color("102430f7"),34)
        label("LỘC ĐẦU XUÂN",w*.5,h*.5-92,31,SUN,.5)
        label("%d / 8 bao lì xì     +%d.000 ₫"%[g.hits,20+g.hits*8],w*.5,h*.5-21,26,Color.WHITE,.5)
        button("menu","HÀ NỘI",w*.5-261,h*.5+45,244,71)
        button("reset","CHƠI LẠI",w*.5+17,h*.5+45,244,71,MINT)
        return
    if g.jobs.status==g.jobs.OFFER:
        g.jobs.draw(self)
        return
    if g.square and (g.plaza.life.panel!="" or g.plaza.life.seated):
        g.plaza.life.draw(self)
        return
    if clean and g.square:
        button("clean","NÚT",w-100,30,70,52,Color.WHITE,Color("14192255"))
        return
    button("menu","☰   HÀ NỘI",32,30,169,64)
    button("camera","C"+str(g.mode+1),w-112,30,78,64,SUN)
    button("clean","NÚT" if clean else "ẨN",w-112,108,78,58)
    var foot=g.square and g.plaza.walking
    if !foot:label("%d km/h"%roundi(absf(g.speed)*3.6),w-140,63,26,Color.WHITE,1)
    if g.tet:
        label("★  %d/8"%g.hits,226,62,26,SUN)
        var stride=(w-650)/20
        for k in 20:
            var x=338+k*stride
            draw_line(Vector2(x,63),Vector2(x+stride-5,63),SUN if -g.player.position.z>k*10.9 else Color(1,1,1,.58),6)
    elif g.square:
        if not (foot and g.plaza.life.remaining>0.):label("Hồ Gươm" if g.player.position.z>18. else "Đông Kinh Nghĩa Thục",226,62,24)
    else:
        label(g.city.street.left(34),232,62,26)
        label("© OpenStreetMap contributors",w*.5,h-22,17,Color.WHITE,.5)
        if !clean:g.city.minimap(self)
    if g.timer>0:label(g.notice,w*.5,122,27,SUN,.5)
    elif g.tet and -g.player.position.z<3:label("Lái qua 8 bao lì xì",w*.5,122,24,Color.WHITE,.5)
    if clean:return
    if foot:
        var combat=g.plaza.world.combat
        if g.plaza.world.fall.down:
            box(Rect2(w*.5-133,h-109,266,58),INK,26)
            label("Đang hồi phục…",w*.5,h-80,21,MINT,.5)
            return
        if !combat.aiming:
            button("fall","NGÃ",36,117,108,56)
            g.plaza.life.draw(self)
        button("aim","HẠ SÚNG" if combat.aiming else "NGẮM",w-365,h-159,150,72,SUN if combat.aiming else MINT)
        var base=Vector2(163,h-145)
        draw_circle(base,96,Color("141f296b"))
        draw_arc(base,96,0,TAU,60,Color("ffffff85"),2.,true)
        draw_circle(base+stick*65,36,Color("fffcf4d8"))
        var run=Vector2(w-111,h-119)
        if combat.aiming:
            var center=Vector2(w*.5,h*.5)
            combat.feedback(self,center)
            for dir in [Vector2.LEFT,Vector2.RIGHT,Vector2.UP,Vector2.DOWN]:
                var p=center+dir*(7.+combat.recoil*11.)
                draw_line(p,p+dir*11,INK,5,true)
                draw_line(p,p+dir*11,Color.WHITE,2,true)
            draw_circle(center,2.6,SUN)
            draw_circle(run,67,Color("d95739db") if down("fire") else Color("732f28cc"))
            draw_arc(run,67,0,TAU,50,Color("ffd598"),2.,true)
            label("BẮN",run.x,run.y,22,Color.WHITE,.5)
            return
        draw_circle(run,67,Color("31796aae") if down("run") else Color("131e28b8"))
        draw_arc(run,67,0,TAU,50,Color("b2fff1bc"),2.,true)
        label("CHẠY",run.x,run.y,22,Color.WHITE,.5)
        var distance=g.plaza.distance()
        if distance<3.3:button("mount","LÁI Ô TÔ" if g.plaza.nearby_auto() else "LÊN XE",w-205,h-284,170,66,MINT)
        else:
            var delta=g.plaza.parked.position-g.player.position
            var a=atan2(delta.x,-delta.z)-g.orbit-g.yaw
            var dir=Vector2(sin(a),-cos(a))
            var p=Vector2(w-121,223)
            draw_line(p+dir*31,p+dir*51,MINT,4,true)
            draw_circle(p+dir*51,5,MINT)
            label("%d m"%roundi(distance),p.x,p.y,18,MINT,.5)
        if g.plaza.life.near_id()>=0:return
        if g.plaza.vendor:button("buy","BÁNH MÌ  •  12k",w-283,h-362,248,62,SUN)
        elif g.plaza.near>=0:button("greet","CHÀO",w-205,h-362,170,62,SUN)
        return
    if !g.tet:g.jobs.draw(self)
    if g.square and g.model==3:
        button("drift","PHANH TAY",w-420,h-303,187,62,SUN,Color("98392d") if down("drift") else INK)
    if g.square:button("mount","XUỐNG XE",w-211,h-309,178,62,MINT)
    button("ride","ĐỔI XE",w-203,181,169,57,MINT)
    label("%d.000 ₫"%g.money,w-36,274,23,SUN,1)
    if g.elapsed>1.8:label("%d FPS"%Engine.get_frames_per_second(),38,120,17,MINT)
    if g.tet and absf(g.speed)<1.:
        for shop in g.shops:
            if shop.position.distance_to(g.player.position)<4.6:
                button("buy","BÁNH MÌ  •  12k",w-292,h-305,253,60,SUN)
                break
    box(Rect2(34,h-185,258,105),INK,52)
    label("‹",66,h-137,50,MINT,.5)
    label("›",260,h-137,50,MINT,.5)
    draw_circle(Vector2(163+axis*78,h-133),38,MINT if down("steer") else Color("fff6df"))
    for k in 3:
        var x=w-[91,222,337][k]
        var height=[168,136,101][k]
        var color=[MINT,Color("ff8872"),SUN][k]
        box(Rect2(x-52,h-54-height,104,height),Color("28596c") if down(["gas","brake","reverse"][k]) else INK,32)
        for j in [-1,0,1]:
            draw_line(Vector2(x+j*13,h-31-height),Vector2(x+j*13,h-113),color,5)
        label(["GA","PHANH","LÙI"][k],x,h-86,20,color,.5)
