"""Nướng đầu, tóc, cẳng tay và bàn tay theo khớp MakeHuman HM08 CC0.
python3 Art/people.py thư_mục_chứa_base.obj_targets_và_sys.zip
Chỉ cần NumPy, Pillow khi thay dữ liệu nguồn, không cần trên máy build.
"""
import sys,struct,zipfile
import numpy as np
from pathlib import Path
from PIL import Image,ImageDraw,ImageFilter
from io import BytesIO
root=Path(sys.argv[1])
art=Path(__file__).parent
z=zipfile.ZipFile(root/'sys.zip')

def parse(lines):
    vertices=[];uv=[];groups={};group=groups.setdefault('body',[])
    for line in lines.splitlines():
        if line.startswith('v '):vertices.append([float(a) for a in line.split()[1:4]])
        if line.startswith('vt '):uv.append([float(a) for a in line.split()[1:3]])
        if line.startswith('g '):group=groups.setdefault(line[2:],[])
        if line.startswith('f '):
            ids=[tuple(int(k)-1 for k in t.split('/')[:2]) for t in line.split()[1:]]
            for i in range(1,len(ids)-1):group.append([ids[0],ids[i],ids[i+1]])
    return np.array(vertices),np.array(uv),groups

def save(name,buf):
    print(name,len(buf)//30)
    (art/'Faces'/(name+'.bin')).write_bytes(buf)

def emit(buf,p,u,v,mat):
    x=int(round(4095*max(0,min(u,1))))
    y=int(round(4095*max(0,min(1-v,1))))
    buf.extend(struct.pack('<hhhBBBB',*np.rint(2048*p).astype(int),x>>4,y>>4,(x%16)*16+y%16,mat))

def fitted(path,verts):
    # Liên kết barycentric của từng phụ kiện với đầu gốc.
    _,uv,groups=parse(z.read(path+'.obj').decode())
    points=[];scale=np.ones(3)
    for line in z.read(path+'.mhclo').decode().splitlines():
        row=line.split()
        if not row:continue
        if row[0].endswith('_scale'):
            a,b=int(row[1]),int(row[2])
            scale['xyz'.index(row[0][0])]=np.linalg.norm(verts[a]-verts[b])/float(row[3])
        if row[0].isdigit():
            if len(row)==1:points.append(verts[int(row[0])])
            elif len(row)==9:
                a,b,c=map(int,row[:3])
                weights=np.array(row[3:6],float)
                points.append(weights@verts[[a,b,c]]+np.array(row[6:],float)*scale)
    return np.array(points),uv,[tri for data in groups.values() for tri in data]

def tex(path):
    return Image.open(BytesIO(z.read(path))).convert('RGBA')

def joint(key):
    return verts[[i for tri in groups['joint-'+key] for i,j in tri]].mean(axis=0)

def unit(v):return v/np.linalg.norm(v)
def forearm():
    # Xoay cả cẳng tay từ A-pose vào trục khuỷu. Giữ đủ các ngón tay.
    elbow=joint('l-elbow')
    wrist=joint('l-hand')
    down=unit(wrist-elbow)
    side=unit(np.cross(down,np.array([0,0,-1])))
    front=np.cross(down,side)
    m=np.array([side,-down,front])
    buf=bytearray()
    for tri in groups['body']:
        if not all(verts[i,0]>2.34 and verts[i,1]<3.71 for i,j in tri):continue
        for i,j in tri:
            p=m@(verts[i]-elbow)*.115
            p[1]-=.309
            p[2]-=.013
            p[0]*=.92
            if p[1]<-.535:
                p[0]-=(p[1]+.535)*.18
                p[2]-=.32*(-p[1]-.535)
            u,v=uv[j]
            pixel=texture.getpixel((int(u*1023),int((1-v)*1023)))[:3]
            buf.extend(struct.pack('<hhhBBBB',*np.rint(2048*p).astype(int),*pixel,47))
    save('Forearm',buf)

base,uv,groups=parse((root/'base.obj').read_text())
faces=Image.new('RGB',(2048,1024),(175,124,98))
detail=Image.new('RGBA',(1024,1024))
# Một atlas 4 x 2 cho các kiểu tóc. Lưới gắn theo cùng đỉnh sọ như mắt.
hair_atlas=Image.new('RGBA',(1024,512))
styles=[['short02','short01','short03','short04'],['bob01','ponytail01','braid01','long01']]
for n,sex in enumerate(['male','female']):
    verts=base.copy()
    for line in (root/(sex+'.target')).read_text().splitlines():
        if line and line[0].isdigit():
            i,*d=line.split()
            verts[int(i)]+=list(map(float,d))
    eye=joint('l-eye')
    scale=.109 if n==0 else .114
    def position(pt):
        x,y,w=pt
        return np.array([x*scale,1.622+(y-eye[1])*scale,(w-.22)*scale])
    for slot,item in enumerate(styles[n]):
        path='hair/'+item+'/'+item
        obj,t,polys=fitted(path,verts)
        tile=tex(path+'_diffuse.png').resize((256,256),Image.Resampling.LANCZOS)
        hair_atlas.paste(tile,(256*slot,256*n))
        buf=bytearray()
        for tri in polys:
            for i,j in tri:
                u,v=np.clip(t[j],0,1)
                emit(buf,position(obj[i]),(256*slot+2+252*u)/1024,
                     1-(256*n+2+252*(1-v))/512,73)
        save('Hair'+('F' if n else 'M')+str(slot),buf)
    if '--hair' in sys.argv:continue
    texture=tex('skins/young_asian_'+sex+'/young_lightskinned_'+sex+'_diffuse3.png').resize((1024,1024),Image.Resampling.LANCZOS)
    if not n:forearm()
    mask=Image.new('L',(1024,1024))
    draw=ImageDraw.Draw(mask)
    buf=bytearray()
    for tri in groups['body']:
        if any(verts[i,1]<eye[1]-2.26 or abs(verts[i,0])>1.12 for i,j in tri):continue
        draw.polygon([(int(1023*uv[j,0]),int(1023*(1-uv[j,1]))) for i,j in tri],fill=255)
        for i,j in tri:
            p=position(verts[i])
            if p[1]<1.46:
                k=max(.62,1-(1.46-p[1])*4.7)
                p[0]*=k
                p[2]*=k
            emit(buf,p,(uv[j,0]+n)*.5,uv[j,1],68)
    faces.paste(texture,(1024*n,0),mask.filter(ImageFilter.MaxFilter(9)))
    hair='short02' if n==0 else 'bob02'
    for kind,path,file in [(0,'hair/'+hair+'/'+hair,'hair/'+hair+'/'+hair+'_diffuse.png'),(1,'eyebrows/eyebrow001/eyebrow001','eyebrows/eyebrow001/eyebrow001.png'),(2,'eyes/high-poly/high-poly','eyes/materials/brown_eye.png')]:
        obj,t,polys=fitted(path,verts)
        print(path,obj.shape,obj.min(axis=0),obj.max(axis=0))
        x,y=[(n*512,0),(0,512),(512,512)][kind]
        detail.paste(tex(file).resize((512,512),Image.Resampling.LANCZOS),(x,y))
        for tri in polys:
            for i,j in tri:
                p=position(obj[i])
                emit(buf,p,(x+2+t[j,0]*508)/1024,1-(y+2+(1-t[j,1])*508)/1024,69+kind)
    save('FaceF' if n else 'FaceM',buf)
hair_atlas.save(art/'Materials'/'Hair.webp',quality=86)
if '--hair' in sys.argv:sys.exit()
faces.save(art/'Materials'/'Skin.webp',quality=92)
detail.save(art/'Materials'/'Details.webp',quality=87)
