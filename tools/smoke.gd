# godot --path game --headless --fixed-fps 60 --script ../tools/smoke.gd
extends SceneTree
func _initialize():
 run.call_deferred()

func touch(game,id,pos,down):
 var e=InputEventScreenTouch.new()
 e.index=id
 e.position=pos
 e.pressed=down
 game.hud._input(e)

func run():
 var g=load("res://world.tscn").instantiate()
 root.add_child(g)
 for i in 4:await physics_frame
 assert(g.near)
 var enter=g.hud.buttons()[KEY_E][0]
 touch(g,1,enter,true)
 touch(g,1,enter,false)
 assert(g.driving)
 g.action(KEY_C)
 g.action(KEY_F)
 assert(g.cabin and g.lamps[0].visible)
 touch(g,0,Vector2(145,580),true)
 var motion=InputEventScreenDrag.new()
 motion.index=0
 motion.position=Vector2(145,470)
 g.hud._input(motion)
 var pos=g.car.position
 for i in 150:await physics_frame
 print("Drive: ",g.car.position.distance_to(pos)," m, ",3.6*g.speed," km/h")
 assert(g.car.position.distance_to(pos)>8)
 touch(g,0,motion.position,false)
 g.hud.run=true
 for i in 60:await physics_frame
 assert(g.speed==0)
 g.action(KEY_E)
 assert(not g.driving)
 pos=g.player.position
 g.hud.stick=Vector2(0,-1)
 for i in 30:await physics_frame
 assert(g.player.position.distance_to(pos)>1)
 g.player.position=g.ground_at(-12,0)+Vector3.UP*.01
 g.yaw=-PI/2
 for i in 150:await physics_frame
 print("Wall contact: ",g.player.position)
 assert(g.player.position.x< -5 and g.player.position.x> -9)
 for q in 5:
  g.quality=q
  g.set_quality()
  assert(g.sun.shadow_enabled==(q>0))
 for pair in [[10.,2],[17.,3],[24.,4],[29.,5],[-2.,0]]:
  g.speed=pair[0]
  for i in 25:g.drivetrain(1./60.,1.,0.,0.)
  assert(g.gear==pair[1])
 print("All presets and gearbox OK")
 assert(g.life.actors.size()==9)
 for m in 7:
  g.action(KEY_T)
  assert(g.mode==(m+1)%7)
  if g.mode==4:assert(g.lamps[0].visible)
  if g.mode==5:assert(g.life.rain.emitting)
 g.action(KEY_B)
 assert(g.blur)
 g.mode=6
 g.life.clock=96.
 g.life.update_light()
 assert(g.life.rain.emitting)
 g.life.clock=600.
 g.life.update_light()
 assert(g.sun.light_energy<.08)
 print("Routes, rain and night OK")
 quit()
