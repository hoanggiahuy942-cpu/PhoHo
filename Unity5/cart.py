"""Blender 4.3 • Xe bánh mì của cô Hạnh, 1 m mỗi đơn vị, nhìn về -X."""
import json, math
from pathlib import Path
import bpy
from mathutils import Vector

root = Path(__file__).resolve().parents[1]
bpy.ops.wm.read_factory_settings(use_empty=True)
scene = bpy.context.scene
palette = {}

def color(obj, rgb):
    if rgb not in palette:
        mat=bpy.data.materials.new(rgb)
        mat.diffuse_color=tuple((int(rgb[i:i+2],16)/255.)**2.2 for i in (0,2,4))+(1.,)
        palette[rgb]=mat
    obj.data.materials.append(palette[rgb])
    return obj

def bar(x,y,z,w,d,h,rgb):
    bpy.ops.mesh.primitive_cube_add(size=1,location=(x,y,z))
    obj=color(bpy.context.object,rgb)
    obj.scale=(w,d,h)
    return obj

def tube(a,b,r,rgb):
    d=Vector(b)-Vector(a)
    bpy.ops.mesh.primitive_cylinder_add(vertices=10,radius=r,depth=d.length,location=Vector(a)+d*.5)
    obj=color(bpy.context.object,rgb)
    obj.rotation_euler=d.to_track_quat('Z','Y').to_euler()

steel, green, red, white, gold='b0bab8','136257','be3523','fff0cf','ffbd40'
for x in (-.265,.265):
    for y in (-.59,.59):
        tube((x-.048,y,.155),(x+.048,y,.155),.148,'212b35')
        tube((x-.052,y,.155),(x+.052,y,.155),.091,steel)
        bar(x,y,1.153,.035,.035,1.806,steel)
bar(0,0,.58,.60,1.37,.66,green)
bar(0,0,.94,.75,1.48,.07,steel)
bar(0,0,1.31,.6,1.32,.035,steel)
bar(0,0,1.74,.64,1.42,.26,red)
for z in (.34,.83,1.625,1.855):
    bar(-.328,0,z,.018,1.37,.019,gold)
for i in range(10):
    c=red if i%2==0 else white
    y=(i-4.5)*.16
    bar(-.10,y,2.108,1.22,.16,.055,c).rotation_euler.y=-.113
    bar(-.696,y,1.953,.035,.16,.12,c)
for shelf in (1.055,1.413):
    for j in range(6):
        bpy.ops.mesh.primitive_ico_sphere_add(subdivisions=2,radius=1,location=(-.024,(j-2.5)*.196,shelf))
        loaf=color(bpy.context.object,'e69637' if j%2 else 'f2b955')
        loaf.scale=(.259,.088,.071)
        loaf.rotation_euler.y=.19
for i,c in enumerate((red,green,gold)):
    y=(i-1)*.119
    tube((-.36,y,.972),(-.36,y,1.14),.044,c)
    tube((-.36,y,1.14),(-.36,y,1.17),.019,white)
font=bpy.data.fonts.load(str(root/'Assets/Resources/PhoFont.ttf'))
for text,z,width in [('BÁNH MÌ',1.744,1.12),('CÔ HẠNH',.595,.97)]:
    bpy.ops.object.text_add(location=(-.343,0,z),rotation=(math.pi/2,0,-math.pi/2))
    sign=bpy.context.object
    sign.data.body=text
    sign.data.align_x=sign.data.align_y='CENTER'
    sign.data.font=font
    sign.data.resolution_u=3
    bpy.ops.object.convert(target='MESH')
    sign=color(bpy.context.object,white)
    scale=min(width/sign.dimensions.x,.18/sign.dimensions.y)
    sign.scale=(scale,scale,scale)
# Một lưới, màu trên từng mặt, giữ các khối rời trong tệp nguồn.
scene.name='Quầy bánh mì'
(root/'build').mkdir(exist_ok=True)
bpy.ops.file.pack_all()
bpy.context.preferences.filepaths.save_version=0
bpy.ops.wm.save_as_mainfile(filepath=str(root/'build/Hanh.blend'),compress=True)
bpy.context.view_layer.update()
geo=dict(name='HanhCart',v=[],t=[],c=[])
for obj in scene.objects:
    mesh=obj.data
    mesh.calc_loop_triangles()
    start=len(geo['v'])//3
    for v in mesh.vertices:
        x,y,z=obj.matrix_world @ v.co
        geo['v'].extend(round(a,4) for a in (x,z,y))
    for face in mesh.loop_triangles:
        geo['t'].extend(start+i for i in face.vertices)
        geo['c'].append(int(mesh.materials[face.material_index].name[:6],16))
assert len(geo['t'])<=12000
(root/'Unity5/Cart.json').write_text(json.dumps(geo,separators=(',',':')),encoding='utf8')
print('HanhCart',len(geo['t'])//3,'triangles')
