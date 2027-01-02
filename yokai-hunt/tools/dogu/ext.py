import bpy,sys,numpy as np
D='/tmp/claude-0/s/610201669388/scratchpad/mocap/'
f=sys.argv[1]; bpy.ops.wm.read_factory_settings(use_empty=True); bpy.ops.import_scene.fbx(filepath=f'{D}kj/package/Animation/{f}.fbx')
a=[o for o in bpy.data.objects if o.type=='ARMATURE'][0]; s=bpy.context.scene; r=bpy.data.actions[0].frame_range; N=[b.name for b in a.pose.bones]; P=[];R=[]
for i in range(int(r[0]),int(r[1])+1):
    s.frame_set(i); m=a.matrix_world; P.append([list(m@b.head) for b in a.pose.bones]); R.append([[list(x) for x in (m@b.matrix).to_3x3().normalized()] for b in a.pose.bones])
rest=[[list(x) for x in (a.matrix_world@b.matrix_local).to_3x3().normalized()] for b in a.data.bones]
np.savez(D+f+'.npz',P=np.array(P),R=np.array(R),names=[n[4:] for n in N],rest=np.array(rest),fps=s.render.fps)
print(f,len(P),s.render.fps)
