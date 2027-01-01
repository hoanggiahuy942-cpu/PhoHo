"""Đầu MakeHuman đã nướng và trang phục theo khớp chuyển động trong Frame."""
from pathlib import Path
import math,random,struct
from coast import box,tube,oval,rgb
from market import mark

def skull(label):
    buf=(Path(__file__).parent.parent/'Art/Faces'/(label+'.bin')).read_bytes()
    assert len(buf)%30==0 and len(buf)>0
    data=iter(struct.iter_unpack('<hhhBBBB',buf))
    for tri in zip(data,data,data):
        yield *(tuple(x/2048 for x in v[:3]) for v in tri),tuple(v[3:] for v in tri)

def profile(rows,color,flag=0,sides=14,crease=.0):
    def pt(r,j):
        y,w,d,z=r
        a=math.tau*j/sides
        k=1+crease*math.sin(5*a+y*26)
        return (w*math.sin(a)*k,y,d*math.cos(a)*k+z)
    def shade(r,j):
        a=math.tau*j/sides
        f=.81+.115*math.sin(a)+.085*math.cos(a)+crease*math.cos(5*a+26*r[0])*1.5
        return (*rgb(color,f),flag)
    for a,b in zip(rows,rows[1:]):
        for j in range(sides):
            vs=(pt(a,j),pt(b,j),pt(b,j+1),pt(a,j+1))
            t=(shade(a,j),shade(b,j),shade(b,j+1),shade(a,j+1))
            for ids in [(0,1,2),(2,3,0)]:yield *(vs[i] for i in ids),tuple(t[i] for i in ids)

def head(kind):
    girl=kind==0
    yield from skull('Nam' if kind==4 else 'Woman' if girl else 'Man')
    pupil=.033 if girl else .036
    y=1.659;z=.095 if girl else .101
    for i in (-1,1):
        x=pupil*i
        yield from oval(x,y,z,.021,.014,.024,0xb9a895,10,6)
        yield from oval(x,y,z+.024,.006,.006,.0025,0x211d18,8,4)
        if kind==4:
            yield from oval(x+.002,y+.003,z+.026,.0014,.0013,.001,0xf8f0de,6,3)
        yield from tube((i*.016,1.676,z+.035),(i*.045,1.681,z+.032),.0022,.0032,0x38271c,5)
        yield from tube((i*.045,1.681,z+.032),(i*.062,1.674,z+.021),.0032,.001,0x38271c,5)
    if kind==4:
        for i in (-1,1):
            yield from oval(.044*i,1.655,.146,.045,.031,.009,0xae884a,13,6)
            yield from oval(.044*i,1.655,.15,.042,.028,.008,0x18242b,14,6)
            yield from tube((i*.079,1.666,.142),(i*.092,1.648,.014),.004,.004,0x655137,6)
            yield from tube((i*.021,1.673,.157),(i*.055,1.67,.156),.0015,.0015,0x779098,5)
        yield from tube((-.026,1.668,.146),(.026,1.668,.146),.003,.003,0x9e7138,6)
    hair=0x211d1c if not girl else 0x2d2221
    yield from oval(0,1.714,-.021,.098,.096,.118,hair,16,7)
    for i in (-1,1):
        yield from oval(.081*i,1.696,.018,.016,.044,.05,hair,8,5)
    if girl:
        yield from oval(0,1.748,-.129,.073,.069,.075,hair,11,6)
        yield from oval(0,1.64,-.085,.087,.105,.067,hair,10,5)
    if kind in (1,4):
        rng=random.Random(29)
        for j in range(20 if kind==4 else 6):
            x=rng.uniform(-.076,.076)
            height=1.753+.022*math.cos(x*20)
            yield from oval(x,height,.038+rng.uniform(-.019,.04),.034,.046,.045,
                            rng.choice([0x211c1a,0x312a26,0x292527]),7,4)
        for j in range(10):
            x=(j-5)*.013
            yield from tube((x,1.762,.079),(x+.032,1.7+.018*math.cos(x*30),.111),
                            .019,.001,hair,6)
    elif kind==2:
        yield from tube((0,1.752,0),(0,1.965,0),.313,.017,0xcfa256,20)
        yield from tube((0,1.743,0),(0,1.755,0),.317,.317,0xf2d49d,20)
        for i in (-1,1):
            yield from tube((i*.175,1.75,0),(i*.04,1.514,.058),.007,.007,0x90414c,6)
    elif kind==3:
        yield from mark(oval(0,1.744,-.017,.132,.131,.148,0xe7e7e1,14,7),40)
        yield from box(0,1.697,.133,.183,.014,.109,0x222933)

def adult(kind):
    w=.172 if kind==0 else .194
    if kind==0:yield from skull("TopF")
    else:
        yield from profile([(.77,.189,.109,0),(.86,.19,.125,0),(.953,w*.95,.111,-.004),
            (1.049,w*.96,.124,0),(1.14,w,.127,.003),(1.23,.205,.139,.014),
            (1.328,.226,.126,.001),(1.378,.203,.112,0),(1.416,.115,.093,.001),
            (1.429,.075,.069,.004)],0xefeae5,40,18,.029)
    yield from profile([(1.39,.082,.072,.006),(1.463,.062,.058,-.009),(1.562,.055,.055,-.015)],0xd19772,47)
    yield from profile([(1.401,.101,.086,0),(1.435,.086,.075,0)],0xc3b8ac,40)
    if kind==2:
        yield from box(0,1.123,.14,.291,.506,.026,0x263b37)
        yield from box(0,1.059,.16,.22,.139,.024,0x48605a)
        for k in (-1,1):yield from tube((k*.103,1.304,.13),(k*.119,1.425,0),.016,.014,0x263b37,5)
    yield from head(kind)

def arm():
    yield from profile([(-.226,.078,.079,0),(-.16,.075,.08,0),(-.082,.079,.089,0),
        (.012,.082,.091,0),(.059,.064,.065,0),(.081,.012,.017,0)],0xeee7e1,40,12,.018)
    yield from profile([(-.552,.032,.038,.052),(-.47,.04,.041,.022),(-.37,.053,.061,-.004),
        (-.29,.051,.053,-.018),(-.205,.064,.068,0)],0xd6986f,47,10)
    yield from oval(0,-.591,.066,.035,.071,.051,0xc48d6a,8,5)
    yield from oval(0,-.59,.106,.018,.045,.019,0xd29875,7,3)

def leg():
    yield from profile([(-.744,.062,.07,0),(-.694,.07,.086,0),(-.63,.062,.073,-.013),
        (-.54,.074,.09,-.021),(-.45,.079,.081,-.007),(-.39,.076,.088,.01),(-.32,.081,.094,.007),
        (-.15,.093,.111,0),(.039,.098,.122,0)],0x354053,46,11,.038)
    yield from box(0,-.804,.046,.137,.044,.28,0xb4aba0)
    yield from oval(0,-.766,.051,.073,.051,.143,0x332e2d,10,4)
    yield from oval(0,-.73,-.012,.071,.059,.091,0x443734,9,3)

def hero(geometry):
    yield from skull('TopM')
    yield from profile([(1.31,.116,.087,.022),(1.41,.091,.081,0),(1.474,.065,.064,-.006),(1.58,.061,.061,-.01)],0xcd9371,47)
    yield from head(4)

def hero_arm(geometry,watch=True):
    yield from profile([(-.222,.068,.069,0),(-.18,.072,.079,0),(-.08,.076,.082,0),
                        (.012,.079,.09,0),(.059,.063,.064,0),(.079,.011,.01,0)],0x20645e,46,15,.018)
    yield from profile([(-.566,.032,.034,.044),(-.482,.037,.042,.032),(-.404,.046,.052,.003),
                        (-.336,.056,.06,-.008),(-.277,.049,.049,-.01),(-.18,.062,.066,0)],0xffc18d,47)
    if watch:
        yield from profile([(-.55,.04,.044,.042),(-.536,.042,.045,.04),(-.517,.04,.045,.039)],0x20252e,46)
        yield from oval(0,-.533,.085,.028,.029,.007,0xac9762,12,5)
        yield from oval(0,-.533,.089,.024,.024,.005,0x27303a,10,5)
    yield from mark(oval(0,-.59,.051,.029,.055,.049,0xe1aa82,11,6),47)
    for j in range(4):
        start=(0,-.608,.026+.019*j)
        tip=(.005,-.687+.017*abs(1.9-j),.041+.018*j)
        yield from mark(tube(start,tip,.012,.008,0xf0b38b,7),47)
        yield from mark(oval(*tip,.008,.012,.008,0xeaad85,6,4),47)
    yield from mark(tube((0,-.562,.077),(.009,-.622,.11),.015,.01,0xfab18c,8),47)


def bake(add):
    for k in range(4):add('Resident'+str(k),adult(k),2048)
    add('Leg',leg(),2048)
    add('LegNam',jeans(False,False),2048)
    add('LegDenim',jeans(False,True),2048)
    add('LegWoman',jeans(True,True),2048)
    add('RideLegNam',bent(),2048)
    add('TetLeg',bent(),2048)
    add('TetArm',winter(),2048)
    add('Arm',arm(),2048)

def riding_leg(main):
    # Hông và đầu gối gập lại theo tư thế ngồi, gót nằm cạnh gác chân.
    pants=0xbf9c71 if main else 0x273247
    yield from tube((0,0,0),(0,-.17,.32),.102,.077,pants,10)
    yield from oval(0,-.18,.308,.079,.088,.082,pants,9,4)
    yield from tube((0,-.19,.304),(0,-.556,.142),.069,.044,0xc28e6c if main else pants,10)
    yield from oval(0,-.572,.191,.077,.063,.145,0xe3ddcb if main else 0x292326,10,5)
    yield from box(0,-.611,.192,.142,.036,.261,0x29282b)

def riding_arm(main):
    base=0x09656a if main else 0xece4dc
    yield from mark(tube((0,.02,0),(0,-.156,.116),.078,.073,base,9),46 if main else 40)
    yield from oval(0,.021,0,.073,.061,.073,base,9,4)
    yield from tube((0,-.152,.116),(0,-.262,.223),.066,.05,0xcb9469,9)
    yield from tube((0,-.262,.223),(0,-.275,.49),.057,.035,0xd9a17a,9)
    yield from oval(0,-.278,.534,.045,.041,.073,0xc99470,8,5)

def jeans(female,lod):
    yield from skull("DenimF" if female else "DenimM")
    if lod:
        yield from oval(0,-.769,.055,.072,.068,.141,0x483f38,10,5)
        yield from oval(0,-.807,.054,.075,.025,.144,0xc4b9a8,10,4)
    else:yield from skull('Trainer')

def bent():
    # Uốn quần theo đùi và ống chân, chuyển tiếp mềm quanh đầu gối.
    def bend(v):
        x,y,z=v
        w=max(0,min(1,(-y-.29)/.14))
        return (x*.89,(1-w)*(.51*y+.86*z)+w*(-.183+.904*(y+.36)-.43*z),
                (1-w)*(-.86*y+.51*z)+w*(.31+.43*(y+.36)+.904*z))
    for a,b,c,t in jeans(False,False):
        yield bend(a),bend(b),bend(c),t

def winter():
    pts=[(0,.03,0),(0,-.13,.106),(0,-.252,.217),(0,-.267,.326),(0,-.275,.475)]
    radii=[.085,.086,.077,.074,.052]
    for a,b,u,v in zip(pts,pts[1:],radii,radii[1:]):
        yield from mark(tube(a,b,u,v,0x80997b,13),46)
        yield from mark(oval(*a,u,.87*u,u,0x779374,11,5),46)
    yield from mark(tube((0,-.272,.439),pts[-1],.055,.054,0x526c53,13),46)
    yield from oval(0,-.278,.527,.047,.041,.074,0xc99470,10,6)
    for j in range(4):
        yield from tube((.029-j*.019,-.266,.558),(.029-j*.019,-.313,.566),.011,.009,0xc99470,5)
