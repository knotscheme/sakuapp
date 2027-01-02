import sys,os; sys.path.insert(0,'tools'); sys.argv=['x']
import swords as W, math
from kit import *
from mathutils import Vector
O=W.out('hataori'); W.draw('hataori',O)
s=bpy.context.scene; c=s.camera; b=O['Blade']; s.cycles.samples=24
b.rotation_euler=(math.pi,math.radians(-94),math.radians(-30)); O['Sheath'].hide_render=True
s.render.resolution_x=s.render.resolution_y=700; c.data.ortho_scale=.16
bpy.context.view_layer.update()
q=b.matrix_world@Vector((0,0,-.243)); c.location=(q.x,-2,q.z); s.render.filepath=os.environ['S']+'/pm1.png'; bpy.ops.render.render(write_still=True)
