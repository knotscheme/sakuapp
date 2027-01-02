"""モデルの確認用レンダリング。python tools/shot.py oni|hero"""
import sys, os
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from kit import *
w = sys.argv[1]; bpy.ops.wm.open_mainfile(filepath=f'{os.environ["WORK"]}/{w}.blend')
h = {'oni': 3.7, 'hero': 1.75}[w]; src = [o for o in bpy.data.objects if o.type == 'MESH']
for i, a in enumerate((25, -65, 180)):
    e = bpy.data.objects.new('e', None); bpy.context.collection.objects.link(e); e.location = ((i-1)*h*.62, 0, 0); e.rotation_euler = (0, 0, math.radians(a))
    for o in src:
        c = o.copy(); bpy.context.collection.objects.link(c); c.parent = e
for o in src: o.hide_render = True
mesh('fl', [(-30, -30, 0), (30, -30, 0), (30, 30, 0), (-30, 30, 0)], [(0, 1, 2, 3)], mat=pbr('g', (.05, .055, .055), 0, .8))
light('AREA', (-h, -h*1.6, h*1.7), (0, 0, h*.5), 60*h*h, (.86, .94, 1), h*.8); light('AREA', (h*1.6, h*1.3, h*1.3), (0, 0, h*.6), 70*h*h, (.75, .88, 1), h*.6); light('AREA', (h*1.2, -h*1.5, h*.5), (0, 0, h*.5), 10*h*h, (1, .75, .55), h)
render(f'{ROOT}/art/preview/{w}_turn.jpg', (0, -h*3.1, h*.62), (0, 0, h*.5), 50, (1500, 860), 20, (.03, .036, .038))
