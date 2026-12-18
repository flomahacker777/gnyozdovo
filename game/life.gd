extends Node3D
var g
var actors=[]
var clock=0.
var rain=CPUParticles3D.new()
var weather=0.
var birds=[]
var timer=0.
func setup(world):
 g=world
 for way in g.data.roads:
  if way[0] in ["Минская улица","улица Щорса"] and way[2].size()>5:
   for direction in [-1,1]:
    var route=way[2].duplicate()
    if direction<0:route.reverse()
    spawn(route,1.36,true,.47 if direction==1 else .27)
 for route in [[[-18,-11],[-20,0],[-26,24],[-31,43]],[[-13,14],[-6,16],[5,17],[14,22],[25,23]],[[31,194],[55,201],[95,211]],[[-214,146],[-204,135],[-193,138]],[[-188,141],[-144,152],[-61,174]]]:
  spawn(route,0.,false,.68)
 for i in 6:
  var bird=Node3D.new()
  add_child(bird)
  var bird_body=SphereMesh.new()
  bird_body.radial_segments=7
  bird_body.rings=4
  g.mesh(bird,bird_body,"212327",Vector3.ZERO,Basis.from_scale(Vector3(.11,.055,.32)))
  for side in [-1,1]:
   var wing=Node3D.new()
   bird.add_child(wing)
   wing.position.x=side*.032
   for j in 4:g.mesh(wing,bird_body,"282a2b",Vector3(side*(.102+j*.033),0,.017*j),Basis(Vector3.UP,side*(j-1)*.23).scaled_local(Vector3(.248,.014,.078)))
  birds.append(bird)
 rain.amount=460
 rain.lifetime=.78
 rain.emission_shape=CPUParticles3D.EMISSION_SHAPE_BOX
 rain.emission_box_extents=Vector3(9,1,9)
 rain.direction=Vector3(.12,-1,0)
 rain.spread=3
 rain.initial_velocity_min=14.
 rain.initial_velocity_max=17.
 rain.mesh=BoxMesh.new()
 rain.mesh.size=Vector3(.009,.17,.009)
 rain.mesh.material=g.mat("a1adb4")
 rain.emitting=false
 add_child(rain)
 for i in 5:
  var lamp=SpotLight3D.new()
  lamp.rotation.x=-PI/2
  lamp.spot_angle=60
  lamp.spot_range=18
  lamp.light_color=Color("ffcd91")
  g.add_child(lamp)
  lights.append(lamp)
 update_light()

func spawn(path,offset,auto,fraction):
 var route=Curve3D.new()
 for i in path.size():
  var v=(g.point(path[min(i+1,path.size()-1)])-g.point(path[max(0,i-1)])).normalized()
  route.add_point(g.point(path[i])+g.axes(v).z*offset,-v*.6,v*.6)
 var o=Node3D.new()
 add_child(o)
 var limbs=[]
 if auto:
  var color=["655452","969a9a","33425a","888477"][actors.size()]
  g.sedan(o,g.coat(color))
  g.contact(o,Vector3.ZERO,Basis.IDENTITY,Vector2(2.6,5.6))
 else:
  var coat=["3d4149","80564a","596674","493641"][actors.size()%4]
  var shape=CapsuleMesh.new()
  shape.radial_segments=10
  shape.rings=4
  for s in [[1.14,.42,.76,.32,coat],[1.61,.189,.265,.217,"b59279"],[1.69,.205,.152,.227,"44382f"]]:
   g.mesh(o,shape,s[4],Vector3(0,s[0],0),Basis.from_scale(Vector3(s[1],s[2]*.5,s[3])))
  for side in [-1,1]:
   for arm in [true,false]:
    var joint=Node3D.new()
    o.add_child(joint)
    joint.position=Vector3(side*(.235 if arm else .1),1.37 if arm else .87,0)
    limbs.append(joint)
    g.mesh(joint,shape,coat if arm else "353745",Vector3(0,-.31 if arm else -.41,0),Basis.from_scale(Vector3(.119 if arm else .165,.36 if arm else .43,.16)))
    if not arm:g.box(joint,Vector3(0,-.81,-.04),Vector3(.14,.09,.24),"272729")
 if auto:
  g.batch_parts(o)
  g.contact(o,Vector3.ZERO,Basis.IDENTITY,Vector2(2.6,5.46))
 else:g.contact(o,Vector3.ZERO,Basis.IDENTITY,Vector2(.86,.74))
 actors.append([route,o,route.get_baked_length()*fraction,8.5 if auto else 1.15,limbs])

var sunbeam=0.
var exposure=1.
var lights=[]
var last_mode=-1
func update_light():
 var env=g.get_world_3d().environment
 var phase=clock*TAU/1200.
 var day=smoothstep(-.23,.57,cos(phase))
 var drift=sin(phase)*5.
 var mode=g.mode
 # elevation, heading, direct, sky, fog, precipitation, snow, exposure
 var options=[
  [41.+drift,-51.+drift,1.04,.84,.0011,0.,0.,.9],
  [10.+drift*.5,134.+drift,1.64,.52,.004,0.,0.,1.02],
  [27.+drift,-30.,.19,.53,.007,1.,0.,.94],
  [47.+drift,-40.,.15,.91,.0036,0.,0.,.96],
  [32.+drift,75.,.065,.024,.004,0.,0.,1.03],
  [21.+drift,12.,.81,.82,.006,0.,1.,.86],
  [max(3.,cos(phase)*52.),-55.+rad_to_deg(phase),.034+day,.026+.82*day,.002+.009*smoothstep(.57,.98,cos(clock*TAU/285.+1.2)),smoothstep(.22,.85,sin(clock*TAU/285.-.6)),0.,1.]]
 var a=options[mode]
 weather=a[5]
 var snow=a[6]
 var night=1.-day if mode==6 else (1. if mode==4 else 0.)
 var wet=weather*.94+.06
 exposure=a[7]
 sunbeam=(1.-night)*(1.-weather)*[.43,1.,0.,0.,0.,.23,.46][mode]
 var warm=1. if mode==1 else (1.-abs(cos(phase)) if mode==6 else 0.)
 env.background_energy_multiplier=a[3]*(1.-.24*weather)
 env.ambient_light_energy=.61+.12*weather
 env.fog_density=a[4]
 env.fog_height_density=.002+.007*weather+.004*snow
 env.fog_light_color=Color("bdc9d4").lerp(Color("f3bb91"),warm).lerp(Color("24344f"),night)
 env.fog_light_energy=.72-.38*night
 env.fog_sun_scatter=sunbeam*.6
 g.sun.rotation_degrees=Vector3(-a[0],a[1],0)
 g.sun.light_energy=a[2]*(1.-.6*weather)
 g.sun.light_color=Color("fff3de").lerp(Color("ffb16e"),warm).lerp(Color("9dbbff"),night)
 g.sun.light_angular_distance=.55+weather*1.1
 g.glazing.set_shader_parameter("night",night)
 g.foliage.set_shader_parameter("wind",(.65+weather*1.08+snow*.33) if g.quality>0 else .22)
 g.foliage.set_shader_parameter("snow",snow)
 for m in g.plant_materials:
  m.set_shader_parameter("snow",snow)
  m.set_shader_parameter("wind",g.foliage.get_shader_parameter("wind"))
 g.paving.set_shader_parameter("humidity",wet)
 g.paving.set_shader_parameter("snow",snow)
 g.paving.set_shader_parameter("energy",1.-night)
 g.water.set_shader_parameter("snow",snow)
 g.water.set_shader_parameter("wet",wet)
 g.paint.set_shader_parameter("wet",wet)
 for m in g.facade_materials.values():
  m.set_shader_parameter("wet",wet)
  m.set_shader_parameter("snow",snow)
 if mode!=last_mode:
  rain.emitting=false
  rain.mesh.size=Vector3(.034,.038,.034) if snow else Vector3(.009,.17,.009)
  rain.mesh.material=g.mat("eeeff2" if snow else "94a4af")
  rain.initial_velocity_min=1.1 if snow else 14.
  rain.initial_velocity_max=2.3 if snow else 17.
  rain.lifetime=5.1 if snow else .78
  rain.gravity=Vector3(.14,-.27,.06) if snow else Vector3(0,-9.8,0)
  rain.preprocess=3. if snow else .38
  rain.restart()
  if mode==4 or last_mode==4:
   for lamp in g.lamps:lamp.visible=mode==4
   g.mat("e4e6d9").emission_enabled=mode==4
  last_mode=mode
 rain.emitting=weather>.27 or snow>0.
 rain.speed_scale=.83+weather*.32
 var bulb=g.mat("ffefd0")
 bulb.emission_enabled=night>.15
 bulb.emission=Color("ffcc83")
 bulb.emission_energy_multiplier=night*5.
 if night>.15:
  var eye=g.camera.position
  g.road_lamps.sort_custom(func(x,y):return x.distance_squared_to(eye)<y.distance_squared_to(eye))
 for i in lights.size():
  var lamp=lights[i]
  lamp.visible=night>.15 and i<=g.quality and i<g.road_lamps.size()
  if lamp.visible:
   lamp.position=g.road_lamps[i]
   lamp.light_energy=night*3.6

func _physics_process(dt):
 clock+=dt
 timer-=dt
 if timer<=0:
  timer=.4
  update_light()
 rain.position=g.camera.position+Vector3.UP*7
 for a in actors:
  var route=a[0]
  var pos=route.sample_baked(a[2])
  var forward=(route.sample_baked(min(a[2]+.3,route.get_baked_length()))-route.sample_baked(max(0.,a[2]-.3))).normalized()*sign(a[3])
  pos.y=g.altitude(pos)
  var o=a[1]
  var auto=a[4].is_empty()
  o.visible=pos.distance_squared_to(g.camera.position)<pow((155 if auto else 64)+g.quality*12,2)
  var blocked=false
  for actor in [g.player,g.car]:
   var relative=actor.position-pos
   if relative.dot(forward)>0 and relative.length()<5.3 and abs(relative.dot(g.axes(forward).z))<1.78:blocked=true
  if not blocked:a[2]+=a[3]*dt
  if a[2]>=route.get_baked_length() or a[2]<0:
   if auto:a[2]=0.
   else:
    a[2]=clamp(a[2],0.,route.get_baked_length())
    a[3]*=-1.
  if not o.visible:continue
  o.position=pos
  o.look_at(pos+forward)
  if auto:o.basis=g.relief.align(pos,o.basis)
  for j in a[4].size():a[4][j].rotation.x=sin(a[2]*4.7)*[.34,-.42,-.34,.42][j]
 for i in birds.size():
  var angle=clock*.34+i*.19
  var bird=birds[i]
  bird.position=Vector3(-13+cos(angle)*29,g.altitude(Vector3.ZERO)+14+i*.73,21+sin(angle)*24)
  bird.rotation.y=-angle+PI
  for wing in bird.get_children():wing.rotation.z=sign(wing.position.x)*sin(13*clock+i)*.58
