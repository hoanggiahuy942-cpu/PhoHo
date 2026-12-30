"""Rasterize sun shadows onto the ground plane once, at build time."""
from math import sin, cos, radians, ceil, floor

def bake_shadows(city, out):
    n=1024
    pixels=bytearray(n*n)
    models={m['name']:m for m in city['meshes']}
    for it in city['items']:
        if it['kind']!='static' or it['name'] in ('Streets','Lake'): continue
        mesh=models[it['name']]
        a=radians(it['angle'])
        co,si=cos(a),sin(a)
        projected=[((it['x']+x*co+z*si-y*.91)*3.5+512,
                    (it['z']+z*co-x*si-y*1.21)*3.5+512)
                   for x,y,z in zip(*[iter(mesh['v'])]*3)]
        for i,j,k in zip(*[iter(mesh['t'])]*3):
            (x,y),(u,v),(r,s)=sorted((projected[i],projected[j],projected[k]),key=lambda p:p[1])
            if s-y<.1: continue
            for row in range(max(0,ceil(y)),min(n,ceil(s))):
                x0=x+(r-x)*(row-y)/(s-y)
                if row<v: x1=x+(u-x)*(row-y)/(v-y)
                else: x1=u+(r-u)*(row-v)/(s-v)
                left=max(0,floor(min(x0,x1)))
                right=min(n,ceil(max(x0,x1)))
                if right>left:pixels[row*n+left:row*n+right]=b'\xff'*(right-left)
    # Two separable passes. Bilinear sampling softens the edge on the GPU.
    for step in (1,n):
        src=pixels[:]
        for i in range(step,len(pixels)-step):
            pixels[i]=(src[i-step]+2*src[i]+src[i+step])>>2
    # The second half of the atlas holds shadows cast by Old Quarter street walls.
    import json
    data=json.loads((out.parents[2]/'Art/hoankiem.json').read_text())
    district=bytearray(n*n)
    for levels,style,points,triangles,source in data['blocks']:
        h=min(10,levels*2.4)
        for a,b in zip(points,points[1:]+points[:1]):
            u,v=a[0]-512,a[1]+512
            x,y=b[0]-512,b[1]+512
            edge=[(x,y),(u,v),(u-h*.61,v-h*.75),(x-h*.61,y-h*.75)]
            for row in range(max(0,ceil(min(y,v)-h*.75)),min(n,ceil(max(y,v)))):
                cuts=[s+(row-t)*(w-s)/(r-t) for (s,t),(w,r) in zip(edge,edge[1:]+edge[:1]) if min(t,r)<=row<max(t,r)]
                if not cuts:continue
                l=max(0,floor(min(cuts)));r=min(n,ceil(max(cuts)))
                if l<r:district[row*n+l:row*n+r]=bytes([201])*(r-l)
    (out/'shade.bin').write_bytes(pixels+district)
