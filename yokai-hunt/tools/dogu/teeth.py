import bpy,numpy as np
bpy.ops.wm.read_factory_settings(use_empty=True); bpy.ops.import_scene.gltf(filepath='/home/user/sakuapp/yokai-hunt/art/mesh/shishi.glb')
for o in bpy.data.objects:
    if o.type=='MESH':
        v=np.array([o.matrix_world@x.co for x in o.data.vertices]); print(o.name,len(v),v.min(0).round(2),v.max(0).round(2))
