extends Node3D
# Cùng phép chiếu với mạng đường Java. Z âm chỉ hướng bắc trong Godot.
const PLACES=[
    ["Hồ Gươm",105.85363,21.0298],["Hồ Tây",105.8258,21.0586],["Ba Đình",105.8352,21.0366],
    ["Long Biên",105.8703,21.0451],["Cầu Giấy",105.8004,21.035],["Đống Đa",105.8308,21.016],
    ["Hà Đông",105.777,20.9727],["Mỹ Đình",105.7656,21.022],["Hoàng Mai",105.8517,20.974],
    ["Gia Lâm",105.938,21.021],["Đông Anh",105.849,21.1389],["Sóc Sơn",105.8488,21.258],
    ["Sơn Tây",105.5056,21.138],["Ba Vì",105.428,21.194],["Đục Khê · Hương Sơn",105.785397,20.615085],
    ["Phú Xuyên",105.9096,20.743],["Thạch Thất",105.5794,21.054],["Thanh Trì",105.846,20.948]]
const CAST=preload("res://cast.gd")
var g
var street=""
var names=[]
var simple=[]
var lakes=[]
var stream:FileAccess
var index:PackedInt32Array
var starts:FileAccess
var anchor:=Vector2.ZERO
var last:=Vector2.ZERO
var roads=[]
var walls=[]
var cars=[]
var props=Node3D.new()
var ground=MeshInstance3D.new()
var points:=PackedVector3Array()
var inks:=PackedByteArray()
var walk=[]
var nearest=-1

func setup(game):
    g=game
    add_child(ground)
    add_child(props)

func load_names():
    if !names.is_empty():return
    names=FileAccess.get_file_as_string("res://data/names.dat").split("\n",false)
    simple=FileAccess.get_file_as_string("res://data/simple.dat").split("\n",true)

func open_map():
    if stream!=null:return true
    load_names()
    # Tránh giải nén từ đầu tệp APK mỗi khi xe đổi ô đường.
    var cache="user://tiles-v12.dat"
    var src=FileAccess.open("res://data/tiles.dat",FileAccess.READ)
    if !src:return false
    if OS.has_feature("android") or "--smoke" in OS.get_cmdline_user_args():
        if !FileAccess.file_exists(cache) or FileAccess.get_size(cache)!=src.get_length():
            var out=FileAccess.open(cache,FileAccess.WRITE)
            if out!=null:
                var left=src.get_length()
                while left>0:
                    var buf=src.get_buffer(mini(524288,left))
                    if buf.is_empty() or !out.store_buffer(buf):break
                    left-=buf.size()
                out.close()
        if FileAccess.file_exists(cache) and FileAccess.get_size(cache)==src.get_length():
            stream=FileAccess.open(cache,FileAccess.READ)
    if stream==null:
        src.seek(0)
        stream=src
    index=stream.get_buffer(stream.get_32()*12).to_int32_array()
    starts=FileAccess.open("res://data/starts.dat",FileAccess.READ)
    if !starts or names.is_empty() or index.is_empty():
        stream=null
        return false
    starts.big_endian=true
    for k in 8:
        var car=g.spawn(self,"Car1" if k%3==0 else "Street4")
        car.visibility_range_end=38
        if k%3!=0:
            var rider=g.spawn(car,"Resident3",0,0,-.306)
            for i in [-1,1]:
                g.spawn(rider,"RideLegNPC",.215*i,.84)
                g.spawn(rider,"RideArmNPC",.222*i,1.32)
        car.hide()
        cars.append([car,-1,0.,1])

    return true

func arrive(id):
    if id>=100:
        starts.seek(8*(id-100))
        anchor=Vector2(starts.get_float(),starts.get_float())
    else:
        anchor=Vector2((PLACES[id][1]-105.85)*103950.,(PLACES[id][2]-21.03)*110724.)
    g.player.position=Vector3(0,.049,0)
    load_area(Vector2.ZERO)
    for k in 12:
        if roads.size()>0:break
        load_area(Vector2.from_angle(k*PI/3)*(185 if k<6 else 350))
    if roads.is_empty():
        if id!=0:arrive(0)
        g.message("Khu vực trống · Về Hồ Gươm")
        return
    var best=INF
    for k in roads.size():
        var r=roads[k]
        var rank=closest(r,Vector2.ZERO).length_squared()
        if id<100:rank+=(2000 if r[2]<5 else 0)+(3000 if r[3]==0 else 0)
        elif id-100!=r[3]:rank+=50000
        if rank<best:
            best=rank
            nearest=k
    var road=roads[nearest]
    var q=road[0].lerp(road[1],.5)
    g.player.position=Vector3(q.x,.05,-q.y)
    var d=road[1]-road[0]
    g.yaw=atan2(d.x,d.y)
    street=names[road[3]]

func point(q,y,color,code):
    points.append(Vector3(q.x,y,-q.y))
    inks.append((color>>16)&255)
    inks.append((color>>8)&255)
    inks.append(color&255)
    inks.append(code)

func ribbon(a,b,side,y,col,mat):
    for p in [a-side,a+side,b+side,a-side,b+side,b-side]:point(p,y,col,mat)

func pair(buf,p,scale):
    var x=(buf[p]<<8)+buf[p+1]
    var y=(buf[p+2]<<8)+buf[p+3]
    return Vector2(x-65536 if x>32767 else x,y-65536 if y>32767 else y)*scale

func tile(i,j,center,buildings,network=null):
    var key=i*2048+j
    var lo=0
    var hi=index.size()/3
    while lo<hi:
        var mid=(lo+hi)>>1
        if index[3*mid]<key:lo=mid+1
        else:hi=mid
    if lo*3>=index.size() or index[3*lo]!=key:return
    stream.seek(index[3*lo+1])
    var buf=stream.get_buffer(index[3*lo+2])
    var pos=4
    var origin=Vector2(i*128,j*128)-anchor
    for k in buf.decode_u16(0):
        var a=origin+pair(buf,pos,.01)
        var b=origin+pair(buf,pos+4,.01)
        var w=buf[pos+8]*.1
        var label=(buf[pos+9]<<8)+buf[pos+10]
        pos+=11
        if network!=null:
            if w>=3. or g.model!=3:
                network.append([a,b,w,label])
            continue
        if a.lerp(b,.5).distance_squared_to(center)>122*122:continue
        roads.append([a,b,w,label])
        var d=(b-a).normalized()
        var side=Vector2(d.y,-d.x)
        ribbon(a-d*w*.33,b+d*w*.33,side*(w*.5+1.6),.019,0xbaa792,43)
        ribbon(a-d*w*.32,b+d*w*.32,side*w*.5,.04,0x55565e,58)
        if w>=7:ribbon(a,b,side*.048,.061,0xffd387,61)
    if network!=null:return
    for k in buf.decode_u16(2):
        var tri=PackedVector2Array()
        for corner in 3:
            var v=origin+pair(buf,pos,.1)
            tri.append(v)
            point(v,.003,0x258781,59)
            pos+=4
        lakes.append(tri)
    while pos<buf.size():
        var n=buf[pos]
        var h=buf[pos+1]
        var c=[0xcfb788,0xb1a992,0xe8c582,0xa8b7ac,0xdfc6bf,0xabb0b9,0xc3ad95,0xe3ccac][buf[pos+2]]
        pos+=3
        var corners=PackedVector2Array()
        var rect=Rect2(origin+pair(buf,pos,.1),Vector2.ZERO)
        for a in n:
            var p=origin+pair(buf,pos,.1)
            corners.append(p)
            rect=rect.expand(p)
            pos+=4
        if rect.get_center().distance_squared_to(center)<10000:
            buildings.append([rect,corners,c,h,buf.slice(pos,pos+3*(n-2))])
        pos+=3*(n-2)

func load_area(center):
    last=center
    roads.clear()
    lakes.clear()
    walls.clear()
    points.clear()
    inks.clear()
    var buildings=[]
    var chunk=((anchor+center)/128.).floor()
    for i in range(-1,2):
        for j in range(-1,2):tile(int(chunk.x)+i,int(chunk.y)+j,center,buildings)
    for item in buildings:
        var rect=item[0]
        var corners=item[1]
        var c=item[2]
        var h=item[3]
        if rect.grow(.12).has_point(center):continue
        walls.append(rect)
        for j in corners.size():
            var a=corners[j-1]
            var b=corners[j]
            point(a,0,c,53);point(a,h,c,53);point(b,h,c,53)
            point(a,0,c,53);point(b,0,c,53);point(b,h,c,53)
        for idx in item[4]:point(corners[idx],h,0x985945,42)
    if points.size()>0:ground.mesh=g.make_mesh(points,inks)
    for car in cars:
        car[0].hide()
        car[1]=-1
    walk.clear()
    for child in props.get_children():child.queue_free()
    g.spawn(props,"Dat",center.x,0,center.y)
    dress(center)

func blocked(p,pad):
    for b in walls:
        if b.grow(pad).has_point(p):return true
    return false

func water(p):
    for tri in lakes:
        if Geometry2D.point_is_inside_triangle(p,tri[0],tri[1],tri[2]):return true
    return false

func dress(center):
    var count=0
    var plants=[]
    for k in roads.size():
        var road=roads[k]
        var delta=road[1]-road[0]
        var length=delta.length()
        if length<3:continue
        var d=delta.normalized()
        var n=maxi(1,roundi(length/7.4))
        for j in n:
            var mid=road[0].lerp(road[1],(j+.5)/n)
            if mid.distance_squared_to(center)>4800:continue
            for side in [-1,1]:
                var dir=Vector2(d.y,-d.x)*side
                var angle=atan2(-dir.x,-dir.y)
                var code=absi(int(mid.x*13+mid.y*7)+side*3)
                var v=mid+dir*(road[2]*.5+1.06)
                if !blocked(v,.22) and find(v,-.22)<0 and plants.size()<80 and !water(v):
                    if code%4==0:
                        var tree=g.spawn(props,"Tree"+str(code%3),v.x,.04,v.y)
                        tree.visibility_range_end=45
                        plants.append(tree)
                    elif code%4==1:
                        var lamp=g.spawn(props,"Lamp",v.x,.04,v.y,angle)
                        lamp.visibility_range_end=36
                    elif code%4==2 and walk.size()<16 and v.distance_squared_to(center)<1100:
                        var person=CAST.new()
                        props.add_child(person)
                        var shades=["43848a","c68568","fcdfb8","8a90bf","a54c61","9abb92"]
                        person.setup(g,code%3==0,Color(shades[(code/5)%6]))
                        person.position=Vector3(v.x,.02,-v.y)
                        person.scale=Vector3.ONE*(.89+.02*(code%8))
                        walk.append([person,person.position,Vector3(d.x,0,-d.y),code%9])
                var q=mid+dir*(road[2]*.5+5.)
                if count>124 or blocked(q,2.58) or find(q,3.05)>=0 or water(q):continue
                walls.append(Rect2(q-Vector2.ONE*2.83,Vector2.ONE*5.66))
                var block=g.spawn(props,"Toa",q.x,0,q.y,angle)
                block.scale=Vector3(6.93,2.15+code%4,5.9)
                block.visibility_range_end=75
                var door=q-dir*2.96
                var face=g.spawn(props,"Front"+str(code%12),door.x,.031,door.y,angle)
                face.visibility_range_end=32
                count+=1

func closest(r,p):return Geometry2D.get_closest_point_to_segment(p,r[0],r[1])
func find(p,pad):
    var best=INF
    var hit=-1
    for k in roads.size():
        var r=roads[k]
        var diff=closest(r,p).distance_squared_to(p)
        if diff<best and diff<pow(r[2]*.5+pad,2):
            best=diff
            hit=k
    return hit

func drive(delta,dt):
    var p=Vector2(g.player.position.x,-g.player.position.z)
    if p.distance_squared_to(last)>35*35:load_area(p)
    if roads.is_empty():return
    var q=p+Vector2(delta.x,-delta.z)
    var k=find(q,.1)
    if k<0:
        k=find(p,.6)
        if k<0:return
        var center=closest(roads[k],q)
        q=center+(q-center).limit_length(roads[k][2]*.5)
        g.speed*=exp(-dt*4.)
    nearest=k
    g.player.position=Vector3(q.x,.05,-q.y)
    street=names[roads[k][3]]
    for person in walk:
        var t=g.elapsed*(.74+person[3]*.038)+person[3]
        var body=person[0]
        body.position=person[1]+person[2]*sin(t)*1.37
        if body.position.distance_squared_to(g.player.position)>34*34:continue
        var angle=-atan2(person[2].x,-person[2].z)+(PI if cos(t)<0 else 0.)
        body.rotation.y=lerp_angle(body.rotation.y,angle,1.-exp(-dt*9.))
        body.pose(1.37*(.74+person[3]*.038)*absf(cos(t)),dt,t,false,body.position.distance_to(g.player.position))
    for j in cars.size():traffic(cars[j],j,p,dt)

func traffic(slot,j,p,dt):
    var item=slot[0]
    if slot[1]<0:
        var seed=int(g.elapsed*3)+j*47
        for trial in mini(10,roads.size()):
            var k=(seed+trial)%roads.size()
            var row=roads[k]
            var dist=row[0].distance_to(p)
            if row[2]<4 or dist<17 or dist>49 or row[0].distance_to(row[1])<8:continue
            var used=false
            for other in cars:
                if other[1]==k:used=true
            if used:continue
            slot[1]=k
            slot[2]=.01
            slot[3]=1 if j%2==0 else -1
            item.show()
            break
    if slot[1]<0:return
    var r=roads[slot[1]]
    var a=r[0] if slot[3]==1 else r[1]
    var b=r[1] if slot[3]==1 else r[0]
    var dir=(b-a).normalized()
    var pos=a.lerp(b,slot[2])+Vector2(dir.y,-dir.x)*1.12
    item.position=Vector3(pos.x,.05,-pos.y)
    item.rotation.y=-atan2(dir.x,dir.y)
    slot[2]+=dt*(3.8+.42*j)/maxf(.1,a.distance_to(b))
    if slot[2]>=1:
        var best=-.7
        var next=-1
        var sign_x=1
        for k in roads.size():
            var road=roads[k]
            var sign_dir=1 if b.distance_squared_to(road[0])<.05 else -1
            if sign_dir<0 and b.distance_squared_to(road[1])>.05:continue
            var align=dir.dot((road[1]-road[0]).normalized())*sign_dir
            if align>best:
                best=align
                next=k
                sign_x=sign_dir
        slot[1]=next
        slot[2]=0.
        slot[3]=sign_x
        if next<0:item.hide()

func arm(dir,d):
    var step=1.6
    while step<d:
        var a=g.player.position+dir*step
        var p=Vector2(a.x,-a.z)
        if blocked(p,.15) and find(p,-.2)<0:return step-.16
        step+=.52
    return d

func minimap(canvas):
    var p=Vector2(g.player.position.x,g.player.position.z)
    var mid=Vector2(120,225)
    canvas.draw_circle(mid,83,Color("13222ce8"))
    for k in roads.size():
        var road=roads[k]
        var a=(Vector2(road[0].x,-road[0].y)-p).rotated(-g.yaw)
        var b=(Vector2(road[1].x,-road[1].y)-p).rotated(-g.yaw)
        if minf(a.length_squared(),b.length_squared())>75*75:continue
        canvas.draw_line(mid+a.limit_length(76),mid+b.limit_length(76),Color("ffbf47") if k==nearest else Color("688190"),road[2],true)
    if g.jobs.busy():
        var a=Vector2.ZERO
        var jobs=g.jobs
        for i in range(jobs.next,jobs.route.size()):
            var b=(jobs.route[i]-p).rotated(-g.yaw)
            canvas.draw_line(mid+a.limit_length(76),mid+b.limit_length(76),Color("65ffde"),4,true)
            if b.length()>76 or jobs.route[i]==jobs.goal():break
            a=b
        canvas.draw_circle(mid+(jobs.goal()-p).rotated(-g.yaw).limit_length(76),5,Color("ffd46f"))
    canvas.draw_circle(mid,7,Color("63ffdc"))
