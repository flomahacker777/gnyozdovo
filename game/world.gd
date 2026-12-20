extends Node3D
const Facades=preload("res://systems/facades.gd")
const District=preload("res://systems/district.gd")
var mats={}
var batches={}
var cube=BoxMesh.new()
var solid=StaticBody3D.new()
var stairs=StaticBody3D.new()
var sun=DirectionalLight3D.new()
var data
func mat(c):
 if c is Material:return c
 if not mats.has(c):
  var m=StandardMaterial3D.new()
  m.albedo_color=Color(c)
  m.roughness=.78
  mats[c]=m
 return mats[c]

func mesh(parent,shape,c,p,b=Basis.IDENTITY):
 var o=MeshInstance3D.new()
 o.mesh=shape
 o.material_override=mat(c)
 parent.add_child(o)
 o.transform=Transform3D(b,p)
 return o

func box(parent,p,s,c,b=Basis.IDENTITY):
 var tr=Transform3D(b.scaled_local(s),p)
 if parent!=self:return mesh(parent,cube,c,p,tr.basis)
 var key=[mat(c),floor(p.x/120),floor(p.z/120),close_detail]
 if not batches.has(key):batches[key]=[]
 batches[key].append(tr)

func flush():
 for key in batches:
  var mm=MultiMesh.new()
  mm.transform_format=MultiMesh.TRANSFORM_3D
  mm.mesh=cube
  mm.instance_count=batches[key].size()
  for i in mm.instance_count:mm.set_instance_transform(i,batches[key][i])
  var obj=MultiMeshInstance3D.new()
  obj.multimesh=mm
  obj.material_override=key[0]
  obj.visibility_range_end=210
  if key[3]:details.append(obj)
  add_child(obj)
 batches.clear()

func hit(body,p,s,b=Basis.IDENTITY):
 var h=CollisionShape3D.new()
 h.shape=BoxShape3D.new()
 h.shape.size=s
 body.add_child(h)
 h.transform=Transform3D(b,p)

func point(a):return Vector3(a[0],0,a[1])
func axes(v):
 var x=v.normalized()
 return Basis(x,Vector3.UP,x.cross(Vector3.UP))

func signboard(p,b,words,size):
 var l=Label3D.new()
 l.text=words
 l.font_size=64
 l.pixel_size=size
 l.outline_size=5
 l.visibility_range_end=65
 add_child(l)
 l.transform=Transform3D(b,p)
 return l

var facade_materials={}
var details=[]
var foliage
var paving
var close_detail=false
var altitude_offset=0.
var relief=preload("res://relief.gd").new()
func altitude(pos):
 return relief.sample_at(pos)

func textured(shader_name,keys):
 var m=ShaderMaterial.new()
 m.shader=load("res://"+shader_name+".gdshader")
 for key in keys:
  var ext=".png" if key in ["land","grit","repairs"] else ".jpg"
  m.set_shader_parameter(key,load("res://"+key+ext))
 return m

func surface(h):
 var kind=0
 var tone="d2c8b7"
 if h.n>2 and not ("тупик" in h.name or "Минская" in h.name):kind=1
 if h.name in ["Минская улица 15","улица Щорса 14А","Минская улица 5"]:tone="bb704d"
 if h.name=="Минская улица 13":kind=3
 if h.name=="Минская улица 13А":
  kind=2
  tone="edcf84"
 if h.n==1 and h.kind=="yes":tone=["bc8962","d6c6a9","a46d58"][int(abs(h.p[0][0]))%3]
 if h.kind=="panel":tone="bdbfba"
 if h.has("tone"):tone=h.tone
 var profile=Facades.PROFILES.get(h.name,{})
 tone=profile.get("tone",tone)
 if profile.get("panel",false):kind=1
 if h.name=="улица Щорса 1":kind=0
 var key=str(kind)+tone
 if not facade_materials.has(key):
  var m=textured("masonry",["clay","clay_n","clay_arm","grit"])
  var finish=["sandlime","slab","rendercoat","sandlime"][kind]
  m.set_shader_parameter("relief",load("res://"+finish+"_n.png"))
  m.set_shader_parameter("finish_map",load("res://"+finish+".png"))
  m.set_shader_parameter("weather",load("res://weather.png"))
  m.set_shader_parameter("tint",Color(tone))
  m.set_shader_parameter("kind",kind)
  facade_materials[key]=m
 return facade_materials[key]

func part(o,b,x,y,z,w,h,d,c):
 box(self,o+b*Vector3(x,y,z),Vector3(w,h,d),c,b)

var glazing=ShaderMaterial.new()
func windows(h,a,b,length,count,height):
 var retail=h.get("front","")=="mikei" and b.z.z<-.8
 var pane=glazing
 var old=h.name in ["Минская улица 15","улица Щорса 14А"]
 var special=h.name=="Минская улица 13"
 var west="тупик" in h.name or h.name=="Минская улица 21"
 var courtyard_three=h.name=="1-й Минский тупик 3"
 var profile=Facades.PROFILES.get(h.name,{})
 var balcony_palette=profile.get("balconies",[])
 var f=height/h.n
 var spacing=length/count
 var paired=(special or h.name=="Минская улица 13А") and length<15
 if paired:spacing=3.0
 var frame=profile.get("frame","d9d8cd" if not old else "a4b9bf")
 close_detail=true
 for j in int(count):
  var o=a+b.x*((j+.5)*spacing+((length-6)*.5 if paired else 0.))
  var entry=(old and b.z.x>.8 and j%6==3) or (h.n>=3 and length>19 and j%5==1 and b.z.x>0) or (h.name=="Минская улица 3" and length>35 and j%5==1)
  var balcony=h.n>=3 and (length>17 or (west and length>6 and length<7.6)) and (j%4==0 or (west and j%4==3)) and not entry and h.name!="Минская улица 3"
  if profile.get("wide",false) and length>12.5:balcony=j%3==2 and not entry
  if retail:balcony=j%3==1
  var width=min(1.59,spacing*.53)
  for k in int(h.n):
   var y=(k+.5)*f
   if retail:
    if k==0:continue
    y=5.59+3.*(k-1)
    frame=["e1decf","bfb4a1","594d42","d3d4c8","dcdedb"][(j*7+k*k)%5]
   if k==0 and entry:
    if courtyard_three:
     part(o,b,-.95,1.05,.11,.73,2.1,.21,"59646b")
     part(o,b,0,.19,.64,2.68,.37,1.51,"888782")
     part(o,b,0,.06,1.28,2.72,.12,.41,"8f8c82")
    part(o,b,0,1.19,.1,1.64,2.38,.22,"554641")
    part(o,b,0,.09,.75,2,.18,1.56,"8b867b")
    part(o,b,.54,1.07,.24,.048,.29,.05,"cbc6af")
    if old:
     for sign_x in [-1,1]:
      part(o,b,sign_x*1.03,1.25,1.27,.065,2.5,.065,"dddccc")
      box(self,o+b*Vector3(.59*sign_x,2.77,.76),Vector3(1.42,.12,1.86),"3684af",b*Basis(Vector3.BACK,-.55*sign_x))
      for step in 9:part(o,b,sign_x*.105*step,2.45+(9-step)*.035,1.59,.115,(9-step)*.07,.08,"437fa1")
    else:part(o,b,0,2.55,.86,2.48,.2,1.8,"827f75")
    continue
   part(o,b,0,y,.034,width+.13,1.69,.105,frame)
   part(o,b,0,y,.095,width-.07,1.47,.026,pane)
   part(o,b,.17 if special else 0.,y,.125,.065,1.52,.045,frame)
   part(o,b,0,y-.84,.117,width+.25,.074,.32,"dedacf")
   if h.name=="улица Щорса 14А" and j%4==0 and k==1:
    part(o,b,0,y+.87,.10,width+.18,.115,.22,"b1a393")
   if not special and (j+k)%3==1:part(o,b,0,y+.34,.13,width,.044,.03,frame)
   if special or old or h.kind=="panel":
    part(o,b,0,y+.845,.084,width+.28,.119,.16,"e2ddcd")
    if (k+j)%4!=0:part(o,b,-width*.34,y,.113,width*(.12+.05*(j%3)),1.42,.012,"b5b1a6")
   if balcony and (west or k>(1 if retail else 0)):
    var balcony_tone="a3654d" if west else "949d99"
    if not balcony_palette.is_empty():balcony_tone=balcony_palette[(k+j)%balcony_palette.size()]
    if retail:balcony_tone=["cabfae","c2c6c7","99958a","758e84"][(k+j)%4]
    part(o,b,0,y-1.29,.57,spacing,.155,1.23,"b4b1a7")
    part(o,b,0,y-.77,1.12,spacing,1.,.112,balcony_tone)
    for s in [-1,1]:part(o,b,s*(spacing-.12)*.5,y-.77,.56,.11,1.,1.12,"afa99c")
    if (courtyard_three and (j+k)%5!=0) or (not courtyard_three and (west or (k+j)%3)):
     part(o,b,0,y+.53,1.1,spacing,1.54,.06,pane)
     for n in 5:part(o,b,(n-2)*(spacing-.08)*.25,y+.53,1.15,.048,1.56,.04,frame)
     part(o,b,0,y+1.32,1.1,spacing,.083,.15,frame)
     for side in [-1,1]:
      part(o,b,side*(spacing-.12)*.5,y+.53,.59,.041,1.54,1.05,pane)
      part(o,b,side*(spacing-.12)*.5,y+1.29,.59,.065,.09,1.05,frame)
    else:
     part(o,b,0,y-.23,1.16,spacing,.053,.08,"55544d")
 if old or special or h.name=="Минская улица 13А":
  part(a,b,length*.5,3.54,.2,length+.4,.084,.085,"cca243")
  part(a,b,.12,1.8,.19,.075,3.56,.08,"c79743")
 close_detail=false

func storefront(h,a,b,length):
 var shop=h.kind=="shop"
 var post=h.kind=="post"
 var o=a+b.x*length*.5
 var glass=mat("465351")
 glass.metallic=.51
 glass.roughness=.18
 part(o,b,0,1.55,.22,length,2.9,.45,"ad8a65" if post else ("cd8b7c" if not shop else "af593a"))
 part(o,b,.84,1.63,.47,length-4.1,1.68,.06,glass)
 for i in 12:part(o,b,-length*.5+3+i*(length-4.1)/11,1.66,.53,.066,1.8,.08,"d4d1c5")
 var entry_x=-length*.5+(9.1 if post else 1.55)
 part(o,b,entry_x,1.24,.51,1.58,2.48,.18,"e2e0d8")
 part(o,b,entry_x,1.33,.63,1.25,2.04,.04,"314042")
 part(o,b,entry_x,1.33,.67,.06,2.04,.04,"dedcce")
 part(o,b,0,3.12,.8,length+.17,.64,1.65,"777773" if not shop else "b14b27")
 if post:
  stair_slope(o,b,entry_x,3.65,2.38,1.21,.33)
  for i in 3:part(o,b,entry_x,.055+i*.11,1.44-i*.24,3.65,.11,1.52-i*.48,"88817b")
  for i in [-1,1]:part(o,b,entry_x+i*1.27,1.61,.64,.49,.79,.06,"1f406e")
  part(o,b,entry_x-1.26,.98,.71,.46,.39,.2,"1c416b")
  for i in 27:part(o,b,entry_x-7.+i*.207,1.56,.63,.023,1.75,.026,"716b65")
 elif not shop:
  part(o,b,0,3.48,1.38,length+.35,.104,.73,"534d45")
  signboard(o+b*Vector3(0,3.82,1.51),b,"Б И Б Л И О Т Е К А",.0105)
  stair_slope(o,b,entry_x,2.4,2.48,1.42,.432)
  for j in 3:part(o,b,entry_x,.087+j*.135,1.37-j*.17,2.4,.15,1.72-j*.34,"99928a")
  for x in [-1.12,1.12]:
   part(o,b,entry_x+x,.81,1.29,.046,1.62,.054,"595a52")
   part(o,b,entry_x+x,1.45,1.47,.051,.056,1.7,"595a52")
  for j in 8:part(o,b,length*.5-.18,.23+j*.38,.55,.09,.28,.085,"706766")
 if shop or post:
  var x=-length*.29 if shop else length*.04
  part(o,b,x,1.6,.81,5,3.2,.35,"d6a11e")
  part(o,b,x,1.22,1.,1.45,2.44,.15,"efeee1")
  part(o,b,x,1.56,1.1,1.05,1.3,.04,glass)
  part(o,b,x,3.1,1.37,5,.69,.76,"3a3532" if post else "dfbd2d")
  signboard(o+b*Vector3(x,3.1,1.78),b,"ЧАЙ, КОФЕ" if post else "ПИЦЦА",.007)

func house(h):
 altitude_offset=relief.meta.pads[h.tile] if h.has("pad") else altitude(point(h.p[0]))
 if h.get("scene","")=="mikei":
  var shop=preload("res://assets/mikei/store.gd").new()
  add_child(shop)
  shop.place(self,h,altitude_offset)
  return
 var special=h.name=="Минская улица 13"
 var lib=h.kind in ["library","shop","post"]
 var garage=h.kind=="garage"
 var profile=Facades.PROFILES.get(h.name,{})
 var height=3.12*h.n+.42 if not garage else 2.45
 var walls=SurfaceTool.new()
 walls.begin(Mesh.PRIMITIVE_TRIANGLES)
 var points=PackedVector3Array()
 var longest=Vector3.ZERO
 var center=Vector3.ZERO
 for i in h.p.size()-1:
  var a=point(h.p[i])+Vector3.UP*altitude_offset
  var v=point(h.p[i+1])-point(h.p[i])
  if v.length()<.05:continue
  center+=a
  if v.length()>longest.length():longest=v
  points.append(a)
  points.append(a+Vector3.UP*height)
  var b=axes(v)
  var mid=a+v*.5
  var length=v.length()
  if h.p.size()!=5:hit(solid,mid+Vector3.UP*height*.5,Vector3(length+.08,height,.16),b)
  var count=max(1,round(length/(3.5 if special else 3.2)))
  var normal=b.z
  var blank=lib or garage or length<2.6 or (h.name=="Минская улица 3" and length<15)
  if special or h.name=="Минская улица 13А":count=6 if length>15 else 2
  if (h.kind=="panel" or h.get("front","")=="mikei") and length<15:count=2
  if h.name=="Минская улица 3" and 4<length and length<6:count=1
  if h.name=="Минская улица 3" and length>26:blank=false
  if h.get("front","")=="five" or (profile.get("blank_end",false) and length<13.):blank=true
  if i==h.get("wall_index",-1):
   if h.front=="mikei":
    mikei(a,b,h)
    count=25
   if h.front=="five":five(a,b)
  if not blank:windows(h,a,b,length,count,height)
  walls.set_normal(normal)
  for uv in [Vector2.ZERO,Vector2.RIGHT,Vector2.ONE,Vector2.ZERO,Vector2.ONE,Vector2.DOWN]:
   var col=Color((int(h.tile)%16+.01+.98*uv.x)/16.,(int(h.tile/16)+.01+.98*uv.y)/16.,float(h.tile%7)/7.)
   walls.set_color(col)
   walls.set_uv2(Vector2(uv.x*length,(uv.y-1)*height))
   walls.set_uv(Vector2(-1. if blank or (h.has("front") and i==1) else ((uv.x-.5)*length/3.+1. if (special or h.name=="Минская улица 13А") and length<15 else uv.x*count),uv.y*h.n))
   walls.add_vertex(a+v*uv.x+Vector3.UP*(1-uv.y)*height)
  if not garage:
   var sections=ceili(length/2.)
   for step in sections:
    var left=a+v*step/sections+normal*.42
    var right=left+v/sections
    left.y=altitude(left)
    right.y=altitude(right)
    segment(left,right,-.052,.154,.83,"777773")
  box(self,mid-Vector3.UP*.44,Vector3(length,1.87,.18),profile.get("base","625f59"),b)
  box(self,mid+Vector3.UP*height,Vector3(length+.22,.24,.42),"733137" if special else "706e68",b)
  if special:
   if i==3:
    signboard(mid+normal*.27+Vector3.UP*2.99,b,"МИНСКАЯ  13",.0039)
    box(self,mid+normal*.20+Vector3.UP*2.99,Vector3(1.85,.43,.09),"234572",b)
   if i==2:
    box(self,mid+Vector3.UP*1.14,Vector3(1.45,2.28,.2),"35423f",b)
    box(self,mid+normal*.65+Vector3.UP*2.35,Vector3(2,.16,1.6),"743839",b)
  if lib and normal.z>.8:storefront(h,a,b,length)
 center/=h.p.size()-1
 if h.p.size()==5:
  var shape=ConvexPolygonShape3D.new()
  shape.points=points
  var col=CollisionShape3D.new()
  col.shape=shape
  solid.add_child(col)
 else:
  var contour=PackedVector2Array()
  for i in h.p.size()-1:contour.append(Vector2(h.p[i][0],h.p[i][1]))
  var roof=SurfaceTool.new()
  roof.begin(Mesh.PRIMITIVE_TRIANGLES)
  for i in Geometry2D.triangulate_polygon(contour):
   roof.set_normal(Vector3.UP)
   roof.add_vertex(point(h.p[i])+Vector3.UP*(height+altitude_offset))
  var cap=mat("605e5c")
  cap.cull_mode=BaseMaterial3D.CULL_DISABLED
  mesh(self,roof.commit(),cap,Vector3.ZERO)
 mesh(self,walls.commit(),surface(h),Vector3.ZERO)
 var frame=axes(longest)
 var wide=0.
 for pt in points:wide=max(wide,abs((pt-center).dot(frame.z)))
 if h.p.size()==5:
  if special or h.name=="Минская улица 13А":
   hip(center,axes(Vector3(-.26,0,1)),height,wide,longest.length()*.5,special)
  elif h.n<=2 and not h.has("front") and not garage and not lib:
   for side in [-1,1]:
    box(self,center+frame*Vector3(0,height+wide*.135,side*wide*.5),Vector3(longest.length()+.84,.2,wide*1.05+.6),profile.get("roof","66524b"),frame*Basis(Vector3.RIGHT,side*.26))
   box(self,center+Vector3.UP*(height+.73),Vector3(longest.length(),1.55,wide*1.13),"8f6e5f",frame)
  else:box(self,center+Vector3.UP*height,Vector3(longest.length()+.2,.23,wide*2+.25),"656262",frame)
 if h.name=="Минская улица 15":
  var side=axes(point(h.p[4])-point(h.p[3]))
  for t in [1.,17.,30.,41.]:
   part(center,side,t-20.8,3.3,6.42,.14,6.6,.15,"663835")
  part(center,side,-6.,2.8,6.57,.82,.53,.45,"b7b4ab")
  part(center,side,-6.,2.8,6.82,.4,.39,.07,"646a6a")
  for x in [-10,6]:part(center,side,x,8,0,1.8,3,1.2,"74323a")
 if garage:
  var dir=axes(Vector3(1,0,.25))
  part(center,dir,1.09,1.04,2.54,2.77,2.08,.14,"969998")
  part(center,dir,-1.89,1.51,2.55,1.04,.94,.13,"862431")
  for i in [-.27,1.09,2.46]:part(center,dir,i,1.04,2.63,.038,2.08,.045,"454846")
  for i in [-2.4,-1.7]:part(center,dir,i,2.83,0,.16,1.45,.16,"aaa8a1")

func linework(path,rail=false):
 for i in path.size()-1:
  var a=point(path[i])
  a.y=altitude(a)
  var v=point(path[i+1])-point(path[i])
  var b=axes(v)
  var mid=a+v*.5
  if not rail:
   hit(solid,mid+Vector3.UP*2,Vector3(v.length()+.2,24,.28),b)
   continue
  for s in [-.76,.76]:
   for k in range(0,ceili(v.length()),4):
    var u=a+b*Vector3(k,0,s)
    var end=a+b*Vector3(min(k+4,v.length()),0,s)
    u.y=altitude(u)
    end.y=altitude(end)
    segment(u,end,.15,.14,.085,"726962")
  for j in int(v.length()/.75):
   var tie=a+b*Vector3(j*.75,.05,0)
   tie.y=altitude(tie)+.05
   box(self,tie,Vector3(.23,.1,2.5),"544b43",relief.align(tie,b))

func greenery():
 foliage=ShaderMaterial.new()
 foliage.shader=load("res://foliage.gdshader")
 foliage.set_shader_parameter("leaf",load("res://ash.png"))
 var plane=QuadMesh.new()
 verge()
 var saplings=[]
 var groups={}
 for i in 21:data.trees.append([-5.45-i*.17+sin(i)*.22,-10+i*.62,2.29+sin(i*.67)*.64])
 for tree in data.trees:
  if tree[2]<4.5 and tree[0]<-395 and abs(tree[0]+414.8+tree[1]*.27)<2.4:continue
  var h=tree[2]
  var p=Vector3(tree[0],h*.5 if h>4 else h*.29,tree[1])
  p.y+=altitude(p)
  if apron(p) or (abs(p.x-97)<4 and abs(p.z-223)<4):continue
  if p.distance_to(Vector3(0,0,9))<14 and h<4.5 and (p.z>10 or p.x>0):continue
  if (h>4 and abs(p.x)<155 and int(p.z*19)%3!=0) or (p.x<0 and abs(p.x)<11 and abs(p.z)<12):
   if h>4:hit(solid,Vector3(p.x,altitude(p)+1,p.z),Vector3(.32,2,.32))
   p.y=altitude(p)+h*(.49 if h>4 else .28)
   for j in 3:saplings.append(Transform3D(Basis(Vector3.UP,j*PI/3+p.x).scaled_local(Vector3(h*(.84 if h>4 else 1.29),h,1)),p))
   continue
  var cell=Vector2(floor(p.x/85),floor(p.z/85))
  if not groups.has(cell):groups[cell]=[]
  if h>4:hit(solid,Vector3(p.x,altitude(p)+1,p.z),Vector3(.31,2,.31))
  for j in 3:groups[cell].append(Transform3D(Basis(Vector3.UP,j*PI/3+p.x).scaled_local(Vector3(h*.76,h,1)),p))
 plant_batch("sapling",saplings,170)
 for g in groups.values():
  var mm=MultiMesh.new()
  mm.transform_format=MultiMesh.TRANSFORM_3D
  mm.mesh=plane
  mm.instance_count=g.size()
  for i in g.size():mm.set_instance_transform(i,g[i])
  var node=MultiMeshInstance3D.new()
  node.multimesh=mm
  node.material_override=foliage
  node.visibility_range_end=245
  add_child(node)

var road_lamps=[]
var paint=ShaderMaterial.new()
var water=ShaderMaterial.new()
var grade=ShaderMaterial.new()
var grading=ColorRect.new()
var blur=false
var grain=false
var settings=["Low","Medium","High","Ultra","Cinematic"]
var profiles=["Reference","Golden Hour","Rain","Overcast","Midnight","Winter","Auto"]
var mode=0
var max_scale=1.
var meter_time=0.
var startup_samples=0
var detect_quality=true
var previous=Vector3.ZERO
var contact_mat=ShaderMaterial.new()
func contact(parent,p,b,size):
 var plane=PlaneMesh.new()
 plane.size=size
 var m=mesh(parent,plane,contact_mat,p+Vector3.UP*.047,b)
 m.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 m.visibility_range_end=65
func _ready():
 contact_mat.shader=load("res://contact.gdshader")
 grade.shader=load("res://finish.gdshader")
 paint.shader=load("res://paint.gdshader")
 water.shader=load("res://puddle.gdshader")
 glazing.shader=load("res://window.gdshader")
 cube.size=Vector3.ONE
 data=District.load_map()
 var notes=JSON.parse_string(FileAccess.get_file_as_string("res://district_notes.json"))
 for h in data.buildings:h.merge(notes.buildings.get(h.name,{}),true)
 add_child(solid)
 stairs.collision_layer=2
 stairs.collision_mask=0
 add_child(stairs)
 terrain()
 for id in data.buildings.size():
  house(data.buildings[id])
 courtyard()
 linework(data.boundary)
 for track in data.rails:linework(track,true)
 market_stop()
 street_details()
 greenery()
 flush()
 preload("res://systems/light.gd").setup(self)
 start()

var player=CharacterBody3D.new()
var car=CharacterBody3D.new()
var shell=Node3D.new()
var camera=Camera3D.new()
var lamps=[]
var wheels=[]
var engine
var driving=false
var cabin=false
var speed=0.
var steering=0.
var yaw=-2.56
var pitch=-.084
var hud
var near=false
var quality=2
var wheel
var needles=[]

func vehicle():
 add_child(car)
 car.position=ground_at(-14.65,-1.7)
 car.rotation.y=-.245
 hit(car,Vector3(0,.69,0),Vector3(1.69,1.08,4.29))
 car.add_child(shell)
 var trim="202427"
 sedan(shell,paint,true)
 box(shell,Vector3(0,.81,-.59),Vector3(1.46,.21,.58),trim)
 box(shell,Vector3(0,.57,.22),Vector3(1.44,.039,1.61),"25282a")
 box(shell,Vector3(0,1.33,.293),Vector3(1.309,.037,1.50),"64625f")
 for side in [-1,1]:
  box(shell,Vector3(.746*side,.716,.12),Vector3(.084,.27,1.96),"333437")
  box(shell,Vector3(.715*side,.747,-.04),Vector3(.13,.061,.48),"17191a")
  box(shell,Vector3(.367*side,.68,.097),Vector3(.54,.185,.52),"3a393a")
 box(shell,Vector3(.024,.732,-.187),Vector3(.227,.124,.43),trim)
 for j in 4:box(shell,Vector3(.376,.826+j*.013,-.296),Vector3(.37,.005,.033),"07090a")
 box(shell,Vector3(.38,.754,-.292),Vector3(.127,.023,.017),"0f1113")
 box(shell,Vector3(0,1.09,.77),Vector3(1.39,.38,.16),"343637")
 box(shell,Vector3(0,1.266,-.438),Vector3(.23,.075,.035),"303233")
 box(shell,Vector3(0,1.26,-.415),Vector3(.203,.051,.01),"738389")
 for j in 6:
  box(shell,Vector3(.06,.825+j*.012,-.292),Vector3(.27,.005,.03),"08090a")
 contact(car,Vector3.ZERO,Basis.IDENTITY,Vector2(2.64,5.61))
 for side in [-1,1]:
  for z in [.09,1.02]:
   box(shell,Vector3(side*.375,.94,z+.25),Vector3(.52,.56,.165),"343638")
   box(shell,Vector3(side*.375,1.237,z+.25),Vector3(.29,.17,.13),trim)
  var lamp=SpotLight3D.new()
  lamp.position=Vector3(side*.54,.62,-2.19)
  lamp.rotation.x=-.12
  lamp.light_energy=7
  lamp.spot_range=32
  lamp.spot_angle=28
  lamp.visible=false
  shell.add_child(lamp)
  lamps.append(lamp)
  for z in [-1.32,1.14]:
   var pivot=Node3D.new()
   car.add_child(pivot)
   pivot.position=Vector3(.802*side,.296,z)
   wheels.append(pivot)
   wheel_mesh(pivot,side)
 for s in [-1,1]:
  box(shell,Vector3(0,.333 if s<0 else .625,s*2.194),Vector3(.52,.118,.016),"dedfd8")
  signboard_local(Vector3(0,.333 if s<0 else .625,s*2.204),s)
 var tor=TorusMesh.new()
 tor.inner_radius=.154
 tor.outer_radius=.18
 wheel=mesh(shell,tor,trim,Vector3(-.36,.91,-.31),Basis(Vector3.RIGHT,1.26))
 finish_car()
 box(shell,Vector3(-.36,.974,-.46),Vector3(.37,.14,.06),"12171b")
 for x in [-.45,-.28]:
  var gauge=CylinderMesh.new()
  gauge.top_radius=.058
  gauge.bottom_radius=.058
  gauge.height=.02
  mesh(shell,gauge,"252932",Vector3(x,.973,-.424),Basis(Vector3.RIGHT,PI/2))
  for j in 15:
   var angle=j*4.6/14-2.3
   box(shell,Vector3(x+.049*sin(angle),.973+.049*cos(angle),-.409),Vector3(.002,.009,.003),"ecebdc",Basis(Vector3.BACK,-angle))
  needles.append(box(shell,Vector3(x,.974,-.404),Vector3(.003,.071,.004),"ba3020",Basis(Vector3.BACK,.7)))

func signboard_local(p,s):
 var l=Label3D.new()
 l.text="М 215 АА 67"
 l.font_size=42
 l.pixel_size=.00175
 l.outline_size=0
 l.modulate=Color.BLACK
 shell.add_child(l)
 l.position=p
 if s<0:l.rotation.y=PI

func loop(file,db):
 var a=AudioStreamPlayer.new()
 var sound=load("res://"+file+".wav")
 sound.loop_mode=AudioStreamWAV.LOOP_FORWARD
 sound.loop_end=int(sound.get_length()*sound.mix_rate)
 a.stream=sound
 a.volume_db=db
 add_child(a)
 if not silent and DisplayServer.get_name()!="headless":a.play()
 return a

var life=preload("res://life.gd").new()
func start():
 vehicle()
 batch_parts(shell)
 for item in wheels:batch_parts(item)
 add_child(player)
 hit(player,Vector3(0,.91,0),Vector3(.47,1.8,.47))
 player.position=ground_at(-16.05,-5.95)+Vector3.UP*.03
 player.collision_mask=3
 player.floor_max_angle=PI/4.
 player.floor_snap_length=.29
 player.floor_constant_speed=true
 player.floor_stop_on_slope=true
 add_child(camera)
 camera.near=.04
 camera.far=350
 camera.fov=74
 camera.position=player.position+Vector3.UP*1.68
 camera.rotation=Vector3(pitch,yaw,0)
 near=player.position.distance_to(car.position)<4.8
 camera.attributes=CameraAttributesPractical.new()
 grading.mouse_filter=Control.MOUSE_FILTER_IGNORE
 grading.material=grade
 add_child(grading)
 grading.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
 hud=preload("res://hud.gd").new()
 add_child(hud)
 road_fx()
 loop("air",-11)
 engine=loop("motor",-80)
 add_child(life)
 life.setup(self)
 set_quality()
 if not OS.has_feature("mobile"):Input.mouse_mode=Input.MOUSE_MODE_CAPTURED

func set_quality():
 var vp=get_viewport()
 max_scale=[.59,.73,.89,1.,1.][quality]
 vp.scaling_3d_scale=max_scale
 vp.msaa_3d=[0,0,0,1,2][quality]
 vp.screen_space_aa=Viewport.SCREEN_SPACE_AA_FXAA if quality in [1,2] else Viewport.SCREEN_SPACE_AA_DISABLED
 sun.shadow_enabled=quality>0
 sun.directional_shadow_mode=DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS if quality>=3 else DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
 sun.directional_shadow_blend_splits=quality>=2
 sun.directional_shadow_max_distance=[25,44,74,108,148][quality]
 sun.shadow_bias=.046
 sun.shadow_normal_bias=1.15
 sun.shadow_blur=1.35
 RenderingServer.directional_shadow_atlas_set_size([512,1024,2048,3072,4096][quality],true)
 RenderingServer.directional_soft_shadow_filter_set_quality([0,1,2,3,4][quality])
 for obj in details:obj.visibility_range_end=[40,70,105,155,190][quality]
 for m in facade_materials.values():m.set_shader_parameter("tier",quality)
 paving.set_shader_parameter("tier",quality)
 water.set_shader_parameter("tier",quality)
 camera.far=[165,215,295,390,490][quality]
 get_world_3d().environment.glow_enabled=quality>=2
 grade.set_shader_parameter("clarity",[0.,.17,.29,.23,.16][quality])
 grading.visible=quality>0 or blur or grain
 Engine.max_fps=[30,45,60,60,0][quality]
 if DisplayServer.get_name()!="headless":DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED if quality==4 else DisplayServer.VSYNC_ENABLED)
 life.update_light()

func _process(dt):
 if not is_instance_valid(hud):return
 var vp=get_viewport()
 meter_time+=dt
 if OS.has_feature("mobile") and quality<4 and meter_time>=2.:
  meter_time=0.
  var fps=Engine.get_frames_per_second()
  if detect_quality and startup_samples<4:
   startup_samples+=1
   if startup_samples>=2 and fps>0 and fps<26 and quality>0:
    quality-=1
    set_quality()
  var adjustment=-.055 if fps<Engine.max_fps*.77 else (.025 if fps>=Engine.max_fps*.96 else 0.)
  vp.scaling_3d_scale=clamp(vp.scaling_3d_scale+adjustment,max(.49,max_scale-.23),max_scale)
 var forward=-camera.global_basis.z
 var target=camera.global_position+sun.global_basis.z*100.
 var solar=Vector2(-1,-1) if camera.is_position_behind(target) else camera.unproject_position(target)/vp.get_visible_rect().size
 var visible_sun=solar.clamp(Vector2.ZERO,Vector2.ONE)==solar
 grade.set_shader_parameter("solar",solar)
 grade.set_shader_parameter("shafts",life.sunbeam if visible_sun and quality>=3 else 0.)
 var delta=camera.global_basis.inverse()*(forward-previous)
 previous=forward
 grade.set_shader_parameter("movement",Vector2(delta.x,-delta.y).limit_length(.014)*.68 if blur else Vector2.ZERO)
 grade.set_shader_parameter("zoom",abs(speed)*.00057 if blur and driving else 0.)
 var ev=life.exposure*clamp(1.-forward.y*.19-max(0.,forward.dot(sun.global_basis.z))**8.*life.sunbeam*.18,.68,1.18)
 camera.attributes.exposure_multiplier=lerp(camera.attributes.exposure_multiplier,ev,1.-exp(-dt*3.1))

func action(k):
 if k==KEY_Q:
  detect_quality=false
  quality=(quality+1)%5
  set_quality()
 if k==KEY_T:
  mode=(mode+1)%profiles.size()
  life.update_light()
 if k==KEY_G:
  grain=not grain
  grade.set_shader_parameter("grain",.012 if grain else 0.)
  grading.visible=quality>0 or blur or grain
 if k==KEY_B:
  blur=not blur
  grading.visible=quality>0 or blur or grain
 if k==KEY_F and driving:
  for light in lamps:light.visible=not light.visible
  mat("e4e6d9").emission_enabled=lamps[0].visible
 if k==KEY_C and driving:
  cabin=not cabin
  yaw=0
  pitch=-.11
 if k==KEY_E:
  if driving and abs(speed)<.5:
   for x in [-1.55,1.55]:
    var dest=car.to_global(Vector3(x,.03,0))
    dest.y=altitude(dest)+.03
    var query=PhysicsShapeQueryParameters3D.new()
    query.shape=player.get_child(0).shape
    query.transform=Transform3D(Basis.IDENTITY,dest+Vector3.UP*.91)
    if get_world_3d().direct_space_state.intersect_shape(query).is_empty():
     player.position=dest
     player.get_child(0).disabled=false
     driving=false
     brake_light.emission_energy_multiplier=.08
     speed=0
     yaw=car.rotation.y
     break
  elif near and not driving:
   driving=true
   player.get_child(0).disabled=true
   yaw=0
   pitch=-.11

func look(delta):
 yaw-=delta.x*.004
 pitch=clamp(pitch-delta.y*.004,-1.24,.99)
 if driving and cabin:yaw=clamp(yaw,-1.46,1.46)

func _input(e):
 if e is InputEventKey and e.pressed and not e.echo:
  if e.keycode==KEY_ESCAPE:Input.mouse_mode=Input.MOUSE_MODE_VISIBLE
  action(e.keycode)
 if e is InputEventMouseButton and e.pressed and not OS.has_feature("mobile"):Input.mouse_mode=Input.MOUSE_MODE_CAPTURED
 if e is InputEventMouseMotion and Input.mouse_mode==Input.MOUSE_MODE_CAPTURED:look(e.relative)

func _physics_process(dt):
 relief.refresh(car.position if driving else player.position,quality)
 var move=hud.stick+Vector2(int(Input.is_key_pressed(KEY_D))-int(Input.is_key_pressed(KEY_A)),int(Input.is_key_pressed(KEY_S))-int(Input.is_key_pressed(KEY_W)))
 move=move.limit_length()
 near=player.position.distance_to(car.position)<4.8
 rolling()
 engine.volume_db=-17 if driving else -80
 if driving:
  needles[0].rotation.z=2.3-engine.pitch_scale*1.1
  needles[1].rotation.z=2.3-abs(speed)*.1
  var last=speed
  var gas=-move.y
  var braking=gas*speed<0
  var slope=altitude(car.position-car.basis.z*.5)-altitude(car.position+car.basis.z*.5)
  if abs(speed)>.12 or abs(gas)>.05:speed-=9.81*slope*dt
  var accel=8.6 if braking else [2.4,3.8,2.51,1.84,1.43,1.13][gear]/(1.+abs(speed)*.043)
  if shift_time>0 and not braking:accel*=.15
  speed=clamp(speed+gas*dt*accel,-7,31)
  speed=move_toward(speed,0,dt*(.34+.0012*speed*speed if not hud.run and not Input.is_key_pressed(KEY_SPACE) else 12.))
  steering=move_toward(steering,-move.x*.56/(1.+speed*speed*.006),dt*1.65)
  var spin=tan(steering)*speed/2.46
  var before=car.rotation.y
  car.rotate_y(spin*dt)
  if car.test_move(car.transform,Vector3.ZERO,null,.001,true):car.rotation.y=before
  var collision=car.move_and_collide(-car.basis.z*speed*dt)
  if collision:speed=0.
  drivetrain(dt,gas,(speed-last)/dt,spin*speed)
  camera.rotation=Vector3(pitch,car.rotation.y+yaw,0)
  if cabin:
   camera.position=shell.to_global(Vector3(-.36,1.16,.19))
   camera.rotation.x+=shell.rotation.x*.62
   camera.rotation.z=shell.rotation.z*.54
  else:
   var target=car.position+Vector3.UP*(1.28+shell.position.y*.5)
   var dest=target+camera.basis.z*5.7+Vector3.UP*.84
   var ray=PhysicsRayQueryParameters3D.create(target,dest,3,[car.get_rid()])
   var result=get_world_3d().direct_space_state.intersect_ray(ray)
   camera.position=dest if not result else result.position+result.normal*.23
   camera.look_at(target)
 else:
  var dir=Vector3(move.x,0,move.y).rotated(Vector3.UP,yaw)
  player.velocity=dir*(5.6 if Input.is_key_pressed(KEY_SHIFT) or hud.run else 2.45)
  player.velocity.y=-.45
  player.move_and_slide()
  var track_y=altitude(player.position)
  if abs(track_y-player.position.y)>1.1:player.position.y=track_y+.012
  stride+=player.velocity.length()*dt*3.3
  camera.position=player.position+Vector3.UP*(1.68+.029*sin(stride*2.)*move.length())+camera.basis.x*(.021*sin(stride)*move.length())
  camera.rotation=Vector3(pitch,yaw,0)
 hud.queue_redraw()


func _exit_tree():
 for child in get_children():
  if child is AudioStreamPlayer:
   child.stop()
   child.stream=null

func ground_at(x,z):
 var p=Vector3(x,0,z)
 p.y=altitude(p)
 return p

var holes={}
func terrain():
 paving=textured("ground",["land","grit","road","meadow","road_arm","meadow_arm","road_n","meadow_n","repairs"])
 paving.set_shader_parameter("routes",District.routes(data))
 add_child(relief)
 relief.setup(paving)
 var patch=CylinderMesh.new()
 patch.height=.009
 patch.radial_segments=19
 paving.set_shader_parameter("indirect",load("res://indirect.png"))
 for hole in data.holes:
  var p=ground_at(hole[0],hole[1])
  var r=hole[2]
  var cell=Vector2i(floor(p.x/4),floor(p.z/4))
  if not holes.has(cell):holes[cell]=[]
  holes[cell].append(hole)
  var basis=relief.align(p,Basis.IDENTITY)
  for j in 2:
   var radius=r*(1. if j==0 else .76)
   var m=mesh(self,patch,"46423e" if j==0 else water,p+Vector3.UP*(.012+j*.009),basis.scaled_local(Vector3(radius*2,1,radius*1.3)))
   m.visibility_range_end=60
   m.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

func segment(a,b,h,w,d,color,collide=false):
 var v=b-a
 var base=axes(Vector3(v.x,0,v.z))
 var rot=base*Basis(Vector3.BACK,asin(v.y/v.length()))
 var o=(a+b)*.5+Vector3.UP*h
 box(self,o,Vector3(v.length()+.018,w,d),color,rot)
 if collide:hit(solid,o,Vector3(v.length(),w,d),rot)

func street_details():
 for f in data.fences:
  var a=ground_at(f[0],f[1])
  var b=ground_at(f[2],f[3])
  var n=ceil(a.distance_to(b)/2.55)
  for j in int(n):
   var u=a.lerp(b,j/n)
   var v=a.lerp(b,(j+1)/n)
   u.y=altitude(u)
   v.y=altitude(v)
   segment(u,v,.91,1.88,.085,f[4],true)
   box(self,u+Vector3.UP,Vector3(.1,2.06,.1),"554842")
   close_detail=true
   for k in 13:box(self,u.lerp(v,k/13.)+Vector3.UP*.94,Vector3(.033,1.86,.107),f[4],axes((v-u)*Vector3(1,0,1)))
   close_detail=false
 var poles=[]
 for road in data.roads:
  var tag=road[0]
  if tag not in ["Минская улица","улица Щорса","residential","1-й Минский тупик"]:continue
  var prev
  var path=road[2]
  for i in path.size()-1:
   var a=point(path[i])
   var v=point(path[i+1])-a
   var b=axes(v)
   var n=ceil(v.length()/2.)
   if tag not in ["1-й Минский тупик","residential"]:
    for side in [-1,1]:
     for j in int(n):
      var u=a+v*(j/n)+b.z*side*(road[1]*.5)
      var end=u+v/n
      u.y=altitude(u)
      end.y=altitude(end)
      if apron(u) or (tag=="улица Щорса" and u.x>56 and u.x<70 and u.z>210):continue
      segment(u,end,.041,.18,.155,"8b877d")
   if tag=="residential":continue
   for j in int(v.length()/31.):
    var p=a+v.normalized()*(j*31+12)+b.z*(road[1]*.5+1.)
    p.y=altitude(p)
    box(self,p+Vector3.UP*4,Vector3(.19,8.15,.19),"888681")
    hit(solid,p+Vector3.UP*4,Vector3(.2,8.15,.2))
    part(p,b,0,7.56,-.88,.07,.07,1.85,"505359")
    part(p,b,0,7.51,-1.85,.32,.13,.67,"81837d")
    road_lamps.append(p+b*Vector3(0,7.36,-1.85))
    part(p,b,0,7.425,-1.85,.29,.045,.58,"ffefd0")
    if prev!=null and p.distance_to(prev)<65:
     for k in 2:
      var mid=(p+prev)*.5-Vector3.UP*.47
      segment(prev,mid,7.9-k*.34,.021,.021,"393734")
      segment(mid,p,7.9-k*.34,.021,.021,"393734")
    prev=p
 # Insulated district heating main and yellow pedestrian barriers.
 var b=axes(Vector3(1,0,.28))
 var pipe=CylinderMesh.new()
 pipe.height=1.
 pipe.top_radius=.202
 pipe.bottom_radius=.202
 func_pipe(pipe,25,48,5.24,b)
 func_pipe(pipe,48,91,1.94,b)
 func_pipe(pipe,91,117,5.24,b)
 for x in [25,47,49,66,79,91,106,117]:
  var p=ground_at(x,185.6+x*.28)
  var h=1.99 if x>48 and x<91 else 5.3
  for s in [-.32,.32]:part(p,b,s,h*.5,0,.106,h,.14,"493e38")
  for j in int(h):part(p,b,0,j+.6,0,.68,.07,.1,"544841")
  hit(solid,p+Vector3.UP*h*.5,Vector3(.72,h,.16),b)
 for x in [47.9,91.]:
  mesh(self,pipe,"66625c",ground_at(x,185.6+x*.28)+Vector3.UP*3.59,Basis.from_scale(Vector3(1,3.45,1)))
 for x in [16,18,20,22,24,34,36,38,40,42,44,46,48,50,52,54,56]:
  var p=ground_at(x,185.6+x*.28)
  for y in [.19,1.03]:part(p,b,0,y,0,2.1,.033,.036,"cf9b23")
  for j in 12:part(p,b,-1+j*.172,.59,0,.016,.86,.021,"c4a24e")
  part(p,b,-1,.54,0,.041,1.12,.041,"cf9b23")
 for lane in [[-192,142,-154,121],[-187,134,-162,97]]:
  var one=ground_at(lane[0],lane[1])
  var other=ground_at(lane[2],lane[3])
  for j in 6:
   var p=one.lerp(other,j/6.)
   p.y=altitude(p)
   box(self,p+Vector3.UP*.38,Vector3(.18,.76,.18),"766c54")
 var kiosk=ground_at(108,210)
 part(kiosk,b,0,1.24,0,3.8,2.48,2.4,"b64c36")
 part(kiosk,b,0,1.42,1.23,3.42,1.12,.11,"345060")
 part(kiosk,b,0,2.38,1.28,3.98,.49,.59,"37724c")

 hit(solid,kiosk+Vector3.UP,Vector3(3.8,2,2.4),b)
 var stop=ground_at(138,223)
 part(stop,b,0,1.45,0,.086,2.9,.086,"83817b")
 part(stop,b,0,2.7,0,.6,.87,.07,"225a9d")
 part(stop,b,0,2.7,.05,.49,.55,.033,"eeeee8")
 signboard(stop+b*Vector3(0,2.7,.075),b,"А",.006)
 for pos in [[-282,-87.5,"993f2e"],[-267,-83.3,"8c959f"],[-257,-80.6,"474f63"],[-35,61,"7b8589"],[40,165,"6c7476"],[80,216,"364655"]]:
  parked(ground_at(pos[0],pos[1]),axes(Vector3(1,0,.27)) if abs(pos[0])>60 else axes(Vector3(-.25,0,1)),pos[2])

func func_pipe(shape,x1,x2,h,b):
 var a=ground_at(x1,185.6+x1*.28)
 var end=ground_at(x2,185.6+x2*.28)
 var basis=Basis(Quaternion(Vector3.UP,(end-a).normalized()))
 mesh(self,shape,"6c685f",(a+end)*.5+Vector3.UP*h,basis.scaled_local(Vector3(1,a.distance_to(end),1)))

func parked(p,b,color):
 p.y=altitude(p)+.014
 b=relief.align(p,b)
 contact(self,p,b,Vector2(5.5,2.54))
 var o=Node3D.new()
 add_child(o)
 o.transform=Transform3D(b*Basis(Vector3.UP,PI/2),p)
 sedan(o,coat(color))
 hit(solid,p+Vector3.UP*.69,Vector3(4.2,1.38,1.68),b)

var gear=1
var rpm=850.
var shift_time=0.
var shift=AudioStreamPlayer.new()
var spoke=Node3D.new()
var springs=[0.,0.,0.,0.]
var damping=[0.,0.,0.,0.]
var stride=0.
var dash=Label3D.new()
var brake_light=StandardMaterial3D.new()

func drivetrain(dt,throttle,acceleration,lateral):
 var v=abs(speed)
 var ratio=[3.53,3.636,1.95,1.357,.941,.784]
 var selected=gear
 shift_time=max(0.,shift_time-dt)
 if speed<-.01:selected=0
 elif gear==0:selected=1
 elif v>[0,8.6,15.8,22.,27.,100][gear]:selected+=1
 elif v<[0,0,6.6,12.7,18.,23.7][gear]:selected-=1
 if selected!=gear and shift_time<=0:
  gear=selected
  shift_time=.24
  if DisplayServer.get_name()!="headless":shift.play()
 var target=max(838.+abs(throttle)*220.,v*ratio[gear]*3.7*60./(TAU*.296))
 rpm=lerp(rpm,target,1-exp(-11*dt))
 engine.pitch_scale=clamp(rpm/1200.,.65,4.6)
 engine.volume_db=-22+5*abs(throttle)+4*v/31.-shift_time*19
 dash.text="%s   %03d" % [("R" if gear==0 else str(gear)),round(v*3.6)]
 brake_light.emission_energy_multiplier=2.2 if acceleration*speed< -3 or hud.run else .08
 spoke.rotation.y=steering*12.
 car.position.y=altitude(car.position)
 for i in 4:
  var pivot=wheels[i]
  var p=pivot.global_position
  var offset=altitude(p)-car.position.y
  var cell=Vector2i(floor(p.x/4),floor(p.z/4))
  for x in range(-1,2):
   for z in range(-1,2):
    for hole in holes.get(cell+Vector2i(x,z),[]):
     var dist=Vector2(p.x-hole[0],(p.z-hole[1])*1.5).length()/hole[2]
     offset-=.014*smoothstep(0.,1.,1.-dist)
  var force=126.*(offset-springs[i])-15.2*damping[i]
  damping[i]+=force*dt
  springs[i]+=damping[i]*dt
  pivot.position.y=.296+offset
  pivot.rotation.y=steering if pivot.position.z<0 else 0.
  pivot.rotation.x-=speed*dt/.296
 shell.position.y=(springs[0]+springs[1]+springs[2]+springs[3])*.25
 var lift=(springs[0]+springs[2]-springs[1]-springs[3])/4.92
 var roll=(springs[2]+springs[3]-springs[0]-springs[1])/3.208
 shell.rotation.x=lerp(shell.rotation.x,atan(lift)+clamp(acceleration*.004,-.05,.05),dt*8)
 shell.rotation.z=lerp(shell.rotation.z,atan(roll)-clamp(lateral*.005,-.088,.088),dt*8)

func finish_car():
 shift.stream=load("res://shift.wav")
 shift.volume_db=-13
 add_child(shift)
 wheel.add_child(spoke)
 box(spoke,Vector3.ZERO,Vector3(.304,.04,.055),"16181a")
 box(spoke,Vector3(0,.01,0),Vector3(.132,.066,.094),"292c2c")
 box(spoke,Vector3(0,.052,0),Vector3(.054,.01,.024),"818885")
 box(spoke,Vector3(0,0,.097),Vector3(.046,.036,.13),"212224")
 dash.font_size=42
 dash.pixel_size=.00038
 dash.modulate=Color("acd488")
 dash.outline_size=0
 shell.add_child(dash)
 dash.position=Vector3(-.365,.963,-.401)
 for j in 3:
  var dial=CylinderMesh.new()
  dial.top_radius=.025
  dial.bottom_radius=.03
  dial.height=.022
  mesh(shell,dial,"161717",Vector3(-.026+j*.088,.782,-.272),Basis(Vector3.RIGHT,PI/2))
  box(shell,Vector3(-.026+j*.088,.796,-.257),Vector3(.003,.012,.007),"dbdbc1")
 for side in [-1,1]:
  box(shell,Vector3(side*.41,.828,-.97),Vector3(.55,.017,.024),"181818",Basis(Vector3.UP,-.13))
 brake_light.albedo_color=Color("ab1b14")
 brake_light.emission_enabled=true
 brake_light.emission=Color("eb2716")
 brake_light.emission_energy_multiplier=.08
 var lamp=mat("e4e6d9")
 lamp.roughness=.15
 lamp.emission=Color("fff1cd")
 lamp.emission_energy_multiplier=2.6
 mat("afb2ad").metallic=.65
 mat("afb2ad").roughness=.29

var silent=false
func hip(o,b,h,w,l,main):
 w+=.55
 l+=.55
 var top=SurfaceTool.new()
 top.begin(Mesh.PRIMITIVE_TRIANGLES)
 var ridge=l-w*.8
 for side in [-1,1]:
  var a=Vector3(l*side,h,w)
  var c=Vector3(l*side,h,-w)
  var r=Vector3(ridge*side,h+1.98,0)
  var s=Vector3(-ridge*side,h+1.98,0)
  for p in [a,c,r,Vector3(l*side,h,w*side),Vector3(-l*side,h,w*side),r,r,s,Vector3(-l*side,h,w*side)]:top.add_vertex(o+b*p)
  part(o,b,0,h,w*side,2*l,.19,.16,"752334")
  part(o,b,l*side,h,0,.14,.19,2*w,"752334")
  part(o,b,-1.,h+1.76,side*1.52,1.22,2.76,1.05,"972333")
  part(o,b,-1.,h+3.16,side*1.52,1.41,.11,1.21,"4b2c33")
  for j in 9:part(o,b,-1.55+j*.14,h+2.26,side*2.06,.03,1.76,.05,"741e2c")
 top.generate_normals()
 var tile=mat("992039")
 tile.cull_mode=BaseMaterial3D.CULL_DISABLED
 tile.roughness=.41
 mesh(self,top.commit(),tile,Vector3.ZERO)
 part(o,b,l-2.8,h+.84,0,3.8,1.43,1.85,"972333")
 part(o,b,l-2.8,h+1.58,0,3.9,.12,2.1,"862436")
 for i in [-1,1]:part(o,b,l-.87,h+1,i*.34,.09,.69,.56,"b9bdbe")
 if not main:return
 var south=axes(Vector3(1,0,.27))
 for q in [[1.,5.73],[1.,4.89],[1.,4.02],[2.43,4.52]]:
  var p=Vector3(-8.4,altitude_offset,7.02)+south*Vector3(q[0],q[1],.54)
  var disc=SphereMesh.new()
  disc.radial_segments=16
  disc.rings=8
  mesh(self,disc,"818988",p,Basis(Vector3.UP,-.48)*Basis(Vector3.RIGHT,-.21).scaled_local(Vector3(.73,.78,.1)))
  part(p,south,0,-.17,-.22,.052,.065,.72,"9e9589")
  part(p,south,-.31,-.22,.18,.07,.07,.53,"b3a68e")
 part(o,b,5.6,h+1.82,-2,.033,2.13,.033,"413734")
 for j in 4:part(o,b,5.6,h+2.74,-2+j*.21,.78,.022,.023,"413734")

func courtyard():
 truck()
 var b=axes(Vector3(1,0,.26))
 var last
 for q in [[-6.85,-13.6],[-10.45,10.48],[-19.8,40.5],[-23.2,65.6]]:
  var p=ground_at(q[0],q[1])
  part(p,b,0,4.1,0,.2,8.2,.19,"aba699")
  hit(solid,p+Vector3.UP*4,Vector3(.22,8,.22))
  if last!=null:
   var mid=last.lerp(p,.5)-Vector3.UP*.56
   segment(last,mid,7.8,.026,.026,"323234")
   segment(mid,p,7.8,.026,.026,"323234")
  last=p
 var rail=ground_at(-12.2,15.65)
 part(rail,b,0,.75,0,2.2,.05,.05,"cf9423")
 for i in 15:part(rail,b,-1.05+i*.15,.38,0,.024,.76,.024,"c08b22")
 var slot=ground_at(13.5,65)
 var side=relief.align(slot,axes(Vector3(-.26,0,1)))
 part(slot,side,0,1,0,11.5,2,.14,"aaa699")
 for j in 6:
  var c=["9b532d","727974","666c63","545b52","525953","d9a333"][j]
  var x=-4.5+j*1.8
  var base=slot+side*Vector3(x,0,1)
  base.y=altitude(base)
  part(base,side,0,.68,0,1.53,1.16,1.12,c)
  part(base,side,0,1.32,0,1.61,.12,1.18,"48473f")
  part(slot,side,x,1,0,.07,2.12,.21,"49443a")
 hit(solid,slot+side*Vector3(0,.8,.8),Vector3(11.5,1.6,1.7),side)
 parked(ground_at(-21,62),side,"473741")
 parked(ground_at(10,78),b,"404952")
 var lid=CylinderMesh.new()
 lid.top_radius=.38
 lid.bottom_radius=.38
 lid.height=.039
 for site in [Vector2(-28.2,68),Vector2(15,203)]:
  var at=ground_at(site.x,site.y)
  var plane=relief.align(at,b)
  mesh(self,lid,"51483c",at,plane)
  for j in range(-4,5):part(at,plane,.065*j,.024,0,.025,.01,.58-.021*j*j,"312e2b")

func batch_parts(parent):
 var groups={}
 for item in parent.get_children():
  if item is MeshInstance3D and item.mesh==cube and not item in needles:
   var material=item.material_override
   if not groups.has(material):groups[material]=[]
   groups[material].append(item)
 for material in groups:
  var parts=groups[material]
  if parts.size()<3:continue
  var mm=MultiMesh.new()
  mm.transform_format=MultiMesh.TRANSFORM_3D
  mm.mesh=cube
  mm.instance_count=parts.size()
  for i in parts.size():
   mm.set_instance_transform(i,parts[i].transform)
   parts[i].free()
  var node=MultiMeshInstance3D.new()
  node.multimesh=mm
  node.material_override=material
  parent.add_child(node)

func truck():
 var p=ground_at(-18,67)
 var b=relief.align(p,axes(Vector3(-1,0,-.24)))
 part(p,b,0,.68,0,6.6,.41,2.1,"383b3c")
 part(p,b,-1.,2.01,0,4.92,2.42,2.4,"525e73")
 for end in [-1,1]:
  for j in 17:part(p,b,-3.39+j*.296,2.07,end*1.204,.027,2.28,.026,"424f61")
  part(p,b,2.45,1.86,end*1.09,1.22,.81,.055,"314153")
  part(p,b,3.04,1.94,end*1.29,.21,.38,.09,"292c33")
  part(p,b,3.39,.78,end*.74,.08,.23,.49,"deddd4")
  for x in [-2.4,2.54]:
   var wheel_mesh=CylinderMesh.new()
   wheel_mesh.top_radius=.46
   wheel_mesh.bottom_radius=.46
   wheel_mesh.height=.32
   mesh(self,wheel_mesh,"272932",p+b*Vector3(x,.46,end*1.05),b*Basis(Vector3.RIGHT,PI/2))
 part(p,b,2.44,1.42,0,1.8,2.03,2.17,"22599e")
 part(p,b,2.46,2.69,0,1.6,.58,2.12,"d6d6d2")
 part(p,b,3.36,1.88,0,.04,.81,2.02,"344452")
 part(p,b,3.39,1.12,0,.09,.39,1.39,"25292e")
 part(p,b,3.43,.57,0,.14,.21,2.22,"44464a")
 hit(solid,p+Vector3.UP*1.5,Vector3(6.78,3.,2.4),b)

func ribbed(color,kind="profile",repeats=3.):
 var key=color+kind+str(repeats)
 if not mats.has(key):
  var m=StandardMaterial3D.new()
  m.albedo_color=Color(color)
  m.normal_enabled=true
  m.normal_texture=load("res://"+kind+"_n.png")
  m.normal_scale=.36
  m.roughness_texture=load("res://"+kind+".png")
  m.roughness_texture_channel=BaseMaterial3D.TEXTURE_CHANNEL_GREEN
  m.uv1_scale=Vector3(repeats,1,1)
  mats[key]=m
 return mats[key]

func mikei(a,b,h):
 var red=ribbed("ae4252","profile",12.)
 var base=ribbed("a95668","profile",12.)
 var white="d1ccc1"
 part(a,b,33.9,2,0.12,67.8,4,.27,"d4ad43")
 part(a,b,33.9,.53,.27,67.8,1.06,.08,base)
 part(a,b,33.9,3.98,.25,67.8,.47,.12,"792632")
 part(a,b,33,1.72,1.83,52,3.44,3.65,"303637")
 hit(solid,a+b*Vector3(33,2,1.82),Vector3(52,4,3.7),b)
 part(a,b,33,.52,3.7,52,1.04,.17,base)
 part(a,b,33,1.05,3.81,52,.055,.27,white)
 part(a,b,33,3.91,2,52.4,1.38,4.,red)
 for j in 226:
  var x=7.1+j*.229
  part(a,b,x,3.91,4.007,.115+.099*sin(j*14),1.355,.012,["b55761","a2424f","bc5360","cc7377","b6404a"][j*j%7%5])
 part(a,b,33,4.63,2,52.6,.084,4.13,"504045")
 var film=mat("6f837e")
 film.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
 film.albedo_color=Color(.42,.51,.49,.59)
 film.roughness=.136
 film.metallic=.61
 for i in 33:
  var x=7.+i*1.625
  part(a,b,x,2.13,3.835,.083,2.18,.107,white)
  if i%2==0:part(a,b,x,3.92,4.015,.035,1.36,.044,"78414c")
  if i>=32:continue
  part(a,b,x+.81,2.13,3.79,1.62,2.18,.028,film)
  for j in 4:
   part(a,b,x+.81,1.31+j*.45,3.697,1.62,.043,.125,"999585")
   for k in 6:
    part(a,b,x+.145+k*.265,1.47+j*.45,3.684,.22,.223+.045*((j+k)%3),.05,["967442","b2aa86","6f4640","445439","354335"][(j*3+k+i*i)%5])
  part(a,b,x+.81,3.115,3.74,1.09,.031,.04,"fffada")
 for x in [14.,50.]:
  part(a,b,x,3.92,4.07,5.75,1.17,.094,"e1dacf")
  var logo=signboard(a+b*Vector3(x,3.98,4.14),b,"МИКЕЙ",.017)
  logo.modulate=Color("ad243f")
  logo.outline_size=1
  part(a,b,x,3.49,4.138,4.52,.066,.03,"b02842")
 for j in 9:signboard(a+b*Vector3(24.6+j*1.77,3.92,4.09),b,"УНИВЕРСАМ"[j],.0138)
 for i in 4:
  var x=28.6+i*.73
  part(a,b,x,2.87,4.02,.715,.65,.59,"ada797")
  var fan=CylinderMesh.new()
  fan.top_radius=.26
  fan.bottom_radius=.26
  fan.height=.05
  mesh(self,fan,"29272a",a+b*Vector3(x,2.87,4.32),b*Basis(Vector3.RIGHT,PI/2))
  for j in 7:part(a,b,x,2.69+.06*j,4.35,.42,.015,.016,"756f66")
 part(a,b,35.8,.9,4.25,1.14,1.8,.83,"dddcd2")
 part(a,b,35.8,1.11,4.68,.54,.88,.04,"324454")
 part(a,b,46.84,.42,5.6,.51,.84,.51,"3c393c")
 for x in [55.6,56.9]:
  part(a,b,x,1.83,3.96,1.3,2.78,.17,white)
  part(a,b,x,1.62,4.06,1.14,2.17,.05,"445054")
  part(a,b,x-.42,1.46,4.15,.06,.52,.06,white)
 stair_slope(a,b,56.,4.5,7.44,5.63,.624,3.7)
 for i in 4:part(a,b,56,.078*(4-i),5.+i*.33,4.5,.156*(4-i),2.3,"8c867d")
 var ramp=a+b*Vector3(47.7,.04,5.23)
 var top=a+b*Vector3(54.,.59,5.23)
 segment(ramp,top,0,.13,1.42,"858277")
 hit(stairs,(ramp+top)*.5,Vector3(ramp.distance_to(top),.13,1.42),b*Basis(Vector3.BACK,atan2(.55,6.3)))
 for d in [0.,.78,.98]:segment(ramp,top,d,.047,.045,"a23545")
 for i in 27:box(self,ramp.lerp(top,i/26.)+Vector3.UP*.49,Vector3(.028,.98,.028),"91293c")
 for x in [3.,64.]:
  part(a,b,x,2.28,.28,1.83,1.52,.11,white)
  part(a,b,x,2.28,.35,1.68,1.41,.03,glazing)
 for x in [8.,24.,41.,57.]:
  part(a,b,x,10.36,.23,.123,11.9,.12,"5b514c")
  part(a,b,x,16.9,-2.,1.14,1.51,.83,"995132")
 for pair in h.parking:parked(a+b*Vector3(pair[0],0,10.9),b*Basis(Vector3.UP,PI/2),pair[1])

func five(a,b):
 part(a,b,13.55,2,.22,27.1,4,.45,"acb3b7")
 part(a,b,13.55,3.73,.54,27.1,.95,.3,"bd302f")
 for j in 3:
  var x=9.+j*3
  part(a,b,x,2.12,.51,2.66,2.18,.16,"d0cfbf")
  part(a,b,x,2.12,.63,2.55,2.07,.1,glazing)
  part(a,b,x,2.61,.71,2.6,.056,.06,"bcbcb1")
 part(a,b,4.,3.12,2.,5.6,.62,4.2,"51ae36")
 for x in [1.4,6.6]:part(a,b,x,1.5,3.9,.38,3,.38,"429c38")
 part(a,b,4.,1.46,.65,4.65,2.92,.17,"287b29")
 for x in [3.,5.]:part(a,b,x,1.41,.76,1.82,2.74,.07,glazing)
 part(a,b,9.,3.77,.76,2.68,.69,.08,"27282d")
 signboard(a+b*Vector3(9,3.77,.83),b,"t2",.008)
 var logo=signboard(a+b*Vector3(14,4.88,.5),b,"⑤ Пятёрочка",.016)
 logo.modulate=Color("c0312d")
 for x in [12,15,18,21]:parked(a+b*Vector3(x,0,6),b*Basis(Vector3.UP,PI/2),"bfc3c4" if x!=18 else "3b3940")

func apron(p):
 return (p.x>-19 and p.x<58 and p.z-.298*p.x>191 and p.z-.298*p.x<212) or (p.x>124 and p.x<165 and p.z-.298*p.x>190 and p.z-.298*p.x<218)

var plant_materials=[]
func plant_batch(leaf,transforms,limit):
 var batch=MultiMesh.new()
 batch.transform_format=MultiMesh.TRANSFORM_3D
 batch.mesh=QuadMesh.new()
 batch.instance_count=transforms.size()
 for i in transforms.size():batch.set_instance_transform(i,transforms[i])
 var node=MultiMeshInstance3D.new()
 var m=foliage.duplicate()
 m.set_shader_parameter("leaf",load("res://"+leaf+".png"))
 plant_materials.append(m)
 node.multimesh=batch
 node.material_override=m
 node.visibility_range_end=limit
 node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF if limit<42 else GeometryInstance3D.SHADOW_CASTING_SETTING_ON
 add_child(node)

func verge():
 var patches=[[-6.3,-10.,-9.75,8.,1.4],[-8.,11.6,1.9,14.2,1.8],[-1.,16.,6.,18.,1.2],[-20.,24.,-27.,48.,1.1],[81.,226.,93.,229.,1.6],[103.,232.,118.,236.,1.2],[32.,177.,41.,180.,1.1]]
 for line in patches:
  var beds=[[],[]]
  var a=ground_at(line[0],line[1])
  var b=ground_at(line[2],line[3])
  var normal=axes(b-a).z
  for i in int((b-a).length()*26):
   var u=float(i)/((b-a).length()*26.)
   var p=a.lerp(b,u)+normal*line[4]*sin(i*1.61)*.5
   var h=(.19+.13*sin(i*7.31)+.17*abs(sin(u*13)))*(.74+.26*sin(i*.41))
   p.y=altitude(p)
   var k=i%2
   for j in 2:beds[k].append(Transform3D(Basis(Vector3.UP,i*.71+j*1.57).scaled_local(Vector3(h*1.36,h,1)),p+Vector3.UP*h*.465))
  plant_batch("tuft",beds[0],32)
  plant_batch("hedge",beds[1],38)

func market_stop():
 var o=ground_at(97.6,226.25)
 var b=relief.align(o,axes(Vector3(-1,0,-.28)))
 var blue="33789a"
 var metal=ribbed("afb4ae","profile",1.)
 part(o,b,0,-.045,0,6.2,.21,3.8,"989285")
 part(o,b,0,1.42,-.9,3.88,1.75,.064,metal)
 for x in [-1.91,1.91]:
  for z in [-.91,.91]:part(o,b,x,1.16,z,.062,2.32,.062,blue)
  part(o,b,x,1.41,0,.044,1.72,1.75,metal)
  hit(solid,o+b*Vector3(x,1,0),Vector3(.1,2,1.9),b)
 hit(solid,o+b*Vector3(0,1,-.9),Vector3(3.88,2,.1),b)
 for j in 10:
  var t=(j-4.5)*.176
  box(self,o+b*Vector3(0,1.45+1.25*cos(t),1.25*sin(t)),Vector3(4.09,.073,.226),metal,b*Basis(Vector3.RIGHT,t))
 for i in 4:part(o,b,0,.57,-.77+i*.12,3.79,.075,.112,blue)
 for x in [-1.55,0,1.55]:part(o,b,x,.31,-.54,.08,.56,.14,blue)
 for x in [-8.,7.]:
  var stall=o+b*Vector3(x,0,-6)
  var raise=altitude(stall)-stall.y
  var base_o=o
  o+=Vector3.UP*raise
  part(o,b,x,1.45,-6.,5.,2.9,3.3,"524b40")
  hit(solid,o+b*Vector3(x,1.45,-6),Vector3(5,2.9,3.3),b)
  for j in 38:
   var u=j*.19
   var lo=max(0.,u-4.86)
   var hi=min(2.42,u)
   if hi-lo<.08:continue
   segment(o+b*Vector3(x-2.43+u-lo,.14+lo,-4.29),o+b*Vector3(x-2.43+u-hi,.14+hi,-4.29),0,.085,.066,"b18a57")
  part(o,b,x,2.8,-6,5.25,.36,3.61,"46464a")
  o=base_o
 for tr in [[102,226,9],[106,225.7,11],[117,229,13],[124,231,9]]:data.trees.append(tr)
 var main=CylinderMesh.new()
 main.top_radius=.185
 main.bottom_radius=.185
 main.height=1.
 for pair in [[Vector3(166,4.6,236),Vector3(166,4.6,247)],[Vector3(166,4.6,247),Vector3(166,.57,247)],[Vector3(166,.57,247),Vector3(160,.57,273)]]:
  for k in 2:pair[k].y+=altitude(pair[k])
  var delta=pair[1]-pair[0]
  mesh(self,main,"c5c6bf",(pair[0]+pair[1])*.5,Basis(Quaternion(Vector3.UP,delta.normalized())).scaled_local(Vector3(1,delta.length(),1)))
 var pole=ground_at(72.,220.)
 part(pole,b,0,1.53,0,.07,3.06,.07,"c9c6bb")
 part(pole,b,0,2.77,0,.97,.97,.05,"d1dc32")
 part(pole,b,0,2.77,.04,.74,.74,.04,"2257a1")
 signboard(pole+b*Vector3(0,2.79,.078),b,"▲",.009)
 var east=ground_at(47.8,232.)
 part(east,b,0,1.35,0,.18,2.7,3.9,"989ea1")
 box(self,east+b*Vector3(-.84,2.81,0),Vector3(2.08,.12,4.36),metal,b*Basis(Vector3.BACK,.29))
 for z in [-1.,1.]:part(east,b,-.15,1.17,z,.123,2.34,1.48,"757b7c")

var auto_meshes={}
func imported(name):
 if not auto_meshes.has(name):
  var scene=load("res://"+name+".glb").instantiate()
  var node=scene if scene is MeshInstance3D else scene.find_children("*","MeshInstance3D",true,false)[0]
  auto_meshes[name]=node.mesh
  scene.free()
 return auto_meshes[name]

func coat(c):
 var m=mat(c)
 m.metallic=.48
 m.roughness=.29
 m.clearcoat_enabled=true
 return m

func wheel_mesh(parent,side):
 var tire=MeshInstance3D.new()
 tire.mesh=imported("steel")
 parent.add_child(tire)
 if side<0:tire.rotation.y=PI
 tire.visibility_range_end=82
 return tire

func sedan(parent,finish,drivable=false):
 var body=MeshInstance3D.new()
 body.mesh=imported("samara")
 parent.add_child(body)
 body.visibility_range_end=144
 for i in body.mesh.get_surface_count():
  var key=body.mesh.surface_get_material(i).resource_name
  if key=="Enamel":body.set_surface_override_material(i,finish)
  if drivable:
   if key=="Stop":body.set_surface_override_material(i,brake_light)
   if key=="Optic":body.set_surface_override_material(i,mat("e4e6d9"))
   if key=="Smoke":
    var glass=mat("405663")
    glass.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
    glass.albedo_color=Color(.19,.254,.31,.12)
    glass.metallic=.49
    glass.roughness=.124
    glass.cull_mode=BaseMaterial3D.CULL_DISABLED
    body.set_surface_override_material(i,glass)
 if not drivable:
  for side in [-1,1]:
   for z in [-1.32,1.14]:wheel_mesh(parent,side).position=Vector3(.774*side,.296,z)

var tyre_sound
var sprays=[]
func road_fx():
 tyre_sound=loop("tyres",-80)
 for s in [-1,1]:
  var emitter=CPUParticles3D.new()
  emitter.local_coords=false
  emitter.amount=42
  emitter.lifetime=.44
  emitter.direction=Vector3(0,.37,1.)
  emitter.gravity=Vector3(0,-5,0)
  emitter.spread=22.
  emitter.initial_velocity_min=1.2
  emitter.initial_velocity_max=3.
  emitter.mesh=SphereMesh.new()
  emitter.mesh.radial_segments=5
  emitter.mesh.rings=2
  emitter.mesh.radius=.019
  emitter.mesh.height=.038
  emitter.emitting=false
  car.add_child(emitter)
  emitter.position=Vector3(.774*s,.077,1.31)
  sprays.append(emitter)

func rolling():
 var rate=clamp(abs(speed)/23.,0.,1.) if driving else 0.
 tyre_sound.volume_db=linear_to_db(max(.0001,rate*(.39+.29*life.weather)))
 tyre_sound.pitch_scale=.61+rate*.87
 for fx in sprays:
  fx.emitting=rate>.21 and quality>0
  if not fx.emitting:continue
  fx.direction=Vector3(0,.47,sign(speed))
  fx.mesh.material=mat("a8b8c2" if life.weather>.26 else "837761")
  fx.scale_amount_min=.34
  fx.scale_amount_max=1.27 if life.weather>.26 else .76

# Invisible continuous walking plane across each set of visual steps.
func stair_slope(o,b,x,width,outer,inner,rise,wall=.42):
 var low=o+b*Vector3(x,0,outer)
 low.y=altitude(low)-.045
 var high=o+b*Vector3(x,rise,inner)
 var slope=atan2(high.y-low.y,outer-inner)
 hit(stairs,(low+high)*.5-Vector3.UP*.055,Vector3(width,.11,low.distance_to(high)),b*Basis(Vector3.RIGHT,slope))
 hit(stairs,high-b.z*(inner-wall)*.5-Vector3.UP*.055,Vector3(width,.11,inner-wall+.015),b)
