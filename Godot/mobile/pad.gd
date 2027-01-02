extends Control
## Đặt trong CanvasLayer riêng của scene có GLB, không chồng lên hud.gd.
@export var actor:CharacterBody3D
var fingers:={}
var zones:={}
var w:=0.
var h:=0.
func _ready():
    set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    mouse_filter=Control.MOUSE_FILTER_IGNORE
func _process(_dt):queue_redraw()
func _draw():
    if !actor:return
    w=size.x
    h=size.y
    zones.clear()
    var base:=Vector2(152,h-150)
    draw_circle(base,91,Color("0914248b"))
    draw_circle(base+actor.axis*68.,37,Color("a6efddde"))
    var keys: Array=[["use","XUỐNG"],["gas","GA"],["brake","PHANH"],["reverse","LÙI"],["drift","TRƯỢT"]] if actor.car else [["use","LÊN XE"],["fire","BẮN"],["aim","NGẮM"],["run","CHẠY"],["fall","NGÃ"]]
    var font:=ThemeDB.fallback_font
    for i in keys.size():
        var p:=Vector2(w-97-(maxi(i-1,0)%2)*133,h-110-133*floori(maxi(i-1,0)/2.))
        if i==0:p=Vector2(w-97,h-378)
        zones[keys[i][0]]=p
        draw_circle(p,56,Color("327867cc") if actor.buttons.get(keys[i][0],false) else Color("0a1523b8"))
        draw_string(font,p+Vector2(-54,6),keys[i][1],HORIZONTAL_ALIGNMENT_CENTER,108,19)
    if !actor.car and actor.buttons.get("aim",false):
        draw_circle(size*.5,4,Color.WHITE)

func _input(e):
    if !actor:return
    if e is InputEventScreenTouch:
        if e.pressed:
            var id: String="stick" if e.position.x<305 and e.position.y>h-301 else "look"
            for key in zones:
                if zones[key].distance_to(e.position)<63.:id=key
            fingers[e.index]=id
            if id=="stick":actor.axis=((e.position-Vector2(152,h-150))/81.).limit_length()
            elif id!="look":actor.command(id,true)
        else:
            var id:String=fingers.get(e.index,"")
            fingers.erase(e.index)
            if id=="stick":actor.axis=Vector2.ZERO
            elif !fingers.values().has(id):actor.command(id,false)
    elif e is InputEventScreenDrag:
        if fingers.get(e.index)=="look":actor.look(e.relative)
        elif fingers.get(e.index)=="stick":actor.axis=((e.position-Vector2(152,h-150))/81.).limit_length()

func _notification(what):
    if what==NOTIFICATION_APPLICATION_FOCUS_OUT and is_instance_valid(actor):
        fingers.clear()
        actor.buttons.clear()
        actor.axis=Vector2.ZERO
