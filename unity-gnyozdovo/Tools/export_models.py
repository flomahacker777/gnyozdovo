import bpy,pathlib,os
root=pathlib.Path('/workspace')
for src in list((root/'refs/compact').glob('*.glb'))+list((root/'game').glob('samara.glb'))+list((root/'game').glob('steel.glb')):
 bpy.ops.wm.read_factory_settings(use_empty=True)
 bpy.ops.import_scene.gltf(filepath=str(src))
 for image in bpy.data.images:
  if image.packed_file:image.unpack(method='WRITE_LOCAL')
 bpy.ops.export_scene.fbx(filepath=str(root/'unity-gnyozdovo/Assets/Art'/(src.stem+'.fbx')),path_mode='COPY',embed_textures=True,add_leaf_bones=False,axis_forward='-Z',axis_up='Y',use_mesh_modifiers=True)
 print('EXPORTED',src.stem,flush=True)
