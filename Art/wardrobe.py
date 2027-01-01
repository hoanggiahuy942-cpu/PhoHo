"""Nướng vải của MakeHuman CC0 vào màu đỉnh và cắt khớp khi đã mặc đồ."""
from pathlib import Path
from collections import defaultdict
import io,sys,zipfile,struct
from PIL import Image
import numpy as np
archive=zipfile.ZipFile(sys.argv[1])
def load(name):
    key='clothes/'+name+'/'+name
    image=Image.open(io.BytesIO(archive.read(key+'_diffuse.png'))).convert('RGB')
    v=[];uv=[];f=[]
    for l in archive.read(key+'.obj').decode().splitlines():
        if l.startswith('v '):v.append(tuple(map(float,l.split()[1:4])))
        if l.startswith('vt '):uv.append(tuple(map(float,l.split()[1:3])))
        if l.startswith('f '):
            poly=[tuple(int(t)-1 for t in item.split('/')[:2]) for item in l.split()[1:]]
            for j in range(1,len(poly)-1):f.append([poly[0],poly[j],poly[j+1]])
    return np.array(v),np.array(uv),np.array(f),image
dst=Path(__file__).parent/'Faces'
def emit(buf,pt,rgbs,mode):
    for p,c in zip(pt,rgbs):
        buf.extend(struct.pack('<hhhBBBB',*np.rint(p*2048).astype(int),*np.clip(c,0,255).astype(int),mode))
def export(name,female=False,shoe=False):
    coords,uv,faces,texture=load(name)
    rgb=np.array(texture).astype(float)
    tex=rgb[np.clip(((1-uv[:,1])*texture.height).astype(int),0,texture.height-1),np.clip((uv[:,0]*texture.width).astype(int),0,texture.width-1)]
    shirt=bytearray();leg=bytearray()
    for tri in faces:
        indices=tri[:,0];p=coords[indices].copy()
        x,y,z=p.T
        colors=tex[tri[:,1]]
        if shoe or indices[0]>=(1311 if female else 2822):
            if x.mean()<0:continue
            if shoe:
                x[:]=(x-2.01)*.114
                y[:]=y*.10
                z[:]=(z-.27)*.094
                colors=colors*.78+23
            else:
                x[:]=(x-(.86 if female else 1.0)+np.minimum(y,0)*(.107 if female else .133))*.105
                z[:]=(z-.23)*.1
                y[:]*=.099
                colors=.91*colors
            emit(leg,p,colors,46)
        else:
            a=np.abs(x)
            # Thu tay áo sát theo cánh tay ở tư thế nghỉ.
            if female:
                x[:]=np.sign(x)*np.where(a>1.77,1.77+(a-1.77)*.64,a)*.119
                y[:]=.83+.111*y
                z[:]=(z-.24)*.127
                colors=colors.mean(axis=1,keepdims=True)*1.54+22
                colors=np.repeat(colors,3,axis=1)
            else:
                x[:]=np.sign(x)*np.where(a>1.85,1.85+(a-1.85)*.72,a)*.111
                z[:]=(z-.23)*.112
                y[:]=.738+.1045*y
                colors=colors.mean(axis=1,keepdims=True)*np.array([.17,.55,.53])+6
                # Motif végétal sur le tissu du protagoniste.
                hue=np.sin(x*26+np.sin(y*25)*2+z*14)+np.sin(z*53+x*9+y*33)
                colors+=np.maximum(hue[:,None]-.7,0)*[69,44,17]
            normal=np.cross(p[1]-p[0],p[2]-p[0]);normal/=max(1.e-9,np.linalg.norm(normal))
            colors*=.84+.16*normal.dot([.48,.72,.51])
            emit(shirt,p,colors,40 if female else 46)
    if shirt:(dst/('TopF.bin' if female else 'TopM.bin')).write_bytes(shirt)
    (dst/('Trainer.bin' if shoe else 'DenimF.bin' if female else 'DenimM.bin')).write_bytes(leg)
export('male_casualsuit06')
export('female_casualsuit01',True)
export('shoes02',shoe=True)
