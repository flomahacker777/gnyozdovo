extends SceneTree
func _initialize():run.call_deferred()
func run():
 var g=load("res://world.tscn").instantiate()
 g.silent=true
 root.add_child(g)
 g.set_physics_process(false)
 await physics_frame
 await physics_frame
 var r=g.relief
 var error=0.
 var seams=0
 var max_step=0.
 for q in [2,0]:
  for at in [Vector3.ZERO,Vector3(128,0,224),Vector3(-414,0,110)]:
   r.refresh(at,q,true)
   await physics_frame
   await physics_frame
   assert(r.bodies.size()==9)
   for cell in r.bodies:
    for j in 12:
     var p=Vector3(cell.x*64+3.1+j*5.25,0,cell.y*64+1.6+j*4.85)
     var query=PhysicsRayQueryParameters3D.create(p+Vector3.UP*30,p-Vector3.UP*30,2)
     var hit=g.get_world_3d().direct_space_state.intersect_ray(query)
     assert(not hit.is_empty())
     error=max(error,abs(hit.position.y-r.sample_at(p)))
   for cell in r.tiles:
    var node=r.tiles[cell]
    var verts=node.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
    var edge=0
    for v in verts:
     if v.x==0 or v.x==64 or v.z==0 or v.z==64:
      assert(abs(v.y-r.sample_at(v+node.position))<.0001)
      edge+=1
    assert(edge==256)
    seams+=edge
 var road=g.data.roads.filter(func(r):return r[0]=="улица Щорса")[0][2]
 var crossing=0
 for i in road.size()-1:
  var a=g.point(road[i])
  var b=g.point(road[i+1])
  var count=ceili(a.distance_to(b)*10)
  var last=a
  for j in count:
   var p=a.lerp(b,(j+1.)/count)
   max_step=max(max_step,abs(r.sample_at(p)-r.sample_at(last)))
   if floor(p.x/64)!=floor(last.x/64) or floor(p.z/64)!=floor(last.z/64):crossing+=1
   last=p
 print("Edge samples ",seams," ray error m ",error," crossings ",crossing," max 10 cm rise m ",max_step)
 assert(error<.065 and max_step<.025)
 quit()
