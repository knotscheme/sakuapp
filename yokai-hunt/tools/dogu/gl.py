import sys,json,struct,numpy as np
for f in sys.argv[1:]:
    b=open(f,'rb').read(); L=struct.unpack('<I',b[12:16])[0]; g=json.loads(b[20:20+L]); print(f,[(m['name'],[(round(x,3)) for x in g['accessors'][m['primitives'][0]['attributes']['POSITION']]['min']],[round(x,3) for x in g['accessors'][m['primitives'][0]['attributes']['POSITION']]['max']]) for m in g['meshes']][:3],g['nodes'][:2])
