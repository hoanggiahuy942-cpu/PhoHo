"""Xuất mạng đường OSM của Hà Nội. Dùng osmium 4.4, shapely 2.1+, numpy."""
from pathlib import Path
from math import ceil,hypot,floor
import sys,osmium as o,shapely as sh,struct,json
from collections import defaultdict
from shapely.ops import polygonize,unary_union
src=sys.argv[1]
origin=(105.85,21.03)
def xy(n):
    return (round((n.lon-origin[0])*103950,2),round((n.lat-origin[1])*110724,2))
boundary=set()
water=[]
for r in o.FileProcessor(src,o.osm.RELATION):
    if r.id==1903516:boundary.update(m.ref for m in r.members if m.type=='w' and m.role!='inner')
    if r.tags.get('natural')=='water' and r.tags.get('type')=='multipolygon':
        water.append([m.ref for m in r.members if m.type=='w' and m.role=='outer'])
wanted={v for g in water for v in g}
print('Ranh giới',len(boundary),flush=True)
paths=[]
rivers={};lakes=[];limits=[]
widths={'motorway':10,'trunk':11,'primary':10,'secondary':9,'tertiary':8,'unclassified':5,'residential':5,'service':3.8,'living_street':4,'pedestrian':4,'track':3,'road':4,'path':2.3,'cycleway':2.5,'footway':2.1}
def width(kind,t):
    w=widths.get(kind,5.)
    try:w=float(t['width'].split(' ')[0])
    except (KeyError,ValueError):pass
    if t.get('name','').startswith(('Ngõ ','Ngách ')):w=min(3.6,w)
    return max(2.,min(24.,w))
for w in o.FileProcessor(src,o.osm.NODE|o.osm.WAY).with_locations().with_filter(o.filter.EntityFilter(o.osm.WAY)).with_filter(o.filter.KeyFilter("highway","natural","boundary","waterway","water")):
    if len(w.nodes)<2 or not w.nodes[0].location.valid():continue
    a=w.nodes[0]
    if not (105.10<a.lon<106.25 and 20.45<a.lat<21.55):continue
    try:points=[xy(n) for n in w.nodes]
    except o.InvalidLocationError:continue
    if w.id in boundary:limits.append(sh.LineString(points))
    if w.id in wanted:rivers[w.id]=points
    if points[0]==points[-1] and len(points)>3 and w.tags.get('natural')=='water':lakes.append(points)
    t=w.tags
    k=t.get('highway','')
    if (k not in widths and not k.endswith('_link')) or t.get('access') in ('private','no') or t.get('indoor')=='yes' or t.get('area')=='yes' or t.get('footway') in ('sidewalk','crossing'):continue
    if k in ('footway','cycleway','path') and not t.get('name'):continue
    paths.append((points,t.get('name',''),width(k,t),k))
print('Đường thô',len(paths),len(limits),'hồ',len(lakes),flush=True)
def polygons(lines):
    return list(polygonize(unary_union(lines)))
polys=polygons(limits)
assert polys,'Missing Hanoi boundary'
city=max(polys,key=lambda p:p.area)
print('km²',city.area/1e6,city.bounds,flush=True)
assert 3200<city.area/1e6<3500
sh.prepare(city)
dest=Path(__file__).parent
tiles=defaultdict(list)
names={'Đường không tên':0}
length=0
step=128
def parts(line):
    if line.is_empty:return
    if line.geom_type=='LineString':yield line
    elif hasattr(line,'geoms'):
        for p in line.geoms:yield from parts(p)
for points,name,width0,kind in paths:
    geom=sh.LineString(points)
    if not city.intersects(geom):continue
    if not city.covers(geom):geom=geom.intersection(city)
    for g in parts(geom):
        # Giữ các nút gốc của OSM, chia đoạn dài để tra cứu theo ô.
        label=names.setdefault(name,len(names)) if name else 0
        coords=list(g.coords)
        for (ax,az),(bx,bz) in zip(coords,coords[1:]):
            dist=hypot(bx-ax,bz-az)
            if dist<.14:continue
            length+=dist
            n=ceil(dist/39.)
            for i in range(n):
                x,z=ax+(bx-ax)*i/n,az+(bz-az)*i/n
                u,v=ax+(bx-ax)*(i+1)/n,az+(bz-az)*(i+1)/n
                k,j=floor((x+u)/256),floor((z+v)/256)
                tiles[(k,j)].append(struct.pack('>hhhhBH',round((x-128*k)*100),round((z-128*j)*100),round((u-128*k)*100),round((v-128*j)*100),round(width0*10),label))
print('km',round(length/1000,2),'tên',len(names)-1,'ô',len(tiles),'đoạn',sum(map(len,tiles.values())),flush=True)
# Mặt nước với bờ giản lược. Tách theo ô trước khi đưa vào bộ nhớ máy.
waterTiles=defaultdict(list)
def lake(g):
    if g.area<10000 or not g.is_valid or not city.intersects(g):return
    g=g.simplify(3)
    x0,z0,x1,z1=g.bounds
    for k in range(floor(x0/128),floor(x1/128)+1):
        for j in range(floor(z0/128),floor(z1/128)+1):
            sec=sh.clip_by_rect(g,128*k,128*j,128*(k+1),128*(j+1))
            if sec.is_empty or sec.area<4 or not sec.is_valid:continue
            for tri in sh.get_parts(sh.constrained_delaunay_triangles(sec)):
                waterTiles[k,j].append(struct.pack('>hhhhhh',*(v for x,z in list(tri.exterior.coords)[:3] for v in (round((x-k*128)*10),round((z-j*128)*10)))))
for pts in lakes:lake(sh.Polygon(pts))
for ids in water:
    if ids and all(i in rivers for i in ids):
        for poly in polygons([sh.LineString(rivers[i]) for i in ids]):lake(poly)
print('ô nước',len(waterTiles),sum(map(len,waterTiles.values())),flush=True)
with open(dest/'hanoi.dat','wb') as f:
    def put(fmt,*vals):f.write(struct.pack('>'+fmt,*vals))
    put('ii',11,len(names))
    for n in names:
        data=n.encode('utf-8');put('H',len(data));f.write(data)
    keys=sorted(set(tiles)|set(waterTiles))
    put('ii',len(keys),sum(len(v)*11 for v in tiles.values())+sum(len(v)*12 for v in waterTiles.values()))
    for i,j in keys:
        put('hhHH',i,j,len(tiles[i,j]),len(waterTiles[i,j]))
        f.write(b''.join(tiles[i,j]+waterTiles[i,j]))
