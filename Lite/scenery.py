"""Hình học phố và hồ, đơn vị mét. Dùng chung lưới cho các góc nhìn."""
from math import sin,cos,pi,sqrt
import random,struct
from coast import rgb,box,tube,oval
from market import mark

def quad(a,b,c,d,t):
    yield a,b,c,t
    yield c,d,a,t

def panel(x,y,z,w,h,c,mode=0,slant=0):
    yield from quad((x-w/2,y-h/2,z+slant),(x-w/2,y+h/2,z),
                    (x+w/2,y+h/2,z),(x+w/2,y-h/2,z+slant),(*rgb(c),mode))

def spray(center,w,h,angle,slant,gain):
    # Hai kênh R,G mã hoá UV, kênh B là cường độ sáng của chùm lá.
    def point(u,v):
        a,b,c=center
        return (a+cos(angle)*u*w+slant*v*h*sin(angle),b+v*h,c+sin(angle)*u*w-slant*v*h*cos(angle))
    pts=[point(-.5,-.5),point(-.5,.5),point(.5,.5),point(.5,-.5)]
    cols=[(u,v,gain,45) for u,v in ((1,254),(1,1),(254,1),(254,254))]
    for i in ((0,1,2),(2,3,0)):yield *(pts[j] for j in i),tuple(cols[j] for j in i)

def tree(k,far=False):
    rng=random.Random(k+109)
    def limb(a,b,r,s,n=5):
        yield from mark(tube(a,b,r,s,0x8c7770,n),44)
    fork=(.14,2.4+k*.17,-.12)
    yield from limb((0,0,0),fork,.235,.144,8)
    if not far:
        for j in range(6):
            a=j*pi/3
            yield from limb((.42*cos(a),.015,.43*sin(a)),(.036,.62,-.024),.066,.126,5)
    for j in range(7):
        a=j*2.4+k
        length=rng.uniform(.64,1.28)
        b=(length*cos(a),3.75+rng.uniform(-.24,1),length*sin(a))
        c=(b[0]*1.84,b[1]+rng.uniform(.3,1.45),b[2]*1.85)
        yield from limb(fork,b,.124,.073)
        yield from limb(b,c,.073,.029)
        for t in (-1,1):
            d=(c[0]+cos(a+t*1.12)*1.12,c[1]+rng.uniform(.17,1.08),c[2]+sin(a+t*1.12)*1.12)
            if not far:
                yield from limb(c,d,.04,.009,4)
                yield from limb(b,(d[0],d[1]*.94,d[2]),.041,.01,4)
            for m in range(2 if far else 6):
                f=rng.uniform(-.54,1.17)
                p=tuple(c[q]+f*(d[q]-c[q])+rng.uniform(-.27,.27) for q in range(3))
                yield from spray(p,2.9 if far else 2.19,2.5 if far else 1.75,
                                 m*2.41+a,rng.uniform(-1.34,1.36),rng.randint(57,220))
        if not far:yield from spray(b,2.5,1.6,a,.52,119)

def rotate(geo,a,x=0,y=0,z=0):
    def p(t):return (t[0]*cos(a)+t[2]*sin(a)+x,t[1]+y,t[2]*cos(a)-t[0]*sin(a)+z)
    for i,j,k,t in geo:yield p(i),p(j),p(k),t

def towerfront(width,depth,h,cols,level):
    limestone=0xb8aa8c if level==0 else 0xaaa58c
    shade=0x615e51
    d=depth/2
    foot=.17 if cols==3 else .12
    yield from panel(0,h+1.45,d,width,2.9,limestone,43)
    for y,t,w in [(0,.19,.09),(.28,.12,.04),(2.57,.11,.12),(2.72,.18,.17),(2.91,.11,.24)]:
        yield from mark(box(0,h+y,d,width+w*2,t,w*2,shade if y==2.57 else 0xc6bea3),43)
    step=width/cols
    for j in range(cols):
        x=(j-(cols-1)/2)*step
        w=step*.246
        base=h+.18
        y=h+1.54
        yield from panel(x,(y+base)/2,d+.045,w*2,y-base,0x292c26)
        for m in range(10):
            def pt(t):return (x+w*cos(t),y+.77*sin(t),d+.045)
            a=pi*m/10
            b=pi*(m+1)/10
            yield (x,y,d+.045),pt(a),pt(b),(39,41,34)
            yield from mark(tube(pt(a),pt(b),.064,.064,0x7e7a67,4),43)
        for side in (-1,1):
            yield from mark(box(x+side*w,h+.86,d+.06,.115,1.43,.11,0x807a68),43)
            yield from box(x+side*w,h+1.48,d+.082,.185,.117,.17,0xa6a087)
        if level>0:
            yield from panel(x,h+.36,d+.075,1.82*w,.145,0xb7ae96,43)
            for n in range(-2,3):yield from panel(x+n*w*.32,h+.526,d+.076,.064,.41,0xcac4ac,43)
            yield from panel(x,h+.738,d+.08,1.93*w,.073,0xafab92,43)
    for j in range(cols+1):
        x=j*step-width/2
        yield from mark(box(x,h+1.33,d+.061,foot,2.53,.126,0x958d77),43)
        for y in (.35,2.45):yield from box(x,h+y,d+.128,.297,.156,.139,0xb4b29e)

def tower():
    yield from mark(oval(0,.06,0,12,.89,8.45,0x739146,32,6),51)
    yield from mark(oval(0,.67,0,8.35,.49,5.9,0x536f3c,28,6),51)
    for k,(w,d,y) in enumerate([(8.4,6.22,1.11),(7.26,5.39,4.09),(4.76,3.8,7.07)]):
        for j in range(4):
            a=j*pi/2
            b,t=(w,d) if j%2==0 else (d,w)
            yield from rotate(towerfront(b,t,y,3 if j%2==0 and k<2 else 2 if k<2 else 1,k),a)
        yield from mark(box(0,y+2.97,0,w+.51,.145,d+.51,0x797559),43)
        if k<2:
            for s in (-1,1):
                for m in range(-4,5):
                    yield from box(m*w*.122,y+3.247,s*(d*.5+.07),.091,.451,.13,0xaaa181)
                yield from box(0,y+3.47,s*(d*.5+.07),w+.23,.117,.168,0x958e78)
    for i in range(10):
        w=5.78-i*.384;d=4.73-i*.309
        yield from mark(box(0,10.15+.126*i,0,w,.154,d,0x655547 if i%2 else 0x867568),43)
    for s in (-1,1):
        for t in (-1,1):
            yield from tube((s*1.88,10.55,t*1.52),(s*2.85,10.39,t*2.34),.161,.11,0x54483d,7)
            yield from tube((s*2.85,10.39,t*2.34),(s*3.32,10.93,t*2.8),.14,.018,0x625846,7)
    yield from box(0,11.38,0,2.44,.18,1.71,0x9d8866)
    yield from tube((0,11.45,0),(0,12.01,0),.29,.139,0x7b7058)
    yield from oval(0,12.09,0,.2,.236,.2,0xa79476)
    rng=random.Random(941)
    for j in range(90):
        a=6.283*j/90
        x,z=cos(a)*9.6,sin(a)*6.8
        yield from spray((x,.619,z),1.3,rng.uniform(.37,.74),a+1.57,.26,181)

def retexture(name,raw):
    # Gắn nhãn các tam giác trong trích đoạn OpenStreetMap. Vẫn giữ format 10 byte.
    buf=bytearray(raw)
    if name=='Paving':
        for i in range(9,len(buf),10):buf[i]=50
    if not name.startswith('Block'):return buf
    for j in range(0,len(buf),30):
        x,y,z=struct.unpack_from('<hhh',buf,j)
        x2,y2,z2=struct.unpack_from('<hhh',buf,j+10)
        y3=struct.unpack_from('<h',buf,j+22)[0]
        if y!=y2 or y!=y3:
            for k in (j,j+10,j+20):
                r,g,b=buf[k+6:k+9]
                buf[k+6:k+10]=bytes((int(129+r*.42),int(111+g*.37),int(65+b*.32),53))
        elif buf[j+9]==85 and (tuple(buf[j+6:j+9])==(98,92,97)):
            for k in (j,j+10,j+20):buf[k+9]=48
    return buf

def sign(x,y,z,w,h,k):
    if k<12:u,v,U,V=0,k*16,191,k*16+15
    elif k<14:u,v,U,V=0,192+(k-12)*32,191,223+(k-12)*32
    else:u,v,U,V=192,128*(k-14),255,127+128*(k-14)
    # Trục X của bảng đảo theo phương camera nhìn vào mặt tiền.
    pts=[(x+w/2,y+h/2,z),(x+w/2,y-h/2,z),(x-w/2,y-h/2,z),(x-w/2,y+h/2,z)]
    col=[(u,v,255,52),(u,V,255,52),(U,V,255,52),(U,v,255,52)]
    for ix in ((0,1,2),(0,2,3)):yield *(pts[t] for t in ix),tuple(col[t] for t in ix)

def front(k,beer=False):
    wood=[0x1d382f,0x253632,0x4c3426,0x224035][k%4]
    putty=[0xdfb365,0xdec886,0xe6c389,0xe0c179][k%4]
    yield from panel(0,3.32,.028,7,6.63,putty,42)
    yield from panel(0,1.36,.053,6.31,2.73,0x161c1b)
    for side in (-1,1):
        x=side*2.19
        yield from panel(x,1.27,.084,1.87,2.54,wood)
        for n in (-1,1):
            yield from panel(x+n*.4,1.61,.092,.715,1.38,0x192727)
            for i in (-1,0,1):
                yield from panel(x+n*.4+i*.19,1.63,.11,.038,1.38,0x395047)
            for h in (.92,1.91,2.27):
                yield from panel(x+n*.4,h,.112,.74,.054,0x516051)
            yield from panel(x+.4*n,.465,.13,.68,.689,0x172a22)
            yield from panel(x+.4*n,.465,.136,.61,.615,wood)
        yield from mark(box(side*3.246,1.55,.13,.23,3.1,.24,putty),42)
        yield from panel(side*1.13,1.25,.09,.116,2.48,wood)
        for h in (.61,1.86,2.27):
            yield from panel(side*.57,h,.066,1.11,.058,0x604f37)
        for n in range(6):
            yield from panel(side*(.135+n*.153),1.99,.078,.076,.203+.062*(n%2),0x996c31 if n%2 else 0x47644b)
    yield from panel(0,3.065,.174,6.55,.73,0x272421)
    yield from sign(0,3.074,.197,6.413,.681,12+k%2 if beer else k)
    # Bạt ngả màu, nẹp tôn, cáp điện, ống thoát nước.
    yield from panel(0,3.55,.16,7.03,.45,0x665444,42,1.12)
    yield from panel(0,3.31,1.28,7,.127,0x352e28)
    yield from panel(0,2.697,.164,6.88,.12,0x28231f,0,.8)
    yield from panel(0,2.572,.968,6.93,.167,0x302c26)
    for n in range(-4,5):
        yield from panel(n*.73,2.485,.997,.051,.105,0xffe3a1,255)
    for m in range(2):
        h=2.43+m*1.39
        for n in range(4):
            yield from tube((-3.5+n*1.75,h-.116*sin(n*.785),1.046),(-1.75+n*1.75,h-.116*sin((n+1)*.785),1.046),.014,.014,0x292621,3)
    for n in (-1,1):
        x=n*1.49
        yield from panel(x,4.89,.079,1.67,2.23,0x1e2926)
        yield from panel(x,5.12,.089,1.39,1.52,0x51625c)
        for t in (-1,1):
            yield from panel(x+t*.954,4.913,.143,.41,2.16,wood)
            for j in range(9):yield from panel(x+t*.954,4.06+.205*j,.171,.4,.047,0x4b5541)
        yield from panel(x,4.951,.126,.082,2.047,wood)
        for j in range(3):yield from panel(x,4.54+j*.48,.126,1.413,.054,wood)
        yield from panel(x,6.071,.203,1.986,.118,0xe3ce9f,42)
        yield from panel(x,3.894,.229,2.27,.18,0x715f46)
    if beer or k%3!=0:
        yield from mark(box(2.17,4.199,.46,1.243,.73,.572,0xc8c6b7),42)
        for j in range(8):yield from panel(2.078,3.985+j*.055,.751,.814,.024,0x404740)
        yield from tube((2.83,4.11,.59),(3.063,3.328,.65),.054,.043,0x75695c,5)
    yield from tube((-3.055,.074,.267),(-3.055,6.63,.267),.066,.065,0x73644a,6)
    if beer or k%2==0:yield from sign(-1.56,1.613,.21,1,1.62,14+k%2)
    if k%3==1:
        yield from panel(2.44,4.01,1.422,1.36,.882,0xa9221a)
        for j in range(5):
            def p(i,r):return (2.44+sin(i*pi/5)*r,4.01+cos(i*pi/5)*r,1.435)
            yield p(j*2,.337),p(2*j-1,.128),p(2*j+1,.128),(246,197,46)
            yield p(0,0),p(2*j-1,.128),p(2*j+1,.128),(246,197,46)

def arching():
    # Cành cây thật ở rìa bờ hồ, tỏa ra trên tầm mắt người đi bộ.
    rng=random.Random(136)
    def branch(a,b,width,depth):
        # Đoạn cong bất đối xứng thay cho thanh thẳng, thêm các nhánh con.
        mid=tuple(.54*a[i]+.46*b[i]+rng.uniform(-.115,.115) for i in range(3))
        yield from mark(tube(a,mid,width,width*.71,0x3f3529,4),44)
        yield from mark(tube(mid,b,width*.74,width*.48,0x4e392c,4),44)
        if depth>=1:
            tip=(mid[0]+rng.uniform(-.65,.65),max(2.65,mid[1]+rng.uniform(-.27,.45)),mid[2]+.41)
            yield from mark(tube(mid,tip,width*.44,.004,0x473326,4),44)
            yield from spray(tip,.84,.73,rng.uniform(-1,1),.5,127)
        if depth<3:
            yield from spray(b,1.21,1.28,rng.uniform(-1.4,1.4),.545,169)
        if depth==0:
            if rng.random()<.85:yield from spray(b,1.44,1.15,rng.uniform(-pi,pi),.56,170)
            return
        for j in (-1,1):
            c=tuple(b[k]+(b[k]-a[k])*.74+rng.uniform(-1,1)*(.17+.14*depth) for k in range(3))
            c=(c[0],max(2.72,c[1]+j*.148),c[2])
            if abs(c[0])<1.82:c=(c[0],max(c[1],3.97+.143*c[2]),c[2])
            yield from branch(b,c,width*.495,depth-1)
    for k in (-1,1):
        a=(k*4.,0,0)
        b=(k*3.59,2.61,.4)
        c=(k*2.38,3.74,1.49)
        yield from mark(tube(a,b,.31,.222,0x453932,8),44)
        yield from mark(tube(b,c,.236,.157,0x483f34,7),44)
        yield from branch(c,(k*.48,3.94,2.93),.164,4)
        yield from branch(b,(k*3.486,3.37,2.82),.117,4)
        yield from branch(c,(k*2.67,3.12,4.12),.087,4)
        yield from branch(b,(k*4.61,2.63,3.35),.096,4)

def treeline():
    rng=random.Random(771)
    for j in range(39):
        x=(j-19)*3.8;z=rng.uniform(-1.3,1.29)
        h=rng.uniform(7.5,13.5)
        yield from mark(oval(x,h*.42,z,4,h*.6,2.4,0x375e36,7,4),51)
        for k in range(6):
            yield from spray((x+rng.uniform(-2,2),h*rng.uniform(.29,.9),z-1.9),
                             6.5,5.65,rng.uniform(-.71,.71),.45,rng.randint(37,94))

def diner(girl):
    # Ngồi đối diện qua bàn, khuỷu tay gập về phía bát.
    from cast import profile,skull
    cloth=0x353333 if girl else 0x374253
    pants=0x242529 if girl else 0xb1a99b
    skin=0xc99672
    yield from profile([(.351,.17,.116,0),(.55,.152,.103,.013),(.784,.182,.128,.076),
                        (.857,.209,.105,.095),(.931,.088,.068,.123)],cloth,46,12)
    yield from tube((0,.88,.11),(0,1.013,.16),.067,.054,skin,7)
    # Cùng mô hình đầu với khách bộ hành, hơi cúi khi ngồi ăn.
    def pose(p):
        x,y,z=p
        return (x,1.076+(y-1.659)*.977-.211*z,.184+z*.977+(y-1.659)*.211)
    for a,b,c,t in skull("Woman" if girl else "Man"):
        yield pose(a),pose(b),pose(c),t
    yield from oval(0,1.146,.165,.098,.094,.12,0x211e20,11,5)
    if girl:yield from oval(0,1.033,.064,.083,.154,.076,0x28201f,9,4)
    for k in (-1,1):
        yield from oval(k*.037,1.053,.302,.015,.005,.004,0x281c15,5,3)
        yield from tube((k*.078,.396,0),(k*.103,.381,.342),.095,.079,pants,8)
        yield from tube((k*.103,.381,.342),(k*.107,.09,.259),.079,.049,pants,8)
        yield from oval(k*.107,.067,.321,.062,.056,.132,0x231f1e,8,4)
        yield from tube((k*.179,.848,.091),(k*.191,.703,.22),.071,.059,cloth,7)
        yield from tube((k*.191,.703,.22),(k*.196,.623,.31),.052,.046,skin,7)
        yield from tube((k*.196,.623,.31),(k*.104,.71,.54),.046,.029,skin,7)
        yield from oval(k*.1,.711,.541,.036,.038,.065,skin,8,4)

def table(variant):
    legs=0x848183
    for k in (-1,1):
        x=k*.635
        stool=[0x8d2f29,0x425c27,0x263f71][(variant+k)%3]
        yield from box(x,.327,0,.378,.057,.384,stool)
        for s in (-1,1):
            for j in (-1,1):
                yield from tube((x+s*.152,.324,j*.15),(x+s*.194,.01,j*.188),.038,.031,stool,4)
            yield from tube((k*.261,.544,s*.217),(-k*.306,.01,s*.248),.017,.015,legs,5)
        if variant<2:
            yield from rotate(diner((k==1)==(variant==0)),-k*pi/2,x)
        yield from tube((k*.19,.579,0),(k*.19,.667,0),.055,.106,0xd9d9cc,9)
        yield from tube((k*.19,.668,0),(k*.19,.678,0),.091,.091,0x998150,8)
        yield from tube((k*.108,.586,.217),(k*.108,.722,.217),.039,.048,0xd4ad54,7)
    yield from box(0,.556,0,.779,.044,.621,0x999986)
    yield from tube((0,.576,-.161),(0,.77,-.161),.043,.026,0xb3391d,7)
