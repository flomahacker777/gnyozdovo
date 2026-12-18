# python tools/map.py extract.osm  (shapely, pillow, numpy)
# https://api.openstreetmap.org/api/0.6/map?bbox=31.794,54.778,31.814,54.789
# Derived database map.json and surface mask © OpenStreetMap contributors ODbL 1.0
import sys,json,random
from shapely.geometry import Polygon,LineString,Point
from shapely.ops import unary_union
from PIL import Image,ImageDraw,ImageFilter
import xml.etree.ElementTree as ET
root=ET.parse(sys.argv[1])
def tags(n):return {t.get('k'):t.get('v') for t in n.findall('tag')}
N={n.get('id'):((float(n.get('lon'))-31.8066171)*64343,(54.7848167-float(n.get('lat')))*111320) for n in root.findall('node')}
W=[(tags(w),[N[n.get('ref')] for n in w.findall('nd')]) for w in root.findall('way')]
random.seed(13)
# Screen boundary, approximate bearing from street intersections
edge=[(75,695),(230,665),(340,685),(451,718),(525,770),(628,797),(705,807),(819,893),(870,1018),(870,1170),(845,1330),(792,1410),(660,1422),(540,1370),(386,1389),(270,1347),(98,1219),(32,1140),(15,877),(25,812)]
boundary=Polygon([(.95*(x-603)+.31*(z-1018),.95*(z-1018)-.31*(x-603)) for x,z in edge])
def coords(line):return [[round(x,2),round(y,2)] for x,y in line.coords]
data=dict(origin=[54.7848167,31.8066171],credit='© OpenStreetMap contributors https://osm.org/copyright ODbL 1.0',boundary=coords(boundary.exterior),buildings=[],roads=[],rails=[],approximate=['boundary','trees','garages','facades','sidewalks','library wing height','floors if estimated=true'])
blocks=[]; routes=[]
def building(p,t,kind=''):
 q=Polygon(p).buffer(0)
 if q.area<5 or not boundary.contains(q.centroid) or q.geom_type!='Polygon':return
 addr=t.get('addr:street','')+' '+t.get('addr:housenumber','')
 if not kind and addr=='улица Щорса 8' and q.centroid.y>130:
  building([(59,114),(70,117),(53,181),(42,178)],t,'panel')
  building([(39,172),(57,177),(53,192),(35,186)],{},'library')
  return
 if not kind and addr=='улица Щорса 6':
  building([(101,126),(112,129),(94,190),(82,187)],t,'panel')
  building([(80,184),(98,189),(94,203),(76,198)],{},'shop')
  return
 blocks.append(q)
 data['buildings'].append(dict(p=coords(q.exterior),name=addr,n=int(t.get('building:levels','1')),estimated='building:levels' not in t,kind=kind or t['building']))
def roads(line,w,tag):
 cut=line.intersection(boundary.buffer(12))
 for s in getattr(cut,'geoms',[cut]):
  if s.is_empty or s.length<1: continue
  routes.append(s.buffer(w/2))
  if tag=='rail':data['rails'].append(coords(s))
  else:data['roads'].append([tag,w,coords(s)])
for t,p in W:
 if 'building' in t and len(p)>3:building(p,t)
 if t.get('railway')=='rail':roads(LineString(p),5,'rail')
 if 'highway' in t:
  name=t.get('name',t['highway'])
  w={'Минская улица':6,'улица Щорса':7,'path':1,'footway':1.7,'service':3.6}.get(name,4.4)
  if name=='1-й Минский тупик':
   p=[(x+2.35 if -90<y<115 else x,y) for x,y in p]
   w=3.1
  if name=='residential' and any(abs(x+26)<2 and abs(y-44)<2 for x,y in p):w=6.4
  roads(LineString(p),w,name)
  if name=='улица Щорса':
   for side in (-1,1):roads(LineString(p).offset_curve(side*(w/2+1.6)),1.6,'sidewalk')
building([(-7,-23),(-.2,-21.3),(1,-26.1),(-5.8,-27.8)],{},'garage')
building([(-222,137),(-197,132),(-199,122),(-224,127)],{},'post')
building([(-251,131),(-239,134),(-220,61),(-232,58)],{'building:levels':5,'addr:street':'улица Щорса','addr:housenumber':'18'},'estimated')
roads(LineString([(187,22),(182,31),(176,44),(154,124),(154,132)]),4.3,'residential')
roads(LineString([(181,33),(197,37),(194,44)]),4.6,'service')
roads(LineString([(30,198),(36,188),(54,193)]),6.8,'service')
roads(LineString([(68,210),(79,180),(94,127)]),3.7,'service')
roads(LineString([(-239,157),(-233,144),(-217,138),(-195,135)]),8,'service')
roads(LineString([(31,199),(36,179),(49,132)]),4.3,'service')
roads(LineString([(31,194),(55,201),(95,211)]),3,'footway')
roads(LineString([(-214,146),(-204,135),(-193,138)]),6,'service')
roads(LineString([(-197,136),(-160,116),(-142,63)]),1.1,'path')
roads(LineString([(-14,-4),(-24,-6)]),1.65,'footway')
roads(LineString([(-5,-19),(-4,-24)]),4,'service')
roads(LineString([(-15,14),(-6,16),(5,17),(14,22),(25,23)]),.89,"path")
data['approximate']+=['post','shop','estimated','supplementary paths','potholes','parked cars','smoothed surface heights']
# Copernicus DEM GLO-30. Lower quantile suppresses roof and canopy spikes.
import numpy as np
dem=np.asarray(Image.open('refs/dem.tif'))
rows=[]
for z in range(-400,601,20):
 row=[]
 for x in range(-720,401,20):
  u=.8066171*2400+x*2400/64343
  v=.2151833*3600+z*3600/111320
  row.append(np.percentile(dem[round(v)-2:round(v)+3,round(u)-2:round(u)+3],25))
 rows.append(row)
a=np.array(rows)
for k in range(8):
 t=np.pad(a,1,mode='edge')
 a=sum(t[j:j+51,i:i+57] for j in range(3) for i in range(3))/9
data['elevation']=(a-a[20,36]).round(3).tolist()
# Fences have openings at side streets. Approximate, from panorama observations.
data['fences']=[[-46,-33,-7,-23,'852331'],[0,-21.3,39,-11.55,'902434'],[53,-8,95,2.4,'794d41'],[-306,-103,-228,-82,'236050'],[-413,-86,-428,-31,'823128'],[-420,-5,-450,102,'823128'],[154,17,177,22.75,'5b5146']]
data['fences'][5][:4]=[-422,1,-451,105]
data['fences'][4][:4]=[-399,-85,-417,-15]
# contact occlusion and surface classification, 4 pixels/m
def pix(p):return [(round((x+680)*4),round((z+320)*4)) for x,z in p]
mask=Image.new('L',(4096,3072)); draw=ImageDraw.Draw(mask)
dirt=Image.new('L',mask.size);dd=ImageDraw.Draw(dirt)
for tag,w,p in data['roads']:
 if tag in ('path','track','1-й Минский тупик'):
  dd.line(pix(p),210,int(w*4),joint='curve')
  if tag.startswith('1-'):dd.line(pix(p),97,2)
  continue
 draw.line(pix(p),255,int(w*4),joint='curve')
for p in data['rails']:draw.line(pix(p),255,18)
dd.polygon(pix([(-23,48),(19,56),(13,89),(-31,81)]),215)
ao=Image.new('L',mask.size,255); d=ImageDraw.Draw(ao)
for b in blocks:d.polygon(pix(b.exterior.coords),58)
free=boundary.difference(unary_union(routes+blocks).buffer(1.7))
from shapely.prepared import prep
free=prep(free)
trees=[[-21,-10,3.6],[-24,-1,3.5],[-23,-2,3.7],[-24,0,3.2],[32,181,12],[26,179,12],[69,179,14],[69,188,12],[101,205,10],[184,36,13],[184,38,12],[-218,137,15],[-221,136,13],[-214,136,3.8]]
for x,z,n,dx,dz,h in [(-7,10,5,.65,.76,3.8),(-23,-10,5,-1,4,3),(-280,-84,10,8,2.16,14),(25,189,6,2,-7,14),(63,182,6,2,-7,16),(-405,-63,12,-2.5,10,11),(-222,137,6,-6,2,14),(-120,-40,15,5,1.3,15),(-397,-71,12,-2.5,10,3.8)]:
 for j in range(n):
  trees.append([x+j*dx,z+j*dz,h*random.uniform(.76,1.14)])

for i in range(2200):
 x=random.uniform(-660,340);z=random.uniform(-210,500)
 if free.contains(Point(x,z)) and not (-222<x<-125 and 49<z<126):
  h=random.uniform(6,15)
  trees.append([round(x,1),round(z,1),round(h,1)])
  a,b=pix([(x,z)])[0];r=h*.9
  d.ellipse((a-r,b-r,a+r,b+r),147)
data['trees']=[v for v in trees if not (-33<v[0]<22 and 45<v[1]<90) and not (-420<v[0]<-410 and -10<v[1]<10)]
data["trees"]+=[[32,82,13],[25,88,14],[18,96,12],[26,36,13],[27,55,14],[24,64,13],[22,76,15],[-18,39,12],[-19,-10,3.9],[-18,-9,3.5],[-19,-11,3.6],[-9,11,3],[-11,23,2.4]]
for x,z,h in trees:
 a,b=pix([(x,z)])[0];r=h*.8
 d.ellipse((a-r,b-r,a+r,b+r),135)
# Road wear atlas. Red is patch, green is a depression, blue is crack.
defect=Image.new('RGB',(1024,1024))
pen=ImageDraw.Draw(defect)
for _ in range(28):
 x=random.randrange(950);y=random.randrange(940)
 if _<6:pen.rounded_rectangle((x,y,x+random.randint(30,90),y+60),8,(170,0,0))
 angle=random.uniform(0,6)
 for j in range(32):
  angle+=random.gauss(0,.37)
  u=x+np.cos(angle)*6;v=y+np.sin(angle)*6
  pen.line((x,y,u,v),(0,0,random.randint(100,245)),random.choice([1,1,2]))
  x,y=u,v
defect.save('game/repairs.png')
data['holes']=[[-7,74,.68],[2,78,.84],[-12,72,.42],[-14,79,1.15],[-13,-11,.55],[-11.3,-10.7,.28],[-215,148,.94],[-208,146,.82],[-202,145,.61],[-210,148,.46],[25,198,.34]]
for tag,w,p in data['roads']:
 if tag in ['Минская улица','улица Щорса','residential']:
  line=LineString(p)
  for _ in range(int(line.length/25)):
   pt=line.interpolate(random.random()*line.length)
   data['holes'].append([round(pt.x+random.uniform(-1,1),2),round(pt.y,2),round(random.uniform(.23,.66),2)])

Image.merge('RGB',(mask,ao.filter(ImageFilter.GaussianBlur(6)),dirt.filter(ImageFilter.GaussianBlur(1)))).save('game/land.png')
json.dump(data,open('game/map.json','w'),ensure_ascii=False)
print(boundary.bounds,len(blocks),len(trees),len(data['rails']))
