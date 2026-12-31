"""Blender 4.3 • nướng riêng đầu người lớn CC0. Hệ Y lên, Z về trước."""
import bpy,sys,zipfile,tempfile
from mathutils import Vector
from pathlib import Path
from struct import pack
from array import array
source=Path(sys.argv[sys.argv.index('--')+1]).resolve()
out=Path(__file__).parent/'Faces'
out.mkdir(exist_ok=True)
def srgb(x):
    return max(0,min(255,round(255*(1.055*max(0,x)**(1/2.4)-.055))))
def head(sex,cut,eye,ratio,label):
    points=[];coords=[];faces=[];indices={};polys=[]
    for row in (source/'base.obj').read_text().splitlines():
        if row.startswith('v '):points.append(Vector(tuple(map(float,row.split()[1:]))))
        if row.startswith('vt '):coords.append(tuple(map(float,row.split()[1:3])))
        if row=='g helper-tights':break
        if row.startswith('f '):polys.append([tuple(int(k)-1 for k in v.split('/')[:2]) for v in row.split()[1:]])
    for line in (source/(sex+'.target')).read_text().splitlines():
        if not line or line.startswith('#'):continue
        i,*d=line.split()
        if int(i)<len(points):points[int(i)]+=Vector(tuple(map(float,d)))
    for poly in polys:
        if any(points[i].y<cut or abs(points[i].x)>1 for i,u in poly):continue
        faces.append([indices.setdefault(i,len(indices)) for i,u in poly])
    mesh=bpy.data.meshes.new('Face')
    mesh.from_pydata([points[i] for i in indices],[],faces)
    uv=mesh.uv_layers.new()
    j=0
    for poly in polys:
        if any(points[i].y<cut or abs(points[i].x)>1 for i,u in poly):continue
        for i,u in poly:
            uv.data[j].uv=coords[u];j+=1
    mesh.update()
    ob=bpy.data.objects.new('Head',mesh)
    bpy.context.collection.objects.link(ob)
    d=ob.modifiers.new('LOD','DECIMATE')
    d.ratio=ratio
    d.use_collapse_triangulate=True
    ev=ob.evaluated_get(bpy.context.evaluated_depsgraph_get())
    m=ev.to_mesh()
    tex='skins/young_asian_'+sex+'/young_lightskinned_'+sex+'_diffuse3.png'
    with tempfile.TemporaryDirectory() as tmp:
        with zipfile.ZipFile(source/'sys.zip') as z:
            img=bpy.data.images.load(z.extract(tex,tmp))
        w,h=img.size;pixels=array('f',[0])*(4*w*h)
        img.pixels.foreach_get(pixels)
    buf=bytearray()
    for tri in m.loop_triangles:
        for l in tri.loops:
            pt=m.vertices[m.loops[l].vertex_index]
            x,y,z=pt.co
            nx,ny,nz=pt.normal
            u,v=m.uv_layers.active.data[l].uv
            idx=4*(min(w-1,max(0,int(u*w)))+w*min(h-1,max(0,int(v*h))))
            albedo=pixels[idx:idx+3]
            # Ánh sáng tản trên da và tối nhẹ dưới cằm.
            key=.59+.48*max(0,.39*nx+.76*ny+.49*nz)
            key*=min(1,max(.6,(y-eye+1.88)*.81))
            rgb=[srgb(albedo[k]*key*c) for k,c in enumerate((1.11,.99,.91))]
            if y>eye+.02 and y<eye+.185 and z>1.08 and .105<abs(x)<.53:
                rgb=[round(v*.68) for v in rgb]
            if y>eye+.73 or (z<.12 and y>eye-.42):rgb=[29,24,24]
            buf.extend(pack('<hhhBBBB',round(x*.121*2048),round((1.659+(y-eye)*.12)*2048),
                            round(((z-(.37 if sex=='male' else .34))*.125)*2048),*rgb,47))
    print(label,len(buf)//30)
    (out/(label+'.bin')).write_bytes(buf)
    ev.to_mesh_clear()
    bpy.data.images.remove(img)
for item in [('male',5.725,7.02,.33,'Nam'),('male',5.725,7.02,.078,'Man'),('female',4.57,5.79,.084,'Woman')]:
    head(*item)
