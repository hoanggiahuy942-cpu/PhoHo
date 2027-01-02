"""Mô hình riêng của quảng trường. Chỉ sinh khi đóng gói, trục +Z hướng bắc."""
import sys, struct, random
from pathlib import Path
from math import sin, cos, tau, pi
sys.path.insert(0,str(Path(__file__).resolve().parents[1]/'Lite'))
from scenery import quad, rotate, sign, panel, spray
from coast import box, tube, rgb, oval
from market import mark

def ring(rows, segments=64):
    # Mỗi hàng nối với hàng trước bằng một vành, có thể loe ra hoặc lõm vào.
    for (r,y,*_), (s,h,c,t) in zip(rows,rows[1:]):
        for j in range(segments):
            a,b=j*tau/segments,(j+1)*tau/segments
            yield from quad((r*sin(a),y,r*cos(a)),(s*sin(a),h,s*cos(a)),
                (s*sin(b),h,s*cos(b)),(r*sin(b),y,r*cos(b)),(*rgb(c),t))

def pool():
    cream=0xc8bca7
    stone=0x665854
    yield from ring([(0,.034),(9.65,.034,0xab9080,62),(9.75,.034,cream,63),
        (9.8,0,stone,63)],110)
    yield from ring([(4.92,.03),(4.9,.16,stone,63),(4.73,.19,cream,63),
        (4.7,.42,stone,63),(4.8,.45,0x937966,63),(4.8,.59,cream,63),
        (4.73,.62,0xe4d7c7,63),(4.08,.62,cream,63),(4.04,.45,stone,63),
        (0,.45,0x57938d,59)])
    for k in range(3):
        r=1.68-.41*k
        h=.45+k*.85
        yield from ring([(.49,h),(.46,h+.21,stone,63),(r*.72,h+.49,stone,63),
            (r,h+.79,0x80736f,63),(r,h+.84,cream,63),(0,h+.84,0x357986,59)],38)
        for j in range(22):
            a=j*tau/22
            yield from mark(tube((r*sin(a),h+.8,r*cos(a)),
                ((r+.15)*sin(a),h,(r+.15)*cos(a)),.012,.022,0x8fbeb9,3),65)
    yield from oval(0,3.07,0,.13,.17,.13,0x94836c)

def balcony():
    # Góc nhà lượn liên tục. Lan can nhô ra khỏi bề mặt kính một mét.
    cream=0xe5dacc
    for level in range(5):
        y=level*3.45
        for j in range(26):
            a=(j-12.5)*pi/26
            def part(r,h,d,H,c,t=0):
                geo=box(0,y+h,-r,(r+d*.5)*.1216,H,d,c)
                yield from rotate(mark(geo,t),a)
            yield from part(9.7,1.64,.31,3.42,0x293337,64)
            yield from part(9.96,1.68,.24,3.41,0x222327 if level==0 else 0x354453,64)
            for m in (-.31,.31):
                yield from rotate(box(m,1.43+y,-10.13,.04,2.86,.06,0x88715f),a)
            if level==0:
                yield from part(10.14,1.96,.055,.085,0x514432)
                yield from part(10.14,.21,.05,.38,0x413734)
                if j%2==0:
                    yield from rotate(rotate(sign(0,2.56,0,2.19,.32,j%12),pi),a,10.31*-sin(a),0,-10.31*cos(a))
            yield from part(10.1,2.8,.09,.074,0xa18c70)
            yield from part(10.76,3.22,2.28,.42,cream,63)
            yield from part(11.82,3.03,.19,.11,0xc4b6a7,63)
            yield from part(11.72,3.47,.27,.64,cream,63)
            yield from part(11.66,4.13,.075,.055,0x65605b)
            yield from rotate(box(.58,y+1.49,-10.18,.114,3.,.25,0x27211f),a)
            yield from rotate(box(.63,y+3.9,-11.63,.039,.55,.055,0x4b4845),a)
            if j%3==1:
                yield from rotate(box(0,y+2.59,-10.34,.59,.04,.06,0xeab57b),a)
            if level>0:
                yield from part(11.67,1.01,.07,.062,0x564638)
                for m in [-.48,-.16,.16,.48]:
                    yield from rotate(box(m,y+.64,-11.68,.03,.79,.035,0x66594e),a)
            if level==0 and j%4==0:
                yield from rotate(box(0,1.54,-11.05,.55,3.08,.63,0x474345),a)
            if level in (0,2) and 2<j<23:
                yield from rotate(spray((0,y+3.96,-11.57),1.8,.69,.4,.36,172),a)
    yield from box(0,8.5,4,19.5,17,9,0xa5a197)
    yield from box(0,16.99,1,21.5,.32,11,cream)
    yield from box(0,18.,2,13,2.3,8,0x998d7e)
    for k in range(4):
        yield from rotate(sign(0,3.45+k*3.45,12.04,5.2,.61,[7,1,3,10][k]),pi+(-.24 if k%2 else .31))

def ground():
    yield from quad((-120,0,-40),(-120,0,104),(120,0,104),(120,0,-40),(78,76,72,58))
    for a,b in [(-34,-18),(18,26)]:
        yield from quad((-84,.025,a),(-84,.025,b),(84,.025,b),(84,.025,a),(188,171,150,66))
        yield from box(0,.021,-18 if a<0 else 18,152,.048,.19,0xcfc2ae)
    yield from box(0,-.104,-34,170,.32,.35,0x988d82)
    yield from quad((-160,-.17,-34),(-160,-.17,-180),(160,-.17,-180),(160,-.17,-34),(55,98,89,59))
    for side in [-1,1]:
        for i in range(12):
            yield from box(side*22,.014,-16+i*.75,3.8,.01,.37,0xcec4ae)
        for i in range(13):
            yield from box(side*(25+i*3.6),.009,-11.6,1.8,.009,.077,0xe3d69f)
    rng=random.Random(403)
    for j in range(850):
        x=rng.uniform(-52,52)
        z=rng.uniform(-33.7,-18.) if j%3 else rng.uniform(-9,9)
        if z>-18 and x*x+z*z>100:continue
        w=rng.uniform(.035,.093)
        yield from rotate(quad((-w,0,0),(0,.015,w*.52),(w,.008,0),(0,0,-w*.5),
            (*rgb(rng.choice([0xc68b35,0x9c6c33,0xe6c25b,0x73512a])),0)),j,.0+x,.039,z)
    # Đảo và bờ bên kia che chân cầu.
    for x in [19.,62.]:
        yield from mark(oval(x,.03,-69.,6.24 if x<20 else 22.,1.05,7.32,0x577137,22,6),51)
    for k in range(13):
        x=k*2.95+22
        y=.38+sin(k*pi/12)*1.16
        for s in [-1,1]:
            yield from box(x,y*.5,1.3*s-66,.39,y+1,.39,0x635752)
            yield from box(x,y+.49,1.3*s-66,3,.12,.12,0xb12118)
            yield from box(x,y+.91,1.3*s-66,3,.14,.14,0xd13d21)
            for j in [-1,0,1]:
                yield from box(x+j,y+.45,1.3*s-66,.12,1.09,.1,0xbc2513)
        yield from box(x,y,-66,3,.15,2.76,0x9b4229)

def bench():
    for i in range(5):
        yield from box(0,.452,-.22+i*.114,2.32,.055,.105,0x8c5735)
    for i in range(3):
        yield from box(0,.654+i*.13,-.25-i*.02,2.32,.107,.05,0xaa7246)
    for x in [-.92,.92]:
        for z in [-.17,.17]:
            yield from box(x,.21,z,.062,.42,.06,0x21272a)
        yield from box(x,.64,-.29,.059,.65,.065,0x303033)

def bus():
    yield from mark(box(0,1.46,0,2.48,2.61,8.9,0xbe3026),131)
    yield from box(0,2.78,0,2.47,.15,8.85,0xe5d2b4)
    yield from box(0,1.94,0,2.5,1.42,8.95,0x192735)
    for s in [-1,1]:
        yield from box(0,.76,s*4.47,2.45,.28,.053,0x36302a)
        yield from box(0,2.47,s*4.49,1.58,.25,.042,0x050706)
        yield from mark(box(0,2.47,s*4.52,1.33,.082,.018,0xcf8949),55)
        yield from box(s*1.25,.89,0,.02,.22,8.82,0xffb728)
        for j in range(8):
            yield from box(s*1.26,1.96,j*1.1-3.8,.026,1.39,.058,0x0f131a)
        for z in [-3.,2.8]:
            yield from tube((s*1.07,.47,z),(s*1.3,.47,z),.47,.47,0x181516,16)
            yield from tube((s*1.3,.47,z),(s*1.32,.47,z),.26,.26,0xaea9a2,12)
        for d in [-1,1]:
            yield from mark(box(s*.89,.76,4.51*d,.51,.16,.04,0xffefd4 if d>0 else 0xff2010),243 if d>0 else 240)

def bake(f):
    # Tách lốp khỏi thân để xoay theo từng bánh VehicleWheel3D.
    from motors import car, wheel
    import riverside
    def tyre(r):
        for a,b,c,col in wheel(0,0,r,1):
            yield (*((x,y-r,z) for x,y,z in (a,b,c)),col)
    vehicles=[('Chassis'+str(i),car(i,False)) for i in range(4)]
    vehicles.extend([('Rim',tyre(.337)),('RimLow',tyre(.307))])
    for name,geo in riverside.entries()+vehicles+[('Fountain',pool()),('Terrace',balcony()),('Square',ground()),('PortraitM',portrait()),('PortraitF',portrait(True)),('SleeveL',sleeve(True)),('SleeveR',sleeve(False)),('Sling',accessories()),('RideGuest',passenger()),('Bench',bench()),('Bus',bus()),('LegDark',trousers()),('RidePolo',rider()),('LegBent',seated())]+[('Facade'+str(i),upper(i)) for i in range(4)]:
        verts=bytearray()
        inks=bytearray()
        for a,b,c,col in geo:
            for i,(x,y,z) in enumerate((a,b,c)):
                verts.extend(struct.pack('<fff',x,y,-z))
                ink=col[i] if isinstance(col[0],tuple) else col
                inks.extend(ink if len(ink)==4 else (*ink,0))
        f.write(bytes([len(name)])+name.encode()+struct.pack('<I',len(inks)//4)+verts+inks)

def portrait(female=False):
    from cast import skull,profile
    if female:
        yield from skull('TopF')
    else:
        for a,b,c,t in skull('TopM'):
            def cotton(v):
                value=max(104,min(255,int(v[1]*1.21+100)))
                return value,value-3,value-7,40
            def fit(v):
                x,y,z=v
                l=max(0,min(1,(1.21-y)*4))
                return x*(1.+l*.107),y-l*.02,z*(1.+l*.22)
            yield fit(a),fit(b),fit(c),tuple(map(cotton,t))
        # Cổ áo gập, nẹp và khuy trước
        yield from profile([(1.393,.105,.09,0),(1.423,.095,.086,0),(1.441,.086,.081,0)],0xf9f7f0,40,22)
        for s in [-1,1]:
            yield (s*.104,1.415,.015),(s*.069,1.346,.118),(0,1.399,.105),(219,216,213,40)
        for j in range(3):
            yield from oval(0,1.367-j*.048,.12+.01*j,.005,.006,.005,0xc5b8a8,6,3)
    for a,b,c,t in skull('FaceF' if female else 'FaceM'):
        def fit_head(v):
            x,y,z=v
            weight=max(0,min(1,(1.51-y)/.1))
            return x*(1.-.22*weight),y-.026*weight,z*(1.-.21*weight)
        yield fit_head(a),fit_head(b),fit_head(c),t

def sleeve(left):
    from cast import skull,profile
    yield from profile([(-.239,.062,.069,.025),(-.224,.064,.071,.027),
        (-.16,.076,.084,.017),(-.076,.081,.092,.004),(.002,.081,.088,0),
        (.035,.064,.074,0),(.055,.034,.046,.0)],0xfffcf8,40,20,.028)
    yield from profile([(-.242,.063,.071,.025),(-.235,.064,.071,.024)],0x384248,46,18)
    for a,b,c,col in skull('Forearm'):
        def fit(v):
            x,y,z=v
            z+=max(0,-y-.48)*.21
            if y>-.33:
                z=min(.055,z)
                z+=.027
            # Khép dần ngón tay về lòng bàn tay khi thả lỏng.
            curl=max(0,min(1,(-y-.665)*7))
            return x-.061*curl*curl,y*.91+.026*curl*curl,z
        yield fit(a),fit(b),fit(c),col
    if left:
        yield from profile([(-.553,.029,.042,-.022),(-.525,.03,.042,-.022)],0x292e30,46,16)
        yield from oval(.028,-.538,-.023,.007,.018,.019,0xb99363,12,6)

def normals(path):
    # Chia sẻ pháp tuyến tại đỉnh trùng vị trí trên da, tóc, áo và giày.
    from collections import defaultdict
    from math import sqrt
    with (path/'scene.meshdata').open('rb') as f,(path/'smooth.dat').open('wb') as out:
        while size:=f.read(1):
            name=f.read(size[0])
            n,=struct.unpack('<I',f.read(4))
            if not name.startswith((b'Portrait',b'Sleeve',b'Leg',b'Resident',b'Tet',b'Arm',b'Ride')):
                f.seek(n*16,1)
                continue
            vs=list(struct.iter_unpack('<fff',f.read(n*12)))
            f.seek(n*4,1)
            sums=defaultdict(lambda:[0.,0.,0.])
            for i in range(0,n,3):
                a,b,c=vs[i:i+3]
                x,y,z=[q-p for p,q in zip(a,b)]
                u,v,w=[q-p for p,q in zip(a,c)]
                normal=(y*w-z*v,z*u-x*w,x*v-y*u)
                length=max(1.e-10,sqrt(sum(m*m for m in normal)))
                for p in (a,b,c):
                    for axis in range(3):sums[p][axis]+=normal[axis]/length
            out.write(bytes([len(name)])+name+struct.pack('<I',n))
            for p in vs:
                norm=sums[p]
                length=sqrt(sum(k*k for k in norm))
                out.write(struct.pack('<fff',*([k/length for k in norm] if length>.01 else [0.,1.,0.])))

def upper(k):
    # Ban công nhà ống, lớp cửa chớp, phào nổi và chậu cây.
    plaster=[0xffd291,0xdbd2bc,0xd68f61,0x91a49c][k]
    trim=[0xf3ddab,0xada189,0xe4c5a7,0xe1e6db][k]
    frame=[0x2a4b45,0x403934,0x443736,0x2b4541][k]
    def part(x,y,z,w,h,d,c,t=42):
        yield from mark(box(x,y,z,w,h,d,c),t)
    for floor in range(1+k%3):
        y=6.54+3.24*floor
        yield from part(0,y+1.63,.06,6.99,3.26,.12,plaster)
        for x in [-3.35,3.35]:
            yield from part(x,y+1.62,.16,.29,3.27,.21,trim)
            yield from part(x,y+3.01,.21,.46,.18,.28,trim)
        yield from part(0,y+3.16,.16,7.01,.21,.68,trim)
        yield from part(0,y+3.023,.21,7.01,.071,.44,frame)
        for x in (-1.45,1.45):
            yield from part(x,y+1.46,.15,1.87,2.59,.1,frame)
            yield from part(x,y+1.52,.21,1.66,2.18,.035,0x35494c,64)
            yield from part(x,y+1.56,.25,.058,2.37,.059,trim)
            for h in (1.03,2.23,2.68):
                yield from part(x,y+h,.244,1.68,.046,.096,trim)
            for s in [-1,1]:
                yield from part(x+s*1.137,y+1.49,.26,.41,2.39,.131,frame)
                for j in range(10):
                    yield from panel(x+s*1.137,y+.45+j*.23,.34,.37,.061,0x60645b)
            yield from part(x,y+2.8,.32,2.19,.115,.39,trim)
        yield from part(0,y+.065,.62,6.64,.19,1.34,trim)
        yield from part(0,y-.06,.65,6.65,.07,1.32,frame)
        for j in range(-15,16):
            yield from part(j*.21,y+.63,1.24,.037,1.,.038,frame,0)
        for h in [.32,.97,1.13]:
            yield from part(0,y+h,1.25,6.51,.049,.046,frame,0)
        for i in range((floor+k)%4):
            x=-2.5+i*.94
            yield from part(x,y+.356,1.02,.61,.36,.36,0x93533b)
            for j in range(5):
                yield from spray((x,y+.77+.08*j,1.214),1.07,1.1,j*1.24,.7,89+j*28)
    y=6.54+3.24*(1+k%3)
    yield from part(0,y+.32,.14,7.,.61,.36,plaster)
    yield from part(0,y+.66,.18,7.,.11,.61,trim)
    if k%2==0:
        yield from tube((1.7,y,-2),(1.7,y+1.63,-2),.73,.73,0x8a949b,12)
        for j in range(4):
            yield from tube((1.7,y+.21+j*.41,-2),(1.7,y+.27+j*.41,-2),.755,.755,0x61656a,12)

def trousers():
    from cast import skull
    for a,b,c,t in skull('DenimM'):
        def fit(v):
            x,y,z=v
            return x,y*.57 if y>0 else y,z*(1.-.24*max(0,min(1,(y+.05)*8)))
        def tint(v):
            return int(v[0]*.65),int(v[1]*.54),int(v[2]*.5),46
        yield fit(a),fit(b),fit(c),tuple(map(tint,t))
    for a,b,c,t in skull('Trainer'):
        yield a,b,c,tuple((min(255,r+82),min(255,g+82),min(255,b+80),46) for r,g,b,m in t)

def rider():
    yield from portrait()
    yield from accessories(True)
    yield from mark(oval(0,1.703,-.012,.123,.132,.155,0x4c5866,22,11),125)
    yield from oval(0,1.678,.09,.127,.015,.114,0x262328,18,5)
    for s in (-1,1):
        yield from tube((.106*s,1.669,-.02),(.063*s,1.48,.063),.011,.008,0x302b2c,7)
        yield from tube((.063*s,1.48,.063),(0,1.48,.067),.008,.008,0x302b2c,7)

def seated():
    from cast import bent
    for a,b,c,t in bent():
        if a[1]<-.51:
            yield a,b,c,tuple((min(255,r+82),min(255,g+82),min(255,b+80),46) for r,g,b,m in t)
        else:
            yield a,b,c,tuple((int(r*.65),int(g*.54),int(b*.5),46) for r,g,b,m in t)

def accessories(glasses=False):
    # Dây vải qua vai, túi đeo chéo, khóa kim loại và kính riêng của tài xế.
    if glasses:
        for s in [-1,1]:
            yield from tube((s*.087,1.627,.112),(s*.093,1.617,-.018),.003,.004,0x362a22,7)
            yield from oval(s*.042,1.62,.141,.042,.026,.008,0x997652,16,8)
            yield from mark(oval(s*.042,1.62,.144,.039,.023,.009,0x232931,16,8),125)
        yield from tube((-.017,1.628,.151),(.017,1.628,.151),.003,.003,0x80664a,6)
    def band(points):
        for (x,y,z),(X,Y,Z) in zip(points,points[1:]):
            yield from quad((x-.023,y,z),(x+.023,y,z),(X+.023,Y,Z),(X-.023,Y,Z),(34,38,42))
            for d in [-.019,.019]:
                yield from tube((x+d,y,z),(X+d,Y,Z),.0017,.0017,0x646059,4)
    yield from band([(-.159,1.412,.049),(-.157,1.426,-.021),(-.143,1.37,-.131),
          (-.093,1.28,-.16),(.016,1.144,-.157),(.11,1.021,-.13),(.193,.936,-.093)])
    yield from band([(-.159,1.412,.049),(-.13,1.347,.145),(-.058,1.246,.184),
          (.061,1.117,.195),(.122,1.03,.18),(.193,.936,.077)])
    yield from oval(.193,.931,0,.074,.118,.146,0x292729,16,9)
    yield from box(.217,.942,0,.091,.177,.246,0x22272a)
    yield from box(.259,.918,0,.019,.116,.203,0x394042)
    yield from tube((.251,1.024,-.104),(.251,1.024,.104),.005,.005,0xaa8761,6)
    yield from box(-.102,1.285,-.149,.055,.042,.016,0x917e60)
    yield from box(-.102,1.285,-.159,.043,.028,.01,0x28292e)

def passenger():
    yield from portrait(True)
    yield from mark(oval(0,1.703,-.012,.124,.136,.158,0xbf4131,22,10),125)
    yield from oval(0,1.667,.09,.122,.014,.103,0x292028,15,5)
    for s in (-1,1):
        yield from tube((.106*s,1.66,-.02),(.063*s,1.48,.063),.011,.008,0x302b2c,7)
