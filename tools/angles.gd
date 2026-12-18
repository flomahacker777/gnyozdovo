extends SceneTree
func _initialize():run.call_deferred()
func snap(tag):
 await process_frame
 await RenderingServer.frame_post_draw
 root.get_texture().get_image().save_png(ProjectSettings.globalize_path("res://../shots/"+tag+".png"))
func run():
 var g=load("res://world.tscn").instantiate()
 g.silent=true
 root.add_child(g)
 g.quality=2
 g.set_quality()
 for i in 3:await physics_frame
 await snap("start")
 g.action(KEY_E)
 g.action(KEY_C)
 for i in 2:await physics_frame
 await snap("inside")
 g.set_physics_process(false)
 g.hud.hide()
 g.car.hide()
 g.life.set_physics_process(false)
 g.life.hide()
 g.camera.fov=65
 for view in [["yard",31.806351,54.784691,53.31482,5.95],["parking",31.806152,54.784175,70.16,0],["path",31.806351,54.784691,108.635,7.68],["13",31.806417,54.784861,97.73,5.27],["junction",31.806417,54.784861,18.28,-2.82],["library",31.807094,54.783034,27.2,10],["21",31.802103,54.785699,122.34,1.77],["lane",31.800142,54.784755,192.98,0],["15",31.806417,54.784861,294.52,0],["shops",31.807673,54.782942,27.2,10],["east",31.809504,54.784616,196.26,4.38],["post",31.803228,54.783488,350.38,.7]]:
  g.camera.position=g.ground_at((view[1]-31.8066171)*64343,(54.7848167-view[2])*111320)+Vector3.UP*2.52
  g.camera.rotation_degrees=Vector3(view[4],-view[3],0)
  await snap(view[0])
 quit()
