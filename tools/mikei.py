"""Measured in metres. Blender X follows shop front from east to west.
Origin halfway along shop glazing. Outward normal -Y."""
import bpy as b, os, math, sys
from mathutils import Vector
from math import sin,cos,pi
b.ops.wm.read_factory_settings(use_empty=True)
sc=b.context.scene
V=[];F=[];M=[];UV=[]
def face(ids,m,uv=None):
 F.append(ids);M.append(m)
 if uv is None:
  pts=[V[i] for i in ids];span=[max(c)-min(c) for c in zip(*pts)]
  axis=span.index(min(span));k=1 if axis==0 else 0
  uv=[(p[k]/3.8,p[2 if axis!=2 else 1]/3.8) for p in pts]
 UV.extend(uv)
def box(m,x,y,z,w,d,h,tilt=0):
 i=len(V)
 for a in [-1,1]:
  for j in [-1,1]:
   for k in [-1,1]:V.append((x+a*w/2,y+j*d/2,z+k*h/2+a*tilt/2))
 for f in [(0,4,5,1),(6,2,3,7),(2,0,1,3),(4,6,7,5),(0,2,6,4),(1,5,7,3)]:
  face([i+j for j in f],m)
def plane(m,x,y,z,w,h,rect=(0,0,1,1),flip=False):
 i=len(V);u,v,U,W=rect
 if flip:u,U=U,u
 V.extend([(x-w/2,y,z-h/2),(x+w/2,y,z-h/2),(x+w/2,y,z+h/2),(x-w/2,y,z+h/2)])
 face([i,i+1,i+2,i+3],m,[(u,1-W),(U,1-W),(U,1-v),(u,1-v)])
def pipe(m,p,q,r,n=10):
 a=Vector(p);d=Vector(q)-a;u=d.orthogonal().normalized()*r;v=d.normalized().cross(u);start=len(V)
 for j in range(n):
  t=2*pi*j/n
  for k in [0,1]:V.append(tuple(a+u*cos(t)+v*sin(t)+d*k))
 for j in range(n):
  l=start+j*2;o=start+(j+1)%n*2
  face([l,o,o+1,l+1],m,[(0,0),(.1,0),(.1,1),(0,1)])
def strip(x,y,z,w,h,m):
 plane(m,x,y,z,w,h,(.006,.758,.992,.99))
# 67.6 m footprint from OSM. Six groups of windows separated by facade joints.
width=67.6;half=width/2
box('brick',0,11.75,7.83,width,11.4,15.66)
box('shadow',0,5.83,8,width-.2,.18,15)
box('cement',0,11.6,15.67,width+.48,12.4,.27)
box('zinc',0,11.6,15.92,width+.58,12.51,.12)
box('brick',0,5.55,2.1,width,1,4.2)
# Balcony conditions, read left to right, 2nd floor first.
bal={1:'WWOW',3:'GWOA',6:'OWWW',8:'WWOO',11:'OWAG',13:'WGWW',16:'WWOW',18:'WOBO',21:'WWAG',23:'GOWW'}
step=width/25
def brick(x,w,z,h):
 if w<.005:return
 # courses on all four floors, aligned around deep reveals
 box('brick',x,5.595,z,w,.83,h)
def balcony(x,z,code,j):
 y=4.49
 box('soffit',x,y,z,2.54,1.43,.17)
 box('zinc',x,3.77,z+.02,2.59,.055,.094)
 for a in [-1,1]:
  pipe('metal',(x+1.215*a,3.85,z+.08),(x+1.215*a,3.85,z+1.12),.027)
  pipe('metal',(x+1.215*a,3.85,z+1.09),(x+1.215*a,5.17,z+1.09),.024)
 pipe('metal',(x-1.24,3.85,z+1.1),(x+1.24,3.85,z+1.1),.027)
 if code=='O':
  for k in range(19):box('metal',x-1.17+k*.13,3.86,z+.57,.019,.024,.98)
  box('aged',x,3.92,z+.36,2.34,.04,.48)
  for s in [-1,1]:
   for k in range(8):box('metal',x+s*1.22,3.96+k*.15,z+.57,.022,.021,.98)
  return
 clad={'B':'blue','G':'aged','W':'enamel','A':'zinc'}[code]
 box(clad,x,3.808,z+.57,2.48,.068,1.03)
 for s in [-1,1]:
  box(clad,x+s*1.209,4.5,z+.57,.067,1.35,1.03)
  box('glazing',x+s*1.21,4.5,z+1.907,.019,1.35,1.61)
  box('frame',x+s*1.21,4.51,z+1.88,.055,.043,1.57)
 for k in [-1,0,1]:box('trim',x+k*.6,3.769,z+.574,.017,.013,1.014)
 box('glazing',x,3.865,z+1.9,2.4,.018,1.65)
 for q in [1.1,2.715]:box('frame',x,3.825,z+q,2.49,.083,.061)
 count=4 if code in ['G','A'] else 3
 for k in range(count+1):box('frame',x-1.21+k*2.42/count,3.818,z+1.921,.053,.085,1.58)
 if code in ['G','A']:box('frame',x,3.82,z+2.34,2.47,.05,.038)
 if j==3:box('zinc',x,4.48,z+2.77,2.65,1.58,.1)
for j in range(4):
 z=4.18+j*2.84
 brick(0,width,z+.365,.73)
 brick(0,width,z+2.55,.58)
 for i in range(25):
  x=(i-12)*step
  isbal=i in bal
  w=1.77 if isbal else 1.41
  for a in [-1,1]:
   brick(x+a*(step+w)/4,(step-w)/2,z+1.495,1.53)
   box('frame',x+a*(w/2-.032),5.31,z+1.49,.066,.094,1.52)
  idx=[1,0,3,0,0,2,1,3,2,0,1,0,3][(i+j*3)%13]
  plane('window',x,5.365,z+1.49,w,1.515,(idx*.25+.003,.255,(idx+1)*.25-.003,.495))
  box('frame',x+[-.005,-.033,-.006,-.007][idx],5.31,z+1.49,.05,.08,1.51)
  for q in [.75,2.227]:box('frame',x,5.31,z+q,w,.1,.047)
  box('trim',x,5.186,z+.715,w+.12,.426,.052)
  if isbal:
   box('frame',x-.46,5.133,z+.428,.78,.1,.78)
   balcony(x,z+.038,bal[i][j],j)
for x in [-33.37,-16.3,-.89,16.33,33.45]:
 pipe('drain',(x,5.024,4),(x,5.024,15.72),.076,14)
 for j in range(6):pipe('metal',(x,5.024,4.2+j*2.1),(x,5.024,4.25+j*2.1),.088)
for i in []:
 x=step*i-.44
 for z in [4.57,7.41,10.25,13.09]:
  box('brick',x,5.54,z,.95,.8,.68)
  plane('window',x,5.111,z+.18,.91,.44,(.01,.285,.23,.47))
# Raised glazing, interior shelving behind security glass and concrete canopy.
box('shadow',0,3.04,1.94,width,4.02,3.88)
box('cement',0,2.6,.37,width,5.19,.74)
box('soffit',0,2.23,3.204,width+.19,5.79,.265)
box('oxide',0,2.26,3.76,width+.23,5.79,1.12)
box('trim',0,2.22,4.368,width+.39,5.97,.115)
box('metal',0,-.669,3.165,width+.22,.094,.084)
for i in range(14):
 x=(i-6.5)*width/14
 strip(x,-.653,3.761,width/14,1.139,'rib')
 strip(x,-.012,.47,width/14,.92,'base')
 box('seam',x-width/28,-.664,3.76,.024,.018,1.122)
for i in range(8):
 x=(i-3.5)*width/8
 plane('shelf',x,.977,1.93,width/8,2.36,(.004,.503,.993,.747),i%2)
 if i in (0,1,7):
  plane('slat',x,.462,2.1,width/8,1.982)
 elif i in (2,4,6):
  plane('slat',x,.48,1.146,width/8,.492)
 for z in [1.12,1.61,2.04]:box('shelfedge',x,.838,z,width/8,.29,.032)
for i in range(36):
 x=(i-17.5)*width/36
 box('anodized',x-width/72,-.028,1.96,.061,.142,2.24)
 if i in (31,32,33):continue
 box('shopglass',x,.018,1.997,width/36-.044,.014,2.146)
 box('anodized',x,-.029,2.744,width/36,.081,.034)
 if i%4==1:box('slat',x,.096,2.88,width/36,.022,.36)
for z in [.922,3.036]:box('frame',0,-.044,z,width,.18,.079)
# compressor bank, freestanding vending machine
for x in [1.49,2.32,3.15,3.98]:
 box('aged',x,-.31,2.68,.809,.56,.667)
 pipe('shadow',(x-.071,-.58,2.66),(x-.071,-.615,2.66),.255,24)
 box('shadow',x-.07,-.596,2.66,.47,.025,.46)
 for i in range(-5,6):box('zinc',x-.07+i*.04,-.624,2.66,.009,.021,.433)
 box('trim',x,-.3,2.3,.81,.62,.045)
for x in [7.4]:
 box('enamel',x,-.51,1.112,1.18,.88,2.04)
 box('blue',x-.27,-.956,1.31,.45,.032,.58)
 box('shadow',x-.27,-.98,1.32,.37,.025,.5)
 box('metal',x+.27,-.97,1.56,.31,.05,.46)
 for j in range(8):box('trim',x,-.967,.323+j*.031,.87,.02,.014)
# Entrance canopy, corner kiosk, access ramp
box('mustard',31.77,-.102,1.56,4.05,.316,3.017)
box('oxide',31.73,-.528,2.381,2.88,.85,.205)
for x in [25.68,27.04,28.4]:
 box('shadow',x,-.08,1.773,1.36,.16,2.506)
 box('shopglass',x,-.19,1.765,1.34,.014,2.46)
 for dx in [-.645,.645]:box('frame',x+dx,-.218,1.772,.064,.08,2.484)
 for z in [.69,2.53]:box('frame',x,-.22,z,1.28,.08,.102)
 box('trim',x+.51,-.295,1.49,.041,.046,.48)
box('cement',27,-1.02,.315,4.4,2.13,.63)
box('cement',20.5,-1.121,.067,8.6,1.89,.584,.55)
for i in range(10):
 x=16.48+i*.91
 pipe('trim',(x,-2,.12+i*.061),(x,-2,.99+i*.061),.022)
pipe('trim',(16.36,-2,.99),(24.8,-2,1.56),.035)
pipe('trim',(24.8,-2,1.56),(26,-2,1.56),.035)
for j in range(4):box('soffit',27.55,-2.865+j*.23,.16+.128*j,2.75,.254,.258)
box('enamel',20.55,-.695,3.77,5.73,.11,1.055)
for x in [15.81,-18.54]:
 pipe('oxide',(x,-2.61,.12),(x,-2.61,.842),.229,24)
 pipe('metal',(x,-2.61,.847),(x,-2.61,.898),.233,24)
 box('shadow',x,-2.61,.852,.316,.316,.01)
for j in range(7):
 box('trim',18.935+j*.931,-1.993,.58+j*.06,.023,.022,.78)
for j in range(12):
 box('slat',26.895,-.23,1.491+j*.065,1.037,.04,.019)
for x in [-11.4,12.7]:
 pipe('drain',(x,-.139,.11),(x,-.139,3.08),.049)
 pipe('drain',(x,-.139,.21),(x,-.351,.15),.049)
for z in [1.071,2.32]:
 box('trim',7.4,-.54,z,1.22,.96,.04)

for x in [-25,-18,-9,.9,9,15,22,29]:
 box('metal',x,-.878,4.35,.032,.61,.038)
 box('soffit',x,-1.128,4.273,.226,.173,.1)
# sidewalk, drop kerb, joints
for i in range(34):
 x=(i-16.5)*2
 box('concrete',x,-1.725,.029,1.993,3.45,.154)
 for dx in [-.5,.5]:box('kerb',x+dx,-3.515,.03,.992,.165,.161)
def finish(name,bevel=False):
 me=b.data.meshes.new(name);me.from_pydata(V,[],F);me.update()
 ob=b.data.objects.new(name,me);sc.collection.objects.link(ob)
 mats=list(dict.fromkeys(M))
 for mat in mats:
  ma=b.data.materials.get(mat) or b.data.materials.new(mat)
  ma.diffuse_color=(.42,.42,.42,1)
  me.materials.append(ma)
 layer=me.uv_layers.new()
 for f,m in zip(me.polygons,M):f.material_index=mats.index(m)
 for l,uv in zip(layer.data,UV):l.uv=uv
 V.clear();M.clear();F.clear();UV.clear()
 return ob
ob=finish('Щорса 1 · Универсам')
b.context.view_layer.objects.active=ob;ob.select_set(True)
if 'bake' in sys.argv:
 sc.render.engine='CYCLES';sc.cycles.samples=22;sc.cycles.max_bounces=3;sc.cycles.diffuse_bounces=2
 sc.world=b.data.worlds.new('Overcast')
 sc.world.use_nodes=True
 bg=sc.world.node_tree.nodes.get('Background')
 bg.inputs[0].default_value=(.93,.958,1,1);bg.inputs[1].default_value=1.15
 # Treat glazing as transparent to skylight during the diffuse bake
 for m in ['shopglass','glazing']:
  ma=b.data.materials[m];ma.use_nodes=True
  nd=ma.node_tree;nd.links.new(nd.nodes.new('ShaderNodeBsdfTransparent').outputs[0],nd.nodes.get('Material Output').inputs[0])
 me=ob.data
 me.color_attributes.new(name='Sky',type='FLOAT_COLOR',domain='CORNER')
 sc.render.bake.target='VERTEX_COLORS'
 b.ops.object.bake(type='DIFFUSE',pass_filter={'DIRECT','INDIRECT'},target='VERTEX_COLORS')
 print('BAKED',len(me.loops),[tuple(me.color_attributes[0].data[i].color) for i in [0,22,53,1292]],flush=True)
 for m in ['shopglass','glazing']:b.data.materials[m].use_nodes=False
b.ops.wm.save_as_mainfile(filepath=os.path.abspath('../Mikei.blend'))
b.ops.export_scene.gltf(filepath=os.path.abspath('game/assets/mikei/mikei.glb'),export_vertex_color='ACTIVE',export_format='GLB',export_yup=True)
