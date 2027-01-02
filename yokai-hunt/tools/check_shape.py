"""形の確認：陰影と、三面図の輪郭とのずれ。python tools/check_shape.py oni|hero"""
import sys, time, importlib
from sculpt import *
w = sys.argv[1]; t = time.time(); M = importlib.import_module(w+'_shape'); s = M.carved(2.); v, f = clean(*s.mesh()); print(len(f), 'tris', round(time.time()-t, 1), 's')
np.savez(f'{os.environ["WORK"]}/{w}_hi.npz', v=v, f=f)
p = {'oni': 'm_', 'hero': 'h_'}[w]; out = []
for view, nm in (('front', 'front'), ('left', 'side'), ('back', 'back')):
    im, m = clay(v, f, view); H, W = m.shape
    r = cv2.imread(f'{os.environ["WORK"]}/{p}{nm}.png', 0)
    k, cx, z0 = (1, M.CX, M.FZ) if nm == 'front' else (M.SS, M.SX, M.SZ) if nm == 'side' else (M.BS, M.BX, M.BZ) if hasattr(M, 'BS') else (1.343, 224, 728)
    r = cv2.warpAffine(r, np.float32([[k, 0, W/2-cx*k], [0, k, H-20-z0*k]]), (W, H)) > 128
    print(view, 'IoU %.3f' % ((r & m).sum()/(r | m).sum()))
    im[r & ~m] = (60, 60, 230); im[m & ~r] = (230, 140, 40); out.append(im)
cv2.imwrite(f'{os.environ["WORK"]}/{w}_clay.jpg', np.hstack(out))
