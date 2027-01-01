"""Hàng hoa, quầy bánh mì và ngõ Tết. Các nhóm tĩnh chỉ tốn một lần vẽ."""
from math import cosh,pi,sin,cos,tau
import random
from coast import rgb,box,tube,oval
from scenery import quad,panel,rotate,spray
from market import mark
from cast import head,profile

def label(x,y,z,w,h,i,reverse=False):
    u,v=(1,254) if reverse else (254,1)
    pts=[(x-w/2,y+h/2,z),(x-w/2,y-h/2,z),(x+w/2,y-h/2,z),(x+w/2,y+h/2,z)]
    cols=[(u,i*32+1,254,52),(u,i*32+30,254,52),(v,i*32+30,254,52),(v,i*32+1,254,52)]
    for a,b,c in [(0,1,2),(0,2,3)]:yield pts[a],pts[b],pts[c],(cols[a],cols[b],cols[c])

def flag(x,y,z,s):
    yield from tube((x,y-.48,z),(x+s*.84,y+.28,z),.016,.016,0x865d38,4)
    x+=s*1.05
    yield from panel(x,y,z,.86,.596,0xc41b1b)
    for j in range(5):
        def star(k):return (x+.196*sin(k*tau/5),y+.196*cos(k*tau/5),z-.008)
        yield star(j),star(j+2),star(j-2),(255,208,43)
        yield (x,y,z+.008),star(j),star(j+2),(254,188,56)

def house(i,h):
    wall=[0xe3d0ad,0xddb378,0xdcc9aa,0xc5c8bb,0xe6d9bf,0xdfcab4,0xd9d1be,0xddb877][i%8]
    wood=[0x174634,0x226653,0x4f392e,0x234851][i%4]
    # Mảng vữa, mái đua, vỉa gạch và chân tường bám rêu.
    yield from mark(box(0,h*.5,-2,6,h,4,wall),42)
    yield from mark(box(0,.108,.45,6,.15,.91,0xaaa397),43)
    yield from panel(0,.34,.01,6,.38,0x7c7667,43)
    for level in range(0,int((h-.5)/3)):
        y=3.23+3*level
        yield from mark(box(0,y,.16,6.04,.155,.61,wall),42)
        yield from panel(0,y-.125,.13,6,.10,0x786c57)
        if y+2>h:continue
        for xo in (-1.4,1.4):
            yield from panel(xo,y+1.4,.038,1.78,2.26,0x584939)
            for s in [-1,1]:
                yield from panel(xo+s*.427,y+1.4,.07,.814,2.151,wood)
                for j in range(14):yield from panel(xo+s*.427,y+.48+j*.139,.092,.68,.053,0x48816a)
            yield from box(xo,y+.22,.16,2.19,.12,.4,0x96876d)
        if level==0 and i%3:
            yield from box(0,y+.04,.5,5.8,.13,.93,0xb7a58c)
            for k in range(22):yield from panel((k-10.5)*.253,y+.56,.943,.036,1,0x3b3930)
            for k in range(3):yield from panel(0,y+.18+k*.43,.95,5.8,.05,0x443934)
    yield from panel(0,1.59,.028,5.32,2.82,0x191e1a)
    if i%3==0:
        for j in range(16):
            x=-2.51+j*.328
            yield from panel(x,1.54,.065,.297,2.65,0x666762)
            yield from panel(x,1.54,.072,.244,2.65,0x393f41)
            for s in (-1,1):
                for y in (.58,2.03):
                    yield from tube((x-.15,y,.088),(x+.15,y+s*.36,.088),.018,.018,0x959795,3)
    else:
        for s in (-1,1):
            for u in (.99,1.63,2.27):
                yield from panel(s*u,1.49,.054,.60,2.54,wood)
                yield from panel(s*u,1.77,.07,.5,1.61,0x142727)
                for k in range(-1,2):yield from panel(s*u+k*.145,1.78,.092,.024,1.6,0x507369)
                yield from panel(s*u,.6,.079,.43,.49,0x2c4c40)
        yield from label(0,2.94,.109,5.13,.587,1+i%5)
        yield from panel(0,2.58,.14,5.53,.27,0x984332 if i%2 else 0x2c4e42,0,.93)
        yield from panel(0,2.41,1.07,5.52,.128,0x522d22)
    yield from tube((-2.75,.12,.131),(-2.75,h,.131),.053,.053,0x6d6a63,6)
    for k in (0,1,2):
        for j in (-1,1):
            yield from tube((3*j,3.74+k*.16,.57),(0,3.51+k*.14,.48),.014,.014,0x252326,3)
    yield from box(2.2,3.88,.34,1.04,.61,.56,0xb6b0a0)
    for k in range(7):yield from panel(2.15,3.67+k*.065,.627,.731,.029,0x444645)

def canopy():
    # Dây xích h = a cosh(x/a), dây đèn và dây cờ lệch nhau trên đường.
    for row in (0,1):
        def knot(x):return (x,4.59+9*(cosh(x/9)-1)-row*.19,row*1.9)
        for j in range(16):yield from tube(knot(j*.5-4),knot(j*.5-3.5),.011,.011,0x292321,3)
        if row:
            for j in range(22):
                x=-3.77+j*.36;h=knot(x)[1]
                col=[0xe6432a,0xffcb31,0x388687,0xbc3c42,0x1b6a47][j%5]
                yield knot(x-.155),knot(x+.155),(x+.04,h-.361,1.973),rgb(col)
        else:
            for x in [-2.6,-1.3,0,1.3,2.6]:
                _,y,z=knot(x);y-=.45
                yield from tube((x,y+.18,z),(x,y+.458,z),.012,.012,0x493326,4)
                yield from mark(oval(x,y,z,.285,.252,.285,0xfd3213,12,6),55)
                yield from tube((x,y-.268,z),(x,y-.232,z),.096,.089,0xe89a28,7)
                yield from tube((x,y-.512,z),(x,y-.258,z),.031,.022,0xf5ad24,5)
    for s in (-1,1):yield from flag(s*3.91,3.37,-1.85,-s)

def banner(i):
    yield from label(0,3.64,0,5.15,.694,i,True)
    yield from label(0,3.64,.018,5.15,.694,i)
    for h in (3.28,4.0):
        yield from box(0,h,0,5.22,.045,.045,0xedb541)
        for s in (-1,1):yield from tube((s*2.6,h,0),(s*4,h+.24,0),.011,.011,0x453728,3)

def flowerpot():
    rng=random.Random(251)
    yield from tube((0,.005,0),(0,.373,0),.155,.243,0xb54427,10)
    yield from tube((0,.342,0),(0,.411,0),.267,.267,0xdd6234,10)
    yield from tube((0,.414,0),(0,.423,0),.218,.214,0x402b1d,10)
    origin=(.018,1.09,.039)
    yield from tube((0,.406,0),origin,.041,.033,0x64452a,6)
    for j in range(9):
        a=j*2.4;h=rng.uniform(1.36,2.16);r=rng.uniform(.29,.61)
        p=(r*sin(a),h,r*cos(a))
        yield from tube(origin,p,.026,.009,0x664530,4)
        for l in range(3):
            b=a+l*1.86
            q=(p[0]+.19*cos(b),p[1]+rng.uniform(.05,.31),p[2]+.19*sin(b))
            yield from tube(p,q,.01,.003,0x98652a,3)
            for m in (0,1):
                for v,w,u,c in spray(q,.494,.481,b+1.59*m,rng.uniform(-.83,.84),rng.randint(150,248)):
                    yield v,w,u,tuple((*rgba[:3],56) for rgba in c)
        if j%4==1:yield from box(p[0],h-.164,p[2],.064,.174,.013,0xdd3019)

def cart():
    yield from box(0,.598,0,1.63,.812,.72,0xb41c17)
    for s in (-1,1):
        yield from tube((s*.64,.246,-.41),(s*.64,.246,.41),.191,.191,0x202020,10)
        for t in (-1,1):
            yield from tube((s*.64,.246,.411*t),(s*.64,.246,.436*t),.112,.112,0x898982,8)
            yield from box(.784*s,1.392,t*.339,.043,.907,.043,0xccc7b8)
    for h in (1.024,1.379,1.792):yield from box(0,h,0,1.692,.045,.809,0xc8c4ad)
    yield from box(0,1.81,0,1.75,.318,.86,0xd42018)
    for y in (.61,1.81):
        z=.373 if y<1 else .437
        yield from label(0,y,z,1.56,.27,1)
        yield from label(0,y,-z,1.56,.27,1,True)
    for j in range(6):
        yield from oval(-.61+.242*j,1.136,0,.103,.092,.285,0xf3b24a,7,4)
        yield from tube((-.62+.24*j,1.407,0),(-.62+.24*j,1.607,0),.061,.058,0xce7d21 if j%2 else 0x8d2f17,6)
    yield from tube((0,1.933,0),(0,2.717,0),.023,.023,0xd8d1c1,5)
    for j in range(12):
        def p(k):return (1.24*cos(k*tau/12),2.327,1.24*sin(k*tau/12))
        yield p(j),p(j+1),(0,2.765,0),rgb(0xde321c if j%2 else 0xf4e5bf)
    for x in (-1.25,1.25):
        yield from box(x,.361,0,.391,.068,.39,0xc73326)
        for i in (-1,1):
            for j in (-1,1):yield from tube((x+i*.14,.351,j*.14),(x+i*.195,.025,j*.193),.037,.033,0xcf3020,4)

def parcels():
    yield from box(0,.826,-.68,.899,.048,.362,0xba8250)
    for s in (-1,1):
        x=s*.334
        for y in (.489,.725):
            yield from oval(x,y,-.659,.146,.132,.15,0x254521,10,5)
            for k in (-1,1):
                yield from box(x+k*.066,y,-.659,.013,.245,.282,0xb69b61)
            yield from box(x,y,-.667,.29,.018,.288,0xbfa769)
    yield from box(-.134,.928,-.68,.28,.172,.236,0x244327)
    for x in [-.221,-.069]:yield from box(x,.927,-.68,.013,.182,.247,0xe3c996)
    def p(v):return (.197+v[0]*.381,.853+v[1]*.384,-.724+v[2]*.38)
    for a,b,c,t in flowerpot():yield p(a),p(b),p(c),t

def courier():
    yield from profile([(.741,.182,.137,0),(.884,.178,.14,0),(1.012,.198,.151,-.01),
        (1.189,.214,.157,.009),(1.336,.237,.156,0),(1.404,.186,.11,0),(1.47,.086,.08,0)],0x789878,46,18,.035)
    yield from tube((0,1.408,0),(0,1.562,.002),.082,.06,0xb58365)
    yield from oval(0,1.358,-.129,.156,.12,.081,0x849d79)
    yield from head(1)
    yield from mark(oval(0,1.779,.011,.151,.127,.184,0xe9331e,18,8),120)
    yield from oval(0,1.728,.02,.151,.027,.188,0x271c18,16,4)
    for j in range(11):
        def band(i):return (0,1.752+.156*sin(i*.286),.012+.19*cos(i*.286))
        yield from tube(band(j),band(j+1),.014,.014,0xffd154,5)

def flat(w,d,h,mode,c):
    yield from quad((-w,h,-d),(-w,h,d),(w,h,d),(w,h,-d),(*rgb(c),mode))

def bake(add):
    for i,h in enumerate([7.5,4.,8.1,6.,3.6,7.6,4.4,6.6]):add('Nha'+str(i),house(i,h),1024)
    for name,geo in [('Mai',flowerpot()),('PhoTet',canopy()),('Chuc',banner(0)),('Cho',banner(7)),('Banh',cart()),('Qua',parcels()),('TetNam',courier())]:
        add(name,geo,2048)
    add('Lane',flat(4.12,35,.043,57,0x464345),512)
    add('Lan',flat(.5,.5,.045,58,0x64656b),2048)
    add('Dat',flat(122,122,-.024,51,0x7e895f),128)
    add('Toa',mark(box(0,1.55,0,1,3.1,1,0xc5a972),53),2048)
    add('Loc',box(0,.89,0,.385,.56,.079,0xcf1714),2048)
