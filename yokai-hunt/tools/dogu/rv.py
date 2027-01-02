# ロボットの見比べ： rv.py out.jpg az:cx:cz:half …
import sys,os,math,bpy,numpy as np,cv2
S=os.environ['S']; bpy.ops.wm.open_mainfile(filepath=S+'/mob_airobo.blend')
sc=bpy.context.scene; sc.render.engine='CYCLES'; sc.cycles.samples=12; sc.cycles.use_denoising=True; w=bpy.data.worlds.new('w'); sc.world=w; w.use_nodes=True; w.node_tree.nodes['Background'].inputs[0].default_value=(.42,.43,.45,1); w.node_tree.nodes['Background'].inputs[1].default_value=.8
def L(d,e,s):
    l=bpy.data.objects.new('l',bpy.data.lights.new('l','SUN')); l.data.energy=e; l.data.angle=.3; bpy.context.collection.objects.link(l); return l
from mathutils import Vector
c=bpy.data.objects.new('c',bpy.data.cameras.new('c')); bpy.context.collection.objects.link(c); sc.camera=c; c.data.type='ORTHO'; c.data.clip_end=9000; A_=L(0,3.2,0); B_=L(0,1.2,0); o=[]; hide=os.environ.get('HIDE','').split(',')
for ob in bpy.data.objects:
    if ob.type=='MESH' and any(h and ob.name.startswith('P_'+h) for h in hide): ob.hide_render=True
for i,a in enumerate(sys.argv[2:]):
    az,cx,cz,h=map(float,a.split(':')); t=math.radians(az); d=Vector((-math.sin(t)*-1*-1,-math.cos(t),.06)).normalized(); f=Vector((cx*math.cos(t),cx*math.sin(t)*-1,cz)); c.location=f+d*2000; c.rotation_euler=(-d).to_track_quat('-Z','Y').to_euler(); r=Vector((math.cos(t),-math.sin(t),0)); A_.rotation_euler=(-(d*1.0-r*.7+Vector((0,0,1.0)))).to_track_quat('-Z','Y').to_euler(); B_.rotation_euler=(-(d*.6+r+Vector((0,0,.2)))).to_track_quat('-Z','Y').to_euler()
    c.data.ortho_scale=2*h; sc.render.resolution_x=sc.render.resolution_y=int(os.environ.get('PX',760)); sc.view_settings.view_transform='Standard'; sc.render.filepath=f'{S}/rv{os.getpid()}_{i}.png'; bpy.ops.render.render(write_still=True); o.append(cv2.imread(sc.render.filepath)); os.remove(sc.render.filepath)
cv2.imwrite(sys.argv[1],np.hstack(o))
