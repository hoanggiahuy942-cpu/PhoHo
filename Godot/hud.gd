extends Control

const INK=Color("101e28da")
const MINT=Color("6df5de")
const SUN=Color("ffce71")
var g
var menu=false
var clean=false
var held={}
var axis=0.
var w=1280.
var h=720.
var font=ThemeDB.fallback_font
var search:LineEdit
var matches=[]
var labels=[]

func setup(game):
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

func toggle():
    clear_inputs()
    menu=!menu
    search.visible=menu
    search.clear()
    matches=[]
    queue_redraw()

func use(id):
    if id is int:
        search.hide()
        g.start(id)
        return
    if id=="menu":
        toggle()
    elif id=="quality":
        g.hd=!g.hd
        g.quality()
        g.save()
        queue_redraw()
    elif id=="camera":
        g.mode=(g.mode+1)%5
        g.reset_view()
    elif id=="ride":
        if absf(g.speed)>.7:g.message("Phanh để đổi xe")
        else:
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
    if e is InputEventKey and e.pressed and e.keycode==KEY_ESCAPE:toggle()
    var touch=e is InputEventScreenTouch or e is InputEventScreenDrag
    if !touch and !(e is InputEventMouseButton or e is InputEventMouseMotion):return
    if !touch and e.device==-1:return
    var id=e.index if touch else -1
    var p=e.position
    if e is InputEventScreenDrag or e is InputEventMouseMotion:
        if held.get(id)=="look":g.drag+=Vector2(-TAU*e.relative.x/w,1.95*e.relative.y/h)
        if held.get(id)=="steer":axis=clampf((p.x-163.)/82.,-1,1)
        return
    if !e.pressed or (touch and e.canceled):
        if held.get(id)=="steer":axis=0.
        held.erase(id)
        return
    for entry in labels:
        if entry[0].has_point(p):
            use(entry[1])
            return
    if menu or g.finished:return
    if p.y>h-228 and p.x<330:
        held[id]="steer"
        axis=clampf((p.x-163.)/82.,-1,1)
    elif p.y>h-222 and p.x>w-391:
        held[id]="gas" if p.x>w-158 else "brake" if p.x>w-285 else "reverse"
    else:held[id]="look"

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
        label("HÀ NỘI    /    CHỌN ĐIỂM ĐẾN",48,142,26,SUN)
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
    button("menu","☰   HÀ NỘI",32,30,169,64)
    button("camera","C"+str(g.mode+1),w-112,30,78,64,SUN)
    button("clean","NÚT" if clean else "ẨN",w-112,108,78,58)
    label("%d km/h"%roundi(absf(g.speed)*3.6),w-140,63,26,Color.WHITE,1)
    if g.tet:
        label("★  %d/8"%g.hits,226,62,26,SUN)
        var stride=(w-650)/20
        for k in 20:
            var x=338+k*stride
            draw_line(Vector2(x,63),Vector2(x+stride-5,63),SUN if -g.player.position.z>k*10.9 else Color(1,1,1,.58),6)
    else:
        label(g.city.street.left(34),232,62,26)
        label("© OpenStreetMap contributors",w*.5,h-22,17,Color.WHITE,.5)
        if !clean:g.city.minimap(self)
    if g.timer>0:label(g.notice,w*.5,122,27,SUN,.5)
    elif g.tet and -g.player.position.z<3:label("Lái qua 8 bao lì xì",w*.5,122,24,Color.WHITE,.5)
    if clean:return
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
