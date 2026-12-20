"""Validate the editable district without opening Godot. Requires Shapely 2."""
import json
from pathlib import Path
from shapely.geometry import LineString,Polygon
from shapely.ops import unary_union
from shapely import make_valid
root=Path(__file__).resolve().parents[1]/'game/district'
def read(p):return json.loads((root/p).read_text())
d=read('index.json')
zones=[read(k+'/geometry.json') for k in d['sectors']]
trees=[p for k in d['sectors'] for p in read(k+'/vegetation.json')]
boundary=Polygon(d['boundary'])
assert boundary.is_valid
buildings=[h for z in zones for h in z['buildings']]
pads=[b['pad'] for b in buildings if 'pad' in b]
assert len(pads)==len(set(pads)) and max(pads)<len(read('../relief.json')['pads'])
assert all(Polygon(b['p']).is_valid and b['n']>0 for b in buildings)
assert sum(h.get('scene')=='mikei' for h in buildings)==1
streets=[r for z in zones for r in z['roads']]
rail=[LineString(r) for z in zones for r in z['rails']]
assert all(w>0 and LineString(p).length for k,w,p in streets)
walls=unary_union([Polygon(b['p']) for b in buildings])
lines=[LineString(p) for k,w,p in streets]
cross=[(k,l.intersection(walls).length) for (k,w,p),l in zip(streets,lines) if l.intersection(walls).length>.01]
assert not cross,cross
print('Sectors, buildings, estimated levels, trees',len(zones),len(buildings),sum(b['estimated'] for b in buildings),len(trees))
print('Area m²',round(boundary.area),'routes',len(lines),'rails',len(rail))
for name,rows in [('Motor', [l for (k,w,p),l in zip(streets,lines) if w>2]),('Pedestrian',[l for (k,w,p),l in zip(streets,lines) if w<=2]),('Rail',rail)]:
 print(name,'within contour (m)',round(sum(l.intersection(boundary).length for l in rows)))
drive=unary_union([l.buffer(w/2) for l,(k,w,_) in zip(lines,streets) if w>2]).intersection(boundary)
main=max(getattr(drive,'geoms',[drive]),key=lambda p:p.area)
for tag in ['Минская улица','улица Щорса','1-й Минский тупик']:
 assert all(l.intersection(main).length>0 for l,(k,w,_) in zip(lines,streets) if k==tag)
print('Main roads connected. No centerline enters a footprint.')
