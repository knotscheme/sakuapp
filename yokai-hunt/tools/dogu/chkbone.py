import bpy, numpy as np
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath='art/rbx/hero.glb')
arm=[o for o in bpy.data.objects if o.type=='ARMATURE'][0]
for m,b in (('M_Weapon','Weapon'),('M_Saya','Saya')):
    o=bpy.data.objects[m]; h=arm.matrix_world@arm.data.bones[b].head_local; V=np.array([o.matrix_world@v.co for v in o.data.vertices])-np.array(h); print(m,np.array(h).round(3),V.min(0).round(4),V.max(0).round(4))
    for z in (.0,.3,.6): 
        s=V[abs(V[:,2]-z)<.03]
        if len(s): print(z,s[:,0].min().round(4),s[:,0].max().round(4))
