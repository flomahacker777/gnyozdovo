"""Run from workspace with numpy, scipy, Pillow and the GLO-30 tile in refs."""
from pathlib import Path
import numpy as np,json,hashlib
from PIL import Image,ImageDraw
from scipy import ndimage as nd
from scipy.spatial import Delaunay
out=Path('game')
d=json.loads((out/'map.json').read_text())
notes=json.loads((out/'district_notes.json').read_text())
tile=Path('refs/dem.tif')
im=Image.open(tile)
sx,sy,_=im.tag_v2[33550]
_,_,_,lon,lat,_=im.tag_v2[33922]
assert im.tag_v2[34735][11]==2 # RasterPixelIsPoint
X,Z=-960,-576
W,H=1601,1345
zz,xx=np.mgrid[0:H,0:W]
x=xx+X;z=zz+Z
def polygon(points):
 mask=Image.new('L',(W,H))
 ImageDraw.Draw(mask).polygon([(round(a-X),round(b-Z)) for a,b in points],1)
 return np.asarray(mask)>0
region=polygon(d['boundary'])
assert min(xx[region].min(),zz[region].min(),W-1-xx[region].max(),H-1-zz[region].max())>=300
u=(d['origin'][1]+x/64343-lon)/sx
v=(lat-d['origin'][0]+z/111320)/sy
i,j=int(u.min())-6,int(v.min())-6
src=np.asarray(im)[j:int(v.max())+7,i:int(u.max())+7]
assert np.isfinite(src).all() and src.min()>100
# Suppress canopy and roof spikes in the surface model before interpolation.
floor=nd.percentile_filter(src,30,size=3)
bare=nd.gaussian_filter(np.minimum(src,floor+.95),.89)
dem=nd.gaussian_filter(nd.map_coordinates(bare,[v-j,u-i],order=3),2)
center=float(dem[region].mean())
dem-=center
def smooth(t):
 t=np.clip(t,0,1)
 return t*t*(3-2*t)
def patch(p,r):
 a,b=np.floor(p.min(0)-r).astype(int);c,e=np.ceil(p.max(0)+r).astype(int)
 return np.s_[max(b-Z,0):e-Z+1,max(a-X,0):c-X+1]
def distance(p,q,s):
 dx,dz=q-p
 f=np.clip(((x[s]-p[0])*dx+(z[s]-p[1])*dz)/max(dx*dx+dz*dz,1e-8),0,1)
 return np.hypot(x[s]-p[0]-dx*f,z[s]-p[1]-dz*f),f
def height(p):
 return nd.map_coordinates(dem,[p[:,1]-Z,p[:,0]-X],order=1,mode='nearest')
def perlin(scale):
 rng=np.random.default_rng(216+scale)
 ang=rng.uniform(0,2*np.pi,(H//scale+2,W//scale+2)).astype('f')
 a,b=xx//scale,zz//scale
 t,l=(xx%scale/scale).astype('f'),(zz%scale/scale).astype('f')
 def blend(q):return q**3*(q*(6*q-15)+10)
 h=np.zeros_like(dem)
 for m in range(2):
  for n in range(2):
   g=ang[b+n,a+m]
   h+=(np.cos(g)*(t-m)+np.sin(g)*(l-n))*blend(t if m else 1-t)*blend(l if n else 1-l)
 return h
noise=np.clip(.24*perlin(8)+.085*perlin(3),-.18,.18)
ground=dem+noise
# Corrections are visual constraints, not surveyed heights.
rules={'five':('ровный въезд, бордюр справа, низкий пандус',17,.78),
'foot':('тропа через приподнятый газон',6,.35),
'market':('за газоном почти горизонтальная площадка',10,.48),
'stop':('приподнятая посадочная площадка, бордюр',9,.72),
'cross':('съезд без ступени, просадка на стыке асфальта, бетонная площадка справа',8,.55),
'showcase':('ровное примыкание парковки к полосе перед витринами',16,.67),
'mikei':('ровная парковка, люк у шва, цоколь и пандус справа',18,.79)}
for view in notes['views']:
 if view['id'] not in rules:continue
 obs,r,k=rules[view['id']]
 a=(view['lon']-d['origin'][1])*64343;b=(d['origin'][0]-view['lat'])*111320
 view.setdefault('terrain',dict(observed=obs,grade_measured=None,base_height_m=None,curb_height_m=None,retaining_wall=None,ravine=None,embankment=None,model_radius_m=r,flatten=k,model_offset_south_m=8))
 cfg=view['terrain'];r=cfg['model_radius_m'];b+=cfg['model_offset_south_m']
 s=patch(np.array([[a,b]]),r)
 weight=smooth(1-np.hypot(x[s]-a,z[s]-b)/r)*cfg['flatten']
 ground[s]+=weight*(dem[round(b-Z),round(a-X)]-ground[s])
(out/'district_notes.json').write_text(json.dumps(notes,ensure_ascii=False,indent=1))
# Average overlapping carriageways, with longitudinal profiles sampled every metre.
total=np.zeros_like(dem);weights=total.copy();cover=total.copy()
for name,w,pts in d['roads']:
 if name in ['path','track','footway']:continue
 path=np.array(pts)
 arc=np.r_[0,np.cumsum(np.linalg.norm(np.diff(path,axis=0),axis=1))]
 samples=np.linspace(0,arc[-1],max(2,round(arc[-1])+1))
 centerline=np.column_stack([np.interp(samples,arc,t) for t in path.T])
 profile=nd.gaussian_filter1d(height(centerline),7,mode='nearest')
 for idx,(p,q) in enumerate(zip(path,path[1:])):
  s=patch(np.array([p,q]),w/2+4)
  dist,f=distance(p,q,s)
  amt=1-smooth((dist-w/2)/2.8)
  level=np.interp(arc[idx]+f*(arc[idx+1]-arc[idx]),samples,profile)
  level+=.10 if name=='sidewalk' else -.018*np.minimum(dist,w/2)
  total[s]+=amt*level;weights[s]+=amt;cover[s]=np.maximum(cover[s],amt)
ground+=cover*(total/np.maximum(weights,1e-6)+noise*.055-ground)
# The walkways project beyond the OSM ground-floor footprint.
pads=[]
for h in d['buildings']:
 p=np.array(h['p'])
 ring=np.vstack([np.linspace(a,b,max(1,round(np.linalg.norm(b-a))),endpoint=False) for a,b in zip(p,p[1:])])
 level=height(ring).mean()
 pads.append(float(level))
 s=patch(p,18)
 mask=polygon(p)[s]
 dist=nd.distance_transform_edt(~mask)
 if h['name']=='улица Щорса 1':
  front=z[s]-.298*x[s]
  dist=np.where((x[s]>-15)&(x[s]<52)&(front>205)&(front<211),np.maximum(0,210-front-4),dist)
 delta=level-ground[s]
 # Wider transitions on the downhill side, leaving a small visible plinth.
 weight=1-smooth((dist-.15)/(4+np.abs(delta)*5))
 ground[s]+=weight*delta
# Blend a surveyed-direction forecourt into the actual road at its near edge.
# Building base levels are inferred from the DEM, not measured at entrances.
for index,left,right,near,far in [(4,-17,53,194,205),(98,121,161,194,215)]:
 s=patch(np.array([[left,175],[right,285]]),14)
 xx1=x[s];zz1=z[s];depth=zz1-.298*xx1
 road=nd.map_coordinates(ground,[near+.298*xx1-Z,xx1-X],order=1)
 t=np.clip((depth-near)/(far-near),0,1)
 slab=(1-t)*road+t*pads[index]-.024*np.sin(np.pi*t)+noise[s]*.038
 strength=smooth((xx1-left+6)/7)*smooth((right+6-xx1)/7)*smooth((depth-near)/2)*smooth((far+5-depth)/4)
 ground[s]+=strength*(slab-ground[s])
# Raised stop and taper at path access.
s=patch(np.array([[97.6,226.25]]),11)
a=x[s]-97.6;b=z[s]-226.25
along=.963*a+.27*b
across=.963*b-.27*a
ground[s]+=smooth((6-abs(along))/2.7)*smooth((3.75-abs(across))/1.85)*(.094+dem[802,1058]-ground[s])
for a,b,r,depth in [[68,215,1.8,.051],[15,203,1.25,.025],[-28.2,68,1.3,.031]]+[[a,b,max(.82,r),.039] for a,b,r in d['holes']]:
 s=patch(np.array([[a,b]]),r+1)
 ground[s]-=depth*smooth(1-np.hypot(x[s]-a,z[s]-b)/r)
water=[]
for key,kind,coords in json.load(open('tools/hydro.json')):
 p=np.array(coords)
 if kind=='water':
  mask=polygon(p);level=float(np.percentile(dem[mask],25))
  dist=nd.distance_transform_edt(~mask)-nd.distance_transform_edt(mask)
  ground+=(level+np.clip(dist*.125,-1.3,.64)-ground)*(1-smooth((dist-2)/10))
  water.append(dict(id=key,p=coords[:-1],level=level))
 else:
  line=[]
  for a,b in zip(p,p[1:]):
   if max(a[1],b[1])<Z-30 or min(a[1],b[1])>Z+H+30:continue
   line.extend(np.linspace(a,b,max(1,round(np.linalg.norm(a-b)/9)),endpoint=False))
  line=np.array(line)
  heights=np.minimum.accumulate(nd.gaussian_filter1d(height(line),4))-.28
  for k,(a,b) in enumerate(zip(line,line[1:])):
   s=patch(np.array([a,b]),9)
   dist,f=distance(a,b,s)
   target=heights[k]+f*(heights[k+1]-heights[k])+np.clip((dist-1.6)*.24,-.48,.5)
   ground[s]+=(target-ground[s])*(1-smooth((dist-2)/6))
  water.append(dict(id=key,stream=np.column_stack([line,heights]).round(3).tolist()))
# Keep adjoining road and building transitions continuous. Store signed mm.
ground=nd.gaussian_filter(ground,.57)
bias=float(ground[region].mean());ground-=bias
for w in water:
 if 'level' in w:w['level']-=bias
 else:
  for row in w['stream']:row[2]-=bias
assert np.max(abs(ground))<32.76
np.rint(ground*1000).astype('<i2').tofile(out/'relief.raw')
# Shared 1 m boundary vertices even for sparse tiles. Clockwise in Godot.
templates={}
for step in [2,4,8]:
 pts=np.array([(a,b) for b in range(65) for a in range(65) if a in (0,64) or b in (0,64) or (a%step==0 and b%step==0)])
 templates[str(step)]=dict(offset=(pts[:,1]*65+pts[:,0]).tolist(),index=Delaunay(pts).simplices.ravel().tolist())
meta=dict(source='Copernicus DEM GLO-30 N54 E031',sha256=hashlib.sha256(tile.read_bytes()).hexdigest(),x=X,z=Z,width=W,height=H,mean_m=center+bias,range_m=[float(ground[region].min()),float(ground[region].max())],pads=(np.array(pads)-bias).round(3).tolist(),water=water,templates=templates)
(out/'relief.json').write_text(json.dumps(meta,separators=(',',':')))
print(meta['mean_m'],meta['range_m'],np.max(np.hypot(*np.gradient(ground))[region]))
for v in notes['views']:
 if v['id'] in rules:
  i=round((v['lon']-d['origin'][1])*64343-X);j=round((d['origin'][0]-v['lat'])*111320-Z)
  print(v['id'],round(float(ground[j,i]),2),round(float(ground[j+12,i]-ground[j,i]),2))
