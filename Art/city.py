"""Run from project root with blender -b -t 4 -P Art/city.py. Metres, +Y forward."""
import bpy, random, json, os, math, bmesh
from math import pi, sin, cos
from mathutils import Vector, Matrix
from pathlib import Path
R = random.Random(29)
bpy.ops.wm.read_factory_settings(use_empty=True)
scene=bpy.context.scene
bpy.context.preferences.filepaths.save_version=0
mats={}
white='fff2cd'; dark='202739'; black='182330'; red='da392c'; metal='b1c3c6'
glass='315368'; blue='167884'; gold='ffb52b'; skin='d99363'
font=bpy.data.fonts.load(os.environ.get('PHO_FONT','/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf'))
geo={}
v=[]; f=[]; colors=[]
def mat(c):
    if c not in mats:
        m=bpy.data.materials.new(c)
        m.diffuse_color=tuple(((int(c[i:i+2],16)/255+.055)/1.055)**2.4 for i in (0,2,4))+(1,)
        mats[c]=m
    return mats[c]
def shape(vs,fs,c):
    start=len(v)
    v.extend(vs)
    f.extend(tuple(start+j for j in face) for face in fs)
    colors.extend([c]*len(fs))
def loft(rings,c):
    n=len(rings[0]); last=n*(len(rings)-1)
    faces=[tuple(reversed(range(n))),tuple(range(last,last+n))]
    for a in range(0,last,n):
        for i in range(n):
            j=(i+1)%n
            faces.append((a+i,a+j,a+n+j,a+n+i))
    shape(sum(rings,[]),faces,c)
def box(x,y,z,w,d,h,c,top=1,off=0,bevel=0):
    def ring(l,s,shift):
        a,b=w*s/2,d*s/2
        r=min(a*.8,b*.8,bevel)
        pts=[(-a,-b),(a,-b),(a,b),(-a,b)] if not r else [(-a+r,-b),(a-r,-b),(a,-b+r),(a,b-r),(a-r,b),(-a+r,b),(-a,b-r),(-a,-b+r)]
        return [(x+i,y+j+shift,l) for i,j in pts]
    loft([ring(z-h/2,1,0),ring(z+h/2,top,off)],c)
def pole(a,b,r,c,n=8,end=1):
    a,b=Vector(a),Vector(b)
    rot=(b-a).to_track_quat('Z','Y').to_matrix()
    loft([[p+rot@Vector((cos(i*2*pi/n)*rad,sin(i*2*pi/n)*rad,0)) for i in range(n)] for p,rad in [(a,r),(b,end*r)]],c)
def ball(x,y,z,w,d,h,c,sub=1):
    bm=bmesh.new()
    bmesh.ops.create_icosphere(bm,subdivisions=sub,radius=1)
    bm.verts.index_update()
    shape([(x+p.co.x*w,y+p.co.y*d,z+p.co.z*h) for p in bm.verts],[tuple(i.index for i in face.verts) for face in bm.faces],c)
    bm.free()
def sign(text,x,y,z,w,h):
    data=bpy.data.curves.new('sign','FONT')
    data.body=text; data.font=font; data.align_x='CENTER'; data.align_y='CENTER'
    obj=bpy.data.objects.new('letters',data)
    scene.collection.objects.link(obj); bpy.context.view_layer.update()
    s=min(w/obj.dimensions.x,h/obj.dimensions.y)
    mesh=obj.to_mesh()
    shape([(x-p.co.x*s,y,z+p.co.y*s) for p in mesh.vertices],[tuple(t.vertices) for t in mesh.polygons],white)
    obj.to_mesh_clear()
    bpy.data.objects.remove(obj,do_unlink=True)
def done(name):
    m=bpy.data.meshes.new(name); m.from_pydata(v,[],f)
    palette=list(dict.fromkeys(colors))
    for col in palette: m.materials.append(mat(col))
    for p,c in zip(m.polygons,colors): p.material_index=palette.index(c)
    m.update()
    geo[name]=m
    v.clear(); f.clear(); colors.clear()
def place(name,x=0,y=0,angle=0,z=0,kind='static',label=''):
    obj=bpy.data.objects.new(name,geo[name]); scene.collection.objects.link(obj)
    obj.location=(x,y,z); obj.rotation_euler.z=-angle*pi/180
    obj['kind']=kind; obj['label']=label
    return obj
# Roads, sidewalks and crosswalks
box(0,0,-.22,340,340,.4,'505461')
grid=range(-120,121,60)
for x in grid:
    for y in range(-126,127,3):
        if abs(y)<52 and x==0: continue
        if abs(y-round(y/60)*60)>8:
            box(x,y,-.008,.12,1.75,.015,'ffc869')
            box(y,x,-.008,1.75,.12,.015,'ffc869')
    for y in grid:
        if x==y==0: continue
        for side in [-1,1]:
            for n in range(-5,6):
                if not (x==0 and y+side*60==0):
                    box(x+n*.95,y+side*6.5,-.008,.48,1.9,.02,'f3e8cf')
                if not (y==0 and x+side*60==0):
                    box(x+side*6.5,y+n*.95,-.008,1.9,.48,.02,'f3e8cf')
for i in (-90,-30,30,90):
    for j in (-90,-30,30,90):
        if abs(i)==abs(j)==30: continue
        box(i,j,.01,49,49,.05,'d8c9af',bevel=1.2)
        box(i,j,.046,48,48,.025,'bfb4aa',bevel=1)
        box(i,j,3,41,41,6,'d88c5d')
box(0,0,.009,109,109,.05,'edd5a8',bevel=2)
box(0,0,.045,98,98,.04,'86b765',bevel=1)
box(0,0,.09,94,94,.08,'329da1',bevel=2)
for i in range(410):
    box(R.uniform(-45,45),R.uniform(-45,45),.135,R.uniform(.3,2.9),.12,.01,R.choice(['84dacc','56c4bd','2b939d']))
for a in grid:
    for b in [-1,1]:
        box(a,b*130,1,60,1,2,'508659')
        box(b*130,a,1,1,60,2,'508659')
        for k in range(-24,25,12):
            h=R.uniform(10,44)
            box(a+k,b*151,h/2,11,15,h,'a7bccc')
            box(b*151,a+k,h/2,15,11,h,'90aec2')
done('Streets'); place('Streets')
# Thap Rua
stone='b69467'
ball(0,-12,.1,10,7,1.25,'69924b',2)
for i in range(3):
    z=1+i*3.05; w=8-i*1.7; d=w*.73
    box(0,-12,z,w+1,d+1,.5,stone)
    box(0,-12,z+1.55,w,d,2.8,'e0bd82')
    for s in [-1,1]:
        for k in [-1,0,1]:
            x=k*w*.31
            box(x,-12+s*d/2,z+1,w*.18,.08,1.5,'453a32')
            ball(x,-12+s*d/2,z+1.7,w*.09,.07,.68,'453a32',2)
        for k in [-1,1]:
            box(s*w/2,-12+k*d*.23,z+1,.1,d*.28,1.6,'443a33')
            ball(s*w/2,-12+k*d*.23,z+1.74,.09,d*.14,.65,'443a33',2)
    box(0,-12,z+2.85,w+.65,d+.65,.24,stone)
box(0,-12,10.85,6,5,1.7,'653f36',.33)
pole((0,-12,11.6),(0,-12,13.2),.4,stone,8,.12)
for s in [-1,1]:
    for k in [-1,1]: pole((s*2.4,-12+k*2,10.35),(s*3.3,-12+k*2.8,11.1),.26,'67352c',6,.2)
# The Huc bridge
ball(23,23,0,10,9,1.5,'628f4a',2)
for i in range(17):
    x=15+i*2; z=.2+1.9*sin(pi*i/16)
    box(x,23,z,2.04,4,.35,red)
    for s in [-1,1]:
        y=23+s*1.85
        pole((x,y,0),(x,y,z+1.4),.12,red)
        if i<16:
            for h in (.5,1.2): pole((x,y,z+h),(x+2,y,.2+h+1.9*sin(pi*(i+1)/16)),.075,red)
box(20,23,3.1,6,7,3.5,'e2a837')
box(20,23,5.6,9,10,1.7,'2f5146',.4)
done('Lake'); place('Lake')
# Trees, lamp posts, flower pots
for i in range(3):
    pole((0,0,0),(.15,0,4.5),.24,'624239',7,.52)
    for j in range(7):
        x,y=R.uniform(-1.9,1.9),R.uniform(-1.8,1.8); z=R.uniform(4.2,6.9)
        pole((0,0,2.6),(x,y,z),.12,'694b36',6,.35)
        ball(x,y,z,1.95,1.68,1.75,R.choice(['459456','79ae43','286e50','42915f'] if i!=2 else ['3b824e','de5132','f17036']),2)
    done('Tree'+str(i))
pole((0,0,0),(0,0,5.3),.085,'293f43')
pole((0,0,4.7),(0,1.45,5.45),.07,'293f43')
box(0,1.44,5.42,.37,1.1,.17,white)
box(0,0,.38,.35,.35,.75,'293f43',.7)
done('Lamp')
shops=['PHỞ BÒ','CÀ PHÊ','BÁNH MÌ','SÁCH','BÚN CHẢ','TRÀ ĐÁ','HOA TƯƠI','KEM HỒ','ÁO DÀI','CHÈ SEN','BÚN ỐC','BÁNH CỐM']
for i,text in enumerate(shops):
    paint=R.choice(['ebb367','ffc867','f8d898','f29b76','9bcaca','f4e0b1','d2da98'])
    tint=R.choice(['226761','c94936','275875','ac3424','227e77'])
    levels=R.randint(2,5)
    H=levels*3.1+3.6
    box(0,-3,H/2,6.95,6,H,paint)
    box(0,.03,1.6,5.8,.1,3,glass)
    for k in [-2.8,-1.1,1.1,2.8]: box(k,.12,1.4,.12,.14,2.8,'603f31')
    box(0,.12,3.24,6.65,.23,1.14,tint)
    sign(text,0,.25,3.19,5.6,.83)
    for k in range(11):
        box((k-5)*.59,.85,2.54,.59,1.7,.17,white if k%2 else tint)
        box((k-5)*.59,1.68,2.44,.59,.07,.25,white if k%2 else tint)
    for n in range(levels):
        z=4+n*3.1
        box(0,.32,z,7,.95,.22,white)
        for k in [-1.55,1.55]:
            box(k,.04,z+1.35,2.13,.1,2.36,white)
            box(k,.12,z+1.34,1.83,.1,2.16,glass)
            box(k,.2,z+1.36,.08,.06,2.18,white)
            for side in [-1,1]: box(k+side*1.24,.12,z+1.36,.53,.12,2.2,tint)
        box(0,.78,z+1,6.92,.09,.1,dark)
        for k in range(-6,7): box(k*.54,.78,z+.5,.05,.06,1,dark)
        box(-1.7,.68,z+.33,1.7,.48,.45,'b65836')
        for k in range(4): ball(-2.3+k*.41,.71,z+.67,.43,.33,.35,'578944' if k%2 else 'ea5575')
    box(0,-3,H+.56,7.28,6.6,.97,'b44b35',.78)
    pole((2,-3,H+.9),(2,-3,H+2.4),.84,metal,12)
    if i%3==1:
        pole((-3,0,3.9),(-3,2,5.6),.044,stone)
        box(-2.26,2,5.02,1.48,.045,1,red)
        pts=[(-2.26+sin(j*pi/5)*(.37 if j%2==0 else .15),2.035,5.02+cos(j*pi/5)*(.37 if j%2==0 else .15)) for j in range(10)]
        shape(pts,[list(range(10))],gold)
    done('Shop'+str(i))
for x in (-90,-30,30,90):
    for y in (-90,-30,30,90):
        if abs(x)==abs(y)==30: continue
        for a in [0,90,180,270]:
            u=round(sin(a*pi/180)); t=round(cos(a*pi/180))
            def along(d,k): return x+d*u+k*t,y+d*t-k*u
            for k in range(6):
                place('Shop'+str(R.randrange(12)),*along(21,k*7-17.5),a)
            for k in [-14,14]: place('Tree'+str(R.randrange(3)),*along(23.4,k),a)
            place('Lamp',*along(24,0),a)
for k in range(-48,49,8):
    for s in [-1,1]:
        if abs(k)!=48: place('Tree'+str(R.randrange(3)),k,s*50)
        if k!=24 or s<0: place('Tree'+str(R.randrange(3)),s*50,k)
        if k%16==0:
            place('Lamp',s*53,k,s*90); place('Lamp',k,s*53,90-s*90)
# Modular character, separate pivots for animation
jeans='244263'; coat='e95727'
box(0,0,1.13,.43,.29,.59,coat,1.18,0,.065)
box(0,0,.855,.45,.31,.15,jeans,1,0,.044)
ball(0,-.04,1.39,.28,.21,.13,coat,2)
box(0,-.2,1.15,.39,.18,.49,'193544',.97,0,.055)
box(0,-.301,1.08,.32,.054,.21,'1b686b',1,0,.026)
box(0,-.335,1.1,.13,.014,.053,gold)
pole((0,0,1.32),(0,0,1.58),.108,skin)
ball(0,0,1.63,.192,.174,.223,skin,2)
ball(0,-.043,1.73,.213,.191,.185,dark,2)
ball(0,-.012,1.803,.227,.21,.134,'166664',2)
box(0,.164,1.787,.395,.28,.038,'165555',1,0,.085)
for s in (-1,1):
    ball(s*.184,0,1.63,.04,.04,.06,skin)
    ball(s*.083,.157,1.66,.022,.016,.027,dark)
    box(s*.184,-.05,1.37,.062,.3,.17,'173d46')
done('Hero')
pole((0,0,0),(0,0,-.41),.123,jeans,8,.86)
pole((0,0,-.37),(0,-.026,-.74),.104,jeans,8,.78)
box(0,.031,-.747,.19,.338,.136,white,.93,0,.05)
box(0,.033,-.797,.2,.35,.05,dark,1,0,.03)
done('Leg')
pole((0,0,.052),(0,-.035,-.29),.103,coat,9,.96)
pole((0,-.035,-.29),(0,.057,-.57),.09,coat,9,.77)
ball(0,.064,-.61,.069,.085,.106,skin,2)
done('Arm')
exec(Path('Art/nam.py').read_text())
for n in ('Nam','ArmNam','LegNam'):
    ref=place(n,0,0,kind='model');ref.hide_render=True;ref.hide_set(True)
place('Hero',-57,-26,kind='hero')
for s in (-1,1):
    place('Leg',-57+s*.12,-26,0,.84,'limb')
    place('Arm',-57+s*.29,-26,0,1.32,'limb')
# Cars
def wheel(x,y,z,r):
    pole((x-.116,y,z),(x+.116,y,z),r,black,16)
    pole((x-.12,y,z),(x+.12,y,z),r*.68,metal,14)
    pole((x-.125,y,z),(x+.125,y,z),r*.51,dark,12)
    for i in range(5):
        a=2*pi*i/5
        for s in [-1,1]:
            p=x+s*.127
            pole((p,y,z),(p,y+r*.57*cos(a),z+r*.57*sin(a)),r*.074,white,5)
for i,(c,w,l,h) in enumerate([(gold,1.69,3.2,1.66),('0bbaba',1.94,4.74,1.69),('e8e8dc',1.81,4.53,1.46),('bd2836',1.91,4.78,1.82)]):
    a=l/2; b=w/2; low=h*.625; r=.34 if i!=2 else .31
    box(0,0,.45,w,l,.39,dark,1,0,.12)
    box(0,0,(.53+low)/2,w+.01,l+.024,low-.53,c,.99,0,.145)
    box(0,-l*.065,(low+h)/2,w*.98,l*(.81 if i==0 else .72),h-low,glass,.89 if i==0 else .73,-.13,.09)
    box(0,-l*.065-.13,h,w*(.89 if i==0 else .76),l*(.73 if i==0 else .54),.107,white if i==0 else c,.98,0,.1)
    for s in [-1,1]:
        for t in [-1,1]:
            wheel(s*(b-.055),t*(a-.59 if i==0 else a-.83),r,r)
            pole((s*b*.91,-l*.065+t*l*(.398 if i==0 else .351),low),(s*b*(.83 if i==0 else .66),-l*.065-.13+t*l*(.35 if i==0 else .26),h),.057,c,6)
            box(s*b,t*.61,low-.11,.032,.26,.04,metal)
        pole((s*b*.98,-.24,low),(s*b*(.875 if i==0 else .72),-.24,h),.055,black,6)
        box(s*(b+.055),.64,low+.055,.24,.165,.13,c,1,0,.05)
        box(0,s*(a+.023),low-.156,w*.86,.053,.216,black)
        box(0,s*(a+.045),.544,.47,.03,.135,white)
        box(0,s*(a+.067),.545,.37,.013,.055,dark)
        for t in [-1,1]:
            lamp='ff3026' if s==-1 else 'ffffdd'
            box(t*b*.66,s*(a+.063),low-.126,w*.209,.05,.097,lamp)
            pole((t*b*.49,s*(a+.067),low-.12),(0,s*(a+.068),low-.25),.023,lamp,6)
        box(0,s*(a+.02),.335,w*.72,.07,.066,metal)
    if i==1:
        box(0,-.24,h+.12,.56,.25,.19,white,.74)
    done('Car'+str(i))
exec(Path("Art/motorbikes.py").read_text())
names=['Mini • VF 3','Taxi • VF 8','Sedan','SUV']
for i,x,y,angle in [(0,-55.92,-24.2,0),(1,-64,-12,180),(2,-64,14,180),(3,-64,28,180),(1,56,20,180),(0,36,-56,270),(3,116,32,0),(2,-116,-45,0),(1,24,116,90)]:
    place('Car'+str(i),x,y,angle,kind='car',label=names[i])
scene.render.engine='BLENDER_EEVEE_NEXT'
bpy.ops.file.pack_all()
bpy.ops.wm.save_as_mainfile(filepath=str(Path('Art/PhoHo.blend').resolve()),compress=True)
exec(Path('Art/export.py').read_text())
