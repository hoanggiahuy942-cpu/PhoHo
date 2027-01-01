"""Dấu chân nhà từ OSM, cùng hệ tọa độ mét với hanoi_network.py. Phân ô theo tâm."""
from collections import defaultdict
from pathlib import Path
from shapely.ops import polygonize,unary_union
import osmium as o, shapely as sh, sys, struct, math
source=sys.argv[1]
boundary=set()
for r in o.FileProcessor(source,o.osm.RELATION):
    if r.id==1903516:boundary.update(m.ref for m in r.members if m.type=='w' and m.role!='inner')
def ways(*keys):
    return o.FileProcessor(source,o.osm.NODE|o.osm.WAY).with_locations().with_filter(o.filter.EntityFilter(o.osm.WAY)).with_filter(o.filter.KeyFilter(*keys))
def points(w):
    return [(round((n.lon-105.85)*103950,1),round((n.lat-21.03)*110724,1)) for n in w.nodes]
lines=[]
for w in o.FileProcessor(source,o.osm.NODE|o.osm.WAY).with_locations().with_filter(o.filter.EntityFilter(o.osm.WAY)).with_filter(o.filter.IdFilter(list(boundary))):
    lines.append(sh.LineString(points(w)))
city=max(polygonize(unary_union(lines)),key=lambda g:g.area)
assert 3200<city.area/1e6<3500
sh.prepare(city)
tiles=defaultdict(list)
measured=0
for w in ways("building"):
    if len(w.nodes)<4 or not w.is_closed() or not w.nodes[0].location.valid():continue
    a=w.nodes[0]
    if not (105.28<a.lon<106.04 and 20.55<a.lat<21.40):continue
    t=w.tags
    if t.get("building") in ("construction","no","roof","ruins"):continue
    try:p=sh.Polygon(points(w))
    except o.InvalidLocationError:continue
    if not city.covers(p) or p.area<10 or not p.is_valid:continue
    p=p.simplify(.45)
    coords=list(p.exterior.coords)[:-1]
    x0,z0,x1,z1=p.bounds
    if len(coords)>120 or x1-x0>260 or z1-z0>260:continue
    i,j=math.floor((x0+x1)/256),math.floor((z0+z1)/256)
    h=0
    try:
        h=float(t['height'].split(' ')[0]) if 'height' in t else 3.2*float(t['building:levels'])
        if h>0:measured+=1
    except (KeyError,ValueError):pass
    if not h>0:h=4 if t.get('building') in ('shed','garage','industrial') else 6+3*(w.id%4)
    # Tam giác mái chỉ lưu chỉ số. Màu mặt ngoài thay đổi theo ID thay vì đổi ngẫu nhiên mỗi lần vào khu phố.
    lut={pt:k for k,pt in enumerate(coords)}
    roof=[]
    for tri in sh.get_parts(sh.constrained_delaunay_triangles(p)):
        roof.extend(lut[pt] for pt in list(tri.exterior.coords)[:3])
    if len(roof)!=3*(len(coords)-2):continue
    tiles[i,j].append(struct.pack('>BBB',len(coords),min(255,max(2,round(h))),w.id%8)+
                      b''.join(struct.pack('>hh',round((x-i*128)*10),round((z-j*128)*10)) for x,z in coords)+bytes(roof))
with open(Path(__file__).parent/'blocks.dat','wb') as file:
    file.write(struct.pack('>i',len(tiles)))
    for (i,j),items in sorted(tiles.items()):
        data=b''.join(items)
        file.write(struct.pack('>hhi',i,j,len(data)))
        file.write(data)
print(len(tiles),'ô',sum(map(len,tiles.values())),'nhà',measured,'có cao độ/số tầng')
