import numpy as np
from PIL import Image
from pathlib import Path
rng=np.random.default_rng(1321)
y,x=np.indices((1024,1024))
def noise(nx,ny):
 a=rng.normal(size=(ny,nx));u=x*nx/1024;v=y*ny/1024
 i=u.astype(int);j=v.astype(int)
 def blend(p,q,f):return p+(q-p)*f*f*(3-2*f)
 def row(k):return blend(a[k,i],a[k,(i+1)%nx],u-i)
 return blend(row(j),row((j+1)%ny),v-j)
def save(name,a):
 Image.fromarray(np.clip(a,0,255).astype('uint8')).save('game/'+name+'.png')
 Path('game/'+name+'.png.import').write_text('[remap]\nimporter="texture"\ntype="CompressedTexture2D"\n[params]\ncompress/mode=2\ncompress/high_quality=true\nmipmaps/generate=true\n')
grain=noise(1024,1024);run=noise(80,4);patch=noise(10,9)
for name in ['sandlime','rendercoat','profile','slab','rust','curbstone','slate','asphalt','soil','turf','door','gate']:
 h=grain*.08+noise(190,190)*.17+patch*.12
 v=grain*9+patch*11+run*5
 if name=='sandlime':
  u=(x+y//32*51)%1024
  b=np.minimum(np.abs((u*10/1024)%1-.5)*102,np.abs(y%32-16))
  m=np.clip((b+grain*.32-1)/2,0,1)
  t=rng.normal(size=(32,10))[((y+16)//32)%32,((u*10/1024+.5).astype(int))%10]
  h+=m*2;v+=m*49-43+t*12
 if name in ['profile','slate','gate']:
  wave=np.sin(x*np.pi/16);h+=wave*2;v+=wave*16
 if name in ['slab','curbstone','door']:
  edge=np.clip(np.minimum(abs(x%512-256),abs(y%512-256))/6,0,1)
  h+=edge*4;v+=edge*76-76
 if name in ['gate','rust','door']:v-=np.clip(patch+run*.45,0,1)*56
 if name in ['turf','soil','asphalt']:h+=noise(512,512)*.45;v+=h*23
 dx,dy=[np.roll(h,1,k)-np.roll(h,-1,k) for k in (1,0)]
 save(name,np.stack((v+176,201+v*.27,233+h*9+v*.08),2))
 save(name+'_n',127.5+127*np.stack((dx,-dy,np.ones_like(h)),2)/np.sqrt(dx*dx+dy*dy+1)[:,:,None])
