"""Blender 4.3, chạy nền. Đóng gói quầy tĩnh từ GLB thành màu đỉnh dùng trên Android."""
import sys
from array import array
from pathlib import Path
from struct import pack
import bpy
from mathutils import Vector

def channel(x):
    return max(0,min(255,round(255*(1.055*x**(1/2.4)-.055 if x>.0031308 else 12.92*x))))

def sample_material(material):
    if not material:
        return (.7,.7,.7),None
    base=material.diffuse_color[:3]
    if material.use_nodes:
        for node in material.node_tree.nodes:
            if node.type!='BSDF_PRINCIPLED':continue
            pin=node.inputs['Base Color']
            base=pin.default_value[:3]
            if pin.is_linked:
                source=pin.links[0].from_node
                if source.type=='TEX_IMAGE' and source.image:
                    image=source.image
                    w,h=image.size
                    if not w or not h or max(w,h)>2048:raise ValueError('Cần ảnh màu nhúng 1K hoặc 2K')
                    pixels=array('f',[0])*(4*w*h)
                    image.pixels.foreach_get(pixels)
                    return base,(pixels,w,h)
    return base,None

def convert(src,dst):
    if src.suffix.lower()!='.glb' or dst.name not in ('Stand0.bin','Stand1.bin','Stand2.bin'):
        raise ValueError('Đầu vào .glb và đầu ra Stand0.bin, Stand1.bin hoặc Stand2.bin')
    if src.stat().st_size>20*1024*1024:raise ValueError('GLB vượt 20 MiB')
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.ops.import_scene.gltf(filepath=str(src.resolve()))
    objects=[ob for ob in bpy.context.scene.objects if ob.type=='MESH' and ob.data.polygons]
    if not objects or any(ob.find_armature() for ob in objects):
        raise ValueError('Chỉ dùng quầy tĩnh, không có nhân vật hoặc rig')
    points=[ob.matrix_world @ Vector(p) for ob in objects for p in ob.bound_box]
    lo,hi=[Vector([fn(p[k] for p in points) for k in range(3)]) for fn in (min,max)]
    extent=hi-lo
    if min(extent)<1e-5:raise ValueError('Kích thước lưới không hợp lệ')
    scale=min(2.24/extent.x,1.09/extent.y,2.34/extent.z)
    origin=(lo+hi)/2
    origin.z=lo.z
    raw=bytearray()
    total=sum(len(ob.data.loop_triangles) for ob in objects)
    if not 1<=total<=4000:raise ValueError('Cần quầy có 1 đến 4000 tam giác')
    for ob in objects:
        mesh=ob.data
        uv=mesh.uv_layers.active
        colors=[sample_material(slot.material) for slot in ob.material_slots]
        for tri in mesh.loop_triangles:
            base,tex=colors[tri.material_index] if colors else ((.72,.51,.3),None)
            if tex and uv:
                pixels,w,h=tex
                u,v=[sum(uv.data[j].uv[i] for j in tri.loops)/3 for i in (0,1)]
                index=4*(int((v%1)*h)*w+int((u%1)*w))
                base=pixels[index:index+3]
            verts=[(ob.matrix_world @ mesh.vertices[j].co-origin)*scale for j in tri.vertices]
            normal=(verts[1]-verts[0]).cross(verts[2]-verts[0]).normalized()
            light=.69+.38*max(0,normal.dot(Vector((.27,-.38,.88))))
            rgb=[channel(light*c) for c in base]
            for x,y,z in verts:raw.extend(pack('<hhhBBBB',round(512*x),round(512*z),round(512*(.69-y)),*rgb,0))
    if not raw:raise ValueError('Lưới trống')
    dst.parent.mkdir(parents=True,exist_ok=True)
    dst.write_bytes(raw)
    print(dst,len(raw)//30,'triangles')

convert(*map(Path,sys.argv[sys.argv.index('--')+1:]))
