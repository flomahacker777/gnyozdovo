extends SceneTree
func _initialize():run.call_deferred()
func snap(id):
 for j in 2:await RenderingServer.frame_post_draw
 var file=ProjectSettings.globalize_path("res://../shots/"+id+".png")
 print(id," ",root.get_texture().get_image().save_png(file))
func run():
 var g=load("res://world.tscn").instantiate()
 g.silent=true
 root.add_child(g)
 g.detect_quality=false
 g.quality=2
 g.set_quality()
 for i in 4:await physics_frame
 var extra=OS.get_cmdline_user_args().has("extra")
 if not extra:
  await snap("minskaya")
 g.action(KEY_E)
 g.action(KEY_C)
 await physics_frame
 await physics_frame
 if not extra:await snap("driver")
 g.set_physics_process(false)
 g.hud.hide()
 g.life.set_physics_process(false)
 g.camera.fov=61
 for v in [["mikei",8.6,190.4,199,8],["yard",-339,-39,144,6],["rail",39,-88,275,0]]:
  if extra and v[0]=="rail":continue
  var p=g.ground_at(v[1],v[2])
  g.relief.refresh(p,2,true)
  g.camera.position=p+Vector3.UP*(2.5 if v[0]=="mikei" else 1.68)
  g.camera.rotation_degrees=Vector3(v[4],-v[3],0)
  await snap(v[0])
 quit()
