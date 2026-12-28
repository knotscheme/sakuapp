"""送る前の色直し。畳の茶色い点を灰色に（tata6_color.jpg）、図鑑の家主の肌色を灰色に（ui/book_yanushi.png）。書き出し直した後に一度だけ動かす"""
import os, cv2, numpy as np
A = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))+'/art/rbx'; f32 = np.float32; st = lambda a, b, v: (lambda t: t*t*(3-2*t))(np.clip((v-a)/(b-a), 0, 1))
def tata(p):      # 点は、まわりの畳の目で埋めて消す
    a = cv2.imread(p).astype(f32); g = lambda q, k: cv2.GaussianBlur(q, (0, 0), k); w = g(a[..., 2]-a[..., 0], 4)/(g(a.mean(2), 4)+4); d = w-g(w, 45); green = a[..., 1] > a[..., 2]+6; green = cv2.dilate(green.astype(np.uint8), np.ones((3, 3))) > 0; n = len(a); green[[*range(18), *range(n//2-18, n//2+18), *range(n-18, n)]] = True      # 縁の布は触らない
    m = (d > max(.035, 1.3*d[~green].std())) & ~(g(green.astype(f32), 6) > .25); m = cv2.dilate(cv2.morphologyEx(m.astype(np.uint8), cv2.MORPH_OPEN, np.ones((5, 5))), cv2.getStructuringElement(cv2.MORPH_ELLIPSE, (17, 17))); print('点の広さ', round(float(m.mean()), 3))
    k = (1-m).astype(f32)*(1-green); lo = g(a*k[..., None], 16)/np.maximum(g(k, 16), 1e-3)[..., None]; hi = a-g(a, 5); hi[:, :16] = hi[:, 16:32]; hi[:, -16:] = hi[:, -32:-16]; hi[green] = 0; hi = np.roll(hi, (0, 131), (0, 1))*.8; e = g(m.astype(f32), 3)[..., None]*(1-green[..., None]); cv2.imwrite(p, (a*(1-e)+(lo+hi)*e).clip(0, 255).astype(np.uint8), [1, 95])
def yanushi(p):
    a = cv2.imread(p, -1).astype(f32); b, g, r = [cv2.GaussianBlur(a[..., i], (0, 0), 1.2) for i in range(3)]; v = np.maximum(r, 30); m = st(.035, .085, (r-g)/v)*st(.20, .13, (g-b)/v); m = cv2.GaussianBlur(cv2.dilate(m.astype(f32), np.ones((3, 3))), (0, 0), 1.2)[..., None]
    y = a[..., :3] @ np.array((.114, .587, .299), f32); a[..., :3] = a[..., :3]*(1-m)+y[..., None]*np.array((.95, .98, 1.), f32)*m; cv2.imwrite(p, a.clip(0, 255).astype(np.uint8)); return m
if __name__ == '__main__': tata(f'{A}/tata6_color.jpg'); yanushi(f'{A}/ui/book_yanushi.png')
