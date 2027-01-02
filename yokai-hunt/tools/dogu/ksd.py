import sys,os; sys.path.insert(0,'tools'); sys.argv=['x']
import swords as W; from swords import *
n=os.environ.get('N','kyubi'); reset(); bpy.ops.import_scene.gltf(filepath=f'{A}/sw_{n}.glb')
O={o.name:o for o in bpy.data.objects if o.type=='MESH'}
W.lift=lambda f:None; r=bpy.ops.render.render
class _:pass
W.draw(n,O,8,8,spp=1)
s=bpy.context.scene; c=s.camera; s.cycles.samples=32; s.render.resolution_x,s.render.resolution_y=1024,300
for i,(x,z,sc) in enumerate(((.17,0,1.22),(-.17,.05,.42),(.68,-.0,.30))):
    for k,o in O.items(): o.rotation_mode='XYZ'; o.rotation_euler=(0,PI/2,0); o.location=(0,0,.05 if k=='Blade' else -.09); o.hide_render=False
    O['Sheath'].location[2]=-.09; c.data.ortho_scale=sc; c.location=(x,-2,(0,.05,.0)[i]-.02*(i==0)); s.render.filepath=f'{W.os.environ["WORK"]}/ks{i}.png'; r(write_still=True)
import numpy as np
g=lambda a:(a[...,:3]*(a[...,3:]/255.)+134*(1-a[...,3:]/255.)).astype(np.uint8)
im=[g(cv2.imread(f'{W.os.environ["WORK"]}/ks{i}.png',-1)) for i in range(3)]
cv2.imwrite(W.os.environ['WORK']+'/ks.jpg',np.vstack(im))
