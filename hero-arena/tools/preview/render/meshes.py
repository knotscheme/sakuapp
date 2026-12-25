"""確認用：コスチュームと 花の 形を 書き出す。python3 meshes.py 出力.js フォルダ…（各フォルダの *.blend / *.json / *.png）"""
import sys, json, base64, glob, os, bpy
from mathutils import Matrix, Vector as V
ids = {}
for f in ('Costumes', 'FxMeshes', 'GearSets', 'GooFx', 'BossSets', 'StoryBossSets', 'EvoSets', 'PassSets', 'DropMeshes', 'KoMeshes', 'ItemMeshes', 'ItemFxMeshes', 'HazardMeshes', 'PetMeshes'):
    p = os.path.join(os.path.dirname(os.path.abspath(__file__)), f'../../../src/shared/{f}.model.json')
    if os.path.exists(p):
        for s in json.load(open(p))['Children']:
            for m in s['Children']: ids[(s['Name'], m['Name'])] = m['Properties']['MeshId'].split('/')[-1]
Qi = Matrix(((1, 0, 0, 0), (0, 0, -1, 0), (0, 1, 0, 0), (0, 0, 0, 1))).inverted(); out, tex = {}, {}
for d in sys.argv[2:]:
    for jf in glob.glob(d + '/*.json'):
        n = os.path.basename(jf)[:-5]; bpy.ops.wm.open_mainfile(filepath=f'{d}/{n}.blend'); im = bpy.data.images.load(f'{d}/{n}.png'); im.scale(*[int(os.environ.get('TEXS', 512))] * 2); im.file_format = 'JPEG'; im.filepath_raw = '/tmp/_t.jpg'; im.save(); tex[n] = 'data:image/jpeg;base64,' + base64.b64encode(open('/tmp/_t.jpg', 'rb').read()).decode()
        for q in json.load(open(jf))['pieces']:
            if (n, q['name']) not in ids: continue
            me = bpy.data.objects[q['name']].data; me.calc_loop_triangles(); vs = [Qi @ v.co for v in me.vertices]; lo = V([min(v[i] for v in vs) for i in range(3)]); hi = V([max(v[i] for v in vs) for i in range(3)]); c, z = (lo + hi) / 2, hi - lo; uv = me.uv_layers.active; P, N, T = [], [], []; cn = me.corner_normals
            for t in me.loop_triangles:
                for li, vi in zip(t.loops, t.vertices):
                    P += [round((vs[vi][i] - c[i]) / z[i], 4) for i in range(3)]; N += [round(x, 2) for x in Qi.to_3x3() @ (cn[li].vector if cn[li].vector.length > .5 else V((0, 0, 1)))]; T += [round(x, 4) for x in uv.data[li].uv] if uv else [0, 0]
            out[ids[(n, q['name'])]] = dict(p=P, n=N, t=T, s=n)
open(sys.argv[1], 'w').write('window.MESH=' + json.dumps(out, separators=(',', ':')) + ';window.TEX=' + json.dumps(tex) + ';'); print(len(out), 'meshes')
