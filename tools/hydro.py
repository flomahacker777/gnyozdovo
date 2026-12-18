# python tools/hydro.py wider.osm from https://api.openstreetmap.org/api/0.6/map?bbox=31.79169,54.77791,31.81658,54.79000
import sys
import xml.etree.ElementTree as ET,json,numpy as np
r=ET.parse(sys.argv[1]);n={p.get('id'):((float(p.get('lon'))-31.8066171)*64343,(54.7848167-float(p.get('lat')))*111320) for p in r.findall('node')}
out=[]
for w in r.findall('way'):
 t={k.get('k'):k.get('v') for k in w.findall('tag')}
 if t.get('natural')=='water' or 'waterway' in t:
  p=np.array([n[q.get('ref')] for q in w.findall('nd')]); print(w.get('id'),t.get('waterway','water'),p.min(0).round(),p.max(0).round(),len(p))
  out.append([w.get('id'),t.get('waterway','water'),p.round(2).tolist()])
json.dump(out,open('tools/hydro.json','w'))
