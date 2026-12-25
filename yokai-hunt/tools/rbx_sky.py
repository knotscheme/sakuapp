"""霧の空（6面）を作る。art/rbx/sky_{Ft,Bk,Lf,Rt,Up,Dn}.png"""
import os, numpy as np, cv2
O = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))+'/art/rbx/'; N = 512; g = (np.arange(N)+.5)/N*2-1; X, Y = np.meshgrid(g, -g); L = np.sqrt(X**2+Y**2+1); rng = np.random.default_rng(4)
low, top = np.array([133, 147, 145.]), np.array([84, 95, 97.])
for f in ('Ft', 'Bk', 'Lf', 'Rt', 'Up', 'Dn'):
    el = 1/L if f == 'Up' else np.zeros_like(L) if f == 'Dn' else np.clip(Y/L, 0, 1); k = (np.clip(el, 0, 1)**.8)[..., None]; c = low*(1-k)+top*k
    n = sum(cv2.resize(rng.normal(size=(s, s)), (N, N), interpolation=cv2.INTER_CUBIC)*a for s, a in ((5, 5.), (11, 3.), (23, 1.5)))
    e = np.clip((1-np.maximum(abs(X), abs(Y)))*3, 0, 1)*np.clip(el*3, 0, 1); c = c+(n*e)[..., None]+rng.uniform(-.7, .7, (N, N, 1))  # 面の継ぎ目では雲を消す
    cv2.imwrite(f'{O}sky_{f}.png', np.clip(c[..., ::-1], 0, 255).astype(np.uint8))
