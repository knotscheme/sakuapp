import bpy,numpy as np,sys
for f in ('village','arena'):
    bpy.ops.wm.read_factory_settings(use_empty=True); bpy.ops.import_scene.gltf(filepath=f'/home/user/sakuapp/yokai-hunt/art/rbx/{f}.glb')
    for o in bpy.data.objects:
        if o.name.split('__')[0] in ('ForgePlank','House','TeaTorii'):
            c=np.array([o.matrix_world@v.co for v in o.data.vertices]); mid=(c.max(0)+c.min(0))/2; print(o.name,'mean-mid',(c.mean(0)-mid).round(3),len(c))
