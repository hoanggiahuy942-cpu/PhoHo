"""Mỗi cửa hàng ven hồ là một lưới tĩnh. Mặt tiền hướng về quảng trường."""
from coast import box, oval, tube
from market import mark
from math import sin, cos, tau

WOOD, IRON, GOLD, IVORY = 0x955736, 0x263436, 0xe3ae59, 0xffefd1
ACCENTS = [0x155347,0xd85c25,0x66324c,0x234457,0x8e272b,0x94371b]

def room(k):
    for a,b,c,col in building(k):
        yield a,b,c,(*col,72) if len(col)==3 else col

def building(k):
    a=ACCENTS[k]
    for i in range(16):
        yield from box((i-7.5)*.5,.034,-3.15,.494,.014,6.3,[0xc5ab86,0xd6bb96,0xc8ac89][i%3])
    yield from box(0,3.35,-3.14,8.25,.16,6.5,0xe2c292)
    yield from box(0,1.64,-6.24,8.02,3.3,.15,0xf8e4c1)
    for s in [-1,1]:
        yield from box(3.93*s,1.64,-3.1,.14,3.3,6.24,0xe2c48f)
        yield from box(3.82*s,.5,-3.1,.1,1.,6.24,a)
        yield from box(3.8*s,1.06,-3.1,.14,.055,6.24,GOLD)
        for j in range(5):
            yield from box(s*3.8,2.1,-.3-1.4*j,.1,2.28,.07,WOOD)
        for x in [s*3.88,s*1.38]:
            yield from box(x,1.56,0,.18,3.13,.23,WOOD)
            yield from box(x,.15,0,.25,.3,.3,IRON)
        yield from box(s*2.64,.39,0,2.52,.78,.14,a)
        yield from box(s*2.64,.82,0,2.64,.09,.26,WOOD)
        for i in range(4):
            yield from box(s*(1.9+.5*i),1.78,0,.054,1.9,.09,WOOD)
        for z in [-1.2,-4.55]:
            x=2.21*s
            yield from tube((x,3.32,z),(x,2.87,z),.016,.016,IRON,5)
            yield from tube((x,2.87,z),(x,2.66,z),.07,.32,WOOD)
            yield from mark(oval(x,2.65,z,.22,.071,.22,0xffc074,9,4),55)
    yield from box(0,3.11,.09,8.32,.82,.32,a)
    for y in [2.72,3.5]:
        yield from box(0,y,.25,8.33,.04,.047,GOLD)
    for i in range(21):
        x=(i-10)*.397
        color=a if i%2 else IVORY
        yield from box(x,2.65,.57,.397,.068,1.26,color)
        yield from box(x,2.54,1.18,.397,.18,.068,color)
    # Đèn lồng có tua, lam gỗ và đường chỉ vàng bên hiên.
    for side in [-1,1]:
        x=3.44*side
        yield from tube((x,2.65,.83),(x,2.28,.83),.012,.012,IRON,5)
        yield from mark(oval(x,2.105,.83,.184,.233,.184,0xf46721,12,7),55)
        for y in [2.32,1.89]:
            yield from tube((x,y,.83),(x,y+.052,.83),.08,.08,GOLD)
        yield from tube((x,1.89,.83),(x,1.71,.83),.017,.045,0xb22318,6)
        for j in range(5):
            yield from box(side*(1.72+j*.46),.41,.09,.038,.64,.028,GOLD)
        # Tủ trưng bày ở hai bên cửa.
        for j in range(3):
            u=side*(2.+j*.52)
            if k in (0,5,1):
                yield from tube((u,.87,0),(u,1.01,0),.09,.132,WOOD,8)
                for r in range(6):
                    ang=tau*r/6
                    yield from tube((u,.99,0),(u+sin(ang)*.144,1.21+.11*cos(r*5),cos(ang)*.14),.035,.003,0x507744,4)
            else:
                yield from box(u,.99,0,.37,.25,.21,IVORY)
                yield from box(u,1.,.112,.18,.06,.012,a)
    for i in range(12):
        x=-3.52+i*.64
        yield from box(x,1.42,-6.1,.55,2.83,.065,0x976544 if i%2 else 0x835538)
    # Quầy, kệ, lọ gốm và hộp hàng
    yield from box(0,.49,-4.51,5.45,.95,.82,a)
    yield from box(0,.995,-4.51,5.58,.1,.95,IVORY)
    for x in range(-13,14):
        yield from box(x*.2,.51,-4.084,.024,.84,.025,GOLD)
    for j in range(2):
        y=1.48+.62*j
        yield from box(0,y,-5.97,5.83,.07,.37,IRON)
        for i in range(12):
            x=-2.62+i*.48
            yield from box(x,y+.19,-5.93,.24,.31,.22,[a,GOLD,IVORY,0x47817a][(i+j)%4])
            yield from box(x,y+.18,-5.802,.16,.065,.016,IVORY)
    if k in (0,5):
        for x in (-1.92,1.92):
            yield from box(x,.77,-3.,1.48,.085,.91,WOOD)
            for s in (-1,1):
                z=-3.+.82*s
                for d in (-1,1):
                    yield from box(x+.58*s,.4,-3.+.34*d,.077,.74,.075,IRON)
                yield from box(x,.47,z,.54,.08,.47,a)
                for d in (-1,1):
                    yield from box(x+.205*d,.42,z+.17*s,.05,.8,.06,WOOD)
                    yield from box(x+.205*d,.23,z-.17*s,.05,.46,.06,WOOD)
                yield from box(x,.81,z+.2*s,.51,.27,.055,WOOD)
            for i in range(3):
                yield from tube((x+.49,.81,-2.85-.13*i),(x+.49,1.03,-2.85-.13*i),.05,.038,[0xb93926,GOLD,IVORY][i],7)
    if k==1:
        for i in range(5):
            x=(i-2)*1.03
            yield from box(x,1.12,-4.45,.98,.16,.71,WOOD)
            for j in range(12):
                yield from oval(x+(j%4-1.5)*.19,1.26+.035*sin(j),-4.44+(j//4-1)*.18,.098,.11,.107,
                                [0xea8632,0xeac345,0x9db438,0xc83427,0x438947][i],6,4)
    if k==2:
        for s in [-1,1]:
            yield from box(3.18*s,1.92,-2.47,.047,.047,2.38,IRON)
            for i in range(7):
                z=-1.5-i*.32
                color=[0x387d75,IVORY,0x283e66,0xb3473c,0xc7a752][i%5]
                yield from box(3.18*s,1.43,z,.53,.78,.09,color)
                yield from box(3.18*s,1.67,z,.78,.21,.089,color)
                yield from box(3.18*s,1.86,z,.18,.14,.06,IVORY)
    if k==3:
        for j in range(3):
            yield from box(j-1.,1.26,-4.4,.096,.43,.107,IRON)
            yield from box(j-1.,1.49,-4.4,.4+j*.18,.13,.105,IRON)
            yield from box(j-1.12,1.34,-4.4,.12,.2,.095,WOOD)
    if k==4:
        yield from box(-2.06,1.45,-5.74,2.2,2.8,.5,IRON)
        for r,z,col in [(1.,-5.47,0xa9b3ad),(.86,-5.36,0x555c61),(.32,-5.29,GOLD)]:
            yield from tube((-2.06,1.46,z),(-2.06,1.46,z+.095),r,r,col,18)
        for i in range(8):
            v=i*tau/8
            yield from tube((-2.06,1.46,-5.16),(-2.06+.58*cos(v),1.46+.58*sin(v),-5.16),.029,.029,IRON,5)
        for i in range(4):
            yield from box(-1.+.34*i,1.125,-4.43,.27,.15,.19,GOLD)

def meal(k):
    yield from tube((0,0,0),(0,.138,0),.086,.172,IVORY,16)
    yield from tube((0,.137,0),(0,.146,0),.162,.162,[0xd58b35,0xeff0cb,0x8b3921][k],16)
    for i in range(12):
        yield from oval(.109*sin(i*3.),.155,.096*cos(i),.033,.017,.036,[0x73a22d,0xb84824,0xffdc8e][i%3],5,3)
    for x in [.19,.22]:
        yield from tube((x,.01,-.16),(x,.01,.16),.008,.006,WOOD,6)

def loot():
    yield from box(0,1.095,-.219,.367,.402,.18,0x3c5148)
    yield from box(0,1.2,-.316,.361,.095,.019,0x674d32)
    for x in [-.14,.14]:
        yield from box(x,1.12,-.328,.037,.346,.015,0x322b27)
        yield from box(x,1.17,-.34,.03,.047,.014,GOLD)

def specs():
    for s in [-1,1]:
        for i in range(14):
            def p(j):
                a=tau*j/14
                return s*(.034+.031*cos(a)),1.621+.021*sin(a),.136-.011*cos(a)
            yield from tube(p(i),p(i+1),.0023,.0023,IRON,4)
        yield from tube(p(0),(s*.088,1.615,.007),.002,.0023,IRON,4)
    yield from box(0,1.625,.144,.018,.004,.004,IRON)

def entries():
    return [('Riverside'+str(k),room(k)) for k in range(6)]+[('Meal'+str(i),meal(i)) for i in range(3)]+[('Loot',loot()),('Specs',specs()),('Bun',oval(0,1.667,-.102,.071,.069,.069,0x231716,14,9))]
