from pathlib import Path
from PIL import Image,ImageDraw
image=Image.new('RGB',(432,432),'#123845')
d=ImageDraw.Draw(image)
def draw(points,color):
    d.polygon([(4*x,4*y) for x,y in points],fill=color)
draw([(22,69),(30,45),(40,36),(68,36),(78,45),(86,69),(86,76),(22,76)],'#ffbf40')
draw([(34,52),(42,41),(66,41),(74,52)],'#15303e')
d.rectangle((108,232,324,268),fill='#15303e')
for x in (29,66):d.rectangle((x*4,240,(x+13)*4,256),fill='#ffffe8')
draw([(34,81),(74,81),(80,86),(28,86)],'#5de7cf')
draw([(54,13),(66,28),(42,28)],'#5de7cf')
image.resize((144,144),Image.Resampling.LANCZOS).save(Path(__file__).parent/'res/drawable/icon.png')
