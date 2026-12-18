import bpy,math,os
from mathutils import Vector
for name,out in [('shrub_01','hedge'),('grass_medium_01','tuft'),('tree_small_02','sapling')]:
 bpy.ops.wm.read_factory_settings(use_empty=True)
 bpy.ops.import_scene.gltf(filepath=os.path.abspath(f'refs/{name}/{name}.gltf'))
 sc=bpy.context.scene
 pts=[o.matrix_world@Vector(p) for o in sc.objects if o.type=='MESH' for p in o.bound_box]
 lo,hi=[Vector([op(p[i] for p in pts) for i in range(3)]) for op in (min,max)]
 print(name,lo,hi,flush=True)
 center=(hi+lo)/2
 bpy.ops.object.camera_add(location=center+Vector((0,-30,0)),rotation=(math.pi/2,0,0))
 cam=bpy.context.object;sc.camera=cam;cam.data.type='ORTHO'
 cam.data.ortho_scale=max((hi-lo).x,(hi-lo).z)*1.01
 if out!='sapling':
  cam.data.ortho_scale=.45 if out=='hedge' else .37
  cam.location.x=-1.751 if out=='hedge' else .77
  cam.location.z=cam.data.ortho_scale*.48
 sc.world=bpy.data.worlds.new('sky');sc.world.color=(.75,.8,.89)
 bpy.ops.object.light_add(type='SUN',rotation=(.7,-.5,-.4))
 bpy.context.object.data.energy=2.3
 sc.render.engine='CYCLES';sc.cycles.samples=6;sc.cycles.use_denoising=False
 sc.render.resolution_x=sc.render.resolution_y=768 if out=='sapling' else 512
 sc.render.resolution_percentage=100;sc.render.film_transparent=True
 sc.render.filepath=os.path.abspath('game/'+out+'.png')
 bpy.ops.render.render(write_still=True)
