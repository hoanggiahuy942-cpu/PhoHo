"""Chọn một gợi ý xuất phát cho mỗi tên đường có trong hanoi.dat."""
import struct
from pathlib import Path
root=Path(__file__).parent
with (root/'hanoi.dat').open('rb') as file:
    def read(fmt):return struct.unpack('>'+fmt,file.read(struct.calcsize('>'+fmt)))
    version,count=read('ii')
    best=[(-1,0,0)]*count
    for i in range(count):file.seek(read('H')[0],1)
    sections=read('ii')[0]
    for i in range(sections):
        x,z,n,w=read('hhHH')
        for a,b,c,d,width,name in struct.iter_unpack('>hhhhBH',file.read(n*11)):
            rank=width*5+((c-a)**2+(d-b)**2)**.5/10
            if rank>best[name][0]:best[name]=(rank,x*128+(a+c)*.005,z*128+(b+d)*.005)
        file.seek(w*12,1)
with (root/'starts.dat').open('wb') as f:
    for r,x,z in best:f.write(struct.pack('>ff',x,z))
print('Street starts',sum(r>0 for r,x,z in best[1:]),count-1)
