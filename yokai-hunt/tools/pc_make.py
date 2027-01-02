"""開発者のノートパソコン（art/raw/kaihatsu_pc.jpg）。刀と同じ仕組みで持つ：Blade=本体, Sheath=ふた。
原点はちょうつがいの真ん中、+z=横（ちょうつがいの線）, +x=手前の縁へ, +y=上。閉じた形で作り、ふたの骨を z まわりに回すと開く。
→ art/rbx/sw_pc.glb, sw_pc_{color,normal,rough,metal}.png"""
import os, sys, numpy as np, cv2
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from kit import *
A = np.array; OUT = f'{ROOT}/art/rbx'; T = 1024; W, D = .325, .222; HB, HL = .0125, .0058; rng = np.random.default_rng(4)
CELL = dict(deck=(0, 0, 1024, 700), screen=(0, 704, 460, 316), lid=(464, 704, 300, 206), side=(768, 704, 256, 40), port=(768, 748, 256, 40), under=(464, 914, 300, 106), black=(768, 792, 100, 100))
col = np.full((T, T, 3), 60., np.float32); hgt = np.zeros((T, T), np.float32); rgh = np.full((T, T), .5, np.float32); met = np.zeros((T, T), np.float32); NAVY = A([86, 70, 62.])      # B, G, R


def brushed(w, h, c=NAVY, along=True):
    n = cv2.GaussianBlur(rng.normal(0, 1, (h, w)).astype(np.float32), (0, 0), 14 if along else .6, sigmaY=.6 if along else 14); n /= n.std(); return c*(1+.016*n[..., None])


def paint():
    x, y, w, h = CELL['deck']; c = np.ascontiguousarray(np.clip(brushed(w, h), 0, 255).astype(np.uint8)); H = np.zeros((h, w), np.float32); s = w/W; px = lambda a: int(round(a*s))      # 左上がちょうつがい側の左
    x0, y0, x1, y1 = px(.028), px(.030), px(W-.028), px(.134); cv2.rectangle(c, (x0-6, y0-6), (x1+6, y1+6), (52, 42, 38), -1, cv2.LINE_AA); H[y0-6:y1+6, x0-6:x1+6] = -1.2
    rows = [([1]*14, .62), ([1]*13+[1.7], 1), ([1.5]+[1]*12+[1.3], 1), ([1.8]+[1]*11+[2.], 1), ([2.3]+[1]*10+[2.6], 1), ([1.2, 1, 1, 1.2, 5.6, 1.2, 1, 1, 1, 1], 1)]; tot = sum(r[1] for r in rows); yy = y0; lab = ['', '1234567890-^\\', '\tQWERTYUIOP@[', '\tASDFGHJKL;:', '\tZXCVBNM,./', '']
    for r, (ks, kh) in enumerate(rows):
        hh = (y1-y0)*kh/tot; xx = x0; u = (x1-x0)/sum(ks)
        for i, k in enumerate(ks):
            a, b = (int(xx+2.5), int(yy+2.5)), (int(xx+u*k-2.5), int(yy+hh-2.5)); cv2.rectangle(c, a, b, (44, 38, 36), -1, cv2.LINE_AA); cv2.line(c, (a[0]+1, a[1]), (b[0]-1, a[1]), (78, 68, 63), 1); H[a[1]:b[1], a[0]:b[0]] = 1.; g = lab[r][i] if i < len(lab[r]) else ''
            if g.strip(): cv2.putText(c, g, (a[0]+8, a[1]+22), cv2.FONT_HERSHEY_SIMPLEX, .5, (188, 184, 182), 1, cv2.LINE_AA)
            elif not g.strip() and kh == 1 and k != 5.6: cv2.line(c, (a[0]+8, a[1]+16), (a[0]+8+int(8*k), a[1]+16), (150, 146, 144), 1, cv2.LINE_AA)
            xx += u*k
        yy += hh
    a, b = (px(W/2-.052), px(.148)), (px(W/2+.052), px(.208)); cv2.rectangle(c, a, b, tuple(NAVY*1.06), -1); cv2.rectangle(c, a, b, (52, 42, 38), 2, cv2.LINE_AA); H[a[1]:b[1], a[0]:b[0]] = -.5
    cv2.rectangle(c, (px(W/2-.03), h-9), (px(W/2+.03), h-1), (58, 46, 41), -1); H[h-9:, px(W/2-.03):px(W/2+.03)] = -1
    col[y:y+h, x:x+w], hgt[y:y+h, x:x+w] = c, H; rgh[y:y+h, x:x+w] = np.where(H > .5, .62, .42); met[y:y+h, x:x+w] = np.where(np.abs(H) < .1, .55, 0)
    # 画面：設定画の画面を正面へ起こす。まわりは黒い縁とカメラ
    x, y, w, h = CELL['screen']; im = cv2.imread(f'{ROOT}/art/raw/kaihatsu_pc.jpg'); k = im.shape[1]/1344; b = 16; bt, bb = 20, 34; q = np.float32([(153, 409), (411, 387), (461, 546), (198, 600)])*k; m = cv2.getPerspectiveTransform(q, np.float32([(0, 0), (w-2*b, 0), (w-2*b, h-bt-bb), (0, h-bt-bb)])); p = cv2.GaussianBlur(cv2.warpPerspective(im, m, (w-2*b, h-bt-bb), flags=cv2.INTER_CUBIC), (0, 0), 1.)
    c = np.full((h, w, 3), (38, 32, 30), np.float32); c[bt:h-bb, b:w-b] = p; cv2.circle(c, (w//2, 10), 3, (70, 58, 52), -1, cv2.LINE_AA); cv2.circle(c, (w//2, 10), 1, (20, 16, 14), -1); col[y:y+h, x:x+w] = c; rgh[y:y+h, x:x+w] = .3; rgh[y+bt:y+h-bb, x+b:x+w-b] = .14
    x, y, w, h = CELL['lid']; col[y:y+h, x:x+w] = brushed(w, h, NAVY*1.06); met[y:y+h, x:x+w] = .6; rgh[y:y+h, x:x+w] = .38
    x, y, w, h = CELL['under']; col[y:y+h, x:x+w] = brushed(w, h, NAVY*.72); rgh[y:y+h, x:x+w] = .6
    for n in ('side', 'port'): x, y, w, h = CELL[n]; col[y:y+h, x:x+w] = brushed(w, h, NAVY*.92); met[y:y+h, x:x+w] = .5; rgh[y:y+h, x:x+w] = .4
    x, y, w, h = CELL['port']      # 差し込み口（奥から手前へ）
    for a, l, t in ((22, 10, 10), (56, 30, 14), (104, 34, 13), (150, 8, 8)): cv2.rectangle(col, (x+a, y+20-t//2), (x+a+l, y+20+t//2), (22, 18, 16), -1); cv2.rectangle(col, (x+a, y+20-t//2), (x+a+l, y+20+t//2), (120, 104, 96), 1)
    x, y, w, h = CELL['black']; col[y:y+h, x:x+w] = (34, 29, 27)
    gy, gx = np.gradient(cv2.GaussianBlur(hgt, (0, 0), 1.)); n = np.dstack([-gx*1.6, gy*1.6, np.ones_like(gx)]); n /= np.linalg.norm(n, axis=2, keepdims=True)
    for k, a in (('color', col), ('normal', (n*.5+.5)[..., ::-1]*255), ('rough', rgh*255), ('metal', met*255)): cv2.imwrite(f'{OUT}/sw_pc_{k}.png', np.clip(a, 0, 255).astype(np.uint8))


def rr(inset, r, n=6):
    """角の丸い四角（z=横, x=手前）。ちょうつがいの角は小さく丸める"""
    P = []; z0, z1, x0, x1 = -W/2+inset, W/2-inset, inset, D-inset
    for cz, cx, a0, q in ((z1, x1, 0, r), (z0, x1, 90, r), (z0, x0, 180, r*.45), (z1, x0, 270, r*.45)):
        q = max(q-inset, .0008); cz_, cx_ = cz-np.sign(cz)*q, cx+(q if cx == x0 else -q)
        for t in np.radians(a0+np.linspace(0, 90, n)): P.append((cz_+q*np.cos(t), cx_+q*np.sin(t)))
    return A(P)


def slab(name, prof, top, bottom):
    """prof: (高さ, 縁からの引っ込み)。横は side、左右の縁には差し込み口"""
    V, F, UV = [], [], []; R = [rr(i, .011) for _, i in prof]; n = len(R[0]); uv = lambda c, u, v: ((CELL[c][0]+2+(CELL[c][2]-4)*u)/T, 1-(CELL[c][1]+2+(CELL[c][3]-4)*v)/T); y0, y1 = prof[0][0], prof[-1][0]
    for j in range(len(prof)-1):
        for i in range(n):
            k = (i+1) % n; b = len(V); q = [(R[j][i], prof[j][0]), (R[j][k], prof[j][0]), (R[j+1][k], prof[j+1][0]), (R[j+1][i], prof[j+1][0])]; V += [(p[1], y, p[0]) for p, y in q]; F.append((b, b+1, b+2, b+3)); e = abs(q[0][0][0]) > W/2-.004 and abs(q[1][0][0]) > W/2-.004; UV.append([uv('port' if e and name == 'Blade' else 'side', np.clip(p[1]/D if e else p[0]/W+.5, 0, 1), np.clip((y1-y)/(y1-y0), 0, 1)) for p, y in q])
    for (y, _), Q, c in ((prof[-1], R[-1], top), (prof[0], R[0], bottom)):
        b = len(V); V += [(p[1], y, p[0]) for p in Q]; f = list(range(b, b+n)); F.append(tuple(f)); UV.append([uv(c, np.clip((p[0]/W+.5) if c == 'under' else .5-p[0]/W, 0, 1), np.clip(p[1]/D if c in ('deck', 'under') else 1-p[1]/D, 0, 1)) for p in Q])
    return V, F, UV


def feet():
    V, F, UV = [], [], []
    for x in (.03, D-.03):
        for z in (-W/2+.045, W/2-.045):
            b = len(V); V += [(x+a*.007*k, y, z+c*.018*k) for y, k in ((-HB, 1), (-HB-.0022, .8)) for a, c in ((-1, -1), (1, -1), (1, 1), (-1, 1))]; F += [(b+4, b+5, b+6, b+7)]+[(b+i, b+(i+1) % 4, b+4+(i+1) % 4, b+4+i) for i in range(4)]; u = ((CELL['black'][0]+50)/T, 1-(CELL['black'][1]+50)/T); UV += [[u]*4]*5
    return V, F, UV


def barrel():
    a = np.linspace(0, 2*np.pi, 13)[:-1]; V, F, UV = [], [], []; u = ((CELL['black'][0]+50)/T, 1-(CELL['black'][1]+50)/T)
    for z0, z1 in ((-W/2+.03, -W/2+.075), (W/2-.075, W/2-.03)):
        b = len(V); V += [(.0045+.0034*np.cos(t), .0002+.0034*np.sin(t), z) for z in (z0, z1) for t in a]; F += [(b+i, b+(i+1) % 12, b+12+(i+1) % 12, b+12+i) for i in range(12)]+[tuple(b+i for i in range(12)), tuple(b+12+i for i in range(12))]; UV += [[u]*4]*12+[[u]*12]*2
    return V, F, UV


if __name__ == '__main__':
    paint(); reset(); O = {}
    for name, ps in (('Blade', [slab('Blade', [(-HB, .010), (-HB+.0028, .0036), (-.0052, .0004), (-.0014, 0), (-.0002, .0010)], 'deck', 'under'), feet(), barrel()]), ('Sheath', [slab('Sheath', [(.0002, .0010), (.0012, 0), (HL-.0016, 0), (HL-.0003, .0012), (HL, .0030)], 'lid', 'screen')])):
        o = [mesh('p', *p, None, False) for p in ps]; bpy.ops.object.select_all(action='DESELECT'); [q.select_set(True) for q in o]; bpy.context.view_layer.objects.active = o[0]
        if len(o) > 1: bpy.ops.object.join()
        o = o[0]; o.name = o.data.name = name; bpy.ops.object.mode_set(mode='EDIT'); bpy.ops.mesh.select_all(action='SELECT'); bpy.ops.mesh.remove_doubles(threshold=1e-6); bpy.ops.mesh.normals_make_consistent(inside=False); bpy.ops.object.mode_set(mode='OBJECT'); o.data.calc_loop_triangles(); print(name, len(o.data.loop_triangles), A([v.co for v in o.data.vertices]).min(0).round(4), A([v.co for v in o.data.vertices]).max(0).round(4)); O[name] = o
    bpy.ops.object.select_all(action='SELECT'); bpy.ops.export_scene.gltf(filepath=f'{OUT}/sw_pc.glb', use_selection=True, export_materials='NONE', export_tangents=False)
