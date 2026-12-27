import bpy,sys,os,math
from mathutils import Vector
S=os.environ['S'];bpy.ops.wm.read_factory_settings(use_empty=True);bpy.ops.import_scene.gltf(filepath='art/rbx/abara.glb');o=[x for x in bpy.data.objects if x.type=='MESH'][0]
m=bpy.data.materials.new('m');m.use_nodes=True;m.use_backface_culling=True;i=m.node_tree.nodes.new('ShaderNodeTexImage');i.image=bpy.data.images.load(os.path.abspath('art/rbx/abara_color.jpg'));m.node_tree.links.new(i.outputs[0],m.node_tree.nodes['Principled BSDF'].inputs[0]);o.data.materials.clear();o.data.materials.append(m)
for k in range(8):
    a=k*math.pi/4;c=o.copy();bpy.context.collection.objects.link(c);c.parent=None;c.rotation_mode='XYZ';c.rotation_euler=(math.pi/2*0,0,a+math.pi);c.location=(math.sin(-a)*-.0+ -math.sin(a)*-.0,0,0);d=.62;c.location=(d*math.sin(a+math.pi),-d*math.cos(a+math.pi),0)
    c.rotation_euler=(0,0,a)
o.hide_render=True
w=bpy.data.worlds.new('w');bpy.context.scene.world=w;w.use_nodes=True;w.node_tree.nodes['Background'].inputs[0].default_value=(.3,.35,.4,1)
l=bpy.data.lights.new('l','SUN');l.energy=3;q=bpy.data.objects.new('l',l);q.rotation_euler=(.7,.3,.4);bpy.context.collection.objects.link(q)
c=bpy.data.cameras.new('c');q=bpy.data.objects.new('c',c);bpy.context.collection.objects.link(q);q.location=(0,-3.2,1.3);q.rotation_euler=(Vector((0,0,.45))-q.location).to_track_quat('-Z','Y').to_euler();sc=bpy.context.scene;sc.camera=q;sc.render.engine='CYCLES';sc.cycles.samples=12;sc.render.resolution_x=700;sc.render.resolution_y=560;sc.render.filepath=S+'/ab.png';bpy.ops.render.render(write_still=True)
