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
    yield from mark(tube((0,.832,0),(0,1.389,0),.17,.21,0xd9d7cb,7),40)
    yield from oval(0,1.576,0,.117,.161,.116,0xbc8968,7,4)
    yield from oval(0,1.674,-.021,.126,.103,.125,0x271e1e,6,3)
    for s in (-1,1):
        yield from tube((s*.091,.886,0),(s*.105,.091,0),.092,.065,0x283545,5)
        yield from box(s*.105,.073,.025,.125,.107,.25,0x242029)
        yield from tube((s*.202,1.334,0),(s*.236,.789,.045),.07,.043,0xbc8967,5)

def vehicle(bike):
    from motors import band
    if bike:
        yield from oval(0,.598,0,.228,.265,.84,0x384359,9,4)
        yield from mark(tube((0,.837,-.16),(0,1.42,-.05),.156,.219,0xbfbfbd,7),40)
        yield from oval(0,1.6,-.062,.141,.19,.151,0x37373c,8,4)
        for t in (-1,1):
            yield from tube((-.06,.298,t*.61),(.06,.298,t*.61),.287,.287,0x1e2731,9)
    else:
        yield from band([(-2.2,.75,.623,.31,.471),(-1.86,.941,.668,.413,.419),
                         (1.837,.941,.629,.399,.41),(2.2,.747,.576,.291,.46)],0x428d91,12)
        yield from band([(-1.89,.74,1.06,.186,.5),(-1.156,.795,1.305,.38,.439),
                         (.604,.795,1.305,.38,.437),(1.524,.765,1.04,.114,.45)],0x243544,12)
        for t in (-1,1):
            yield from tube((-.939,.331,t*1.386),(.939,.331,t*1.386),.332,.332,0x1d2125,9)

def bake(add):
    for i in range(3):add('Stand'+str(i),stall(i),512)
    add('WalkerFar',person(),512)
    add('Fallen',(((a[0],.25+a[2],a[1]-.8),(b[0],.25+b[2],b[1]-.8),(c[0],.25+c[2],c[1]-.8),t) for a,b,c,t in person()),512)
    add('MotoFar',vehicle(True),512)
    add('AutoFar',vehicle(False),512)
