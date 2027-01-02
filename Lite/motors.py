"""Vỏ xe theo tiết diện, kèm pháp tuyến liên tục cho sơn và kính."""
from math import sin,cos,pi,sqrt,atan2
from coast import box,tube,oval,rgb
from market import mark
from scenery import quad

def paint(color,n,gloss=1):
    x,y,z=n
    length=max(.0001,sqrt(x*x+y*y+z*z))
    light=(.54+.43*max(0,(x*.38+y*.816+z*.43)/length))*gloss
    code=100+round((1+y/length)*3)*16+round(atan2(x,z)*8/pi)%16
    return (*rgb(color,light),code)

def band(rings,color,n=24,metal=True):
    # z, ngang, tâm y, bán kính y, độ bo của thân.
    def rounded(v,p):return (-1 if v<0 else 1)*abs(v)**p
    def point(row,j):
        z,w,y,h,p=row
        a=j*2*pi/n
        return (w*rounded(sin(a),p),y+h*rounded(cos(a),p),z)
    def tint(i,j):
        z,w,y,h,p=rings[i]
        a=j*2*pi/n
        x=rounded(sin(a),2-p)/w
        v=rounded(cos(a),2-p)/h
        pa=point(rings[max(0,i-1)],j);pb=point(rings[min(len(rings)-1,i+1)],j)
        dz=max(.001,pb[2]-pa[2])
        normal=(x,v,-((pb[0]-pa[0])*x+(pb[1]-pa[1])*v)/dz)
        return paint(color,normal) if metal else rgb(color,.72+.24*cos(a))
    for i in range(len(rings)-1):
        for j in range(n):
            t=[(i,j),(i+1,j),(i+1,j+1),(i,j+1)]
            for ids in ((0,1,2),(0,2,3)):
                yield *(point(rings[t[k][0]],t[k][1]) for k in ids),tuple(tint(*t[k]) for k in ids)
    for i in [0,len(rings)-1]:
        z,w,y,h,p=rings[i]
        for j in range(n):
            yield (0,y,z),point(rings[i],j),point(rings[i],j+1),paint(color,(0,.16,1 if i else -1)) if metal else rgb(color,.78)

def wheel(x,z,r,side):
    def disc(a,b,u,v,col,n=18):
        yield from tube((x+a*side,r,z),(x+b*side,r,z),u,v,col,n)
    yield from disc(-.124,.069,r*.998,r,0x17191c,22)
    yield from disc(.069,.097,r,r*.918,0x23262a,22)
    yield from disc(.097,.108,r*.918,r*.694,0x202022,22)
    yield from disc(.108,.119,r*.723,r*.716,0xa7aeaf)
    yield from disc(.119,.121,r*.662,r*.662,0x20232a)
    yield from disc(.121,.137,r*.202,r*.201,0x82868d,9)
    for j in range(7):
        a=2*pi*j/7
        for k in (-1,1):
            start=(x+.139*side,r+.063*cos(a),z+.063*sin(a))
            end=(x+.133*side,r+r*.675*cos(a+k*.147),z+r*.675*sin(a+k*.147))
            yield from tube(start,end,.018,.013,0xc7c6bd,4)

def plate(z,y,w,bike=False):
    # Biển số hư cấu, vẽ trực tiếp trên hình học.
    h=.136 if not bike else .153
    yield from box(0,y,z,w+.018,h+.017,.019,0x13181c)
    yield from box(0,y,z-.011,w,h,.009,0xf1eee3)
    for row,digits in enumerate(['29','5268'] if bike else ['30A86528']):
        length=min(w*.86/len(digits),.056)
        ht=.057 if bike else .093
        for j,letter in enumerate(digits):
            x=(j-(len(digits)-1)/2)*length
            for seg in {'3':'abgcd','0':'abcdef','2':'abged','9':'abfgcd','5':'afgcd','8':'abcdefg','6':'afgcde','A':'abcefg'}[letter]:
                a=0 if seg in 'adg' else -1 if seg in 'fe' else 1
                b=1 if seg=='a' else -1 if seg=='d' else 0 if seg=='g' else .5 if seg in 'bf' else -.5
                u=x+a*length*.315
                v=y+b*ht*.5+((.5-row)*.071 if bike else 0)
                ww=.0036 if a else length*.359;hh=ht*.268 if a else .0036
                yield from quad((u-ww,v-hh,z-.017),(u+ww,v-hh,z-.017),(u+ww,v+hh,z-.017),(u-ww,v+hh,z-.017),(21,28,33))

def car(k, wheels=True):
    a=[1.604,2.362,2.269,2.39][k];w=[.857,.967,.915,.962][k]
    h=[1.626,1.686,1.446,1.789][k];roof=0xe1dfcf if k==0 else [0,0x10938e,0xc5c4bf,0xa9272b][k]
    col=0xffb632 if k==0 else roof
    glass=0x263746
    dark=0x202329
    hood=[1.016,1.01,.903,1.08][k]
    L=a*(.7 if k==0 else .643)
    wheelbase=a*(.62 if k==0 else .646)
    r=.337 if k!=2 else .307
    yield from band([(-a,.844*w,.63,.296,.48),(-a*.951,.976*w,.654,.379,.41),
        (-a*.79,w,.656,hood-.624,.356),(-a*.486,w*.998,.65,hood-.636,.36),
        (0,w*.98,.644,hood-.633,.321),(a*.631,w,.638,hood-.64,.38),
        (a*.874,w*.991,.625,hood-.673,.423),(a*.972,w*.91,.587,hood-.712,.537),
        (a,.773*w,.585,.211,.555)],col,32)
    yield from band([(-a-.022,w*.841,.382,.125,.411),(-a*.927,w,.39,.162,.38),
        (a*.896,w*.988,.39,.146,.428),(a+.014,w*.857,.407,.129,.434)],dark,18,False)
    # Mái, cột và kính liền khối, thu vào phía nóc.
    edge=-a*(.927 if k!=2 else .771)
    nose=a*(.6 if k==0 else .535)
    rear=-L*(1.12 if k==0 else .919)
    front=L*(.53 if k==0 else .36)
    yield from band([(edge,w*.873,hood-.026,.115,.35),(rear,w*.843,(h+hood)*.5-.021,(h-hood)*.5,.44),
        ((rear+front)*.5,w*.9,(h+hood)*.5-.053,(h-hood)*.5+.082,.494),
        (front,w*.865,(h+hood)*.5-.023,(h-hood)*.5,.413),(nose,w*.846,hood-.034,.095,.372)],glass,22)
    yield from band([(rear-.085,w*.691,h-.061,.035,.54),(rear+.076,w*.819,h-.042,.066,.53),
        ((rear+front)*.5,w*.791,h-.011,.061,.67),(front,w*.764,h-.058,.069,.58),
        (front+.112,w*.72,h-.097,.029,.55)],roof,20)
    for s in (-1,1):
        def frame(x,y,z,X,Y,Z,radius,color):
            yield from tube((s*x*w,y,z),(s*X*w,Y,Z),radius,radius,color,6)
        yield from frame(.92,hood-.05,edge,.768,h-.054,rear,.071,col)
        yield from frame(.916,hood-.039,nose,.763,h-.063,front,.044,col)
        yield from frame(.934,hood-.05,-a*.147,.807,h-.059,-a*.184,.068,dark)
        yield from frame(.932,hood-.04,edge,.932,hood-.059,nose,.019,0x999e99)
        yield from frame(.91,hood-.041,nose-.26,1.08,hood+.045,nose-.222,.036,dark)
        yield from oval(s*w*1.074,hood+.079,nose-.23,.128,.062,.093,col,10,4)
        yield from oval(s*w*1.074,hood+.08,nose-.295,.097,.042,.043,0x515a60,9,3)
        yield from box(s*w*.993,.386,0,.069,.107,wheelbase*1.58,dark)
        for dz in (-wheelbase,wheelbase):
            if wheels:yield from wheel(s*w*.949,dz,r,s)
            for j in range(8):
                def arch(t):
                    angle=t*pi/8
                    return (s*w*1.018,r+(r+.058)*sin(angle),dz+(r+.061)*cos(angle))
                yield from tube(arch(j),arch(j+1),.039,.039,dark,5)
        for z in (-a*.433,-a*.071):
            yield from box(s*w*.998,hood-.164,z,.029,.036,.214,0xabadab)
        yield from box(s*w*.991,.653,-a*.162,.014,.531,.01,0x393e45)
        for facing in (-1,1):
            z=(a+.023)*facing
            tail=facing==-1
            y=hood-(.202 if tail else .298)
            yield from box(s*w*.55,y,z,.51,.123,.034,0x291e23 if tail else dark)
            col1=0xc2150d if tail else 0xe2e9e9
            yield from mark(box(s*w*.594,y+.022,z+facing*.026,w*.408,.052,.015,col1),241 if tail else 242)
            yield from mark(tube((s*w*.4,y+.023,z+facing*.033),(0,y-.09,z+facing*.033),.013,.012,col1,5),241 if tail else 242)
    for k in range(4):yield from box(0,.366+k*.048,a+.017,1.25,.033,.048,0x0d0e12)
    yield from box(0,.403,-a-.032,w*1.61,.04,.037,0x8c9090)
    yield from plate(-a-.05,.599,.453)

def bike(k,original):
    for a,b,c,t in original:
        if max(a[2],b[2],c[2])<-.831 and .4<a[1]<.578:continue
        yield a,b,c,t
    color=[0xad2127,0x134298,0x186959,0xc65221,0xbbbcb9][k]
    yield from band([(-.861,.101,.694,.072,.82),(-.669,.223,.68,.123,.67),
                     (-.403,.221,.607,.173,.71),(-.125,.19,.616,.151,.697),
                     (.012,.114,.613,.109,.772)],color,14)
    yield from band([(-.817,.084,.819,.027,.81),(-.621,.203,.824,.058,.77),
                     (-.267,.181,.796,.059,.72),(.061,.155,.79,.059,.69),
                     (.171,.079,.746,.037,.82)],0x2c2523,14,False)
    if k!=2:
        yield from band([(.195,.142,1.087,.055,.63),(.372,.242,1.112,.102,.82),
                         (.494,.228,1.107,.113,.79),(.556,.132,1.097,.065,.68)],color,16)
        yield from mark(oval(0,1.099,.559,.139,.061,.028,0xece7d1,10,4),242)
    for s in (-1,1):
        yield from tube((s*.189,.36,-.035),(s*.163,.68,-.429),.017,.018,0x656969,6)
        yield from oval(s*.339,1.377,.369,.085,.053,.017,0x263a43,10,4)
        yield from tube((s*.287,1.11,.364),(s*.436,1.11,.366),.033,.032,0x222226,8)
        yield from oval(s*.14,.657,-.887,.079,.032,.027,0xef8a1e,8,4)
        yield from tube((s*.079,.719,-.712),(s*.143,.647,-.915),.015,.012,0x878782,5)
    yield from plate(-.917,.465,.229,True)
