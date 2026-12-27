import json,struct,sys
import numpy as np
d=open(sys.argv[1],'rb').read(); n=struct.unpack('<I',d[12:16])[0]; g=json.loads(d[20:20+n])
for q in g['nodes']:
    if 'mesh' in q and q['name'].startswith(sys.argv[2]):
        for p in g['meshes'][q['mesh']]['primitives']:
            a=g['accessors'][p['attributes']['POSITION']]; print(q['name'],q.get('translation'),np.round(a['min'],3),np.round(a['max'],3),a['count'])
