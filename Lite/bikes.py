"""Xe số và tay ga cho bản Android. Dựng ngoại tuyến, không cần ảnh khi chạy.

Bản vẽ cạnh dùng trục u về đầu xe và v từ trên xuống. Kích thước ngang
là nửa bề rộng tính bằng mm. Hệ game dùng mét, trục Z về trước, Y lên.
"""
from math import sin,cos,tau,pi
from coast import rgb,tube,oval
from motors import band,paint,plate
from scenery import quad
from market import mark

BLACK=0x17191d
DARK=0x272930
GREY=0x45484d
ALLOY=0xc0c4c8
STEEL=0x83878d
SHINE=0xe5e5e3
RED=0xc01328
BLUE=0x069cce

def lathe(y,z,profile,steps):
    # Mỗi vòng gồm vị trí dọc trục bánh, bán kính và màu bề mặt.
    def point(row,j):
        a=j*tau/steps
        return row[0],y+cos(a)*row[1],z+sin(a)*row[1]
    for row,nxt in zip(profile,profile[1:]):
        for j in range(steps):
            light=.82+.18*cos((j+.5)*tau/steps)
            yield from quad(point(row,j),point(nxt,j),point(nxt,j+1),point(row,j+1),rgb(row[2],light))

def wheel(air,rear=False,low=False):
    # Lốp rỗng, vành, moay-ơ. Tâm tại gốc để quay độc lập với vỏ xe.
    r=.264 if air else .286
    w=(.05 if rear else .044) if air else (.037 if rear else .032)
    a=.181 if air else .222
    n=16 if low else 40
    profile=[(-w,a,0x262529),(-w,r-.021,0x1a1b20),(-.49*w,r-.002,0x101114),
             (.49*w,r,0x17181c),(w,r-.021,0x24252a),(w,a,BLACK)]
    if not low:
        profile.insert(1,(-w*1.05,r-.034,0x36373b))
        profile.insert(-1,(w*1.05,r-.034,0x36373b))
    yield from lathe(0,0,profile,n)
    rim=0x393d43 if air else SHINE
    yield from lathe(0,0,[(-w,a,STEEL if not air else BLACK),(-w,a-.006,rim),
        (-w*.64,a-.015,0x303339 if air else STEEL),(w*.64,a-.015,rim),
        (w,a-.006,rim),(w,a+.002,BLACK)],n)
    hub=.045 if air else .068
    yield from tube((-.054,0,0),(.054,0,0),hub,hub,GREY if air else ALLOY,8 if low else 16)
    if air:
        # Chấu đúc gấp cạnh, vát lệch theo chiều quay.
        for k in range(5):
            def p(x,radius,off):
                t=tau*k/5+off
                return x,radius*cos(t),radius*sin(t)
            for side in (-1,1):
                x=side*.024
                yield from quad(p(x,.03,-.46),p(x,.042,.37),p(x,a-.01,.24),p(x,a-.011,.051),rgb(0x34383d))
                yield from quad(p(x,.03,-.46),p(x,a-.011,.051),p(0,a-.011,.00),p(0,.03,-.58),rgb(0x17191c))
                yield from quad(p(x,.042,.37),p(x,a-.01,.24),p(0,a-.01,.265),p(0,.042,.43),rgb(0x636566))
        if not rear and not low:
            yield from lathe(0,0,[(.036,.061,GREY),(.036,.081,ALLOY),(.038,.104,STEEL),(.031,.104,STEEL),(.031,.061,BLACK)],32)
            for i in range(28):
                t=i*tau/28
                def pt(a,r):return (.039,r*cos(a),r*sin(a))
                yield from quad(pt(t,.09),pt(t+.07,.09),pt(t+.07,.097),pt(t,.097),rgb(0x43464b))
            for i in range(6):
                t=i*tau/6
                yield from tube((.036,.025*cos(t),.025*sin(t)),(.036,.076*cos(t+.18),.076*sin(t+.18)),.01,.012,STEEL,4)
    else:
        # Hai dãy căm bắt chéo, dùng lăng trụ tam giác bỏ nắp.
        for j in range(16 if low else 36):
            t=j*tau/(16 if low else 36)
            s=1 if j%2 else -1
            u=t+(.58 if j%4<2 else -.58)
            def spoke(v):
                return (v[0],cos(v[2])*v[1],sin(v[2])*v[1])
            b=spoke((s*.035,.055,u));c=spoke((s*.012,a-.009,t))
            d=.0026 if low else .00155
            def offset(q,i):
                return (q[0]+d*cos(i*tau/3),q[1]+d*sin(i*tau/3)*sin(t),q[2]-d*sin(i*tau/3)*cos(t))
            for k in range(3 if not low else 1):
                yield from quad(offset(b,k),offset(b,k+1),offset(c,k+1),offset(c,k),rgb([0x999da0,SHINE,STEEL][k]))
    if not low:
        for s in (-1,1):
            yield from tube((s*.05,0,0),(s*.068,0,0),hub*.81,hub*.68,STEEL,12)
            yield from tube((s*.067,0,0),(s*.096,0,0),.019,.018,SHINE,6)

class Bike:
    def __init__(self,kind,low=False):
        self.air=kind==4
        self.black=kind==5
        self.low=low
        self.base,self.mid,self.unit=(325,257.5,.00449) if self.air else (373,300.5,.00349)
        self.col=0xc9cacc if self.air else 0x1d2026 if self.black else BLUE

    def p(self,u,v,x=0):
        return (x*.001,(self.base-v)*self.unit,(u-self.mid)*self.unit)

    def rod(self,a,b,r,color,r2=None,n=7):
        yield from tube(self.p(*a),self.p(*b),r*.001,(r if r2 is None else r2)*.001,color,4 if self.low else n)

    def pad(self,u,v,x,w,h,d,color,flag=0):
        obj=oval(*self.p(u,v,x),w*.001,h*.001,d*.001,color,7 if self.low else 12,4 if self.low else 6)
        if flag:yield from mark(obj,flag)
        else:yield from obj

    def shell(self,rows,col,curve=.77,gloss=True,n=16,offset=0):
        rings=[((u-self.mid)*self.unit,w*.001,(self.base-(t+b)*.5)*self.unit,(b-t)*self.unit*.5,curve)
               for u,t,b,w in rows]
        for a,b,c,t in band(rings,col,8 if self.low else n,gloss):
            if not offset:yield a,b,c,t
            else:
                def shift(p):return (p[0]+offset*.001,p[1],p[2])
                yield shift(a),shift(b),shift(c),t

    def trim(self,rows,col,sides=(-1,1),shine=False,flag=0):
        # Dải ốp bên thân. Mỗi hàng cho biết hai mép và độ nhô độc lập.
        for s in sides:
            for l,r in zip(rows,rows[1:]):
                def point(row,i):
                    return self.p(row[0],row[1+i],s*row[min(len(row)-1,3+i)])
                a,b,c,d=point(l,0),point(l,1),point(r,1),point(r,0)
                if shine:
                    # Gập các mép ốp về khung, tránh lộ mặt phẳng rời khi nhìn chéo.
                    def inset(v):return (v[0]*.71,v[1],v[2])
                    yield from quad(a,d,inset(d),inset(a),rgb(col,.82))
                    yield from quad(b,c,inset(c),inset(b),rgb(col,.53))
                    if l==rows[0]:yield from quad(a,b,inset(b),inset(a),rgb(col,.7))
                    if r==rows[-1]:yield from quad(d,c,inset(c),inset(d),rgb(col,.7))
                    def tint(q,t):
                        return paint(col,(s,.59 if t==0 else -.34,(l[3]-r[3])*.001/max(.005,d[2]-a[2])))
                    yield a,b,c,(tint(l,0),tint(l,1),tint(r,1))
                    yield c,d,a,(tint(r,1),tint(r,0),tint(l,0))
                else:yield from quad(a,b,c,d,(*rgb(col),flag))

    def hardware(self):
        air=self.air
        rear,front,axis=(114,401,266) if air else (125,476,291)
        for s in (-1,1):
            # Phuộc trước, càng sau, giảm chấn lò xo.
            upper=(360,161,s*75) if air else (410,137,s*76)
            join=(380,216,s*76) if air else (446,225,s*76)
            axle=(front,axis,s*76)
            yield from self.rod(upper,join,14,SHINE)
            yield from self.rod(join,axle,21,GREY if air else ALLOY,24,10)
            yield from self.rod((front,axis,s*65),(front,axis,s*111),13,STEEL,n=6)
            yield from self.rod((rear,axis,s*74),(rear+119,axis-5,s*95),22,DARK,31)
            high=(122,185,s*106) if air else (161,207,s*97)
            low=(111,252,s*106) if air else (132,287,s*97)
            yield from self.rod(high,low,12,STEEL)
            yield from self.rod(high,(high[0]-5,high[1]+22,high[2]),21,BLACK if air else SHINE)
            if not self.low:
                def coil(i):
                    t=i/42
                    return tuple((1-t)*a+t*b for a,b in zip(high,low))
                def helix(i):
                    u,v,x=coil(i)
                    return (u+cos(i*pi/3)*.021/self.unit,v,x+21*sin(i*pi/3))
                for j in range(9,39):
                    yield from self.rod(helix(j),helix(j+1),4.4,0xd21b21 if air else ALLOY,n=3)
            if not self.low:
                yield from self.rod((rear,axis,s*82),(rear,axis,s*114),12,SHINE,n=6)
        if air:
            yield from self.pad(383,252,82,18,45,24,0x2d3035)
        if not self.low:
            # Quai dắt sau, đường viền yên và dây phanh men theo phuộc.
            for s in (-1,1):
                rail=[(72,123,61),(88,130,123),(123,140,155),(154,151,145)] if air else [
                    (58,123,57),(82,128,106),(119,142,143),(163,162,135)]
                edge=[(112,147,137),(165,158,151),(208,172,153),(251,175,131)] if air else [
                    (109,149,130),(178,165,151),(219,171,153),(257,177,124)]
                for points,radius,col in [(rail,10,0x35373c),(edge,2,0x5c5c60)]:
                    for b,c in zip(points,points[1:]):
                        yield from self.rod((*b[:2],s*b[2]),(*c[:2],s*c[2]),radius,col,n=5)
            u=365 if air else 411
            bend=(366,207,85) if air else (428,215,78)
            yield from self.rod((u,157,62),bend,3,BLACK,n=4)
            yield from self.rod(bend,(front-12,axis-6,89),3,BLACK,n=4)
        # Gác chân và chân chống thu vào gầm.
        u,v=(231,264) if air else (259,314)
        yield from self.rod((u,v,-231),(u,v,231),13,STEEL)
        for s in (-1,1):
            yield from self.rod((u,v,s*166),(u,v,s*236),19,BLACK)
            yield from self.rod((u-13,v,s*82),(u-55,v+7,s*77),9,BLACK)
        # Tay phanh, bao tay, thân gương và mặt gương.
        bar,h,mu,mv=(319,86,323,52) if air else (368,87,368,33)
        for s in (-1,1):
            yield from self.rod((bar+4,h,0),(bar-7,h,s*215),17,BLACK)
            yield from self.rod((bar-7,h,s*202),(bar-12,h+2,s*340),18,BLACK,20,9)
            yield from self.rod((bar-11,h+2,s*335),(bar-11,h+2,s*349),20,GREY)
            yield from self.rod((bar+7,h,s*202),(bar+1,h+3,s*326),6,ALLOY)
            yield from self.rod((bar,h-4,s*167),(mu,mv+8,s*207),6,DARK)
            yield from self.rod((mu,mv+8,s*207),(mu-5,mv,s*287),6,DARK)
            yield from self.pad(mu,mv,s*301,79,42,30,BLACK)
            yield from self.pad(mu-5,mv,s*301,68,34,16,0x7f96a2)
        if not self.low:
            # Lốp xe đặt thẳng khi chọn. Chỉ dùng biển số hư cấu.
            # Chắn bùn nằm trước biển số để không che chữ ở góc sau.
            yield from plate(-.958 if air else -.97,.476 if air else .537,.206,True)
            yield from self.rod((49,188,0) if air else (63,194,0),
                                (44,219,0) if air else (23,218,0),25,DARK)

    def wave(self):
        col=self.col
        # Khung sườn, chắn bùn sau, hộp lọc gió, vỏ lốc máy.
        yield from self.shell([(29,229,236,45),(40,210,232,80),(80,153,211,88),
            (134,154,189,91),(184,167,205,96),(245,174,247,119),(280,181,246,117)],BLACK,.58,False)
        yield from self.shell([(79,149,159,69),(134,152,184,115),(202,168,213,134),
            (238,176,244,120),(292,216,283,103),(341,205,311,88),(362,172,256,95),(394,124,178,87)],BLACK,.65,False)
        yield from self.shell([(57,121,124,44),(86,127,142,77),(155,148,164,109)],GREY,.59,False)
        yield from self.shell([(53,149,155,55),(72,151,167,85),(102,163,178,106),(144,182,190,127)],0x7c1421,.6,False)
        yield from self.shell([(44,137,142,58),(89,142,173,103),(161,166,203,139),
            (222,189,230,138),(275,210,255,125),(312,224,266,95)],col,.62)
        yield from self.shell([(86,137,145,56),(114,133,153,126),(183,141,174,150),
            (215,146,177,147),(256,149,182,125),(274,155,182,112),(284,175,180,51)],0x29282d,.62,False,22)
        yield from self.shell([(100,149,152,94),(170,159,170,150),(227,174,183,142),
            (280,180,186,92)],0x121318,.56,False)
        # Yếm trước lượn xuống gầm, hõm đầu gối và hốc thông gió hai bên.
        yield from self.shell([(283,226,234,82),(319,212,269,119),(344,194,326,140),
            (359,176,305,161),(382,123,263,177),(402,111,223,172),(424,128,182,135),
            (450,155,171,67)],col,.73)
        yield from self.shell([(293,226,237,56),(317,210,250,105),(361,173,220,139),
            (372,163,207,142),(382,129,188,128),(392,108,164,99),(408,110,124,86)],DARK,.74,False)
        yield from self.shell([(353,100,112,94),(371,98,142,97),(387,110,141,103),(401,116,141,68)],DARK,.78,False)
        yield from self.shell([(339,65,78,62),(355,61,98,151),(378,63,113,199),
            (396,71,106,173),(410,87,101,107)],col,.75)
        yield from self.shell([(354,95,100,63),(369,76,137,94),(387,89,132,108),(401,100,122,78)],BLACK,.62,False)
        yield from self.pad(404,88,0,142,54,37,0x32353a)
        yield from self.pad(408,88,0,132,47,36,0xe6f1fa,242)
        yield from self.pad(358,69,0,114,23,38,GREY)
        # Vè ôm bánh trước, giữ khe hở giữa vành lốp và mép vè.
        yield from self.shell([(384,223,232,31),(402,192,224,58),(427,184,210,67),
            (458,179,199,70),(481,181,198,66),(510,190,203,60),(529,207,210,31)],col,.55)
        yield from self.pad(67,155,0,103,42,73,0xbb1022,241)
        yield from self.pad(281,290,0,136,103,153,0x33363a)
        yield from self.rod((289,291,-128),(289,291,128),84,GREY,n=16)
        if not self.low:
            # Dải tem xanh, đồng và bạc trên nhựa đuôi.
            stripe=0xb7c6d4 if self.black else 0x15587e
            yield from self.trim([(77,151,152,111),(139,169,181,147),(192,185,204,151),(239,205,213,151)],stripe)
            yield from self.trim([(91,160,161,128),(155,186,190,157),(204,199,207,156),(232,209,211,152)],0xf4d796)
            yield from self.trim([(124,167,169,153),(167,179,181,161),(197,187,195,155),(214,193,195,151)],SHINE)
            yield from self.trim([(122,169,170,155),(151,176,183,160),(169,184,186,161)],0x4f5a62)
            yield from self.trim([(164,183,185,161),(178,185,194,163),(187,190,191,159)],0xd28b34)
            yield from self.trim([(156,189,190,159),(205,206,213,157),(243,211,212,145)],0x506f83)
            inner=0x37383c if self.black else 0xd4dade
            yield from self.trim([(297,231,235,102),(339,201,266,154),(369,175,263,176),
                (388,159,234,181),(405,148,177,171)],inner,shine=True)
            yield from self.trim([(307,232,233,130),(348,208,243,173),(370,248,251,182)],0x141618)
            yield from self.trim([(332,232,234,165),(347,215,223,178),(363,239,241,184)],STEEL)
            yield from self.trim([(344,190,193,145),(365,168,171,161),(380,152,154,156)],GREY,shine=True)
            yield from self.trim([(344,207,210,175),(366,194,198,181),(373,189,192,186)],0x373d45)
            yield from self.trim([(345,321,325,133),(360,270,296,160),(382,189,253,187),(410,132,192,176),(444,158,171,76)],col,shine=True)

            for s in (-1,1):
                yield from self.pad(386,91,s*179,24,17,51,0xebbb6a)
                yield from self.rod((291,291,s*124),(291,291,s*147),60,0x56565b,n=14)
                yield from self.rod((291,291,s*147),(291,291,s*151),46,GREY,n=14)
                for i in range(7):
                    a=i*tau/7
                    u,v=291+19*cos(a),291+19*sin(a)
                    yield from self.rod((u,v,s*127),(u,v,s*139),5,ALLOY,n=5)
                for i in range(5):
                    yield from self.rod((315+i*4,261,s*106),(325+i*4,282,s*108),5,STEEL)
                yield from self.rod((155,191,s*104),(208,264,s*112),11,ALLOY)
                yield from self.rod((208,264,s*112),(220,223,s*110),12,ALLOY)
                yield from self.rod((206,265,s*95),(206,265,s*177),14,BLACK)
        # Pô mạ dài ở bên phải, chắn xích bên trái.
        yield from self.rod((123,282,-102),(242,286,-106),25,BLACK)
        yield from self.rod((305,309,99),(287,325,149),14,STEEL)
        yield from self.rod((287,325,149),(215,311,150),16,STEEL)
        yield from self.rod((70,254,145),(227,306,149),52,BLACK,34,12)
        yield from self.rod((69,254,145),(82,258,145),38,ALLOY,52,12)
        yield from self.rod((65,252,145),(70,254,145),21,BLACK)
        yield from self.trim([(69,250,252,171),(93,255,282,199),(171,279,305,197),
                             (212,299,312,193),(227,306,308,184)],0xdfe2e4,(1,),True)
        yield from self.trim([(74,256,257,182),(111,268,278,202),(187,293,301,199),(215,305,306,193)],0x262832,(1,))
        for u in [103,184]:yield from self.pad(u,271+(u-103)*.33,203,6,6,6,STEEL)

    def blade(self):
        col=self.col
        # Thân tay ga liền khối với sàn để chân, ốp hai hông tách lớp.
        yield from self.shell([(51,236,246,42),(71,179,230,63),(103,146,204,102),(158,153,192,102),
            (207,176,235,114),(250,196,270,125),(318,173,281,144),(335,163,244,126),(358,141,183,105)],BLACK,.57,False)
        yield from self.shell([(65,120,124,62),(91,123,139,118),(159,144,162,142)],DARK,.49,False)
        yield from self.shell([(61,137,144,47),(105,144,177,135),(159,155,200,179),(216,178,222,180),
            (252,191,235,165),(281,202,251,135),(299,210,236,129)],col,.57)
        yield from self.shell([(88,139,142,69),(126,131,151,132),(165,137,165,153),(209,149,179,157),
            (249,147,183,141),(260,153,183,128),(268,176,181,67)],0x29282d,.62,False,22)
        yield from self.shell([(85,137,146,76),(130,148,155,139),(208,164,186,148),(251,170,199,137),(269,181,206,104),(275,190,204,91)],BLACK,.56,False)
        yield from self.shell([(69,130,134,49),(88,128,147,121),(117,138,151,137)],DARK,.63,False)
        yield from self.shell([(177,209,237,81),(214,211,278,151),(260,225,289,162),
            (313,216,289,177),(338,191,276,165),(350,198,235,102)],DARK,.56,False)
        yield from self.shell([(262,211,217,123),(302,188,250,167),(323,157,282,188),
            (345,136,235,200),(365,139,217,198),(394,154,190,164),(411,172,184,78)],col,.52)
        yield from self.shell([(284,204,211,111),(321,174,190,143),(326,165,187,152),
            (333,123,170,148),(349,125,168,96),(368,126,141,78)],BLACK,.59,False)
        yield from self.shell([(308,111,118,56),(319,118,142,138),(340,119,155,189),
            (379,141,163,191),(402,157,180,132),(412,172,182,71)],col,.54)
        yield from self.shell([(329,112,125,72),(354,117,135,99),(387,140,162,91),(406,161,175,56)],RED,.71)
        yield from self.shell([(362,140,198,86),(384,149,190,166),(407,169,191,132),(413,177,184,81)],BLACK,.49,False)
        yield from self.shell([(301,84,92,85),(321,77,123,99),(345,92,127,103),(357,102,121,62)],BLACK,.71,False)
        yield from self.shell([(292,77,85,76),(313,72,96,189),(331,78,105,203),
            (347,85,104,151),(350,92,99,68)],col,.61)
        yield from self.pad(315,77,0,131,34,57,0x25262a)
        yield from self.pad(91,152,0,136,45,89,0xa40c1b,241)
        yield from self.shell([(343,234,247,34),(359,214,237,61),(382,207,214,71),
            (408,206,212,82),(426,209,216,68),(441,219,222,42)],col,.55)
        for s in (-1,1):
            yield from self.pad(396,176,s*112,64,34,66,0xb8c6cd,242)
            yield from self.pad(401,174,s*117,43,21,36,0xe4eeff,242)
            yield from self.rod((411,173,s*34),(393,158,s*157),5,0xe4f3fa)
            yield from self.trim([(375,163,164,165),(392,166,181,174),(409,173,180,94)],0x414752,(s,),True)
            yield from self.trim([(378,166,167,176),(393,168,177,181),(407,174,180,115)],0x93a8bd,(s,),flag=242)
        yield from self.pad(184,261,-27,149,107,183,BLACK)
        yield from self.rod((115,261,-107),(207,266,-106),54,GREY,86,12)
        yield from self.rod((128,234,96),(162,245,145),12,STEEL)
        yield from self.rod((66,224,152),(198,285,161),73,0x1b1e24,57,12)
        yield from self.rod((55,218,152),(72,225,152),48,DARK,71)
        yield from self.rod((51,217,152),(60,220,152),32,BLACK)
        yield from self.trim([(63,221,229,207),(92,225,253,228),(169,266,286,229),
                              (201,280,284,195)],0x36383d,(1,))
        yield from self.trim([(164,176,177,182),(201,185,203,191),(243,201,243,187),
                             (285,219,257,182),(319,235,251,197)],0xab1020,shine=True)
        yield from self.trim([(194,239,241,170),(243,212,238,193),(282,230,233,191)],0xd60c25)
        if not self.low:
            yield from self.trim([(98,150,151,139),(169,168,179,181),(236,196,201,185)],0x7d1021)
            yield from self.trim([(149,165,166,179),(202,174,182,186),(258,198,199,153)],0x282932)
            yield from self.trim([(200,190,191,196),(251,207,218,191),(307,229,231,202)],0xf12b36)
            yield from self.trim([(219,219,222,198),(244,209,224,199),(268,219,232,195),
                                 (315,236,241,201)],0x811124)
            # Các vệt bạc ngắt đoạn hai bên yếm.
            yield from self.trim([(228,206,207,204),(235,207,217,207),(246,220,221,204)],SHINE)
            yield from self.trim([(246,211,213,206),(258,214,224,207),(273,220,228,205),(280,221,223,202)],SHINE)
            yield from self.trim([(279,223,224,203),(285,223,232,206),(301,229,234,207),(305,232,234,205)],ALLOY)
            yield from self.trim([(182,237,240,162),(226,242,265,182),(307,255,276,194),(330,260,272,176)],GREY)
            yield from self.trim([(267,214,215,178),(310,196,212,194),(324,180,199,204),
                                 (346,160,178,212),(373,166,190,202),(389,180,182,186)],col,shine=True)
            yield from self.trim([(297,204,205,193),(320,185,198,212),(337,172,176,211)],BLACK)
            yield from self.trim([(314,120,121,132),(354,131,144,199),(398,156,163,157),(412,175,176,74)],SHINE)
            yield from self.trim([(326,124,125,157),(357,137,139,200),(382,149,151,181)],RED,shine=True)
            for side in (-1,1):
                yield from self.rod((403,175,side*127),(393,171,side*173),4,0xd4e1ee,n=5)
                yield from self.rod((402,178,side*129),(393,175,side*171),3,0x202730,n=5)
            yield from self.trim([(143,159,160,176),(191,177,182,188),(200,182,183,186)],0x57232f)
            yield from self.trim([(84,228,231,226),(110,237,248,235),(187,271,275,227)],GREY,(1,))
            for u in [105,166]:
                yield from self.pad(u,242+(u-105)*.48,232,6,6,6,STEEL)
            for k in range(6):
                yield from self.rod((171+k*6,250,163),(183+k*6,269,164),5,STEEL)
            for s in (-1,1):
                yield from self.rod((194,210,s*85),(184,236,s*152),11,ALLOY)
                yield from self.rod((184,236,s*152),(194,239,s*217),13,BLACK)

    def mesh(self):
        yield from self.hardware()
        if self.air:yield from self.blade()
        else:yield from self.wave()
        if self.low:
            for s in (-1,1):
                for a,b,c,t in wheel(self.air,s<0,True):
                    def move(p):
                        return p[0],p[1]+(.264 if self.air else .286),p[2]+s*(.645 if self.air else .6125)
                    yield move(a),move(b),move(c),t

def bake(add):
    for k in (1,4,5):
        add('Scooter'+str(k),Bike(k).mesh(),4096)
        add('Street'+str(k),Bike(k,True).mesh(),2048)
    for name,air in [('Wave',False),('Blade',True)]:
        for rear in (True,False):
            add('Tire'+name+('Back' if rear else 'Front'),wheel(air,rear),4096)
    add('Studio',quad((-46,0,-46),(-46,0,46),(46,0,46),(46,0,-46),(255,255,255,54)),512)
