"""Đóng gói texture cho Android một lần từ các nguồn CC0. Xem Docs/Assets09.md."""
from pathlib import Path
import sys, subprocess
from math import pi, asin, atan2, sqrt
root=Path(__file__).parent/'Materials'
src=Path(sys.argv[1])
def tex(name):return str(src/(name+'.jpg'))
for name,source in [('road','asphalt_02'),('pavers','cobblestone_floor_05'),('plaster','worn_mossy_plasterwall'),]:
    subprocess.run(['convert',tex(source),'-resize','512x512!','-strip','-quality','89',str(root/(name+'.jpg'))],check=True)
subprocess.run(['convert',tex('leaves_diff'),tex('leaves_alpha'),'-alpha','off','-compose','CopyOpacity','-composite','-resize','512x512!','-strip',str(root/'foliage.webp')],check=True)
# Chiếu từ ảnh môi trường equirectangular vào 6 hướng của OpenGL.
rgb=subprocess.check_output(['convert',str(src/'light.hdr'),'-resize','1024x512!','-colorspace','sRGB','-depth','8','rgb:-'])
out=bytearray()
for face in range(6):
    for j in range(64):
        t=(j+.5)/32-1
        for i in range(64):
            s=(i+.5)/32-1
            x,y,z=((1,-t,-s),(-1,-t,s),(s,1,t),(s,-1,-t),(s,-t,1),(-s,-t,-1))[face]
            u=int(1024*(.5+atan2(x,z)/(2*pi)))%1024
            v=int(512*(.5-asin(y/sqrt(1+s*s+t*t))/pi))
            k=3*(v*1024+u)
            out.extend(rgb[k:k+3])
assert len(out)==73728
(root/'street.rgb').write_bytes(out)
