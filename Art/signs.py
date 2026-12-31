"""Dàn chữ Việt vào một atlas cho 12 biển hiệu + thực đơn Tạ Hiện."""
from pathlib import Path
from PIL import Image,ImageFont,ImageDraw
from os import environ
folder=Path(__file__).parent/'Materials'
font=environ.get('PHO_FONT','/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf')
atlas=Image.new('RGB',(1024,1024),'#191c17')
d=ImageDraw.Draw(atlas)
def line(x,y,text,size,ink):
    d.text((x,y),text,fill=ink,font=ImageFont.truetype(font,size),anchor='mm')
names=['PHỞ BÒ   •   HÀ NỘI','CÀ PHÊ  PHỐ','BÁNH MÌ   36','HIỆU SÁCH  HỒ GƯƠM','BÚN CHẢ   •   HÀ NỘI','TRÀ ĐÁ  VỈA HÈ',
       'HOA TƯƠI  THANH AN','KEM HỒ','ÁO DÀI   •   THU','CHÈ SEN  HÀ THÀNH','BÚN ỐC   •   CÔ MAI','BÁNH CỐM  GIA TRUYỀN']
for i,name in enumerate(names):
    y=i*64
    d.rectangle((0,y,767,y+63),['#6e2621','#173831','#27211a'][i%3])
    d.rectangle((4,y+3,763,y+60),outline='#b7a571',width=2)
    line(74,y+31,'PHỐ HỒ',19,'#d6b777')
    line(382,y+27,name,35,'#f9e7c1')
    line(688,y+31,'HÀ NỘI',18,'#d9ad6d')
    line(380,y+51,'•    H Ư Ơ N G    V Ị    P H Ố    C Ổ    •',10,'#ecba7e')
for j,title in enumerate(['BIA HƠI','BẾP PHỐ']):
    y=768+j*128
    d.rectangle((0,y,767,y+127),'#101b1c')
    line(178,y+56,title,65,'#1c9977')
    line(499,y+58,'TẠ HIỆN',54,'#dd5344')
    line(695,y+65,'HÀ NỘI',16,'#fff2bf')
    line(395,y+107,'N Ư Ớ N G     •     L Ẩ U     •     H Ả I   S Ả N',18,'#d9bf84')
for j,header in enumerate(['MÓN NƯỚNG','BẾP HÀ NỘI']):
    y=512*j
    d.rectangle((768,y,1023,y+511),'#e9dfbf')
    line(896,y+42,header,25,'#b13224')
    for i,txt in enumerate(['Gà rang muối','Nem chua rán','Khoai tây lắc','Chân gà nướng','Bắp xào','Mực chiên','Bún chả','Ngô nướng','Nước chanh']):
        line(891,y+94+44*i,txt,23,'#532e27')
    d.rectangle((768,y+486,1023,y+511),'#aa3426')
atlas.save(folder/'signs.jpg',quality=92,subsampling=0)
