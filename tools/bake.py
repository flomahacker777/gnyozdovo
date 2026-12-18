# Occlusion of diffuse sky and warm light reflected off walls. World atlas, 2 px/m.
from PIL import Image,ImageDraw,ImageFilter,ImageChops
import json
d=json.load(open('game/map.json'))
walls=Image.new('L',(2048,1536))
pen=ImageDraw.Draw(walls)
def uv(x,z):return (round(2*(x+680)),round(2*(z+320)))
for h in d['buildings']:
 pen.polygon([uv(*p) for p in h['p']],min(255,94+h['n']*36))
sky=walls.filter(ImageFilter.GaussianBlur(12))
bounce=walls.filter(ImageFilter.GaussianBlur(6))
for x,z,h in d['trees']:
 u,v=uv(x,z);r=h*.51
 pen.ellipse((u-r,v-r,u+r,v+r),fill=120)
for x,z,u,v,_ in d['fences']:pen.line([uv(x,z),uv(u,v)],128,2)
Image.merge('RGB',(walls.filter(ImageFilter.GaussianBlur(2.1)),sky,bounce)).save('game/indirect.png')
