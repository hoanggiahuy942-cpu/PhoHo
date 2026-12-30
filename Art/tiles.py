"""Offline compiler for both Android renderers. Only the extraction step requires Shapely."""
from pathlib import Path
from collections import defaultdict
from math import sin,cos,hypot,atan2,pi
from struct import pack
import random,json
root=Path(__file__).parent.parent
data=json.loads((root/'Art/hoankiem.json').read_text())
city=json.loads((root/'Assets/Resources/city.json').read_text())
rng=random.Random(585)
buildings=['d3a068','d2c5ae','afaca2','ffc66d','d5896f','b9bd93','dbceaf','ffdd9f','85b8b7','ffb05d','f2ca8a','ecd9a9']
def color(code,light=1):
    return bytes(min(255,round(int(code[i:i+2],16)*light)) for i in (0,2,4))
size=48
tiles=defaultdict(bytearray)
props=[]
def add(points,rgb,material=0):
    x,y,z=points[0]
    x=sum(p[0] for p in points)/len(points);z=sum(p[2] for p in points)/len(points)
    a,b=int(x//size)*size+size/2,int(z//size)*size+size/2
    # Group large triangles by their centroid to keep short positions in range.
    if max(max(abs(u-a),abs(v-b)) for u,h,v in points)>248:
        raise ValueError(points)
    target=tiles[a,b]
    for k in ((0,1,2,0,2,3) if len(points)==4 else (0,1,2)):
        u,h,v=points[k]
        target.extend(pack('<hhh3sB',round((u-a)*128),round(h*128),round((v-b)*128),rgb,material))
def wall(u,v,b,t,rgb):
    x,z=u;X,Z=v
    add([(x,b,z),(x,t,z),(X,t,Z),(X,b,Z)],rgb)
for lv,style,pts,tris,source in data['blocks']:
    h=3.12*lv+.46
    for a,b,c in tris:
        add([(x,h,z) for x,z in (a,b,c)],color('aa604c' if style%2 else '92756b'))
    for a,b in zip(pts,pts[1:]+pts[:1]):
        dx,dz=b[0]-a[0],b[1]-a[1]
        d=hypot(dx,dz)
        if d<.005:continue
        light=.67+.35*max(0,(dz*.62-dx*.82)/d)
        wall(a,b,-.065,h,color(buildings[style],light))
for x,z,angle,width,lv,style,depth in data['fronts']:
    props.append(('Front'+str(style),x,z,angle,width/7,depth))
    if lv>=3:
        for floor in range(2,lv):
            props.append(('Upper'+str(style%3),x,z,angle,width/7,.86,3.12*floor+.46))
def strip(x,z,X,Z,width,y,c,flag=0):
    a,b=X-x,Z-z;d=hypot(a,b)
    if d<.01:return
    if d>22:
        strip(x,z,(x+X)/2,(z+Z)/2,width,y,c,flag)
        strip((x+X)/2,(z+Z)/2,X,Z,width,y,c,flag)
        return
    u,v=b*width/(2*d),-a*width/(2*d)
    add([(x-u,y,z-v),(X-u,y,Z-v),(X+u,y,Z+v),(x+u,y,z+v)],color(c),flag)
# Continuous cobbled verges, road surface, dash segments and planted/lighting furniture.
for i,(idx,w,x,z,X,Z) in enumerate(data['roads']):
    d=hypot(X-x,Z-z)
    if d<.012:continue
    u,v=(X-x)/d,(Z-z)/d
    ext=w*.36
    strip(x-u*ext,z-v*ext,X+u*ext,Z+v*ext,w+.12,.009,'4a4856' if w>4 else '625c61',85)
    if w>=4.9:
        for s in (1,-1):
            a,b=s*v*(w*.5-.12),-s*u*(w*.5-.12)
            if d>10:strip(x+a+u*2,z+b+v*2,X+a-u*2,Z+b-v*2,.084,.018,'edcf9e')
            for k in range(6,int(d)-4,13):
                q=k+rng.uniform(-2,2)
                r=w*.5+.52
                xx=x+q*u+s*v*r;zz=z+q*v-s*u*r
                name='Lamp' if (k+s)%3==0 else 'Tree'+str(rng.randrange(3))
                props.append((name,xx,zz,atan2(-s*v,s*u),.8,.8))
        if w>=7:
            for k in range(5,int(d)-4,5):
                strip(x+k*u,z+k*v,x+(k+2.25)*u,z+(k+2.25)*v,.115,.023,'e9b35c')
            if d>35:
                for j in range(-3,4):
                    a,b=j*.91*v,-j*.91*u
                    strip(x+u*2+a,z+v*2+b,x+u*4+a,z+v*4+b,.43,.022,'ead4b6')
meshes={}
for n,((x,z),raw) in enumerate(sorted(tiles.items())):
    name='Block'+str(n)
    meshes[name]=(128,raw);props.append((name,x,z,0,1,1))
meshes['Paving']=(32,b''.join(pack('<hhh3sB',x,0,z,color('b49f8b'),0) for x,z in
                               [(-22000,-22000),(-22000,22000),(22000,22000),(-22000,-22000),(22000,22000),(22000,-22000)]))
props.append(('Paving',1024,0,0,1,1))
# Reuse the letter shapes from Blender for street signs. Other details use a single sided facade.
def facade(name):
    raw=bytearray()
    def tri(a,b,c,rgb,kind=0):
        for x,y,z in (a,b,c):raw.extend(pack('<hhh3sB',round(x*512),round(y*512),round(z*512),color(rgb),kind))
    def rect(x,y,z,w,h,tint,flag=0,tilt=0):
        a,b,c,d=(x-w/2,y-h/2,z+tilt),(x-w/2,y+h/2,z),(x+w/2,y+h/2,z),(x+w/2,y-h/2,z+tilt)
        tri(a,b,c,tint,flag);tri(c,d,a,tint,flag)
    def deck(y,z,tint,w=7):
        a,b,c,d=(-w/2,y,.02),(-w/2,y,z),(w/2,y,z),(w/2,y,.02)
        tri(a,b,c,tint);tri(a,c,d,tint)
    upper=name.startswith('Upper')
    n=int(name[5:])
    dark='263445'; cream='f6d9a3'
    tint=['187775','be422e','204c68','983441','2b5b47','e79c4a'][n%6]
    if not upper:
        rect(0,1.48,.042,6.2,2.86,'26374a' if n%3 else '593e40')
        for j in range(6):
            rect((j-2.5)*.97,1.48,.051,.86,2.37,('ffb45a' if (n+j)%4==0 else '425163') if n%2 else '69493f')
            rect((j-2.5)*.97,2.27,.062,.86,.21,'ffdc89',255)
        rect(0,2.99,.12,6.9,1.04,tint)
        obj=next(o for o in city['meshes'] if o['name']=='Shop'+str(n))
        vs=list(zip(*[iter(obj['v'])]*3))
        for idx,c in zip(zip(*[iter(obj['t'])]*3),obj['c']):
            p=[vs[k] for k in idx]
            if c==0xfff2cd and all(abs(z-.25)<.002 and y>2.65 and y<3.75 for x,y,z in p):
                tri(*[(x,y-.18,.146) for x,y,z in p],'ffedb9',255)
        for j in range(9):
            col=cream if j%2 else tint
            rect((j-4)*.726,2.4,.16,.726,.27,col,0,1.26)
            rect((j-4)*.726,2.18,1.42,.726,.18,col)
        if n%3==1:
            rect(-2.62,3.98,1.18,1.55,1.02,'e42323')
            for j in range(5):
                def star(i,r):return (-2.62+sin(i*pi/5)*r,3.98+cos(i*pi/5)*r,1.2)
                tri(star(2*j,.4),star(2*j-1,.153),star(2*j+1,.153),'ffda50')
                tri(star(0,0),star(2*j-1,.153),star(2*j+1,.153),'ffda50')
    y=0 if upper else 3.58
    deck(y+.07,.93,cream)
    rect(0,y,.94,7,.15,'f5dfb4')
    for s in [-1,1]:
        x=s*1.5
        rect(x,y+1.34,.034,2.18,2.46,cream)
        rect(x,y+1.33,.062,1.91,2.3,'374758' if (n+s)%3 else 'edb478')
        rect(x,y+1.36,.09,.08,2.27,dark)
        rect(x,y+1.84,.1,1.95,.085,dark)
        for k in [-1,1]:rect(x+k*1.28,y+1.36,.11,.43,2.39,tint)
    rect(0,y+1.04,.94,7,.085,dark)
    for j in range(-6,7):rect(.537*j,y+.53,.91,.055,1,dark)
    rect(0,y+2.99,.135,7,.135,cream)
    if not upper:
        rect(-1.3,y+.33,.98,2,.44,'bb583a')
        for j in range(7):rect(-2.25+.3*j,y+.61,1,.39,.29+.28*rng.random(),'559449' if j%3 else 'fc5d87')
        # Slender overhead cables and a lantern on the edge of each awning.
        for j in range(2):rect(0,5.87+j*.08,1.07,7.02,.029,'382932')
        rect(2.6,2.03,1.26,.41,.55,'ff4a25',255)
        rect(2.6,1.7,1.26,.08,.26,'fa9631')
    meshes[name]=(512,raw)
for i in range(12):facade('Front'+str(i))
for i in range(3):facade('Upper'+str(i))
with (root/'Assets/Resources/quarter.bytes').open('wb') as f:
    def put(fmt,*v):f.write(pack('>'+fmt,*v))
    def string(s):
        b=s.encode();put('H',len(b));f.write(b)
    put('i',len(meshes))
    for k,(scale,raw) in meshes.items():
        string(k);put('fi',scale,len(raw));f.write(raw)
    put('i',len(data['names']))
    for s in data['names']:string(s)
    put('i',len(data['roads']))
    for n,*v in data['roads']:put('ifffff',n,*v)
    put('i',len(props))
    for n,x,z,angle,w,l,*height in props:
        string(n);put('ffffff',x,z,angle,w,l,height[0] if height else 0)
print(len(meshes),'meshes',sum(len(r) for s,r in meshes.values())//30,'triangles',len(props),'placements')
