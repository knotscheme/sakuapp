"""魔法アイテム（武器）8種の3Dモデルを、ぷっくりした形の組み合わせで生成して GLB に書き出す。
使い方: python3 -I tools/make_wands.py （pastel-pop フォルダで） → art/mesh/<weapon>.glb
各パーツはノード名＝色キー（pink, gold, white など）。Roblox 側で色を塗る。
座標: Y が上（持ち手の下端が y=0）、Z が手前、単位はスタッド。"""
import math, os
import numpy as np
import trimesh
from shapely.geometry import Polygon, Point
from shapely.ops import unary_union
from scipy.spatial import Delaunay

OUT = 'art/mesh'


# ---------------------------------------------------------------- 2D 形
def heart(s=1.0):
    t = np.linspace(0, 2 * math.pi, 120, endpoint=False)
    x = 16 * np.sin(t) ** 3
    y = 13 * np.cos(t) - 5 * np.cos(2 * t) - 2 * np.cos(3 * t) - np.cos(4 * t)
    p = Polygon(np.c_[x, y] / 17 * s)
    return p.buffer(0.04 * s).buffer(-0.04 * s)


def star(r=1.0, inner=0.48, n=5, round_=0.12):
    pts = []
    for i in range(n * 2):
        a = math.pi / 2 + i * math.pi / n
        rr = r if i % 2 == 0 else r * inner
        pts.append((rr * math.cos(a), rr * math.sin(a)))
    return Polygon(pts).buffer(-round_ * r).buffer(round_ * r)


def crescent(r=1.0, cut=0.78, off=0.42):
    return Point(0, 0).buffer(r, 64).difference(Point(off * r, 0.08 * r).buffer(cut * r, 64))


def wing(s=1.0):
    # 3つのふくらみがある 小さな羽（右向き）
    parts = [Point(0, 0).buffer(0.45 * s, 32)]
    for i, (x, y, r) in enumerate([(0.45, 0.25, 0.38), (0.8, 0.05, 0.3), (1.05, -0.12, 0.22)]):
        parts.append(Point(x * s, y * s).buffer(r * s, 32))
    return unary_union(parts).buffer(0.03 * s).buffer(-0.03 * s)


def bow_loops(s=1.0):
    # リボン：左右のループ（しずく形）＋垂れ
    l = Polygon([(0, 0), (-0.9, 0.55), (-1.05, 0.1), (-0.9, -0.4)]).buffer(0.18)
    r = Polygon([(0, 0), (0.9, 0.55), (1.05, 0.1), (0.9, -0.4)]).buffer(0.18)
    tl = Polygon([(-0.1, -0.1), (-0.55, -1.0), (-0.25, -0.95), (0.05, -0.2)]).buffer(0.06)
    tr = Polygon([(0.1, -0.1), (0.55, -1.0), (0.25, -0.95), (-0.05, -0.2)]).buffer(0.06)
    from shapely.affinity import scale
    return scale(unary_union([l, r, tl, tr]), s, s, origin=(0, 0))


# ---------------------------------------------------------------- 3D 化
def puffy(poly, thick=0.25, bulge=0.25, grid=0.06):
    """2D 形を ふっくら（まくら型）に 立体化。XY 平面、Z が 厚み。"""
    if poly.geom_type == 'MultiPolygon':
        return trimesh.util.concatenate([puffy(g, thick, bulge, grid) for g in poly.geoms])
    poly = poly.simplify(0.004)
    ring = np.array(poly.exterior.coords)[:-1]
    # 外周を 均等に
    L = poly.exterior.length
    n = max(24, int(L / (grid * 0.7)))
    ring = np.array([poly.exterior.interpolate(i / n, normalized=True).coords[0] for i in range(n)])
    minx, miny, maxx, maxy = poly.bounds
    gx, gy = np.meshgrid(np.arange(minx, maxx, grid), np.arange(miny, maxy, grid))
    inner = [(x, y) for x, y in zip(gx.ravel(), gy.ravel()) if poly.buffer(-grid * 0.45).contains(Point(x, y))]
    pts = np.vstack([ring, np.array(inner).reshape(-1, 2)])
    tri = Delaunay(pts)
    faces = [f for f in tri.simplices if poly.buffer(1e-4).contains(Point(pts[f].mean(0)))]
    faces = np.array(faces)
    # 輪郭からの 距離で 高さ
    dmax = max(poly.exterior.distance(Point(*p)) for p in pts) or 1
    d = np.array([0.0 if i < n else poly.exterior.distance(Point(*pts[i])) for i in range(len(pts))])
    k = np.clip(d / min(dmax, bulge * 2.2), 0, 1)
    h = thick / 2 + bulge * np.sqrt(1 - (1 - k) ** 2)
    N = len(pts)
    front = np.c_[pts, h]
    back = np.c_[pts, -h]
    V = np.vstack([front, back])
    F = []
    for a, b, c in faces:
        # 向きを そろえる
        u, w = pts[b] - pts[a], pts[c] - pts[a]
        if u[0] * w[1] - u[1] * w[0] < 0:
            b, c = c, b
        F.append((a, b, c))
        F.append((a + N, c + N, b + N))
    # 側面（外周の 点は 0..n-1、z=±thick/2）
    sign = 1 if Polygon(ring).exterior.is_ccw else -1
    for i in range(n):
        j = (i + 1) % n
        a, b, c, d2 = i, j, j + N, i + N
        if sign > 0:
            F += [(a, c, b), (a, d2, c)]
        else:
            F += [(a, b, c), (a, c, d2)]
    m = trimesh.Trimesh(V, np.array(F), process=True)
    m.fix_normals()
    return m


def lathe(profile, seg=40):
    """(r, y) の 折れ線を Y 軸まわりに 回す。"""
    profile = np.array(profile, float)
    V, F = [], []
    m = len(profile)
    for s in range(seg):
        a = 2 * math.pi * s / seg
        for r, y in profile:
            V.append((r * math.cos(a), y, r * math.sin(a)))
    for s in range(seg):
        s2 = (s + 1) % seg
        for i in range(m - 1):
            a, b = s * m + i, s * m + i + 1
            c, d = s2 * m + i + 1, s2 * m + i
            F += [(a, b, c), (a, c, d)]
    me = trimesh.Trimesh(np.array(V), np.array(F), process=True)
    me.merge_vertices()
    me.fix_normals()
    return me


def rounded_rod(r, y0, y1, cap=0.5):
    prof = [(0, y0)]
    for i in range(1, 7):
        a = math.pi / 2 * i / 6
        prof.append((r * math.sin(a), y0 + r * cap * (1 - math.cos(a))))
    for i in range(0, 7):
        a = math.pi / 2 * i / 6
        prof.append((r * math.cos(a), y1 - r * cap * math.sin(a)))
    prof.append((0, y1))
    return lathe(prof)


def ring(y, r, tube=0.06):
    m = trimesh.creation.torus(major_radius=r, minor_radius=tube, major_sections=40, minor_sections=14)
    m.apply_transform(trimesh.transformations.rotation_matrix(math.pi / 2, [1, 0, 0]))
    m.apply_translation([0, y, 0])
    return m


def ball(r, at):
    m = trimesh.creation.icosphere(subdivisions=3, radius=r)
    m.apply_translation(at)
    return m


def place(m, at=(0, 0, 0), rot=(0, 0, 0), scale=1.0):
    m = m.copy()
    if scale != 1.0:
        m.apply_scale(scale)
    for ax, ang in zip(([1, 0, 0], [0, 1, 0], [0, 0, 1]), rot):
        if ang:
            m.apply_transform(trimesh.transformations.rotation_matrix(math.radians(ang), ax))
    m.apply_translation(at)
    return m


def handle(color, top, r=0.13):
    """持ち手（下に 金の 玉・金の リング 2本）"""
    return {
        color: [rounded_rod(r, 0.12, top)],
        'gold': [ball(0.16, (0, 0.1, 0)), ring(0.32, r + 0.01, 0.055), ring(top - 0.06, r + 0.02, 0.06)],
    }


def merge(*dicts):
    out = {}
    for d in dicts:
        for k, v in d.items():
            out.setdefault(k, []).extend(v)
    return out


# ---------------------------------------------------------------- 8種
def heart_wand():
    H = 2.2
    return merge(handle('white', H), {
        'pink': [place(puffy(heart(0.85), 0.16, 0.18), (0, H + 0.68, 0))],
        'pinkbow': [place(puffy(bow_loops(0.42), 0.1, 0.07), (0, H + 0.05, 0.12))],
        'gold': [ball(0.09, (0, H + 0.08, 0.24))],
    })


def bubble_rod():
    H = 2.0
    return merge(handle('mint', H), {
        'aqua': [place(trimesh.creation.torus(0.62, 0.13, 48, 16), (0, H + 0.78, 0))],
        'yellow': [place(puffy(star(0.36), 0.1, 0.1), (0, H + 0.78, 0))],
        'bubble': [ball(0.22, (-0.8, H + 0.45, 0)), ball(0.22, (0.8, H + 0.45, 0))],
        'gold': [rounded_rod(0.19, H - 0.08, H + 0.18)],
    })


def candy_burst():
    H = 1.9
    disc = []
    cols = ['pink', 'white', 'pink', 'white', 'pink']
    rs = [0.85, 0.66, 0.48, 0.31, 0.15]
    out = {'pink': [], 'white': []}
    for i, (r, c) in enumerate(zip(rs, cols)):
        m = trimesh.creation.cylinder(radius=r, height=0.22 + i * 0.03, sections=48)
        m.apply_translation([0, H + 0.85, 0])
        out[c].append(m)
    stick = {'white': [rounded_rod(0.12, 0.08, H + 0.1)], 'pink': [], 'gold': [ring(0.3, 0.13, 0.05)]}
    # しましま（ピンクの らせんを 細い リングで 表現）
    for i in range(7):
        stick['pink'].append(ring(0.5 + i * 0.22, 0.125, 0.035))
    fins = {'pinkbow': [place(puffy(bow_loops(0.5), 0.08, 0.06), (0, H + 0.85, 0))]}
    return merge(out, stick, fins)


def star_rod():
    H = 2.4
    return merge(handle('lavender', H, 0.11), {
        'yellow': [place(puffy(star(0.7), 0.16, 0.16), (0, H + 0.62, 0)),
                   place(puffy(star(0.22), 0.08, 0.06), (-0.42, H - 0.05, 0.05)),
                   place(puffy(star(0.22), 0.08, 0.06), (0.42, H - 0.05, 0.05))],
    })


def moon_bow():
    H = 1.0
    moon = place(puffy(crescent(1.0), 0.14, 0.12), (0, H + 1.0, 0))
    return merge(handle('pink', H, 0.12), {
        'pink': [moon],
        'silver': [place(trimesh.creation.cylinder(radius=0.03, height=1.55, sections=8), (0.42, H + 1.0, 0), rot=(90, 0, 0))],
        'white': [place(trimesh.creation.cylinder(radius=0.04, height=2.0, sections=8), (0.0, H + 1.15, 0.05), rot=(90, 0, 0))],
        'pinkheart': [place(puffy(heart(0.3), 0.08, 0.06), (0.0, H + 2.25, 0.05))],
        'gold': [ring(H + 0.12, 0.15, 0.05)],
    })


def dream_bell():
    H = 1.8
    bell = lathe([(0, H + 1.3), (0.2, H + 1.28), (0.45, H + 1.15), (0.6, H + 0.9), (0.66, H + 0.6), (0.72, H + 0.38), (0.8, H + 0.3), (0.8, H + 0.22), (0.5, H + 0.2), (0, H + 0.2)])
    w = puffy(wing(0.5), 0.08, 0.07)
    from shapely.affinity import scale as sc
    wl = puffy(sc(wing(0.5), -1, 1, origin=(0, 0)), 0.08, 0.07)
    return merge(handle('lavender', H, 0.14), {
        'lavender': [bell, ring(H + 0.27, 0.78, 0.07)],
        'gold': [place(trimesh.creation.torus(0.12, 0.04, 24, 10), (0, H + 1.38, 0)), ball(0.07, (0, H + 0.42, 0.66))],
        'white': [place(w, (0.62, H + 0.75, -0.1)), place(wl, (-0.62, H + 0.75, -0.1))],
        'yellow': [place(puffy(bow_loops(0.38), 0.08, 0.06), (0, H + 0.12, 0.3))],
    })


def rainbow_prism():
    H = 1.9
    bands = ['rb_red', 'rb_orange', 'rb_yellow', 'rb_green', 'rb_blue', 'rb_purple']
    out = {}
    for i, c in enumerate(bands):
        r = 1.05 - i * 0.1
        t = trimesh.creation.torus(r, 0.07, 48, 10)
        # 上半分だけ
        keep = t.vertices[:, 1] >= -0.02
        t.update_faces(keep[t.faces].all(1))
        t.remove_unreferenced_vertices()
        t.apply_translation([0, H + 0.55, -0.12])
        out[c] = [t]
    gem = lathe([(0, H + 1.25), (0.28, H + 0.85), (0.3, H + 0.65), (0, H + 0.25)], seg=6)
    moon = place(puffy(crescent(0.55, 0.8, 0.0), 0.12, 0.1), (0, H + 0.42, 0.05), rot=(0, 0, 90))
    return merge(handle('mint', H, 0.13), out, {'aqua': [gem], 'gold': [moon]})


def unicorn_scepter():
    H = 2.0
    prof = []
    for i in range(41):
        t = i / 40
        prof.append((0.2 * (1 - t) ** 0.9 + 0.005, H + 0.9 + t * 1.1))
    horn = lathe(prof, seg=36)
    # らせんの みぞ
    v = horn.vertices.copy()
    ang = np.arctan2(v[:, 2], v[:, 0])
    tt = (v[:, 1] - (H + 0.9)) / 1.1
    rr = np.hypot(v[:, 0], v[:, 2])
    rr *= 1 + 0.18 * np.sin(ang * 1 + tt * 22)
    v[:, 0], v[:, 2] = rr * np.cos(ang), rr * np.sin(ang)
    horn.vertices = v
    from shapely.affinity import scale as sc
    w = puffy(wing(0.55), 0.08, 0.07)
    wl = puffy(sc(wing(0.55), -1, 1, origin=(0, 0)), 0.08, 0.07)
    return merge(handle('white', H, 0.13), {
        'gold': [horn],
        'pink': [place(puffy(heart(0.72), 0.16, 0.16), (0, H + 0.55, 0))],
        'white': [place(w, (0.62, H + 0.62, -0.12)), place(wl, (-0.62, H + 0.62, -0.12))],
    })


WANDS = dict(heart_wand=heart_wand, bubble_rod=bubble_rod, candy_burst=candy_burst, star_rod=star_rod,
             moon_bow=moon_bow, dream_bell=dream_bell, rainbow_prism=rainbow_prism, unicorn_scepter=unicorn_scepter)

# ---------------------------------------------------------------- ステージ小物（1つの GLB にまとめる）
def props():
    out = {}
    # とんがり屋根（円すい、少しふくらみ）
    prof = [(0, 0)] + [(0.5 * (1 - t) ** 0.85, t) for t in np.linspace(0, 1, 24)]
    prof[0] = (0, 0)
    prof.insert(1, (0.5, 0))
    out['cone'] = [lathe(prof, seg=32)]
    out['heart'] = [puffy(heart(0.5), 0.12, 0.12, grid=0.04)]
    out['star'] = [puffy(star(0.5), 0.12, 0.12, grid=0.04)]
    out['crescent'] = [puffy(crescent(0.5), 0.1, 0.1, grid=0.04)]
    out['ring'] = [trimesh.creation.torus(0.45, 0.05, 48, 10)]
    # もこもこ雲（球の集まり）
    blobs = [(0, 0, 0, 0.32), (0.3, 0.05, 0, 0.26), (-0.3, 0.02, 0, 0.25), (0.12, 0.22, 0, 0.24), (-0.14, 0.2, 0.02, 0.22), (0.5, -0.04, 0, 0.17), (-0.5, -0.05, 0, 0.16)]
    out['cloud'] = [trimesh.util.concatenate([ball(r, (x, y, z)) for x, y, z, r in blobs])]
    # うずまきキャンディ：土台の円盤＋らせんの帯（別パーツ＝別の色）
    disc = trimesh.creation.cylinder(radius=0.5, height=0.12, sections=64)
    out['swirl_base'] = [disc]
    pts = []
    for t in np.linspace(0, 1, 220):
        a = t * 3.2 * 2 * math.pi
        r = 0.04 + 0.42 * t
        pts.append((r * math.cos(a), r * math.sin(a)))
    from shapely.geometry import LineString
    band = LineString(pts).buffer(0.045, cap_style=1)
    sw = puffy(band, 0.13, 0.015, grid=0.03)
    out['swirl_band'] = [sw]
    # 旗
    fl = Polygon([(0, 0), (0.9, -0.2), (0.75, -0.35), (0.95, -0.55), (0, -0.5)]).buffer(0.03)
    out['flag'] = [puffy(fl, 0.04, 0.02, grid=0.05)]
    return out


WANDS_PROPS = props


if __name__ == '__main__':
    import sys
    os.makedirs(OUT, exist_ok=True)
    if sys.argv[1:] == ['props']:
        scene = trimesh.Scene()
        for col, ms in props().items():
            m = trimesh.util.concatenate(ms)
            # 各小物は 原点中心・大きさ1 くらいにそろえる（Roblox 側で Size を決める）
            scene.add_geometry(m, node_name=col, geom_name=col)
        scene.export(f'{OUT}/props.glb')
        print('props ok')
        sys.exit(0)
    for name in (sys.argv[1:] or WANDS):
        parts = WANDS[name]()
        scene = trimesh.Scene()
        for col, ms in parts.items():
            if not ms:
                continue
            m = trimesh.util.concatenate(ms)
            scene.add_geometry(m, node_name=col, geom_name=col)
        scene.export(f'{OUT}/{name}.glb')
        print(name, {k: len(trimesh.util.concatenate(v).faces) for k, v in parts.items() if v})
