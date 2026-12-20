"""One-time migration of the 2.1 baseline to editable districts. Never overwrite an edited sector."""
import sys,json,math,xml.etree.ElementTree as ET
from pathlib import Path
from shapely.geometry import Polygon,LineString,Point
from shapely.ops import unary_union
from shapely.geometry.polygon import orient
from collections import defaultdict
base=Path('game/district')
data=json.load(open('game/map.json'))
def write(p,v):
 with p.open('x') as out:json.dump(v,out,ensure_ascii=False,indent=1)
origin=data['origin']
# Three older drive/footway endpoints extended into walls.
for r in data['roads']:
 end={(187,22):[154,126],(-14,-4):[-21.9,-5.57],(-5,-19):[-4.8,-20.1]}.get(tuple(r[2][0]))
 if end:r[2][-1]=end
buildings=data['buildings']
polys=[Polygon(h['p']) for h in buildings]
boundary=Polygon(data['boundary'])
for i,h in enumerate(buildings):
 h['pad']=i
 if h['name']=='1-й Минский тупик 3':h.update(n=5,estimated=True,reference='extra0')
 if h['name']=='улица Щорса 1':h['scene']='mikei'
 if h['name']=='улица Щорса 1А':h['reference']='r1'
root=ET.parse(sys.argv[1])
nodes={n.get('id'):((float(n.get('lon'))-origin[1])*64343,(origin[0]-float(n.get('lat')))*111320) for n in root.findall('node')}
for way in root.findall('way'):
 tags={t.get('k'):t.get('v') for t in way.findall('tag')}
 if 'building' not in tags:continue
 pts=[nodes[p.get('ref')] for p in way.findall('nd')]
 if len(pts)<4:continue
 q=Polygon(pts).buffer(0)
 if q.area<5 or not boundary.intersects(q) or any(b.intersection(q).area>q.area*.27 for b in polys):continue
 buildings.append(dict(p=[[round(x,2),round(y,2)] for x,y in orient(q,-1).exterior.coords],name=tags.get('addr:street','')+' '+tags.get('addr:housenumber',''),kind='yes',n=int(tags.get('building:levels',1)),estimated='building:levels' not in tags,osm=way.get('id')))
 polys.append(q)
# Additional circulation in metres. The drawing frame is aligned to Minskaya.
blocked=unary_union(polys)
def p(x,z):return (round(x*.965926-z*.258819,2),round(z*.965926+x*.258819,2))
def road(key,w,*pts):
 line=LineString([p(*pt) for pt in pts]).intersection(boundary)
 cut=line.difference(blocked.buffer(w*.5+.32))
 for part in getattr(cut,'geoms',[cut]):
  if part.length>2:
   data['roads'].append([key,w,[[round(x,2),round(y,2)] for x,y in part.coords]])
def access(*pts):road('service',3.3,*pts)
def path(*pts):road('path',1.33,*pts)
def walk(*pts):road('footway',1.66,*pts)
# Eastern housing courtyards, inner drives, foot connections behind Minskaya 13.
access((-14,17),(14,18),(50,14))
access((50,14),(74,15),(91,17),(122,18),(169,17),(184,17))
access((79,15),(77,73),(75,96),(76,111),(81,118))
access((121,18),(119,64),(117,94),(123,104))
access((165,17),(164,91),(182,88),(210,75))
access((26,101),(52,99),(76,104),(117,94),(147,95),(166,91))
access((-13,99),(-44,99),(-46,126),(-44,166),(-41,183))
access((-12,184),(-9,195),(22,197),(34,200),(113,201))
access((113,216),(105,228),(31,227),(23,222),(-52,222),(-65,211),(-66,184))
walk((-221,-8),(-176,-8),(-111,-9),(-14,-12),(178,-15))
walk((-13,46),(12,47),(26,45),(48,41))
walk((26,101),(20,105),(21,173),(26,182))
walk((51,98),(57,106),(63,112),(63,166),(74,174))
walk((164,177),(169,170),(170,97),(182,88))
walk((182,88),(197,95),(198,172),(208,183))
walk((209,177),(216,176),(235,176),(235,80),(211,75))
path((-144,185),(-96,161),(-61,126),(-44,99))
path((-155,182),(-86,173),(-44,166),(-14,174))
path((-176,93),(-129,96),(-76,119),(-14,174))
path((-67,183),(-70,126),(-96,78),(-145,54),(-156,55))
path((-53,216),(-58,257),(-74,277),(-125,310),(-144,346))
path((-58,257),(10,248),(23,226))
path((25,302),(21,275),(-4,254),(-58,257))
path((-139,425),(-111,406),(-51,370),(-45,329),(25,302))
# Central open area, western courtyard and private sector.
access((-176,93),(-185,99),(-193,113),(-189,170),(-181,185),(-169,196))
access((-375,117),(-342,116),(-299,121),(-274,126),(-244,133))
access((-221,9),(-181,10),(-176,16))
path((-375,83),(-356,88),(-311,86),(-302,78))
path((-356,88),(-354,54),(-335,37),(-334,27))
path((-302,78),(-317,52),(-354,54))
walk((-269,21),(-267,79),(-275,103),(-274,126))
path((-176,93),(-218,102),(-244,133),(-278,158),(-304,201),(-310,237))
path((-375,124),(-364,155),(-361,213),(-375,234))
path((-375,117),(-403,117))
path((-403,228),(-396,231),(-375,228))
path((-402,19),(-378,24),(-375,29))
path((-402,123),(-427,124),(-460,120),(-487,120))
path((-292,300),(-345,310),(-405,320),(-431,324))
# Access from Shchorsa to post office, south yard and stops.
access((-265,256),(-233,242),(-207,235),(-194,246),(-184,270),(-173,297))
path((-173,297),(-155,319),(-144,346))
path((-233,242),(-224,288),(-194,335),(-192,380),(-197,397))
path((-195,135),(-218,105),(-225,91))
path((-156,55),(-146,20),(-145,-13))
walk((113,199),(125,197),(172,199),(211,202))
print(len(buildings),len(data['roads']))
routes=unary_union([LineString(v).buffer(w/2+.63) for _,w,v in data['roads']])
sectors=defaultdict(lambda:{'buildings':[],'roads':[],'rails':[],'trees':[],'fences':[],'holes':[]})
def section(x,z):
 return sectors['s%+03d_%+03d'%(math.floor(x/128),math.floor(z/128))]
for h,q in zip(buildings,polys):section(q.centroid.x,q.centroid.y)['buildings'].append(h)
for r in data['roads']:section(*r[2][0])['roads'].append(r)
for r in data['rails']:section(*r[0])['rails'].append(r)
for k in ['trees','fences','holes']:
 for item in data[k]:
  if k=='trees' and (routes.contains(Point(*item[:2])) or blocked.contains(Point(*item[:2]))):continue
  section(*item[:2])[k].append(item)
for key,values in sectors.items():
 folder=base/key;folder.mkdir(exist_ok=True)
 write(folder/'geometry.json',{k:v for k,v in values.items() if k!='trees'})
 write(folder/'vegetation.json',values['trees'])
write(base/'index.json',dict(origin=origin,boundary=data['boundary'],credit=data['credit'],approximate=data['approximate'],sectors=sorted(sectors)))
