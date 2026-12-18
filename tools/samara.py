"""Original 2115-inspired body in metres. Blender -b -P tools/samara.py"""
import bpy,bmesh,math,os
from math import sin,cos,pi,sqrt
bpy.ops.wm.read_factory_settings(use_empty=True)
def material(key,color,metal=0,rough=.44):
 m=bpy.data.materials.new(key)
 m.diffuse_color=tuple((int(color[i:i+2],16)/255)**2.2 for i in [0,2,4])+(1,)
 m.metallic=metal;m.roughness=rough
 return m
paint=material('Enamel','155037',.61,.25)
rubber=material('Rubber','212326')
chrome=material('Chrome','adbbb9',.7,.24)
glass=material('Smoke','33404a',.6,.18)
lens=material('Optic','e1ddc8',.36,.18)
orange=material('Amber','de7822',.32,.16)
red=material('Stop','b3231d',.25,.16)
def loft(name,rings,m,closed=True,bevel=0,smooth=True):
 V=[(x,-z,y) for row in rings for x,y,z in row]
 n=len(rings[0]);N=len(V);F=[]
 for s in range(0,N-n,n):
  for i in range(n if closed else n-1):
   a=s+i;b=s+(i+1)%n;F.append((a,b,b+n,a+n))
 if closed:F.extend([tuple(range(n)),tuple(range(N-n,N))])
 mesh=bpy.data.meshes.new(name);mesh.from_pydata(V,[],F);mesh.materials.append(m)
 bm=bmesh.new();bm.from_mesh(mesh)
 bmesh.ops.recalc_face_normals(bm,faces=list(bm.faces));bm.to_mesh(mesh);bm.free()
 o=bpy.data.objects.new(name,mesh);bpy.context.collection.objects.link(o)
 for poly in mesh.polygons:poly.use_smooth=smooth and len(poly.vertices)==4
 if bevel:
  mod=o.modifiers.new('radius','BEVEL');mod.width=bevel;mod.segments=3;mod.limit_method='ANGLE';mod.harden_normals=True
 return o
def pad(x,y,z,w,h,d,m,r=.012):
 return loft('Trim',[[(x+i*w/2,y+j*h/2,z+k*d/2) for i,j in [(-1,-1),(1,-1),(1,1),(-1,1)]] for k in [-1,1]],m,True,r,False)
def export(name):
 bpy.ops.object.select_all(action='SELECT')
 bpy.context.view_layer.objects.active=bpy.context.selected_objects[0]
 bpy.ops.object.convert(target='MESH');bpy.ops.object.join()
 bpy.context.object.name=name
 bpy.ops.export_scene.gltf(filepath=os.path.abspath('game/'+name+'.glb'),export_format='GLB',export_yup=True)
 bpy.ops.object.delete()
rows=[]
for i in range(111):
 z=-2.15+i*4.29/110
 end=max(0,(abs(z)-1.81)/.34)
 w=.837-.016*(z/2.15)**2-.12*end**3
 h=.854+.019*z-.115*max(0,(-z-.85)/1.30)**1.5-.061*end**2
 t=min(abs(z+1.32),abs(z-1.14))
 low=.215 if t>.347 else .296+sqrt(.347**2-t*t)
 r=[(.606,.205),(.648,low), (w-.012,low), (w,low+.027), (w+.003,low+.36*(h-low)),(w-.018,h-.059),(w-.052,h-.016),(w-.135,h),(.33,h+.018),(0,h+.023)]
 rows.append([(x,min(y,.52) if abs(x)<.68 and -.72<z<1.17 else y,z) for x,y in r+ [(-u,v) for u,v in reversed(r[:-1])]])
loft('Body',rows,paint)
for end in [-1,1]:
 rings=[]
 for i in range(41):
  x=(i-20)*.041
  z=end*(2.191-.154*(x/.82)**8)
  rings.append([(x,y,z-end*d) for y,d in [(.21,.32),(.19,.084),(.235,.012),(.378,0),(.411,.018),(.438,.018),(.478,.029),(.494,.082),(.481,.32)]])
 loft('Bumper',rings,paint,True,.008)
 loft('Band',[[(x,y,z) for x,y,z in row[4:6]] for row in rings],rubber,False)
pad(0,.285,-2.185,.91,.095,.026,rubber,.02)
for j in range(4):pad(0,.25+.023*j,-2.202,.83,.008,.01,rubber,.003)
for side in [-1,1]:
 for z in [-1.32,1.14]:
  rings=[]
  for i in range(29):
   a=pi*i/28
   rings.append([(side*x,.296+r*sin(a),z+r*cos(a)) for x,r in [(.801,.339),(.839,.337),(.851,.348),(.837,.366),(.812,.368)]])
  loft('Fender',rings,paint)
 pad(.829*side,.271,-.09,.064,.11,1.76,paint,.028)
 for z,d in [(-1.88,.41),(-.09,1.75),(1.803,.57)]:pad(.836*side,.458,z,.035,.065,d,rubber)
 for z in [.109,1.014]:
  pad(side*.832,.733,z,.043,.045,.171,rubber)
  pad(side*.833,.598,z+.125,.006,.407,.011,rubber,.001)
 pad(side*.89,.919,-.665,.236,.123,.16,rubber,.047)
 pad(side*.913,.922,-.587,.163,.088,.012,chrome,.005)
 for rear in [False,True]:
  bands=[]
  for j in range(17):
   f=j/16;x=.251+.55*f;z=(2.155 if rear else -2.18)*(1.-.026*f**4)
   y=.664 if rear else .579+.031*f;h=.184 if rear else .145+.021*f
   bands.append([(side*x,Y,Z) for Y,Z in [(y-h/2,z),(y+h/2,z),(y+h/2,z+(-.13 if rear else .13)),(y-h/2,z+(-.13 if rear else .13))]])
  loft('Tail' if rear else 'Light',bands[:14],red if rear else lens,True,.008,False)
  loft('Indicator',bands[13:],orange,True,.008,False)
  if rear:pad(side*.465,.695,2.155,.33,.041,.016,lens)
  else:
   for j in range(11):pad(side*(.281+j*.038),.589,-2.183+.016*(j/10)**4,.006,.12,.006,chrome,.002)
 pad(side*.59,.296,-2.174,.19,.076,.024,lens)
 pad(side*.56,.881,1.962,.085,.139,.11,paint)
pad(0,.947,1.968,1.557,.067,.196,paint,.03)
pad(0,.59,-2.163,.495,.157,.055,rubber)
for i in range(4):pad(0,.542+.03*i,-2.194,.47,.008,.011,chrome,.003)
pad(0,.596,-2.207,.083,.05,.024,chrome,.011)
# Tapered cabin. Split panels follow the roof rake.
def width(y):return .786-(y-.84)*.264
for side in [-1,1]:
 for start,end,top1,top2,m in [(-1.057,-.95,-.432,-.381,paint),(-.95,.18,-.381,.18,glass),(.18,.29,.18,.29,rubber),(.29,1.288,.29,.897,glass),(1.288,1.56,.897,1.019,paint)]:
  strips=[]
  for k in range(7):
   t=k/6;y=.833+.517*t
   x=width(y)+sin(t*pi)*.012
   strips.append([(side*(x-d),y,z) for d,z in [(0,start+(top1-start)*t),(0,end+(top2-end)*t),(.022,end+(top2-end)*t),(.022,start+(top1-start)*t)]])
  loft('Side',strips,m,True,.004,False)
 pad(side*.789,.859,.234,.04,.034,2.557,rubber)
 pad(side*.656,1.351,.294,.064,.054,1.482,paint)
for a,b,sg in [(-1.015,-.415,-1),(1.543,1.,1)]:
 strips=[]
 for i in range(17):
  t=(i-8)/8
  strips.append([(t*width(y),y,z+sg*.06*(1-t*t)) for y,z in [(.842,a),(1.347,b),(1.347,b-.018*sg),(.842,a-.018*sg)]])
 loft('Windscreen',strips,glass)
roof=[]
for i in range(23):
 t=(i-11)/11;y=1.414-.049*t**4
 roof.append([(.666*t,y-h,z) for z,h in [(-.452,.048),(-.41,.016),(-.28,.006),(.26,0),(.86,.008),(1.012,.03),(1.04,.061),(-.45,.077)]])
loft('Roof',roof,paint)
export('samara')
def spin(profile,m,n):
 loft('Wheel',[[(x,r*cos(i*2*pi/n),r*sin(i*2*pi/n)) for x,r in profile] for i in range(n+1)],m)
spin([(-.08,.174),(-.099,.21),(-.09,.277),(-.07,.293),(.07,.293),(.09,.277),(.099,.21),(.08,.174)],rubber,48)
spin([(-.087,.01),(-.09,.18),(.09,.18),(.104,.174),(.09,.139),(.097,.066),(.112,.049),(.112,.01)],chrome,36)
for j in range(12):
 a=j*pi/6
 pad(.098,.134*cos(a),.134*sin(a),.016,.044,.044,rubber,.008)
for j in range(48):
 a=j*pi/24
 o=pad(0,0,0,.151,.009,.023,rubber,.003)
 o.location=(0,-.294*sin(a),.294*cos(a));o.rotation_euler.x=a
export('steel')
