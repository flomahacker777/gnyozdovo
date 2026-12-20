extends SceneTree

func _initialize():
 capture.call_deferred()

func capture():
 var game=load("res://world.tscn").instantiate()
 game.silent=true
 root.add_child(game)
 game.detect_quality=false
 game.quality=2
 game.set_quality()
 for frame in 4:
  await physics_frame
 game.set_physics_process(false)
 game.hud.hide()
 game.life.set_physics_process(false)
 game.camera.fov=65
 var views=[
  ["minskaya_17",31.8044546267,54.7853290672,-151.7,10.0],
  ["minskaya_21",31.8027528733,54.7855999714,-152.0,10.0],
  ["shchorsa_3",31.8057352145,54.7832509468,-147.1,10.0],
  ["shchorsa_6",31.8083618893,54.7833653984,-55.5,10.0],
  ["tupik_3",31.8025342604,54.7856333872,-160.9,10.0],
 ]
 for view in views:
  var x=(view[1]-31.8066171)*64343.0
  var z=(54.7848167-view[2])*111320.0
  var position=game.ground_at(x,z)
  game.relief.refresh(position,2,true)
  game.camera.position=position+Vector3.UP*2.52
  game.camera.rotation_degrees=Vector3(view[4],-view[3],0)
  for frame in 2:
   await RenderingServer.frame_post_draw
  print(view[0]," ",root.get_texture().get_image().save_png(ProjectSettings.globalize_path("res://../shots/"+view[0]+".png")))
 quit()
