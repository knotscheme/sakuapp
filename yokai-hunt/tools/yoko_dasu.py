"""陽子の動きをゲームへ書き出す。使い方 WORK=… python tools/yoko_dasu.py [0-3]（数字なし＝四つに分けて同時に）→ rbx/src/shared/Motion/yoko/*.luau と rbx/tests/yoko_motion_ref.json
関節の位置は、骨の長さと親の回りから計算できるので持たない。骨ごとの回り（一つ6バイト）と、腰・刀・鞘の位置だけ。読む側（shared/MotionLib の Lib.open）が、ほかの人物と同じ形に戻す
一コマ：回り 31本×6、位置 腰・刀・鞘×6、ひじの出 左右×3、指の度合い 3"""
import base64, glob, json, os, re, subprocess, sys, tempfile
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__))); os.environ.setdefault('OMP_NUM_THREADS', '1')
import numpy as np
A = np.array; ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__))); OUT = ROOT+'/rbx/src/shared/Motion/yoko'; PK = os.environ.get('MOTION') or os.environ['WORK']+'/yoko_ugoki.pkl'
SIDE = ('UpperArm', 'UTwA', 'UTwB', 'Forearm', 'Elbow', 'FTwist', 'FTwA', 'FTwB', 'Hand', 'Thigh', 'Shin', 'Foot'); MID = ('Hips', 'Spine', 'Chest', 'Neck', 'Head')
Q = [*MID, *(b+k for b in SIDE for k in 'LR'), 'Weapon', 'Saya']; NAMES = Q+['FingersL', 'Fingers2L']; HIJI = 5000.
PAR = dict(Spine='Hips', Chest='Spine', Neck='Chest', Head='Neck', UpperArm='Chest', UTwA='Chest', UTwB='Chest', Forearm='UpperArm', Elbow='Forearm', FTwist='Forearm', FTwA='Forearm', FTwB='Forearm', Hand='Forearm', Fingers='Hand', Thigh='Hips', Shin='Thigh', Foot='Shin')
def oya(n): p = PAR.get(n) or PAR.get(n[:-1]); return None if p is None else p if p in MID else p+n[-1]


def tsume(q):
    """四元数 → 一番大きい成分を捨てた三つ（15ビットずつ）と、捨てた番号"""
    q = q/np.linalg.norm(q, axis=-1, keepdims=True); i = np.abs(q).argmax(-1); q = q*np.sign(np.take_along_axis(q, i[..., None], -1)); o = np.zeros(q.shape[:-1]+(3,), np.uint16)
    for k in range(4): m = i == k; o[m] = np.round((q[m][:, [j for j in range(4) if j != k]]*np.sqrt(2)+1)*16383).astype(np.uint16)
    o[..., 0] |= ((i & 1) << 15).astype(np.uint16); o[..., 1] |= ((i >> 1) << 15).astype(np.uint16); return o


def kaku(tmp):
    t = open(tmp+'/init.luau').read(); nm = re.findall(r'"(\w+)"', t.split('names')[1].split('}')[0]); rest = dict(zip(nm, eval('['+re.search(r'rest = \{(.*?)\}\}', t)[1].replace('{', '[').replace('}', ']')+']]'))); ix = {n: i for i, n in enumerate(nm)}; os.makedirs(OUT, exist_ok=True); [os.remove(f) for f in glob.glob(OUT+'/*.luau')]; size = 0; ref = {}
    for f in sorted(glob.glob(tmp+'/*.luau')):
        n = os.path.basename(f)[:-5]; n = n.rstrip('.')
        if n == 'init' or n.endswith('_blade'): continue
        s = open(f).read(); c = int(re.search(r'n = (\d+)', s)[1]); X = np.frombuffer(base64.b64decode(re.search(r'data = "(.*?)"', s)[1]), '<i2').reshape(c, len(nm), 7).astype(float); P, R = X[..., :3], X[..., 3:]/32767
        rows = tsume(R[:, [ix[b] for b in Q]]).reshape(c, -1).astype('<u2').tobytes(); rows = np.frombuffer(rows, np.uint8).reshape(c, -1); po = np.frombuffer(P[:, [ix[b] for b in ('Hips', 'Weapon', 'Saya')]].astype('<i2').reshape(c, -1).tobytes(), np.uint8).reshape(c, -1)
        el = np.concatenate([(P[:, ix['Elbow'+k]]-P[:, ix['Forearm'+k]])/4000*HIJI for k in 'LR'], 1); assert np.abs(el).max() < 127, (n, np.abs(el).max()); el = np.round(el).astype(np.int8).view(np.uint8)
        from scipy.spatial.transform import Rotation as Ro
        g = Ro.from_quat(R[:, ix['FingersL']]).inv().apply((P[:, ix['Fingers2L']]-P[:, ix['FingersL']])/4000)/.1; g = np.round(np.clip(g*[-1, 1, 1], 0, 1)*255).astype(np.uint8)      # 右を正とする座標なので、x は裏返っている
        b = base64.b64encode(np.concatenate([rows, po, el, g], 1).tobytes()).decode(); assert len(b) < 195000, n; h = s.split('data =')[0].rstrip().rstrip(','); open(f'{OUT}/{n}.luau', 'w').write(f'{h}, fk = "{b}" }}\n'); size += len(b)
        if n in ('run', 'slash1', 'guren_4', 'climb', 'sheathe', 'kyubi_4'): ref[n] = {i: X[i, [ix[b] for b in NAMES]].astype(int).tolist() for i in (0, c//3, c-1)}
    off = lambda n: '{ 0, 0, 0 }' if oya(n) is None else '{ '+', '.join(f'{a-b:.4f}' for a, b in zip(rest[n], rest[oya(n)]))+' }'
    open(OUT+'/init.luau', 'w').write('-- tools/yoko_dasu.py が書く。骨の並びと、休みの姿勢での位置（m）。up: 親（回りだけを持ち、位置は親から計算する）, off: 親から見た位置\nreturn { names = {'+','.join(f'"{x}"' for x in NAMES)+'}, rest = {'+','.join('{'+','.join(map(str, rest[x]))+'}' for x in NAMES)+'}, wrist = "HandR",\n\tup = {'+','.join(str(NAMES.index(oya(x))+1 if oya(x) else 0) for x in NAMES)+'}, off = {'+','.join(off(x) for x in NAMES)+f'}}, elbow = {HIJI:.0f} }}\n')
    json.dump(dict(names=NAMES, clip=ref), open(ROOT+'/rbx/tests/yoko_motion_ref.json', 'w'), separators=(',', ':')); print('動き', len(glob.glob(OUT+'/*.luau'))-1, f'{size/1e6:.2f}MB')


if __name__ == '__main__':
    if len(sys.argv) > 1:
        import pickle, yoko_sk; yoko_sk.shiage(); os.environ['MOTION'] = PK; import export_motion as E; n = sorted(pickle.load(open(PK, 'rb'))); i = int(sys.argv[1]); sys.argv = ['x', 'hero']+n[i::4]; E.run('hero')
    else:
        with tempfile.TemporaryDirectory() as t:
            ps = [subprocess.Popen([sys.executable, __file__, str(i)], env={**os.environ, 'DASU': t}) for i in range(4)]; assert not any([p.wait() for p in ps]); kaku(t)
