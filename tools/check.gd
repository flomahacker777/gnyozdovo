extends SceneTree
var g
var stage
func _initialize():run.call_deferred()
func snap(tag):
 var start=Time.get_ticks_msec()
 for j in 2:
  await process_frame
  await RenderingServer.frame_post_draw
 var cost=(Time.get_ticks_msec()-start)/2.
 print(tag," ms/frame incl. warmup ",cost," draws ",Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))
 root.get_texture().get_image().save_png(ProjectSettings.globalize_path("res://../nextgen/"+stage+"-"+tag+".png"))
func run():
 stage=OS.get_cmdline_user_args()[0]
 g=load("res://world.tscn").instantiate()
 g.silent=true
 root.add_child(g)
 g.quality=2
 g.set_quality()
 for i in 3:await physics_frame
 g.hud.hide()
 if stage in ["1","6","7","8"]:await snap("car")
 if stage in ["6","7"]:
  g.action(KEY_E)
  g.action(KEY_C)
  await physics_frame
  await snap("cabin")
 g.set_physics_process(false)
 g.car.hide()
 g.life.set_physics_process(false)
 g.life.hide()
 g.camera.fov=65
 var views=[["stop",31.808118,54.782871,178.2,10.],["five",31.809061,54.782721,178.2,10.],["mikei",31.806834,54.783076,178.2,10.],["west",31.806401,54.783145,131.19,2.66],["yard",31.806351,54.784691,53.31482,5.95],["library",31.807094,54.783034,27.2,10.]]
 if stage in ["8","9"]:
  views=[]
  for view in JSON.parse_string(FileAccess.get_file_as_string("res://district_notes.json")).views:
   if (stage=="8" and ("terrain" in view or view.id in ["yard","library"])) or (stage=="9" and view.id in ["mikei","cross","stop","five"]):views.append([view.id,view.lon,view.lat,view.yaw,view.pitch])
 for v in views:
  if stage not in ["7","8","9"] and v[0] not in [[""],["mikei"],["yard"],["mikei","west"],["yard"],["library","stop","five"],["west"]][int(stage)]:continue
  g.camera.position=g.ground_at((v[1]-31.8066171)*64343,(54.7848167-v[2])*111320)+Vector3.UP*2.52
  g.relief.refresh(g.camera.position,g.quality,true)
  g.camera.rotation_degrees=Vector3(v[4],-v[3],0)
  await snap(v[0])
  if stage=="7" and v[0]=="yard":
   for idx in [2,4,5]:
    g.mode=idx
    g.life.update_light()
    await snap(g.profiles[idx])
   g.mode=0
   g.life.update_light()
 quit()
