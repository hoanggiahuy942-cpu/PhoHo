"""Nướng ánh sáng ngõ Tết và các atlas ngoại tuyến bằng NumPy, Pillow."""
import math,random,sys
from pathlib import Path
from PIL import Image, ImageDraw, ImageFont, ImageFilter
import numpy as np
out=Path(__file__).parent/'Materials'
rng=random.Random(326)
gen=np.random.default_rng(76)
def save(name,arr):
    Image.fromarray(np.clip(arr*255,0,255).astype('uint8')).save(out/(name+'.png'),optimize=True)
def noise(n,f):
    a=gen.random((f,f)).astype('float32')
    a=np.pad(a,1,mode='wrap')
    pad=n//f
    return np.asarray(Image.fromarray(a).resize((n+2*pad,)*2,Image.Resampling.BICUBIC))[pad:pad+n,pad:pad+n]
# R nhựa, G decal nứt/cặn bẩn, B vùng trũng. Cả ba dùng các tần số khác nhau.
n=512
cracks=Image.new('L',(n,n),245)
d=ImageDraw.Draw(cracks)
def fissure(x,y,a,k,depth):
    for i in range(k):
        a+=rng.uniform(-.56,.56)
        l=rng.uniform(3,10)
        u=x+l*math.cos(a);v=y+l*math.sin(a)
        if depth and rng.random()<.098:fissure(u,v,a+rng.choice([-1,1]),8,depth-1)
        d.line((x,y,u,v),fill=rng.randint(50,160),width=depth+1)
        x,y=u,v
for _ in range(15):fissure(rng.randrange(n),rng.randrange(n),rng.uniform(0,6),rng.randint(8,38),1)
grain=np.asarray(Image.open(out/'road.jpg').convert('L'))/255.
decals=np.asarray(cracks.filter(ImageFilter.GaussianBlur(.49)))/255.
stain=noise(n,8)*.53+noise(n,16)*.25+noise(n,32)*.14+noise(n,128)*.08
save('Ngo',np.stack([grain,decals*(.73+.29*noise(n,8)),stain],axis=-1))
# Atlas chữ. Vùng giữa từng hàng có lề để tránh chảy màu ở mipmap.
im=Image.new("RGB",(1024,512))
d=ImageDraw.Draw(im)
font='/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf'
for i,line in enumerate(["CHÚC MỪNG NĂM MỚI","BÁNH MÌ   •   HÀ NỘI","PHỞ BÒ  36","CÀ PHÊ  NGÕ NHỎ","HOA TẾT   ✿   HÀNG LƯỢC","BÁNH CHƯNG   •   GIÒ CHẢ","LỘC XUÂN","CHỢ HOA XUÂN"]):
    y=i*64
    bg=['#b8231b','#cc3221','#153931','#402625','#9a1a1c','#2f482c','#c3291c','#bc221b'][i]
    d.rectangle((0,y,1023,y+63),bg)
    d.rectangle((8,y+3,1015,y+60),outline='#efb252',width=2)
    d.text((512,y+29),line,fill='#ffefbd',font=ImageFont.truetype(font,44),anchor='mm')
    for x in (80,944):d.text((x,y+32),'✿',font=ImageFont.truetype(font,33),fill='#ffd478',anchor='mm')
im.save(out/'Hoi.png',optimize=True)
# Cụm mai có vùng trong suốt, cánh xen nhau và nhụy nhỏ.
im=Image.new('RGBA',(512,512))
d=ImageDraw.Draw(im)
for i in range(79):
    a=rng.random()*math.tau;r=math.sqrt(rng.random())*204
    x=256+r*math.sin(a);y=256+r*math.cos(a)
    k=rng.uniform(15,46)
    for j in range(5):
        t=a+j*math.tau/5
        u=x+.53*k*math.cos(t);v=y+.53*k*math.sin(t)
        z=.44*k
        d.ellipse((u-z,v-z,u+z,v+z),fill=(255,rng.randint(164,230),rng.randint(6,58),255),outline='#f8bc27',width=2)
    d.ellipse((x-k*.23,y-k*.23,x+k*.23,y+k*.23),'#e78d12')
    for j in range(7):
        t=j*.897
        u=x+.3*k*math.cos(t);v=y+.3*k*math.sin(t)
        d.line((x,y,u,v),'#ffb52f',2)
        d.ellipse((u-2,v-2,u+2,v+2),'#fff2ae')
im.resize((256,256),Image.Resampling.LANCZOS).save(out/'Mai.png',optimize=True)
# Đọc độ sáng thật của HDRI RGBE Poly Haven trước khi nén màu.
def hdri(path):
    with open(path,'rb') as f:
        while f.readline().strip():pass
        _,h,_,w=f.readline().split();w=int(w);h=int(h)
        rows=np.empty((h,w,4),'uint8')
        for j in range(h):
            assert f.read(4)==bytes([2,2,w>>8,w%256])
            for c in range(4):
                line=bytearray()
                while len(line)<w:
                    k=f.read(1)[0]
                    line.extend(f.read(1)*(k-128) if k>128 else f.read(k))
                rows[j,:,c]=np.frombuffer(line,dtype='uint8')
    return np.ldexp(rows[:,:,:3].astype(float),rows[:,:,3:].astype(int)-136)
env=hdri(sys.argv[1])
theta=(np.arange(env.shape[0])+.5)*math.pi/env.shape[0]
weights=(np.sin(theta)*np.maximum(0,np.cos(theta)))[:,None,None]
sky=(env*weights).sum((0,1))/(weights.sum()*env.shape[1])
print("HDR irradiance",sky)
# Trải tường trái, mặt đường và tường phải lên một bản đồ ánh sáng.
u,z=np.meshgrid((np.arange(512)+.5)*24/512-12,(np.arange(1024)+.5)*48/1024)
x=np.clip(u,-4,4);y=np.abs(u-x)
ground=np.abs(u)<4
roofs=np.array([7.5,4.,8.1,6.,3.6,7.6,4.4,6.6])
def roof(t):return roofs[np.floor(t/6).astype(int)%8]
def sun(x,y,z):
    d=x+4.
    return ((d>.01)&(y+d*.93>roof(z+d*.46))).astype(float)
direct=sun(x,y,z)
# Bóng của hàng song thưa bắc ngang một số mái hiên.
direct*=np.where((np.mod(z+x*.46,24)<2.8)&(np.mod(z+x*.46,.38)<.105),.25,1.)
def blur(a,r):
    return np.asarray(Image.fromarray((a*255).astype('uint8')).filter(ImageFilter.GaussianBlur(r)))/255.
direct=blur(direct,2.7)
# Tích phân một lần hắt giữa hai mặt tiền và nền, lấy mẫu hệ số hình học.
bounce=0
for dz in (-4,-2,0,2,4):
    for k in range(4):
        sy=k*1.6+.8
        d2=(4-x)**2+sy*sy+dz*dz
        wallLight=sun(4,sy,z+dz)
        bounce+=np.where(ground,(4-x)*sy/d2**2*wallLight,0)*.89
        sx=k*2-3
        d2=(sx-x)**2+y*y+dz*dz
        bounce+=np.where(ground,0,abs(x-sx)*y/d2**2*sun(sx,0,z+dz))*.61
# Góc mở nhìn thấy bầu trời giữa hai mái.
visible=np.maximum(.12,.5*((4+x)/np.hypot(4+x,np.maximum(.1,roof(z)-y))+(4-x)/np.hypot(4-x,np.maximum(.1,roof(z+12)-y))))
ao=(1-.53*np.exp(-np.abs(np.abs(u)-4)*3.6))
ambient=ao*(.28+.85*visible)*np.clip(sky.mean()**.25,.78,1.22)
save('Nang',np.stack([direct,blur(np.clip(bounce*1.6,0,1),3.2),ambient],axis=-1))
