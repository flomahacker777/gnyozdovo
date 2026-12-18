import json,pathlib,subprocess,hashlib,concurrent.futures as cf
def fetch(url):
 return subprocess.check_output(['curl','-fsSL','--max-time','60',url])
def model(n):
 d=json.loads(fetch('https://api.polyhaven.com/files/'+n))['gltf']['1k']['gltf']
 for k,v in {n+'.gltf':d,**d['include']}.items():
  assert v['url'].startswith('https://dl.polyhaven.org/') and '..' not in k and not k.startswith('/')
  p=pathlib.Path('refs')/n/k
  if p.exists() and hashlib.md5(p.read_bytes()).hexdigest()==v['md5']: continue
  b=fetch(v['url']);assert hashlib.md5(b).hexdigest()==v['md5']
  p.parent.mkdir(parents=True,exist_ok=True);p.write_bytes(b)
 print(n,'ok')
with cf.ThreadPoolExecutor(4) as pool:list(pool.map(model,['shrub_01','grass_medium_01','painted_wooden_bench','tree_small_02']))
