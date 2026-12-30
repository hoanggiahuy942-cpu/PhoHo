"""Original low-poly seaside scenery and adult cast. All units are metres."""
from math import sin,cos,pi,sqrt
import random
tau=pi*2
def rgb(c,f=1):
    return tuple(min(255,round(((c>>k)&255)*f)) for k in (16,8,0))
def box(x,y,z,w,h,d,c):
    v=[(x+i*w*.5,y+j*h*.5,z+k*d*.5) for i in (-1,1) for j in (-1,1) for k in (-1,1)]
    for (a,b,e,g),f in zip([(0,1,3,2),(4,5,7,6),(0,4,6,2),(1,5,7,3),(2,3,7,6),(0,1,5,4)],[.8,.98,.68,1.13,.88,1]):
        yield v[a],v[b],v[e],rgb(c,f)
        yield v[e],v[g],v[a],rgb(c,f)
def oval(x,y,z,w,h,d,c,n=10,m=6):
    def p(i,j):
        a=i*tau/n;b=pi*(j/m-.5)
        return x+w*sin(a)*cos(b),y+h*sin(b),z+d*cos(a)*cos(b)
    for j in range(m):
        for i in range(n):
            a,b,e,f=p(i,j),p(i+1,j),p(i+1,j+1),p(i,j+1)
            color=rgb(c,.72+.32*j/m+.115*sin(i*tau/n))
            if j:yield a,b,e,color
            if j!=m-1:yield a,e,f,color
def tube(a,b,ra,rb,c,n=9):
    ax,ay,az=a;bx,by,bz=b
    dx,dy,dz=bx-ax,by-ay,bz-az
    length=sqrt(dx*dx+dz*dz+dy*dy) or 1
    t=sqrt(dx*dx+dz*dz)
    ex,ez=(dz/t,-dx/t) if t else (1,0)
    u=(dy*ez/length,(dz*ex-dx*ez)/length,-dy*ex/length)
    def p(x,y,z,r,i):
        l=cos(i*tau/n)*r;k=sin(i*tau/n)*r
        return x+l*ex+k*u[0],y+k*u[1],z+l*ez+k*u[2]
    for j in range(n):
        v=p(*a,ra,j);w=p(*b,rb,j);e=p(*a,ra,j+1);f=p(*b,rb,j+1)
        col=rgb(c,.86+.15*cos(j*tau/n))
        yield v,w,e,col
        yield w,e,f,col
        yield a,v,e,rgb(c,.7)
        yield b,w,f,rgb(c,1.06)
def sand():
    yield from box(0,-.16,-21,100,.70,58,0xecc591)
    # The adjacent plane meets the shallow water without z fighting.
    yield from box(0,.10,44,220,.056,220,0x329da1)
    rng=random.Random(24)
    for i in range(240):
        x,z=rng.uniform(-33,33),rng.uniform(-13,7.7)
        yield (x,.192,z),(x+rng.uniform(.03,.4),.192,z+.03),(x+.06,.192,z+.09),rgb(rng.choice((0xe1af7d,0xffddac)))
    for i in range(65):
        x=rng.uniform(-35,35)
        yield from box(x,.132,8+rng.random()*1.3,rng.random()*2+.17,.005,.076,0xffedd5)
def resort():
    rng=random.Random(43)
    # Palm crowns made of curved strips with a central ridge.
    for x,z in [(-6,1),(7,3),(-15,5),(16,6),(-28,2),(26,-1),(-13,-5),(15,-6),(-28,-8),(30,-9)]:
        h=rng.uniform(4.4,7.6);dx=rng.uniform(-1.3,1.3)
        for k in range(10):
            yield from tube((x+dx*(k/10)**2,.19+h*k/10,z),(x+dx*((k+1)/10)**2,.19+h*(k+1)/10,z),.195-k*.007,.17-k*.006,0x88543e,7)
        for i in range(12):
            a=i*tau/12+rng.random()*.3
            def leaf(t,d):
                r=t*(2.3+i%3*.46);s=d*.36*sin(t*pi)
                return x+dx+sin(a)*r+cos(a)*s,h+.19+sin(t*pi)*.65+(.83-i%4*.64)*t-.14*abs(d),z+cos(a)*r-sin(a)*s
            for k in range(6):
                for side in (-1,1):
                    t=k/6;u=t+.167
                    v,w,e,f=leaf(t,0),leaf(u,0),leaf(t,side),leaf(u,side)
                    col=rgb([0x186f56,0x328755,0x517d39,0x2b6a46][i%4],1+side*.13)
                    yield v,w,e,col
                    yield w,e,f,col
        for k in range(3):yield from oval(x+dx+.19*sin(2*k),h-.1,z+.19*cos(k*2),.16,.18,.16,0x805433,7,4)
    for i,(x,z) in enumerate([(-9,3),(9,1),(-17,-1),(20,4),(-22,3),(26,4),(-9,-7),(9,-7)]):
        hue=[0xeb474a,0x14a9ad,0xf78330,0x8a6cbe][i%4]
        yield from tube((x,.18,z),(x,2.84,z),.048,.035,0xb98a5d)
        def p(k,r,y):return x+r*sin(k*tau/16),y,z+r*cos(k*tau/16)
        for j in range(16):
            col=rgb(hue if j%2 else 0xfff0d6)
            yield p(0,0,2.9),p(j,1.8,2.27),p(j+1,1.8,2.27),col
            yield p(j,1.8,2.27),p(j+1,1.8,2.27),p(j+.5,1.8,2.04),col
        for j in (-1,1):
            yield from box(x+.65*j,.205,z+1.16,.86,.025,2.05,hue)
            for k in (-1,1):yield from box(x+.65*j,.219,z+1.16+k*.84,.86,.007,.08,0xfff1cc)
    for i in range(14):
        x=-34+i*5.3
        yield from box(x,1.55,-15,4.74,3,4,0x20918d if i%2 else 0xeb8356)
        yield from box(x,3.21,-15,5.05,.43,4.57,0x743a33)
        yield from box(x,1.32,-12.96,1.1,2.3,.15,0x483546)
        for j in (-1,1):yield from box(x+1.44*j,1.85,-12.96,.86,1.07,.14,0xffda8a)
    for i in range(17):
        yield from oval((-1 if i%2 else 1)*rng.uniform(21,53),-.33,42+rng.random()*21,8,rng.uniform(3.5,11),8,0x477268,8,5)
    for x in (-19,-8,0,9,20):
        yield from oval(x,.25,17,.27,.26,.27,0xff5328)
    for x,z in [(18,28),(-12,25),(34,39)]:
        yield from box(x,.45,z,3.4,.6,1,0xb15334)
        yield from tube((x,.6,z),(x,5.7,z),.047,.04,0x744a28)
        yield (x,5.6,z),(x,.84,z),(x-1.85,.84,z),rgb(0xffedcc)
        yield (x+.1,4.93,z),(x+.17,.9,z),(x+1.61,.9,z),rgb(0xf08347)
    # Lifeguard tower and beach volleyball court
    for i in (-1,1):
        for j in (-1,1):yield from box(-4+i*.74,1.26,-3+j*.71,.13,2.3,.13,0xcb6441)
    yield from box(-4,1.98,-3,2.39,.23,2.3,0xffe8c3)
    yield from box(-4,2.43,-3,1.95,.85,1.82,0xdc4843)
    yield from box(-4,3.18,-3,1.89,.66,1.77,0x345369)
    yield from box(-4,3.65,-3,2.36,.24,2.16,0xffda8e)
    for x in (-4.01,):
        yield from box(x,2.38,-2.05,.41,.12,.08,0xffffff)
        yield from box(x,2.38,-2.05,.12,.44,.08,0xffffff)
    for x in (11.5,16.5):yield from box(x,1.44,-2,.08,2.6,.08,0xffffff)
    for k in range(7):yield from box(14,1.63+k*.16,-2,5,.016,.02,0xffe7d0)
    for k in range(26):yield from box(11.5+.2*k,2.11,-2,.01,.96,.016,0x634346)
def body(female,col):
    # Adult beach attire. Torso positions match the walking skeleton.
    skin=0xd99565
    yield from tube((0,.87,0),(0,1.12,0),.174,.138,skin)
    yield from tube((0,1.1,0),(0,1.37,0),.14,.198,skin)
    yield from oval(0,1.34,0,.237,.108,.146,skin)
    yield from tube((0,1.37,0),(0,1.53,0),.085,.076,skin)
    yield from oval(0,1.602,.008,.149,.182,.153,skin)
    yield from oval(0,1.7,-.017,.161,.125,.158,0x302633)
    if female:
        yield from oval(0,1.61,-.108,.16,.186,.096,0x302633)
        yield from oval(0,1.785,-.098,.092,.09,.091,0x302633)
        yield from tube((0,1.224,0),(0,1.376,0),.179,.208,col,12)
        for i in [-1,1]:
            yield from tube((i*.147,1.32,.13),(i*.135,1.44,0),.021,.021,col,6)
        yield from tube((0,.808,0),(0,1.002,0),.192,.178,col)
    else:
        yield from tube((0,.78,0),(0,1.01,0),.196,.179,col)
        yield from tube((0,.979,0),(0,1.022,0),.182,.179,0xfff1db)
    for s in (-1,1):
        yield from box(s*.07,1.622,.144,.117,.061,.045,0x23364a)
        yield from box(s*.07,1.648,.17,.102,.008,.01,0x91e5e2)
    yield from box(0,1.626,.145,.07,.02,.02,0x33283a)
    yield from box(0,1.54,.144,.062,.01,.009,0x90332a)
def limb(arm):
    l=.61 if arm else .79
    w=.063 if arm else .084
    yield from tube((0,.03,0),(0,-l/2,0),w*1.16,w,0xd99565)
    yield from tube((0,-l/2,0),(0,-l,.042),w,w*.61,0xd99565)
    yield from oval(0,-l,.075,w,.065,.072 if arm else .12,0xd99565,8,5)
def bake(add):
    add('Sand',sand(),200);add('Resort',resort(),440)
    for i,c in enumerate((0xe85553,0x007d8c,0x683897,0x24729a)):
        add('Swim'+str(i),body(i%2==0,c),1024)
    add('ArmBeach',limb(True),1024);add('ArmFoot',limb(False),1024)
    add('Ball',oval(0,0,0,.18,.18,.18,0xffc12b),1024)
    add('Bag',box(0,0,0,.25,.26,.16,0x8d4430),1024)
    add('Phone',box(0,0,0,.09,.17,.03,0x182436),1024)
    add('Book',box(0,0,0,.41,.065,.25,0xe6ad6a),1024)
    add('Camera',box(0,0,0,.28,.18,.14,0x20303f),1024)
