"""Tạo texture tuần hoàn bằng thư viện chuẩn. Chỉ ghi vào thư mục build."""
from math import sin, cos, pi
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
