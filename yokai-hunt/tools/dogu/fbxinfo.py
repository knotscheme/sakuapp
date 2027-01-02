import bpy,sys,glob,numpy as np
from mathutils import Vector
for f in sorted(glob.glob('/tmp/claude-0/s/610201669388/scratchpad/mocap/kj/package/Animation/*.fbx')):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    try: bpy.ops.import_scene.fbx(filepath=f)
    except Exception as e: print(f,'ERR',str(e)[-200:]); continue
    for o in bpy.data.objects: print(f[-12:],o.name,o.type,tuple(o.scale), len(o.data.bones) if o.type=='ARMATURE' else '')
    for a in bpy.data.actions: print('  act',a.name,tuple(a.frame_range), bpy.context.scene.render.fps)
    if f.endswith('135_01.fbx'):
        a=[o for o in bpy.data.objects if o.type=='ARMATURE'][0]
        for b in a.data.bones: print('   ',b.name,b.parent.name if b.parent else None,[round(x,3) for x in (a.matrix_world@b.head_local)])
