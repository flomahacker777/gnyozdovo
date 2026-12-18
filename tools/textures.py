# Poly Haven CC0. Retrieve unmodified maps and verify checksums.
import json,subprocess,hashlib,concurrent.futures as cf
from pathlib import Path
def fetch(item):
 name,kind,ext,size,filename=item
 src=json.loads(subprocess.check_output(['curl','-fsSL','https://api.polyhaven.com/files/'+name]))[kind][size][ext]
 buf=subprocess.check_output(['curl','-fsSL','--retry','2',src['url']])
 assert hashlib.md5(buf).hexdigest()==src['md5']
 Path('game/'+filename+'.'+ext).write_bytes(buf)
jobs=[('overcast_soil_puresky','hdri','hdr','2k','clouds')]
for name,key in [('grass_path_2','meadow'),('asphalt_02','road'),('brown_brick_02','clay')]:
 for kind,suff in [('Diffuse',''),('nor_gl','_n'),('arm','_arm')]:
  jobs.append((name,kind,'jpg','1k',key+suff))
with cf.ThreadPoolExecutor(5) as pool:list(pool.map(fetch,jobs))
