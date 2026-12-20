extends Node3D
var colors={"frame":"c8c6c2","trim":"b9b9b3","oxide":"aa354b","zinc":"88867f","metal":"434347","drain":"6b6058","soffit":"84817c","enamel":"c7c5c1","blue":"39638a","seam":"702639","anodized":"bfbdb4","mustard":"dfaa30","slat":"8d9189","shelfedge":"b6aa90","aged":"aba79c","shadow":"22221e"}
func art(k):return load("res://assets/textures/"+k+".jpg")
func setup_mat(key):
 if key in ["shopglass","glazing"]:
  var g=StandardMaterial3D.new()
  g.albedo_color=Color(.43,.48,.51,.43 if key=="shopglass" else .66)
  g.metallic=.38
  g.roughness=.148
  g.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
  return g
 var m=ShaderMaterial.new()
 m.shader=preload("res://assets/materials/surface.gdshader")
 var tint=Color(colors.get(key,"ffffff"))
 if key in ["brick","concrete","kerb","cement"]:
  var base="brick_wall_09" if key=="brick" else "concrete_wall_007"
  m.set_shader_parameter("kind",1)
  m.set_shader_parameter("albedo_map",art(base+"_Diffuse"))
  m.set_shader_parameter("normal_tex",art(base+"_nor_gl"))
  m.set_shader_parameter("pbr",art(base+"_arm"))
  tint=Color(1.14,1.16,1.12) if key=="brick" else Color(.92,.92,.95)
 elif key in ["window","shelf","rib","base"]:
  m.set_shader_parameter("kind",2)
  m.set_shader_parameter("albedo_map",preload("res://assets/textures/atlas.png"))
  if key=="window":
   m.set_shader_parameter("rough",.28)
   m.set_shader_parameter("metal",.12)
  if key=="shelf":tint=Color(1.28,1.31,1.37)
  if key=="rib":tint=Color(1.33,1.64,1.54)
  if key=="base":tint=Color(1.21,1.21,1.16)
  if key=="window":tint=Color(1.22,1.27,1.28)
 elif key in ["trim","anodized","zinc","metal"]:
  m.set_shader_parameter("rough",.46)
  m.set_shader_parameter("metal",.32)
 m.set_shader_parameter("tint",Vector3(tint.r,tint.g,tint.b))
 return m
func letters(text,pos,sz,col,depth=.03):
 var a=MeshInstance3D.new()
 a.mesh=TextMesh.new()
 a.mesh.font_size=96
 a.mesh.pixel_size=sz/96.
 a.mesh.depth=depth
 a.mesh.text=text
 a.position=pos
 a.material_override=StandardMaterial3D.new()
 a.material_override.albedo_color=Color(col)
 add_child(a)
 return a
func building():
 var shop=preload("res://assets/mikei/mikei.glb").instantiate()
 add_child(shop)
 var obj=shop.find_children("*","MeshInstance3D")[0]
 for i in obj.mesh.get_surface_count():
  var k=obj.mesh.surface_get_material(i).resource_name
  obj.set_surface_override_material(i,setup_mat(k))
 for i in 9:
  var text="УНИВЕРСАМ"[i]
  var a=letters(text,Vector3(-16.5+2.72*i,3.8,.687),.926,"e9d8c8")
  a.scale.x=.84
 letters("ВОДА",Vector3(7.4,1.94,.979),.23,"3087a2")
 letters("5 ₽",Vector3(7.6,1.032,.983),.156,"a8374e")
 var logo=letters("МИКЕЙ",Vector3(20.55,3.855,.77),.898,"a33245")
 logo.scale.x=1.47
 letters("У Н И В Е Р С А М",Vector3(20.55,3.397,.768),.148,"ae2f41")

func place(g,h,height):
 var left=g.point(h.p[1])
 var right=g.point(h.p[2])
 var b=g.axes(right-left)
 var front=(left+right)*.5+b.z*5.18+Vector3.UP*height
 transform=Transform3D(b,front)
 building()
 g.hit(g.solid,front+b*Vector3(0,7.8,-11.32),Vector3(67.6,15.8,12.28),b)
 g.hit(g.solid,front+b*Vector3(0,1.52,-2.57),Vector3(67.6,3.04,5.25),b)
 g.hit(g.solid,front+b*Vector3(7.4,1.12,.51),Vector3(1.18,2.1,.89),b)
 for x in [15.81,-18.54]:g.hit(g.solid,front+b*Vector3(x,.46,2.61),Vector3(.46,.93,.46),b)
 g.stair_slope(front,b,27.56,2.79,3.04,2.02,.63,.24)
 g.hit(g.stairs,front+b*Vector3(20.5,.293,1.12),Vector3(8.66,.14,1.85),b*Basis(Vector3.BACK,.064))
 for pair in h.parking:g.parked(front+b*Vector3(pair[0]-33.8,0,6.86),b*Basis(Vector3.UP,PI/2),pair[1])
