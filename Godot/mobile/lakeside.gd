extends RefCounted
# Cửa hàng nhìn ra vỉa hè. Đơn vị tiền trong file lưu là nghìn đồng.
const X=[-33.,-22.,-11.,0.,11.,22.]
const FRONT=24.6
const NAME=["Phở Mai","Chợ ven hồ","May An","Vũ khí","Ngân hàng","Cơm nhà"]
const SIGNS=["PHỞ MAI","CHỢ VEN HỒ","MAY AN","VŨ KHÍ","NGÂN HÀNG","CƠM NHÀ"]
const COLORS=["276e62","e88332","9c527a","3b6480","b63e39","c86638"]
const STYLE=["fff9f2","26685d","b13e37","394571"]
const CLOTH=["Sơ mi ngà","Polo ngọc bích","Cổ tàu thêu đào","Khoác chàm"]
const CUTS=[["Rẽ ngôi","Vuốt ngược","Mái lệch","Cắt sát"],["Bob mái lệch","Đuôi ngựa","Tết bím","Dài thả"]]
var female=false
var cut=0
var trial=0
var fitting
var camera_pose:Transform3D
var camera_fov:float
const FOOD=[["Phở bò tái","Xôi gà","Bún riêu"],["Bún chả","Cơm cá kho","Bò sốt vang"]]
const FEES=[[18,12,15],[25,28,34]]
const PLOT=["Bữa sáng của Mai","Đi chợ giúp mẹ","Giao giỏ hàng","Chiếc áo mới","Tờ biên nhận","Đêm bên hồ"]
const GOAL=[0,1,5,2,4,-1]
const LINES=["Mai nhờ bạn ghé quán phở. Ngồi vào bàn và ăn sáng.","Mai cần rau cho bữa tối. Mua một giỏ rau ở chợ ven hồ.","Mang giỏ rau tới quán Cơm Nhà, gặp cô Lan ở quầy.","Cô Lan tặng bạn tiền may áo. Chọn một áo màu ở May An.","Tới ngân hàng. Gửi biên nhận cho Mai hoặc lấy tiền và bỏ chạy.","Mai đã mở lại quán. Bạn có thể tiếp tục tự do khám phá."]
const PAINT=preload("res://mobile/paint.gd")
var g
var p
var sellers=[]
var loot
var security=preload("res://mobile/security.gd").new()
var diners=[]
var panel=""
var current=-1
var seated=false
var plate
var dish=-1
var eating=0.
var remaining=0.
var cooldown=0.
var chapter=0
var equipped=0
var owned=1
var weapon=0
var automatic=false
var basket=false
var fed=0.
var ending=""
var goal=0
var status=""

func setup(plaza):
    p=plaza
    g=p.g
    chapter=clampi(g.storage.get_value("lake","chapter",0),0,5)
    goal=GOAL[chapter]
    owned=g.storage.get_value("lake","owned",1)
    equipped=clampi(g.storage.get_value("lake","shirt",0),0,3)
    female=g.storage.get_value("lake","female",false)
    cut=clampi(g.storage.get_value("lake","cut",0),0,3)
    automatic=g.storage.get_value("lake","automatic",false)
    weapon=1 if automatic and g.storage.get_value("lake","weapon",0)==1 else 0
    basket=g.storage.get_value("lake","basket",false)
    ending=g.storage.get_value("lake","ending","")
    cooldown=g.storage.get_value("lake","cooldown",0.)
    security.setup(plaza)
    loot=g.spawn(p.walker.body,"Loot")
    loot.hide()
    for i in X.size():
        var x=X[i]
        var room=g.spawn(p,"Riverside"+str(i),x,0,-FRONT)
        var sign=Label3D.new()
        sign.text=SIGNS[i]
        sign.font_size=74
        sign.pixel_size=.006
        sign.position=Vector3(0,3.13,-.29)
        sign.rotation.y=PI
        sign.modulate=Color("fff0c6")
        sign.outline_size=5
        sign.visibility_range_end=42.
        room.add_child(sign)
        for side in [-1,1]:
            wall(x+side*3.92,3.1,.18,6.25)
            wall(x+side*2.65,0,2.54,.2)
            if i==2:wall(x+side*3.18,2.47,.8,2.38)
            if i in [0,5]:wall(x+side*1.92,3.,1.53,2.18)
        wall(x,6.24,8.,.16)
        wall(x,4.52,5.52,.92)
        wall(x,5.5,1.,1.)
        var seller=p.actor(i%2==0,COLORS[i])
        seller.position=Vector3(x,.051,FRONT+5.32)
        seller.identity(g,i+19)
        sellers.append(seller)
        if i in [0,5]:
            var guest=p.actor(i==5,"608298" if i==0 else "d58267")
            guest.position=Vector3(x-1.92,.045,FRONT+2.18)
            guest.rotation.y=PI
            guest.identity(g,10+i)
            diners.append(guest)
            g.spawn(room,"Meal1",-1.92,.82,-2.79)

func wall(x,z,w,d):
    p.stops.append(Rect2(x-w*.5,FRONT+z-d*.5,w,d))

func store_state():
    var record={"female":female,"cut":cut,"chapter":chapter,"owned":owned,"shirt":equipped,"automatic":automatic,"weapon":weapon,"basket":basket,"ending":ending,"cooldown":cooldown}
    for key in record:g.storage.set_value("lake",key,record[key])

func wear():
    var change=p.walker.narrow!=female
    p.walker.dress(g,female,cut,equipped,Color(STYLE[equipped]))
    if change:p.world.fall.refit()
    p.world.combat.equip(weapon)

func reset():
    close()
    stand()
    remaining=0.
    security.finish()
    loot.hide()
    goal=GOAL[chapter]
    wear()

func near_id():
    var loc=g.player.position
    if loc.z<FRONT+.32 or loc.z>FRONT+6.15:return -1
    for i in X.size():
        if absf(loc.x-X[i])<3.8:return i
    return -1

func destination(i):
    return Vector3(X[i],.043,FRONT-1.32) if i>=0 else Vector3(1.87,.037,7.35)

# Xem thử trên sân lát đá. Dùng camera chính trong lúc tạm dừng,
# không cần thêm viewport hay kết cấu render trên điện thoại.
func showroom():
    camera_pose=g.camera.transform
    camera_fov=g.camera.fov
    trial=equipped
    fitting=p.actor(female,STYLE[trial],true)
    fitting.identity(g,0)
    fitting.position=Vector3(1.72,.042,7.58)
    fitting.rotation.y=.32
    fitting.dress(g,female,cut,trial,Color(STYLE[trial]))
    g.camera.fov=42.
    var center=fitting.position+Vector3(-.96,.91,0.)
    g.camera.position=center+Vector3(0,.075,-2.91)
    g.camera.look_at(center)

func close():
    if fitting:
        g.camera.transform=camera_pose
        g.camera.fov=camera_fov
        fitting.queue_free()
        fitting=null
    panel=""
    status=""
    g.hud.clear_inputs()
    g.hud.labels.clear()
    g.hud.queue_redraw()
    g.get_tree().paused=false

func open(key):
    if p.world.fall.down or remaining>0.:return
    panel=key
    status=""
    g.hud.labels.clear()
    g.hud.clear_inputs()
    g.hud.queue_redraw()
    g.speed=0.
    p.world.combat.reset()
    g.get_tree().paused=true
    if key=="shop" and current==2:showroom()

func advance(reward):
    g.money+=reward
    chapter+=1
    goal=GOAL[chapter]
    g.save()
    g.message("+"+str(reward)+"k   •   "+PLOT[chapter])

func charge(cost):
    if g.money<cost:
        status="Thiếu %dk  •  Chạy xe ôm hoặc taxi để kiếm tiền."%(cost-g.money)
        g.hud.queue_redraw()
        return false
    g.money-=cost
    return true

func select(key):
    if key=="close":close()
    elif key=="book":open("book")
    elif key.begins_with("go") and panel=="book":
        var idx=key.substr(2).to_int()
        if idx<0 or idx>=X.size():return
        goal=idx
        close()
        g.player.position=destination(idx)
        g.yaw=PI
        p.facing=PI
        g.mode=1
        g.reset_view()
        p.step(0.)
        g.follow(0.)
        g.message("Đi vào cửa chính  •  "+SIGNS[idx])
    elif key=="visit" and near_id()>=0:
        current=near_id()
        if current in [0,5] and !(current==5 and chapter==2 and basket):
            sit()
        else:open("shop")
    elif key=="menu" and seated and dish<0:open("food")
    elif key=="stand" and seated and dish<0:stand()
    elif key=="eat" and dish>=0 and eating<=0.:eating=2.4
    elif panel=="food" and seated and key.begins_with("meal"):
        var n=key.substr(4).to_int()
        if n<0 or n>=3 or !charge(FEES[int(current==5)][n]):return
        dish=n
        plate=g.spawn(p,"Meal"+str(n),seat_x(),.82,-(FRONT+3.))
        g.save()
        close()
    elif panel=="shop" and current==near_id():buy(key)

func buy(key):
    match current:
        1:
            if key=="basket" and !basket:
                if !charge(9):return
                basket=true
                if chapter==1:advance(12)
                else:g.message("Đã mua một giỏ rau")
            elif key=="fruit":
                if !charge(5):return
                fed=90.
                g.message("Cam tươi  •  Chạy nhanh hơn trong 90 giây")
            else:return
        2:
            if !fitting:return
            status=""
            if key!="apply":
                if key=="turn":fitting.rotate_y(PI*.5)
                elif key=="shape" or key=="cut":
                    if key=="shape":female=!female
                    else:cut=(cut+1)%4
                    wear()
                    g.save()
                elif key.begins_with("shirt"):
                    trial=clampi(key.substr(5).to_int(),0,3)
                else:return
                fitting.dress(g,female,cut,trial,Color(STYLE[trial]))
                g.hud.queue_redraw()
                return
            var n=trial
            if (owned & (1<<n))==0 and !charge(18):return
            owned|=1<<n
            equipped=n
            wear()
            if chapter==3 and n>0:advance(25)
            else:g.message("Đang mặc  •  "+CLOTH[n])
        3:
            if key=="auto":
                if !automatic and !charge(48):return
                automatic=true
                weapon=1
            elif key=="pistol":weapon=0
            else:return
            wear()
            g.message("Đã trang bị  •  "+("K9" if weapon else "M9"))
        4:
            if key=="receipt" and chapter==4:
                ending="Mai đã nhận tiền và giữ được quán."
                advance(60)
            elif key=="heist" and cooldown<=0.:
                remaining=35.
                loot.show()
                security.begin(g.player.position,X[current])
                g.yaw=0.
                p.facing=0.
                g.mode=0
                g.reset_view()
                g.get_tree().call_group("pedestrians","gunshot",g.player.position)
                goal=-1
                cooldown=120.
                g.message("Báo động! Mang túi về đài phun nước.")
            else:return
        5:
            if key!="deliver" or chapter!=2 or !basket:return
            basket=false
            advance(30)
        _:return
    g.save()
    close()

var side=1
func seat_x():return X[current]+side*1.92
func sit():
    side=1
    g.timer=0.
    seated=true
    g.player.position=Vector3(seat_x(),.043,FRONT+3.82)
    g.speed=0.
    p.facing=0.
    g.hud.clear_inputs()
    g.hud.labels.clear()
    g.hud.queue_redraw()
    g.mode=0
    p.walker.stride=0.
    p.step(0.)
    table_camera()

func table_camera():
    var focus=Vector3(seat_x(),1.13,FRONT+3.53)
    g.camera.position=focus+Vector3(-side*1.25,.57,-2.07)
    g.camera.look_at(focus)
    g.camera.fov=46.

func stand():
    if !seated:return
    seated=false
    eating=0.
    dish=-1
    if is_instance_valid(plate):plate.queue_free()
    g.player.position=Vector3(X[current],.043,FRONT+2.3)
    p.facing=0.
    g.yaw=0.
    g.reset_view()
    g.hud.clear_inputs()
    g.hud.labels.clear()

func tick(dt):
    fed=maxf(0.,fed-dt)
    if cooldown>0.:
        cooldown=maxf(0.,cooldown-dt)
        if cooldown<=0.:g.save()
    for i in sellers.size():
        var npc=sellers[i]
        var d=npc.position.distance_to(g.player.position)
        npc.visible=d<19.
        if d<12.:
            npc.pose(0.,dt,p.time+i,false,d)
            npc.arms[1].rotation.x=.39+sin(p.time*2.+i)*.13
            PAINT.apply(npc.arms[1],"flex",Vector2(npc.elbow,.86))
    for guest in diners:
        guest.visible=guest.position.distance_squared_to(g.player.position)<196.
        if guest.visible:
            guest.pose(0.,dt,p.time)
            guest.sit_pose(maxf(0.,2.4-fmod(p.time,5.)),p.time)
    if seated and eating>0.:
        eating=maxf(0.,eating-dt)
        if eating==0.:
            plate.queue_free()
            dish=-1
            fed=150.
            if chapter==0 and current==0:
                advance(20)
                if basket:advance(12)
            else:g.message("No bụng  •  Chạy nhanh hơn trong 150 giây")
    if remaining>0.:
        remaining=maxf(0.,remaining-dt)
        var caught=security.chase(g.player.position,dt,p.time)
        if remaining<=0. or p.world.fall.down or caught:
            g.message("Mất túi • Thử lại sau")
        elif g.player.position.distance_to(destination(-1))<2.7:
            if chapter==4:
                ending="Mai bỏ đi. Quán vẫn mở dưới tên mới."
                advance(110)
            else:
                g.money+=110
                g.message("Thoát khỏi báo động   +110k")
        else:return
        remaining=0.
        security.finish()
        loot.hide()
        goal=GOAL[chapter]
        g.save()

func draw(ui):
    var x=ui.w*.5
    var y=ui.h*.5
    if fitting:
        var left=ui.w-663
        var top=y-293
        var dark=Color("233d4b")
        ui.box(Rect2(left-30,top,661,586),Color("0d202bec"),34)
        ui.label("MAY AN    /    PHÒNG THỬ",left,top+48,24,ui.MINT)
        ui.label("%dk ₫"%g.money,left+430,top+48,23,ui.SUN,1)
        ui.button("life:close","ĐÓNG",left+476,top+18,122,60)
        ui.label("Diện mạo   •   Đổi miễn phí và lưu ngay",left,top+109,21)
        ui.button("life:shape","Nữ   ⇄" if female else "Nam   ⇄",left,top+138,155,76,Color.WHITE,dark)
        ui.button("life:cut","Tóc   /   "+CUTS[int(female)][cut]+"   ›",left+167,top+138,307,76,Color.WHITE,dark)
        ui.button("life:turn","Xoay",left+486,top+138,112,76,ui.SUN,dark)
        ui.label("Thử trang phục",left,top+252,22,ui.MINT)
        for i in 4:
            ui.button("life:shirt"+str(i),CLOTH[i],left+i%2*305,top+280+floori(i/2.)*86,293,74,Color.WHITE,Color("267867") if trial==i else dark)
        var action="Đang mặc" if trial==equipped else "Mặc bộ này" if owned & (1<<trial) else "Mua và mặc   •   18k ₫"
        ui.button("life:apply",action,left,top+465,598,75,Color("102032"),ui.MINT)
        ui.label(status,left,top+562,19,ui.SUN)
        return
    if panel!="":
        ui.draw_rect(Rect2(0,0,ui.w,ui.h),Color("06131ed4"))
        ui.box(Rect2(x-451,y-265,902,530),Color("112633fc"),34)
        ui.label("PHỐ HỒ    /    "+("NHẬT KÝ" if panel=="book" else SIGNS[current]),x-410,y-219,21,ui.MINT)
        ui.label("%dk ₫"%g.money,x+278,y-219,23,ui.SUN,1)
        ui.button("life:close","ĐÓNG",x+301,y-246,120,56)
        var options=[]
        if panel=="book":
            ui.label("%02d    %s"%[chapter+1,PLOT[chapter]],x-410,y-145,34)
            ui.label(ending if chapter==5 else LINES[chapter],x-410,y-89,22)
            for i in X.size():
                var active=GOAL[chapter]==i
                ui.button("life:go"+str(i),("◆   " if active else "")+SIGNS[i],x-412+i%3*278,y-22+floori(i/3.)*92,266,80,ui.SUN if active else Color.WHITE,Color("245c59" if active else "263e4b"))
            ui.label("Chạm để đến trước cửa   •   ◆  Điểm nhiệm vụ",x-410,y+202,20,ui.MINT)
            return
        var title="Mời bạn chọn"
        if panel=="food":
            var idx=int(current==5)
            title="Bữa tối   /   Cơm nhà" if idx else "Bữa sáng   /   Phở Mai"
            for i in 3:options.append(["meal"+str(i),FOOD[idx][i]+"    •    %dk"%FEES[idx][i]])
        elif current==1:
            title="Chợ sớm   /   Rau quả"
            if !basket:options.append(["basket","Giỏ rau   •   9k"])
            options.append(["fruit","Ăn cam   •   5k"])
        elif current==3:
            title="Trang bị   /   "+("K9" if weapon else "M9")
            options=[["pistol","M9   •   Đã có"],["auto","K9   •   "+("Đã có" if automatic else "48k")]]
        elif current==4:
            title="Ngân hàng   /   Giao dịch"
            if chapter==4:options.append(["receipt","Gửi tiền cho Mai   +60k"])
            if cooldown<=0.:options.append(["heist","Cướp ngân hàng   •   35 giây"])
            else:status="Ngân hàng đang cảnh giác   •   %d giây"%ceili(cooldown)
        else:
            title="Cô Lan   /   Cơm tối"
            options=[["deliver","Giao giỏ rau cho cô Lan   +30k"]]
        ui.label(title,x-410,y-124,32)
        for i in options.size():
            ui.button("life:"+options[i][0],options[i][1],x-412+i%2*420,y-37+floori(i/2.)*98,405,84,Color.WHITE,Color("225752"))
        ui.label(status,x-410,y+202,20,ui.SUN)
        return
    if seated:
        ui.box(Rect2(x-280,29,560,66),ui.INK)
        ui.label(SIGNS[current]+"    •    "+str(g.money)+"k ₫",x,62,25,ui.SUN,.5)
        if dish<0:
            ui.button("life:menu","GỌI MÓN",x-238,ui.h-110,230,76,ui.MINT)
            ui.button("life:stand","ĐỨNG DẬY",x+8,ui.h-110,230,76)
        elif eating<=0.:ui.button("life:eat","ĂN   •   "+FOOD[int(current==5)][dish],x-165,ui.h-110,330,76,ui.SUN)
        else:ui.label("Đang ăn…",x,ui.h-86,26,ui.SUN,.5)
        if g.timer>0:ui.label(g.notice,x,131,22,Color.WHITE,.5)
        return
    if remaining>0.:
        ui.box(Rect2(x-244,29,488,66),Color("891e22f4"))
        ui.label("BÁO ĐỘNG    •    Đài phun nước    %ds"%ceili(remaining),x,62,22,Color.WHITE,.5)
        ui.label("Bảo vệ  •  %d m"%roundi(security.body.position.distance_to(g.player.position)),x,181,21,ui.SUN,.5)
    else:
        ui.button("life:book","NHIỆM VỤ",ui.w-367,30,230,64,ui.MINT)
        var idx=near_id()
        if idx>=0:
            var sit_here=idx in [0,5] and !(idx==5 and chapter==2 and basket)
            ui.button("life:visit","NGỒI VÀO BÀN" if sit_here else SIGNS[idx],ui.w-287,ui.h-362,250,65,ui.SUN,Color("174443ef"))
    if g.timer<=0 and (goal>=0 or remaining>0.):
        var v=destination(goal)-g.player.position
        var a=atan2(v.x,-v.z)-g.orbit-g.yaw-(PI if g.mode==2 else 0.)
        var pos=Vector2(x,126.)
        var vec=Vector2(sin(a),-cos(a))
        ui.box(Rect2(x-163,100,326,52),ui.INK,22)
        var tip=pos+Vector2(-130,0)
        ui.draw_colored_polygon(PackedVector2Array([tip+vec*15,tip-vec*11+vec.orthogonal()*9,tip-vec*11-vec.orthogonal()*9]),ui.SUN)
        ui.label(("Đài phun" if goal<0 else NAME[goal])+"   •   %d m"%roundi(v.length()),x+18,126,21,Color.WHITE,.5)
    ui.box(Rect2(36,184,126,49),ui.INK)
    ui.label("%dk ₫"%g.money,99,208,20,ui.SUN,.5)
