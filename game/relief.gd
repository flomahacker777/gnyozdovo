extends Node3D
const SIDE=64
var meta
var raw:PackedByteArray
var width:int
var origin:Vector2i
var tiles={}
var bodies={}
var templates={}
var surface:Material
var last=Vector3i(0,0,-1)
var pending=[]
var detail=2

func setup(mat):
 surface=mat
 meta=JSON.parse_string(FileAccess.get_file_as_string("res://relief.json"))
 raw=FileAccess.get_file_as_bytes("res://relief.raw")
 width=int(meta.width)
 origin=Vector2i(meta.x,meta.z)
 assert(raw.size()==width*int(meta.height)*2)
 var offsets=PackedInt32Array()
 var indices=PackedInt32Array()
 for j in 65:
  for i in 65:
   var k=j*65+i
   offsets.append(k)
   if i<64 and j<64:indices.append_array(PackedInt32Array([k,k+1,k+65,k+65,k+1,k+66]))
 templates[1]=[offsets,indices]
 for s in meta.templates:
  var t=meta.templates[s]
  templates[int(s)]=[PackedInt32Array(t.offset),PackedInt32Array(t.index)]
 waterways()
 refresh(Vector3(-16,0,-6),2,true)

func sample_at(p:Vector3)->float:
 var x=clampf(p.x-origin.x,0,width-1.001)
 var z=clampf(p.z-origin.y,0,meta.height-1.001)
 var a=(int(z)*width+int(x))*2
 x-=int(x)
 z-=int(z)
 var b=raw.decode_s16(a+2)
 var c=raw.decode_s16(a+width*2)
 if x+z<=1.:return (raw.decode_s16(a)*(1.-x-z)+b*x+c*z)*.001
 return (raw.decode_s16(a+width*2+2)*(x+z-1.)+b*(1.-z)+c*(1.-x))*.001

func align(p:Vector3,b:Basis)->Basis:
 var n=Vector3(sample_at(p-Vector3.RIGHT)-sample_at(p+Vector3.RIGHT),2,sample_at(p-Vector3.BACK)-sample_at(p+Vector3.BACK)).normalized()
 var x=n.cross(b.z).normalized()
 return Basis(x,n,x.cross(n))

func make_tile(cell:Vector2i,step:int):
 var t=templates[step]
 var v=PackedVector3Array()
 var n=PackedVector3Array()
 var tangents=PackedFloat32Array()
 var start=cell*SIDE-origin
 for k in t[0]:
  var x:int=k%65
  var z:int=int(k/65.)
  var a:int=((start.y+z)*width+start.x+x)*2
  var y=raw.decode_s16(a)*.001
  var dx=raw.decode_s16(maxi(0,a-2))-raw.decode_s16(mini(raw.size()-2,a+2))
  var dz=raw.decode_s16(maxi(0,a-width*2))-raw.decode_s16(mini(raw.size()-2,a+width*2))
  v.append(Vector3(x,y,z))
  n.append(Vector3(dx,2000,dz).normalized())
  var tx=Vector3(2000,-dx,0).normalized()
  tangents.append(tx.x)
  tangents.append(tx.y)
  tangents.append(0.)
  tangents.append(-1.)
 var buf=[]
 buf.resize(Mesh.ARRAY_MAX)
 buf[Mesh.ARRAY_VERTEX]=v
 buf[Mesh.ARRAY_NORMAL]=n
 buf[Mesh.ARRAY_TANGENT]=tangents
 buf[Mesh.ARRAY_INDEX]=t[1]
 var mesh=ArrayMesh.new()
 mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,buf)
 if not tiles.has(cell):
  var m=MeshInstance3D.new()
  add_child(m)
  m.position=Vector3(cell.x*64,0,cell.y*64)
  m.material_override=surface
  m.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
  tiles[cell]=m
 tiles[cell].mesh=mesh
 tiles[cell].set_meta("step",step)

func collider(cell):
 var start=cell*64-origin
 var values=PackedFloat32Array()
 for j in 65:
  var a=((start.y+j)*width+start.x)*2
  for i in 65:values.append(.001*raw.decode_s16(a+i*2))
 var shape=HeightMapShape3D.new()
 shape.map_width=65
 shape.map_depth=65
 shape.map_data=values
 var body=StaticBody3D.new()
 body.collision_layer=2
 body.collision_mask=0
 var col=CollisionShape3D.new()
 col.shape=shape
 body.add_child(col)
 add_child(body)
 body.position=Vector3(cell.x*64+32,0,cell.y*64+32)
 bodies[cell]=body

func refresh(p:Vector3,q:int,immediate=false):
 var focus=Vector2i(floori(p.x/64),floori(p.z/64))
 var stamp=Vector3i(focus.x,focus.y,q)
 if last==stamp:return
 last=stamp
 detail=q
 var radius=[165,215,295,390,490][q]+88
 var wanted={}
 pending.clear()
 for j in range(-9,10):
  for i in range(-9,10):
   var cell=focus+Vector2i(i,j)
   var dist=Vector2(i,j).length()*64.
   if dist>radius or cell.x< -15 or cell.x>=10 or cell.y< -9 or cell.y>=12:continue
   var close=maxi(abs(i),abs(j))<=1
   if close and not bodies.has(cell):collider(cell)
   var step=(2 if q==0 else 1) if close else (2 if dist<162 and q>=2 else (4 if dist<250 and q>0 else 8))
   wanted[cell]=true
   if tiles.has(cell) and tiles[cell].get_meta("step")==step:continue
   if immediate or (close and not tiles.has(cell)):make_tile(cell,step)
   else:pending.append([cell,step,dist])
 for cell in tiles.keys():
  if not wanted.has(cell):
   tiles[cell].queue_free()
   tiles.erase(cell)
 for cell in bodies.keys():
  if max(abs(cell.x-focus.x),abs(cell.y-focus.y))>1:
   bodies[cell].queue_free()
   bodies.erase(cell)
 pending.sort_custom(func(a,b):return a[2]>b[2])

func _process(_dt):
 if pending.size():
  var job=pending.pop_back()
  make_tile(job[0],job[1])

func waterways():
 var water=ShaderMaterial.new()
 water.shader=load("res://bank.gdshader")
 for w in meta.water:
  var st=SurfaceTool.new()
  st.begin(Mesh.PRIMITIVE_TRIANGLES)
  if w.has("level"):
   var contour=PackedVector2Array()
   for pt in w.p:contour.append(Vector2(pt[0],pt[1]))
   for idx in Geometry2D.triangulate_polygon(contour):
    st.add_vertex(Vector3(contour[idx].x,w.level,contour[idx].y))
  else:
   var prev=[]
   for i in w.stream.size():
    var pt=w.stream[i]
    var tail=w.stream[maxi(i-1,0)]
    var head=w.stream[mini(i+1,w.stream.size()-1)]
    var side=Vector3(head[1]-tail[1],0,tail[0]-head[0]).normalized()*1.7
    var c=Vector3(pt[0],pt[2],pt[1])
    if prev.size():
     for pos in [prev[0],prev[1],c+side,c+side,prev[1],c-side]:st.add_vertex(pos)
    prev=[c+side,c-side]
  var m=MeshInstance3D.new()
  m.mesh=st.commit()
  m.material_override=water
  m.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
  add_child(m)
