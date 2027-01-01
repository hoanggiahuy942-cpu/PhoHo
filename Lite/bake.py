"""Bake the Blender export into small interleaved GLES buffers. No runtime JSON."""
from pathlib import Path
from math import sqrt, pi, cos, sin, atan2
import json, struct, bikes, cast, scenery, motors

root = Path(__file__).resolve().parent
city = json.loads((root.parent / "Assets/Resources/city.json").read_text(encoding="utf-8"))
out = root / "out/assets"
out.mkdir(exist_ok=True,parents=True)

def faces(mesh, far=False):
    name = mesh["name"]
    vs = list(zip(*[iter(mesh["v"])]*3))
    for (i,j,k),color in zip(zip(*[iter(mesh["t"])]*3),mesh["c"]):
        a,b,c=vs[i],vs[j],vs[k]
        x,y,z=(v-u for u,v in zip(a,b))
        X,Y,Z=(v-u for u,v in zip(a,c))
        # The Blender export swaps Y/Z, so reverse the cross product for shading.
        nx,ny,nz=Y*z-Z*y,Z*x-X*z,X*y-Y*x
        size=sqrt(nx*nx+ny*ny+nz*nz)
        if size<.000001: continue
        nx/=size;ny/=size;nz/=size
        if name in ('Arm','Leg'):
            a,b,c=((v[0]*.79,v[1],v[2]*.8) for v in (a,b,c))
        if name=='Streets':
            # Keep the top surface of road markings and ripples.
            if ny<.8 and size<2: continue
            if color in (0x84dacc,0x56c4bd,0x2b939d) and i%4!=0 and i%4!=1: continue
        if name.startswith("Shop"):
            if far and (size<.6 or nz<-.65): continue
            if not far and size<.07 and not (abs(a[2]-.25)<.001 and color==0xfff2cd): continue
        if name.startswith("Car") and size<.003: continue
        if name=='Lake' and (size<.028 or a[2]<6): continue
        if name=='Streets' and color in (0x84dacc,0x56c4bd,0x2b939d):continue
        light=.74+.38*max(0,.45*nx+.82*ny-.36*nz)
        rgb=tuple(min(255,round(((color>>s)&255)*light)) for s in (16,8,0))
        mode=0
        if name=='Streets' and color==0x505461:mode=85
        elif name=='Streets' and color in (0xedd5a8,0xbfb4aa,0xd8c9af):mode=50
        elif name=='Streets' and color==0x86b765:mode=51
        elif name.startswith('Shop') and color not in (0xfff2cd,0x315368,0x202739):mode=42
        elif name in ('Hero','Arm') and color in (0xe95727,0x166664):
            mode=40
            rgb=tuple(min(255,round(245*light)) for _ in range(3))
        elif name.startswith(('Car','Scooter')) and color not in (0x182330,0x202739):
            tail=color in (0xff3026,0xff3623)
            front=color==0xffffdd or (name.startswith('Scooter') and color==0xfff2cd and a[1]>1 and a[2]>.4)
            mode=241 if tail else 242 if front else 100+round((ny+1)*3)*16+(round(atan2(nx,nz)*8/pi)%16)
        elif name.endswith('Nam'):
            # Skin wrap and warm edge lighting. Keep diffuse cloth and glass distinct.
            if color in (0xdb8857,0xeea16c,0xae6452,0x152433):
                rgb=tuple(min(255,v+h) for v,h in zip(rgb,(22,8,6)))
            mode=10+round(atan2(nx,nz)*8/pi)%16
        elif color==0xfff2cd and (name=='Lamp' or (name.startswith('Shop') and abs(a[2]-.25)<.002)):mode=255
        yield a,b,c,(*rgb,mode)

def ring():
    for i in range(28):
        def p(j,r):return r*cos(j*pi/14),.22,r*sin(j*pi/14)
        yield p(i,3.5),p(i,3.85),p(i+1,3.85),(255,203,45)
        yield p(i,3.5),p(i+1,3.5),p(i+1,3.85),(255,203,45)
    for j in range(4):
        for y in (2,4.4):
            yield (0,y,0),(.88*cos(j*pi/2),3.2,.88*sin(j*pi/2)),(.88*cos((j+1)*pi/2),3.2,.88*sin((j+1)*pi/2)),(255,168+j*24,36)

def shadow():
    for j in range(10):
        yield (0,0,0),(cos(j*pi/5),0,sin(j*pi/5)),(cos((j+1)*pi/5),0,sin((j+1)*pi/5)),(24,21,37,60)

meshes={}
def add(name,triangles,scale):
    raw=bytearray()
    for a,b,c,rgb in triangles:
        for j,v in enumerate((a,b,c)):
            value=rgb[j] if isinstance(rgb[0],tuple) else rgb
            raw.extend(struct.pack("<hhhBBBB",*(round(q*scale) for q in v),*value[:3],value[3] if len(value)>3 else 0))
    assert len(raw)>0 and len(raw)%30==0
    meshes[name]=(scale,raw)
for mesh in city["meshes"]:
    name=mesh["name"]
    if name in ("Scooter1","Scooter4"):continue
    if name.startswith('Car'):add(name,motors.car(int(name[-1])),2048)
    elif name.startswith('Scooter'):add(name,motors.bike(int(name[-1]),faces(mesh)),2048)
    elif name=='ArmNam':
        add(name,cast.hero_arm(faces(mesh)),2048)
        add('ArmFree',cast.hero_arm(faces(mesh),False),2048)
    elif name=='Nam':add(name,cast.hero(faces(mesh)),2048)
    else:add(name,faces(mesh),160 if name=='Streets' else 512)
    if name.startswith('Shop'):add(name+'Far',faces(mesh,True),512)
def kiosk():
    def cube(x,y,z,w,h,d,rgb):
        pts=[(x+i*w/2,y+j*h/2,z+k*d/2) for i in (-1,1) for j in (-1,1) for k in (-1,1)]
        for a,b,c,e in [(0,1,3,2),(4,5,7,6),(0,4,6,2),(1,5,7,3),(2,3,7,6),(0,1,5,4)]:
            yield pts[a],pts[b],pts[c],rgb
            yield pts[c],pts[e],pts[a],rgb
    yield from cube(0,.58,0,1,.96,2.5,(183,69,40))
    yield from cube(0,1.1,0,1.15,.13,2.6,(255,206,106))
    for z in [-1.1,1.1]:yield from cube(0,1.82,z,.08,1.48,.08,(123,67,43))
    for i in range(9):
        yield from cube(0,2.59,(i-4)*.36,2.3,.18,.36,(255,244,190) if i%2 else (236,66,49))
    for i in range(6):yield from cube(0,1.23,(i-2.5)*.3,.56,.16,.2,(245,154,35))
add('Kiosk',kiosk(),512)
add('Gate',ring(),512)
add('Shade',shadow(),512)
import market
market.bake(add)
cast.bake(add)
import festival
festival.bake(add)
bikes.bake(add)
for suffix in ('Nam','NPC'):
    if suffix=='NPC':add('RideLeg'+suffix,cast.riding_leg(suffix=='Nam'),2048)
    add('RideArm'+suffix,cast.riding_arm(suffix=='Nam'),2048)
# Tùy chọn thay quầy đã chuyển đổi bằng Blender, không đóng gói GLB gốc.
for k in range(3):
    name='Stand'+str(k)
    path=root.parent/'Art/Props'/(name+'.bin')
    if path.exists():
        raw=path.read_bytes()
        if not 30<=len(raw)<=120000 or len(raw)%30:raise ValueError(path)
        meshes[name]=(512,raw)
from coast import bake
bake(add)
with (root.parent/'Assets/Resources/quarter.bytes').open('rb') as q:
    def read(fmt):return struct.unpack('>'+fmt,q.read(struct.calcsize('>'+fmt)))
    for _ in range(read('i')[0]):
        name=q.read(read('H')[0]).decode()
        scale,count=read('fi')
        meshes[name]=(scale,scenery.retexture(name,q.read(count)))
    district=q.read()
for k in range(3):
    add('Tree'+str(k),scenery.tree(k),512)
    add('Canopy'+str(k),scenery.tree(k,True),512)
for k in range(12):add('Front'+str(k),scenery.front(k),512)
for k in range(2):add('Beer'+str(k),scenery.front(k,True),512)
add('Turtle',scenery.tower(),512)
add('Banks',scenery.treeline(),256)
add('Branch',scenery.arching(),512)
for j in range(3):add('Table'+str(j),scenery.table(j),512)
with (out/'city.bin').open('wb') as f:
    def write(fmt,*v):f.write(struct.pack('>'+fmt,*v))
    def text(s):
        raw=s.encode('utf-8')
        write('H',len(raw));f.write(raw)
    write('i',len(meshes))
    for name,(scale,raw) in meshes.items():
        text(name);write('fi',scale,len(raw));f.write(raw)
    for kind in ('static','car'):
        items=[o for o in city['items'] if o['kind']==kind]
        write('i',len(items))
        for o in items:
            # Hai màu Wave tự chọn, dùng lại đúng 2 chỗ đỗ cũ.
            black=o['name']=='Scooter1' and o['x']!=-53
            text('Scooter5' if black else o['name'])
            text('Wave Alpha đen' if black else o['label'])
            write('fff',o['x'],o['z'],o['angle']*pi/180)
    write('i',len(city['walls']))
    for b in city['walls']:write('ffff',b['x'],b['z'],b['w']/2,b['d']/2)
    f.write(district)
print('Meshes:',len(meshes),'VBO bytes:',sum(len(b) for s,b in meshes.values()))
print('Triangles:',{n:len(b)//30 for n,(s,b) in meshes.items() if not n.startswith("Block")})
from shadows import bake_shadows
bake_shadows(city,out)

import surfaces
surfaces.bake(out)
