"""Chạy sau Lite/bake.py. Đổi hệ trục, lưu màu gốc vào CUSTOM0 và lập chỉ mục OSM."""
from pathlib import Path
import struct,shutil,unicodedata
root=Path(__file__).resolve().parent
out=root/'data'
out.mkdir(exist_ok=True)
art=root.parent/'Art'
for name in ('Skin.webp','Hair.webp','Details.webp','Hoi.png','Nang.png','Mai.png','road.jpg','plaster.jpg','signs.jpg','foliage.webp','Ngo.png','pavers.jpg'):
    shutil.copyfile(art/'Materials'/name,out/name)
with open(root.parent/'Lite/out/assets/city.bin','rb') as source, open(out/'scene.meshdata','wb') as f:
    def read(fmt):return struct.unpack('>'+fmt,source.read(struct.calcsize('>'+fmt)))
    for _ in range(read('i')[0]):
        name=source.read(read('H')[0])
        scale,size=read('fi')
        raw=source.read(size)
        if name.startswith((b'Tile',b'Block',b'Grid',b'Chunk',b'Shop',b'Upper')):continue
        points=bytearray();colors=bytearray()
        for x,y,z,r,g,b,m in struct.iter_unpack('<hhhBBBB',raw):
            points.extend(struct.pack('<fff',x/scale,y/scale,-z/scale))
            colors.extend((r,g,b,m))
        f.write(bytes([len(name)])+name+struct.pack('<i',size//10)+points+colors)
    import quay
    quay.bake(f)
quay.normals(out)
# Tra cứu trực tiếp theo ô, tránh duyệt toàn thành phố khi khởi động.
files={}
for kind in ('hanoi','blocks'):
    with open(art/(kind+'.dat'),'rb') as source:
        if kind=='hanoi':
            version,n=read('ii')
            with (out/'names.dat').open('wb') as names:
                for i in range(n):names.write(source.read(read('H')[0])+b'\n')
            total,_=read('ii')
        else:total=read('i')[0]
        for k in range(total):
            a,b=read('hh')
            record=files.setdefault((a,b),[b'\0'*4,b''])
            if kind=='hanoi':
                r,w=read('HH')
                record[0]=struct.pack('<HH',r,w)+source.read(r*11+w*12)
            else:record[1]=source.read(read('i')[0])
with (out/'tiles.dat').open('wb') as f:
    header=bytearray();f.write(struct.pack('<I',len(files)))
    f.seek(4+12*len(files))
    for (a,b),(roads,houses) in sorted(files.items()):
        header.extend(struct.pack('<iii',a*2048+b,f.tell(),len(roads)+len(houses)))
        f.write(roads);f.write(houses)
    f.seek(4);f.write(header)
shutil.copyfile(art/'starts.dat',out/'starts.dat')
print('Đã chuyển',len(files),'ô')

def simplified(s):
    raw=unicodedata.normalize('NFD',s.lower().replace('đ','d'))
    return ''.join(c for c in raw if unicodedata.category(c)!='Mn')
(out/'simple.dat').write_text(simplified((out/'names.dat').read_text(encoding='utf8')),encoding='utf8')
