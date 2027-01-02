"""Trang phục cho người đi bộ. Tất cả số đo theo mét, +Z ra phía trước.
Tâm mắt, vai, hông, đầu gối và cổ chân từ nhóm joint-* của HM08.
Không gọi Python hoặc chỉnh đỉnh trên CPU của điện thoại.
"""
from math import sin, cos, tau
from cast import skull, profile
from coast import tube, oval, rgb
from market import mark
from scenery import quad

def remap(y, values):
    for (l,a),(h,b) in zip(values,values[1:]):
        if y<=h:return a+(b-a)*(y-l)/(h-l)
    return b+y-h

def transform(geo,fit):
    for a,b,c,t in geo:
        yield fit(*a),fit(*b),fit(*c),t

def face(f):
    dy=-.090 if f else .022
    yield from profile([(1.409+dy,.079,.078,.009),(1.458+dy,.057,.061,.014),
                        (1.532+dy,.056,.064,.033)],0xcd916e,47,20)
    for a,b,c,t in skull('FaceF' if f else 'FaceM'):
        if t[0][-1]==69:continue  # Tóc thay riêng
        def fit(v):
            x,y,z=v
            k=max(0,min(1,(1.51-y)/.1))
            return x*(1.-.38*k),y+dy+.012*k,z*(1.-.34*k)
        yield fit(a),fit(b),fit(c),t

def hair(name,f):
    def fit(x,y,z):
        # Đẩy phần tóc dài ra sau vai thay vì cắt xuyên lưng.
        w=max(0,min(1,(1.53-y)*7))
        return x,y+(-.090 if f else .022),z-w*.094
    yield from transform(skull(name),fit)

def garment(f,style):
    # Sơ mi, polo viền, cổ đứng có nút tết và áo khoác chàm.
    sy=1.301 if f else 1.389
    hy=.838 if f else .922
    edge=hy-[.038,.022,.086,.009][style]
    jacket=style==3
    piping=0xe7ce97 if style==2 else 0xf3ebd8
    width=.184 if f else .211
    waist=.148 if f else .182
    fit=.013 if jacket else 0.
    rows=[(edge,.221,.151,-.004),(edge+.012,.22,.15,-.004),
          (hy+.09,.195,.135,-.005),(sy-.24,waist,.107,-.005),
          (sy-.18,width*.88,.119,0),(sy-.115,width*.97,.148 if f else .136,.018 if f else .006),
          (sy-.055,width,.141 if f else .136,.01),(sy+.005,width+.01,.119,0),
          (sy+.043,width-.016,.105,-.005),(sy+.073,.119,.089,-.006),
          (sy+.086,.072,.069,.003)]
    rows=[(y,w+fit,d+fit,z) for y,w,d,z in rows]
    yield from profile(rows,0xfffdf9,40,28,.012)
    if style in (0,1):
        yield from profile([(sy+.068,.105,.099,0),(sy+.098,.083,.085,0)],0xfcf6ee,40,24)
        for s in [-1,1]:
            yield (s*.105,sy+.072,.024),(s*.069,sy-.018,.147),(0,sy+.066,.108),(*rgb(piping),0) if style else (177,172,165,40)
    else:
        yield from profile([(sy+.068,.104,.098,0),(sy+.116,.084,.081,0)],0xfaf7f1,40,24)
        yield from profile([(sy+.109,.089,.085,0),(sy+.116,.086,.082,0)],piping,0,24)
    if style in (1,2,3):
        y,w,d,z=rows[0]
        yield from profile([(y,w+.005,d+.005,z),(y+(.026 if jacket else .008),w+.005,d+.005,z)],0x282f41 if jacket else piping,0,28)
    # Nẹp áo và khuy theo đường cong thân, không lơ lửng khi bước đi.
    line=[(y,z+d+.005) for y,w,d,z in rows[:-1]]
    for i,((y,a),(h,b)) in enumerate(zip(line,line[1:])):
        if style==1 and i<6:continue
        w=.006 if not jacket else .013
        yield from quad((-w,y,a),(w,y,a),(w,h,b),(-w,h,b), (40,42,52,0) if jacket else (186,182,173,40))
        if jacket:
            yield from tube((0,y,a+.001),(0,h,b+.001),.002,.002,0xbcb3a3,5)
    for i in range(1 if jacket else 2 if style==1 else 5):
        y=sy+.034-i*.087
        z=remap(y,line)+.004
        yield from oval(0,y,z,.006,.007,.004,piping,8,4)
        if style==2:
            for s in [-1,1]:
                yield from tube((0,y,z),(s*.03,y+.003,z-.005),.0025,.0025,piping,5)
    if style==2:
        # Cành đào thêu trên ngực
        for j in range(6):
            x=.069+.011*j
            y=sy-.145+.024*j
            z=remap(y,[(a,c+d*(max(0.,1.-(x/b)**2)**.5)) for a,b,d,c in rows])+.005
            for k in range(5):
                a=tau*k/5
                yield from oval(x+.008*sin(a),y+.008*cos(a),z,.005,.006,.003,piping if j%2 else 0xf3aaa1,5,3)

def arm(f,left,style):
    from quay import sleeve
    elbow=.25 if f else .269
    wrist=.49 if f else .54
    k=.84 if f else .96
    cuff=[.208,.185,wrist-.021,wrist-.033][style]
    def fit(x,y,z):
        return x*k,remap(y,[(-.71,-wrist-.17),(-.54,-wrist),(-.30,-elbow),(0.,0.)]),z*k
    # Căn lại phần thịt khuỷu ở trục xoay, giữ đường cong các ngón tay.
    def skin(x,y,z):
        curl=max(0,min(1,(-y-.665)*7))
        z+=max(0,-y-.48)*.21
        z-=max(0,min(1,(y+.36)*10))*(.38*z+.012)
        return fit(x-.061*curl**2,y*.91+.026*curl**2,z)
    yield from transform(skull('Forearm'),skin)
    for a,b,c,t in transform(sleeve(left),fit) if left else []:
        ink=t[0] if isinstance(t[0],tuple) else t
        if ink[-1]!=47 and (left and max(a[1],b[1],c[1])<-.43):
            yield a,b,c,t
    rows=[(-cuff,.064,.07,.011)]
    if style>=2:
        rows=[(-cuff,.044,.057,-.014),(-cuff+.053,.054,.061,-.012),
              (-elbow-.082,.065,.074,0),(-elbow,.065,.077,.012),(-elbow+.04,.073,.086,.012)]
    rows.extend([(-.143,.074,.085,.012),(-.072,.08,.099,0),(-.009,.079,.101,0),
                 (.025,.066,.082,0),(.047,.044,.058,0),(.056,.012,.02,0)])
    yield from profile([(y,w*k,d*k,z) for y,w,d,z in rows],0xfffcfa,40,22,.014)
    y,w,d,z=rows[0]
    yield from profile([(y-.002,(w+.003)*k,(d+.003)*k,z),(y+.013,(w+.007)*k,(d+.006)*k,z)],
                       [0x444451,0xece8db,0xe5c58b,0x242733][style],0,22)

def leg(f):
    hy,knee,ankle=(.838,.461,.07) if f else (.922,.494,.072)
    def fit(x,y,z):
        waist=max(0,min(1,(y+.16)*8))
        x=x*(1.01 if f else .97)-waist*.012
        z*=1.-.32*waist
        return x,remap(y,[(-.835,-hy),(-.744,ankle-hy+.017),(-.397,knee-hy),(0,0),(.19,.081)]),z
    for a,b,c,t in transform(skull('DenimF' if f else 'DenimM'),fit):
        yield a,b,c,tuple((r,g,b,74) for r,g,b,m in t)
    # Không kéo dài giày khi thay độ dài cẳng chân.
    k=.91 if f else 1.
    def shoe(x,y,z):
        sock=max(0,min(1,(y+.75)*17))
        return x*k*(1.-.4*sock), (y+.835)*k-hy, z*k*(1.-.36*sock)
    for a,b,c,t in transform(skull('Trainer'),shoe):
        yield a,b,c,tuple((min(255,r+82),min(255,g+82),min(255,b+80),46) for r,g,b,m in t)

def entries():
    for f,code in enumerate('MF'):
        yield 'Portrait'+code,face(f)
        yield 'LegFit'+code,leg(f)
        for i in range(4):
            tag=code+str(i)
            yield 'Hair'+tag,hair('Hair'+tag,f)
            yield 'Coat'+tag,garment(f,i)
            for side in 'LR':
                yield 'Sleeve'+tag+side,arm(f,side=='L',i)
