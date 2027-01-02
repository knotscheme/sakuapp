"""最初の刀「打刀・無銘」。使い方: python tools/katana.py [--render]"""
import sys, os, math
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from kit import *

L, SORI = .72, .017          # 刃の長さ、反り
curve = lambda z: -SORI*4*(z/L)**2*(1 if z > 0 else .6)  # 柄から折れずにつながり、切先へ向かって棟の側（-x）へ反る
rng = np.random.default_rng(7)


def noise1(n, step):
    k = rng.random(n // step + 3)
    x = np.arange(n) / step
    i = x.astype(int); f = x - i; f = f*f*(3-2*f)
    return k[i]*(1-f) + k[i+1]*f


def blade_tex(w=512, h=2048):
    """u: 0=刃先 → .62=鎬 → 1=棟。刃文と地鉄の肌を描く。"""
    u = np.linspace(0, 1, w)[None, :].repeat(h, 0)
    line = .20 + .09*noise1(h, 70) + .05*noise1(h, 23) + .012*noise1(h, 5)
    d = u - line[:, None]
    ha = 1/(1 + np.exp(d*70))                       # 刃側の白い焼き
    nioi = np.exp(-(d/.018)**2)                      # 刃文の際の輝き
    grain = np.zeros((h, w))
    for s, a in ((9, .5), (19, .3), (41, .2)):       # 板目肌
        g = np.array([noise1(h, 90) for _ in range(s)])
        xi = np.linspace(0, s-1.001, w); i0 = xi.astype(int); f = xi-i0
        grain += a*(g[i0]*(1-f)[:, None] + g[i0+1]*f[:, None]).T
    grain = .5 + .5*np.sin(grain*42)
    base = .46 + .07*grain
    ridge = (u > .62)
    base = np.where(ridge, .36 + .02*grain, base)
    v = base*(1-ha) + (.84 + .03*grain)*ha + .16*nioi
    col = np.stack([v*.97, v*.99, v*1.03], -1).clip(0, 1)
    r = np.where(ridge, .10, .20 + .05*grain)*(1-ha) + .34*ha
    return col, np.repeat(r[..., None], 3, -1)


def build():
    c, r = blade_tex()
    steel = pbr('blade', metal=1, color_img=image('blade_color', c), rough_img=image('blade_rough', r, True))
    iron = pbr('iron', (.045, .040, .038), .9, .48)
    brass = pbr('brass', (.72, .47, .18), 1, .30)
    silk = pbr('silk', (.012, .014, .030), 0, .75)
    same = pbr('same', (.72, .68, .58), 0, .55)
    parts = []

    # 刃：刃先→鎬→棟→反対側。切先は刃先側を棟へ寄せる
    N, rings = 48, []
    for j in range(N+1):
        z = L*j/N
        w = .031 - .009*(z/L)
        t = .0036 - .0012*(z/L)
        x0 = curve(z)
        back = x0 - w*.5
        edge = back + w
        k = max(0, (z - (L-.038))/.038)
        edge = back + w*max(.02, math.sqrt(max(0, 1 - k**1.7)))
        ww = edge - back
        t *= max(.05, (ww/w)**.6)
        sh = back + ww*.36
        rings.append([(edge, 0, z), (sh, t, z), (back + ww*.05, t*.72, z), (back, 0, z), (back + ww*.05, -t*.72, z), (sh, -t, z)])
    us = [0, .62, .95, 1, .95, .62, 0]
    verts = [p for q in rings for p in q]
    faces, uvs = [], []
    for j in range(N):
        for i in range(6):
            k = (i+1) % 6
            faces.append((j*6+i, j*6+k, (j+1)*6+k, (j+1)*6+i))
            uvs.append([(us[i], j/N), (us[i+1], j/N), (us[i+1], (j+1)/N), (us[i], (j+1)/N)])
    faces.append(tuple(N*6+i for i in range(6))); uvs.append([(.8, 1)]*6)
    b = mesh('Blade', verts, faces, uvs, steel, False)
    parts.append(b)

    oval = lambda a, bb, z, n=32, cx=0: [(cx + a*math.cos(2*math.pi*i/n), bb*math.sin(2*math.pi*i/n), z) for i in range(n)]
    parts.append(sweep('Habaki', [oval(.0170, .0052, z) for z in (-.002, .0, .024, .026)], brass))

    # 鍔：木瓜形、縁を厚く、透かし穴は影に見える彫りで表現
    def tsuba(rad, z, n=64):
        return [((rad*(1+.055*math.cos(4*a)))*math.cos(a)*1.04, rad*(1+.055*math.cos(4*a))*math.sin(a), z) for a in (2*math.pi*i/n for i in range(n))]
    prof = [(.010, -.0055), (.031, -.0055), (.033, -.0075), (.0375, -.0075), (.0390, -.0060), (.0390, -.0030), (.0375, -.0015), (.033, -.0015), (.031, -.0035), (.010, -.0035)]
    parts.append(sweep('Tsuba', [tsuba(a, z) for a, z in prof], iron))
    for s in (-.0032, -.0058):
        parts.append(sweep('Seppa', [oval(.0205, .0105, s-.0016), oval(.0205, .0105, s+.0016)], brass))

    # 柄：鮫皮の芯に組紐を菱に巻く
    HL = .255
    ha = lambda z: .0158 - .0016*math.sin(math.pi*min(1, max(0, -z/HL)))
    hb = lambda z: ha(z)*.70
    top, bot = -.010, -HL
    zs = [top + (bot-top)*i/30 for i in range(31)]
    parts.append(sweep('Samegawa', [oval(ha(z), hb(z), z) for z in reversed(zs)], same))
    turns, hw = 13, .0052
    for sgn in (1, -1):
        for ph in (0, math.pi):
            rr, M = [], turns*12
            for j in range(M+1):
                q = j/M
                z = (top-.012) + (bot+.024-top)*q
                a = sgn*(2*math.pi*(turns/2)*q) + ph
                over = .0011 + .0009*(.5 + .5*sgn*math.cos(2*a))
                sec = []
                for dz, lift in ((-hw, 0), (-hw*.6, 1), (0, 1.25), (hw*.6, 1), (hw, 0)):
                    e = over*lift + .0002
                    sec.append(((ha(z)+e)*math.cos(a), (hb(z)+e)*math.sin(a), z+dz))
                rr.append(sec if sgn > 0 else sec[::-1])
            parts.append(sweep('Ito', rr, silk, cap=False, closed=False))
    parts.append(sweep('Fuchi', [oval(.0178, .0128, z) for z in (-.026, -.025, -.009, -.008)], iron))
    parts.append(sweep('Kashira', [oval(.0178*s, .0128*s, z) for s, z in ((.45, -HL-.009), (.80, -HL-.0075), (.97, -HL-.003), (1, -HL+.003), (1, -HL+.015), (.96, -HL+.016))], iron))
    for y in (1, -1):   # 目貫
        m = sweep('Menuki', [[(.0065*s*math.cos(t)*.6, y*(.0108+h), -.13+.020*s*math.sin(t)) for t in (2*math.pi*i/20 for i in range(20))][::-y] for s, h in ((1, 0), (.85, .0022), (.4, .0032))], brass)
        parts.append(m)
    for o in parts:      # 柄も、同じ弧の続きに乗せる
        for v in o.data.vertices:
            if o.name != 'Blade': v.co.x += curve(v.co.z)
    # 向きのそろった法線にする
    import bmesh
    for o in parts:
        bm = bmesh.new(); bm.from_mesh(o.data)
        bmesh.ops.recalc_face_normals(bm, faces=bm.faces); bm.to_mesh(o.data); bm.free()
    return parts


if __name__ == '__main__':
    reset()
    p = build()
    print('三角形', tris(p))
    export(p, f'{ROOT}/art/mesh/katana_mumei.glb')
    if os.environ.get('WORK'): bpy.ops.wm.save_as_mainfile(filepath=os.environ['WORK']+'/katana.blend')
    if '--render' in sys.argv:
        e = bpy.data.objects.new('root', None); bpy.context.collection.objects.link(e)
        for o in p: o.parent = e
        e.rotation_euler = (0, math.radians(76), 0)
        e.location = (-.24, 0, .02)
        light('AREA', (.35, -2.0, -.55), (.1, 0, .1), 26, (.75, .85, 1), 1.0)   # 刃への映り込み
        light('AREA', (-.9, -.7, .5), (-.3, 0, 0), 7, (1, .62, .32), .4)
        light('AREA', (.3, .5, 1.0), (.1, 0, .1), 16, (.6, .75, 1), .6)
        mesh('back', [(-6, 1.6, -4), (6, 1.6, -4), (6, 1.6, 4), (-6, 1.6, 4)], [(0, 1, 2, 3)], mat=pbr('bg', (.02, .024, .034), 0, .9))
        render(f'{ROOT}/art/preview/katana.jpg', (0, -1.5, .40), (-.02, 0, .06), 40, (1600, 720), 32)
