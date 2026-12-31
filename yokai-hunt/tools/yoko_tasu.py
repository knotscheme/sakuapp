"""陽子の動きへ、新しい型だけを足す（ほかの動きは触らない）。WORK=…/yoko/w python tools/yoko_tasu.py 刀…（刀でない一つの動きは =名）   （先に yoko_ugoki.py 刀 で組んでおく）"""
import sys, os, glob, shutil, tempfile
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import yoko_sk; yoko_sk.shiage(); import yoko_dasu as D
os.environ['MOTION'] = D.PK; ref = D.ROOT+'/rbx/tests/yoko_motion_ref.json'; keep = open(ref).read(); want = open(D.OUT+'/init.luau').read(); to = D.OUT
import export_motion as E
with tempfile.TemporaryDirectory() as t, tempfile.TemporaryDirectory() as o:
    sys.argv = ['x', 'hero']+[n for b in sys.argv[1:] for n in ([b[1:]] if b[0] == '=' else [f'{b}_{k}' for k in ('guard', 1, 2, 3, 4)])]; os.environ['DASU'] = t; print('\n'.join(E.run('hero')))
    D.OUT = o; D.kaku(t); open(ref, 'w').write(keep); assert open(o+'/init.luau').read() == want, '骨の並びが、いまの物と違う'
    for f in glob.glob(o+'/*.luau'):
        if not f.endswith('/init.luau'): shutil.copy(f, to)
