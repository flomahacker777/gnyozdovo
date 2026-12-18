extends SceneTree
func _initialize():run.call_deferred()
func run():
 var g=load("res://world.tscn").instantiate()
 g.silent=true
 root.add_child(g)
 for j in 4:await physics_frame
 # Walk from the approach up to the library landing.
 var b=g.axes(Vector3(18,0,6))
 var front=Vector3(35,0,186)+b.x*1.55
 var p=front+b.z*3.1
 g.player.position=g.ground_at(p.x,p.z)+Vector3.UP*.01
 g.yaw=atan2(b.z.x,b.z.z)
 g.hud.stick=Vector2(0,-1)
 var high=g.player.position.y
 var low=high
 var jump=0.
 var prev=low
 for j in 69:
  await physics_frame
  high=max(high,g.player.position.y)
  jump=max(jump,abs(prev-g.player.position.y))
  prev=g.player.position.y
 print("Library approach rise ",high-low," largest step ",jump)
 g.hud.stick=Vector2.ZERO
 # Drive a straight section of Shchorsa over x=0 and z=192.
 g.car.position=g.ground_at(-13,186.77)
 var direction=Vector3(1,0,.29).normalized()
 g.car.look_at(g.car.position+direction)
 g.driving=true
 g.player.get_child(0).disabled=true
 g.speed=8.
 g.hud.stick=Vector2(0,-.52)
 var last=g.car.position
 var step=0.
 var contact=0.
 var tilt=0.
 for j in 275:
  await physics_frame
  step=max(step,abs(g.car.position.y-last.y))
  last=g.car.position
  tilt=max(tilt,abs(g.shell.rotation.x))
  for wheel in g.wheels:
   contact=max(contact,abs(wheel.global_position.y-.296-g.altitude(wheel.global_position)))
 print("Car end ",last," max frame rise ",step," contact error ",contact," pitch ",tilt)
 assert(last.x>20 and last.z>192 and step<.045 and contact<.025 and tilt>.001)
 assert(high-low>.25 and jump<.075)
 quit()
