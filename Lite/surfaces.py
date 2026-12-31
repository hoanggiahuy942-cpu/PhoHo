"""Tạo texture tuần hoàn bằng thư viện chuẩn. Chỉ ghi vào thư mục build."""
from math import sin, cos, sqrt, pi, exp, atan2
import random

def u8(v):
    return round(min(1,max(0,v))*255)

def bake(out):
    # Hai kênh đầu lưu độ nghiêng pháp tuyến, B lưu độ nhám, A là hạt nhựa.
    rng=random.Random(417)
    n=128
    data=bytearray()
    for j in range(n):
        y=j*2*pi/n
        for i in range(n):
            x=i*2*pi/n
            grain=rng.random()
            noise=(sin(x*3+sin(y*5))+.72*sin(4*y+cos(x*4))+.43*cos(5*x+6*y)
                   +.29*sin(12*x+9*y)+.17*sin(18*x-21*y))
            r=min(.87,max(.09,.49+.32*noise+(grain-.5)*.26))
            data.extend((u8(.5+(rng.random()-.5)*.76),u8(.5+sin(71*x+49*y)*.21+.32*(grain-.5)),u8(r),u8(grain)))
    (out/'asphalt.rgba').write_bytes(data)
    # OpenGL +X -X +Y -Y +Z -Z. Phản xạ tĩnh, không vẽ lại sáu camera trên máy.
    data=bytearray()
    for face in range(6):
        for j in range(64):
            t=(j+.5)/32-1
            for i in range(64):
                s=(i+.5)/32-1
                x,y,z=((1,-t,-s),(-1,-t,s),(s,1,t),(s,-1,-t),(s,-t,1),(-s,-t,-1))[face]
                k=1/sqrt(1+s*s+t*t)
                x*=k;y*=k;z*=k
                u=atan2(x,z)
                h=max(0,min(1,y*1.65))
                sun=exp(14*(min(1,-x*.216+y*.129+z*.968)-1))
                color=[1-.86*h,.37-.15*h,.19+.41*h]
                if y<.095+.075*sin(12*u)+.027*sin(29*u):
                    color=[.13,.094,.2] if y>-.25 else [.29,.21,.25]
                    if y>-.14 and sin(66*u)*cos(64*y)>.53:color=[1,.45,.21]
                data.extend(u8(c+sun*b) for c,b in zip(color,[.82,.58,.29]))
    (out/'hanoi.rgb').write_bytes(data)
