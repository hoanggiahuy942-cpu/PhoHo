# Run from project root. Coordinates become (east, up, north).
import bpy,json
from pathlib import Path
meshes={}; objects=[]
for obj in bpy.context.scene.objects:
    if obj.type!='MESH' or 'kind' not in obj: continue
    mesh=obj.data
    if mesh.name not in meshes:
        mesh.calc_loop_triangles()
        meshes[mesh.name]=dict(name=mesh.name,
          v=[round(a,4) for vert in mesh.vertices for a in (vert.co.x,vert.co.z,vert.co.y)],
          t=[n for face in mesh.loop_triangles for n in face.vertices],
          c=[int(mesh.materials[face.material_index].name[:6],16) for face in mesh.loop_triangles])
    objects.append(dict(name=mesh.name,x=round(obj.location.x,4),y=round(obj.location.z,4),z=round(obj.location.y,4),angle=round(-obj.rotation_euler.z*57.29578,3),kind=obj['kind'],label=obj['label']))
walls=[dict(x=i,z=j,w=42,d=42) for i in (-90,-30,30,90) for j in (-90,-30,30,90) if abs(i)+abs(j)>60]
walls.append(dict(x=0,z=0,w=94,d=94))
data=dict(meshes=list(meshes.values()),items=objects,walls=walls)
Path('Assets/Resources/city.json').write_text(json.dumps(data,ensure_ascii=False,separators=(',',':')))
print(len(objects),'objects',len(meshes),'meshes')
