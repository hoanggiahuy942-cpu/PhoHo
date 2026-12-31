"""Quầy ven đường, người và xe ở xa. Gộp màu đỉnh để giữ một lệnh vẽ mỗi mesh."""
from coast import box, tube, oval

def mark(faces, flag):
    for a,b,c,t in faces:
        yield a,b,c,(*t,flag)

def stall(style):
    wood,iron,cream=0x9c4731,0x273344,0xffda92
    hue=[0xcd4035,0x098880,0x30509c][style]
    yield from box(0,.52,.69,2.04,.9,.56,wood)
    yield from box(0,.62,.983,1.96,.62,.04,hue)
    for x in [-.96,.96]:
        yield from box(x,1.21,.7,.065,2.31,.065,iron)
        yield from tube((x,2.29,.71),(x,2.04,.71),.022,.021,cream,5)
        yield from mark(oval(x,1.953,.71,.145,.165,.145,0xff4a20,8,4),255)
        yield from tube((x,1.75,.71),(x,1.81,.71),.041,.05,cream,6)
    for h in (.25,.91,2.31):
        yield from box(0,h,.99 if h<2 else .69,2.12,.045,.062 if h<2 else .08,cream)
    yield from box(0,1,.69,2.24,.104,.74,0xffc279)
    for k in range(5):
        yield from box((k-2)*.38,.61,1.014,.21,.49 if k%2 else .38,.031,0xffcd73)
    if style==0:
        yield from tube((-.54,1.04,.66),(-.54,1.41,.66),.225,.24,0xa4b5c0,10)
        yield from tube((-.54,1.41,.66),(-.54,1.46,.66),.26,.05,0xd0e1e6,10)
        for x in (-.08,.25,.58):
            yield from tube((x,1.05,.81),(x,1.19,.81),.07,.15,0xf5efe0,8)
            yield from oval(x,1.195,.81,.13,.025,.13,0x789338,7,3)
    elif style==1:
        for i in range(6):
            x=(i-2.5)*.257
            c=[0xff8550,0x92c4ce,0xffcc54][i%3]
            yield from tube((x,1.05,.75),(x,1.32,.75),.079,.097,c,6)
            yield from box(x,1.39,.75,.019,.155,.019,cream)
    else:
        for i in range(2):
            for j in range(4):
                yield from box((i-.5)*.75,1.09+j*.082,.7,.64,.078,.45,[0xc74229,0xffcab3,0x218478][(i+j)%3])
    # Ghế nhựa và chậu cây
    for h in (-1,1):
        x=1.39*h
        yield from box(x,.46,.81,.418,.068,.41,hue)
        for t in (-1,1):
            yield from box(x+t*.167,.24,.81,.07,.414,.35,hue)
    yield from tube((1.85,.02,.1),(1.85,.53,.1),.173,.245,wood,7)
    for i in range(-2,3):
        yield from tube((1.85,.36,.1),(1.85+i*.186,1.52-abs(i)*.217,.24),.102,.003,0x41a86c if i%2 else 0x2e7353,5)

def person():
    yield from mark(box(0,1.19,0,.52,.68,.33,0xf2eede),40)
    yield from box(0,1.68,0,.327,.354,.335,0xd58d60)
    yield from box(0,1.87,0,.36,.14,.41,0x2c2230)
    for i in (-1,1):
        yield from box(i*.13,.494,0,.19,.86,.236,0x25344f)
        yield from box(i*.31,1.155,0,.104,.505,.136,0xbd7757)

def vehicle(bike):
    if bike:
        yield from box(0,.6,0,.419,.49,1.42,0x2e708c)
        yield from mark(box(0,1.22,-.15,.43,.81,.34,0xedeaea),40)
        yield from box(0,1.77,-.18,.356,.31,.337,0x283444)
        for t in (-1,1):
            yield from box(0,.31,t*.64,.16,.58,.55,0x1e2731)
    else:
        yield from box(0,.69,0,1.87,1.01,4.39,0x46909d)
        yield from box(0,1.39,-.18,1.62,.56,2.96,0x303b56)
        yield from box(0,1.69,-.18,1.66,.105,3,0x40838c)
        for t in (-1,1):
            for j in (-1,1):
                yield from box(j*.88,.368,t*1.36,.245,.65,.68,0x202635)

def bake(add):
    for k in range(4):add('Resident'+str(k),resident(k),512)
    for i in range(3):add('Stand'+str(i),stall(i),512)
    add('WalkerFar',person(),512)
    add('Fallen',(((a[0],.25+a[2],a[1]-.8),(b[0],.25+b[2],b[1]-.8),(c[0],.25+c[2],c[1]-.8),t) for a,b,c,t in person()),512)
    add('MotoFar',vehicle(True),512)
    add('AutoFar',vehicle(False),512)

def resident(shape):
    # Các vòng tiết diện thay cho hộp ở thân, cằm, tóc. +Z hướng nhìn.
    from math import sin,cos,pi
    from coast import rgb
    def loft(rows,c,n=12,flag=0):
        def pt(row,i):
            h,x,z,b=row
            return (x*sin(i*2*pi/n),h,b+z*cos(i*2*pi/n))
        for r,s in zip(rows,rows[1:]):
            for i in range(n):
                a,b,d,e=pt(r,i),pt(s,i),pt(s,i+1),pt(r,i+1)
                col=(*rgb(c,.84+.15*sin((i+.5)*2*pi/n)+.09*cos(i*2*pi/n)),flag)
                yield a,b,d,col
                yield a,d,e,col
    skin=[0xf6ad77,0xe39a69,0xf5b57a,0xe1a578][shape]
    hair=0x241f2e if shape!=1 else 0x392531
    yield from loft([(.774,.204,.118,0),(.897,.209,.129,0),(1.06,.179,.118,0),
                     (1.256,.227,.137,.006),(1.359,.262,.14,0),(1.421,.162,.101,0),
                     (1.435,.072,.084,0)],0xfbf4eb,14,40)
    yield from loft([(1.39,.084,.072,0),(1.535,.073,.07,0)],skin)
    yield from loft([(1.475,.041,.044,.071),(1.501,.082,.096,.034),(1.585,.125,.134,.003),
                     (1.686,.131,.136,0),(1.753,.124,.129,0),(1.803,.06,.075,-.007)],skin,16)
    yield from loft([(1.544,.114,.075,-.059),(1.68,.135,.127,-.025),
                     (1.716,.141,.145,-.008),(1.798,.119,.133,-.009),(1.839,.001,.001,0)],hair,14)
    for i in (-1,1):
        yield from oval(.126*i,1.594,.0,.019,.039,.025,skin,6,3)
        yield from oval(.052*i,1.622,.128,.029,.011,.009,0xf9efe2,6,3)
        yield from oval(.052*i,1.622,.136,.012,.012,.006,hair,6,3)
        yield from tube((.024*i,1.652,.136),(.082*i,1.656,.112),.006,.009,hair,5)
        yield from tube((0,1.533,.136),(.033*i,1.535,.129),.005,.003,0xa0443c,5)
    yield from tube((0,1.637,.132),(0,1.571,.147),.008,.019,0xd28a5b,6)
    if shape==0:
        yield from oval(0,1.79,-.123,.109,.116,.11,hair,9,4)
        yield from oval(-.069,1.739,.104,.103,.054,.063,hair,8,3)
    elif shape==1:
        for i in range(-2,3):
            yield from oval(i*.049,1.775-i*.014,.078,.058,.064,.089,hair,7,3)
    elif shape==2:
        yield from tube((0,1.76,0),(0,1.958,0),.348,.014,0xe3ac54,16)
        yield from tube((0,1.752,0),(0,1.765,0),.353,.351,0xffdd88,16)
        for i in (-1,1):
            yield from tube((i*.19,1.75,0),(i*.054,1.459,.042),.012,.009,0xaa3256,5)
    else:
        yield from mark(loft([(1.684,.16,.161,0),(1.794,.161,.165,0),
                              (1.86,.105,.1,0),(1.89,.001,.001,0)],0xecece9),40)
        yield from box(0,1.7,.14,.252,.024,.124,0x203149)
