import bpy,sys,math
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath='art/rbx/path.glb')
for o in list(bpy.data.objects):
    if o.type=='MESH' and not o.name.startswith('Jizo'): bpy.data.objects.remove(o)
for o in bpy.data.objects:
    if o.type=='MESH':
        m=bpy.data.materials.new('x'); m.diffuse_color=(.8,.15,.1,1) if 'Bib' in o.name else (.5,.5,.5,1); o.data.materials.clear(); o.data.materials.append(m)
        import mathutils; bb=[o.matrix_world@mathutils.Vector(c) for c in o.bound_box]; print(o.name,o.location[:],[min(b[i] for b in bb) for i in range(3)],[max(b[i] for b in bb) for i in range(3)])
s=bpy.context.scene; s.render.engine='BLENDER_WORKBENCH'; s.display.shading.color_type='MATERIAL'; s.render.resolution_x=s.render.resolution_y=420
c=bpy.data.objects.new('c',bpy.data.cameras.new('c')); s.collection.objects.link(c); s.camera=c; c.data.type='ORTHO'; c.data.ortho_scale=1.5
for i,(p,r) in enumerate([((4,0,.6),(90,0,90)),((0,4,.6),(90,0,180)),((0,-4,.6),(90,0,0))]):
    c.location=p; c.rotation_euler=[math.radians(a) for a in r]; s.render.filepath=f'{sys.argv[1]}/jz{i}.png'; bpy.ops.render.render(write_still=True)
