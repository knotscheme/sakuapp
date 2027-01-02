"""WORK の blend を art/mesh の glb に書き出す"""
import sys, os
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from kit import *
w = sys.argv[1]; bpy.ops.wm.open_mainfile(filepath=f'{os.environ["WORK"]}/{w}.blend')
o = [o for o in bpy.data.objects if o.type == 'MESH']; print([(q.name, len(q.data.polygons), [round(d, 2) for d in q.dimensions]) for q in o]); export(o, f'{ROOT}/art/mesh/{w}.glb')
