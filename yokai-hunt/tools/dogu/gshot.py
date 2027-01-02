import bpy,math,os,sys
S=os.environ['S']; bpy.ops.wm.read_factory_settings(use_empty=True); bpy.ops.import_scene.gltf(filepath='art/rbx/musume.glb'); D=bpy.data
T={'M_Body':'musume_color.jpg','M_Body2':'musume_suso_color.jpg','M_Extra':'musume_extra_color.jpg','M_Hair':'musume_hair_color.png'}
for o in D.objects:
    if o.type!='MESH' or o.name not in T:
        if o.type=='MESH': o.hide_render=True
        continue
    print(o.name,len(o.data.polygons),[round(x,2) for x in o.dimensions]); m=D.materials.new(o.name); m.use_nodes=True; n=m.node_tree; b=n.nodes['Principled BSDF']; b.inputs['Roughness'].default_value=.65; t=n.nodes.new('ShaderNodeTexImage'); t.image=D.images.load(os.path.abspath('art/rbx/'+T[o.name])); n.links.new(t.outputs[0],b.inputs['Base Color'])
    if o.name=='M_Hair': c=n.nodes.new('ShaderNodeMath'); c.operation='GREATER_THAN'; c.inputs[1].default_value=.5; n.links.new(t.outputs[1],c.inputs[0]); n.links.new(c.outputs[0],b.inputs['Alpha'])
    m.use_backface_culling=True; o.data.materials.clear(); o.data.materials.append(m)
sc=bpy.context.scene; w=D.worlds.new('w'); sc.world=w; w.use_nodes=True; w.node_tree.nodes['Background'].inputs[0].default_value=(.30,.31,.33,1); w.node_tree.nodes['Background'].inputs[1].default_value=.9
from mathutils import Vector as V
def look(o,a,b): o.location=a; o.rotation_euler=(V(b)-V(a)).to_track_quat('-Z','Y').to_euler()
for e,p,c in ((90,(-1.8,-2.5,2.4),(1,.93,.82)),(40,(2.2,1.6,1.8),(.8,.85,1))): l=D.lights.new('l','AREA'); l.energy=e; l.color=c; l.size=1.5; o=D.objects.new('l',l); sc.collection.objects.link(o); look(o,p,(0,0,.8))
c=D.objects.new('c',D.cameras.new('c')); sc.collection.objects.link(c); sc.camera=c; sc.render.engine='CYCLES'; sc.cycles.samples=24; sc.cycles.use_denoising=False; sc.view_settings.view_transform='Standard'
for i,(a,z,d,L,x,y) in enumerate(((20,.60,3.2,75,560,900),(-35,.62,3.2,75,560,900),(200,.60,3.2,75,560,900),(28,1.02,1.5,85,700,700))):
    a=math.radians(a); look(c,(math.sin(a)*d,-math.cos(a)*d,z+.12),(0,0,z)); c.data.lens=L; sc.render.resolution_x,sc.render.resolution_y=x,y; sc.render.filepath=f'{S}/gs{i}.png'; bpy.ops.render.render(write_still=True)
import cv2,numpy as np
r=[cv2.imread(f'{S}/gs{i}.png') for i in range(4)]; r[3]=cv2.resize(r[3],(900,900)); cv2.imwrite(S+'/girl.jpg',np.hstack(r),[1,92])
