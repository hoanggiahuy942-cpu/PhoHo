"""python Art/oldquarter.py hanoi.osm .  Requires Shapely 2.1+. See Docs/Hanoi.md."""
import sys,math,collections,json,random
from pathlib import Path
from xml.etree import ElementTree
from shapely import LineString,Point,Polygon,box,STRtree,get_parts,unary_union,constrained_delaunay_triangles
from shapely.geometry.polygon import orient

osm=ElementTree.parse(sys.argv[1])
lon0,lat0=105.8505,21.0365
def xy(n):
    return (round(1024+(float(n.get('lon'))-lon0)*103950,2),round((float(n.get('lat'))-lat0)*110724,2))
nodes={n.get('id'):xy(n) for n in osm.iter('node')}
frame=box(1024-465,-495,1024+465,495)
roads=[];buildings=[]
widths=dict(primary=15,primary_link=8,secondary=10,tertiary=8,residential=6,service=4,living_street=4,footway=2,path=1.9,pedestrian=5)
for way in osm.iter('way'):
    t={n.get('k'):n.get('v')for n in way.findall('tag')}
    line=[nodes[n.get('ref')] for n in way.findall('nd')]
    if 'building' in t and len(line)>=4 and line[-1]==line[0]:
        buildings.append((int(way.get('id')),t,Polygon(line)))
    highway=t.get('highway')
    if highway not in widths or t.get('access')=='private' or 'indoor' in t or t.get('footway')=='sidewalk':continue
    name=t.get('name','')
    w=widths[highway]
    if name.startswith(('Ngõ','Ngách')) and name!='Ngõ Gạch': w=min(w,3.1)
    try:w=min(19,max(1.8,float(t.get('width'))))
    except (ValueError,TypeError):pass
    for a,b in zip(line,line[1:]):
        seg=LineString([a,b]).intersection(frame)
        if seg.length<.015:continue
        a,b=tuple(seg.coords[0]),tuple(seg.coords[-1])
        roads.append((a,b,name,w))
adj=collections.defaultdict(set)
for a,b,_,_ in roads:adj[a].add(b);adj[b].add(a)
# Keep only the component which can be reached from the starting street.
queue=[next(a for a,b,n,w in roads if n=='Phố Hàng Đào')]
seen=set(queue)
for a in queue:
    for b in adj[a]-seen:queue.append(b);seen.add(b)
roads=[r for r in roads if r[0] in seen]
def rnd(v):return [round(float(x),2) for x in v]
names=sorted(set(n for a,b,n,w in roads))
print('segments',len(roads),len(names)-1,'streets',sum(n.startswith(('Ngõ','Ngách')) for n in names),'alleys')
print('km',round(sum(math.dist(a,b) for a,b,n,w in roads)/1000,2))
for street in ['Phố Hàng Đào','Phố Hàng Bạc','Phố Tạ Hiện','Phố Mã Mây','Ngõ Phất Lộc','Phố Hàng Buồm','Phố Hàng Ngang']:
    print(street,[(rnd(a),rnd(b),w) for a,b,n,w in roads if n==street][:14])
lines=[LineString([a,b]) for a,b,n,w in roads]
tree=STRtree(lines)
# Walkable corridors, also used as clearance for the road mesh and the building cut-outs.
ribbon=[l.buffer(w*.5+(.98 if w>=5 else .24),quad_segs=4) for l,(_,_,n,w) in zip(lines,roads)]
corridors=unary_union(ribbon)
hulls=[];fronts=[];plots=0
def record(poly,levels,style,source):
    if poly.area<5:return
    poly=orient(poly.simplify(.29),1)
    if poly.is_empty or not poly.is_valid:return
    pts=[rnd(p) for p in list(poly.exterior.coords)[:-1]]
    tris=[[rnd(p) for p in tri.exterior.coords[:3]] for tri in get_parts(constrained_delaunay_triangles(poly))]
    hulls.append([levels,style,pts,tris,source])
    for u,v in zip(pts,pts[1:]+pts[:1]):
        d=math.dist(u,v)
        if d<2.45:continue
        # The outward normal of a counterclockwise polygon is to its right.
        nx,nz=(v[1]-u[1])/d,(u[0]-v[0])/d
        m=max(1,round(d/4.6))
        for k in range(m):
            x,z=(u[i]+(k+.5)/m*(v[i]-u[i]) for i in (0,1))
            p=Point(x,z)
            j=tree.nearest(p); road=lines[j]
            r=road.interpolate(road.project(p))
            dist=p.distance(r)
            w=roads[j][3]
            if dist>w/2+5.8 or nx*(r.x-x)+nz*(r.y-z)<dist*.68:continue
            fronts.append([round(x,2),round(z,2),round(math.atan2(nx,nz),5),round(d/m,2),levels,(style+k)%12,round(min(1,(dist-.35)/1.8),2)])
for oid,t,p in buildings:
    if not p.is_valid or not frame.intersects(p) or p.area<6 or p.area>13000:continue
    if p.distance(lines[tree.nearest(p)])>39:continue
    rng=random.Random(oid)
    try:lv=int(t.get('building:levels'))
    except (ValueError,TypeError):lv=rng.choice([2,3,3,3,4,4,5,6])
    old=len(hulls)
    for g in get_parts(p.difference(corridors)):
        if g.geom_type=='Polygon':record(g,min(8,max(2,lv)),rng.randrange(12),oid)
    plots+=len(hulls)>old
print('building ids:',plots,'masses:',len(hulls),'facades:',len(fronts))
# Compact derived database. No OSM user metadata or personal details.
data=dict(origin=[lon0,lat0],names=names,roads=[[names.index(n),w,*rnd(a),*rnd(b)]for a,b,n,w in roads],fronts=fronts,blocks=hulls)
Path('Art/hoankiem.json').write_text(json.dumps(data,separators=(',',':'),ensure_ascii=False))
