"""打刀の鞘。刀と同じ原点と反りで作るので、納めるとぴったり重なる。使い方: python tools/saya.py [--render]"""
import sys, os, math
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from katana import *

def build_saya():
    rg = np.random.default_rng(5); wd, h = 256, 1024; g = np.stack([noise1(h, 60) for _ in range(12)]); xi = np.linspace(0, 10.99, wd); i0 = xi.astype(int); f = xi-i0; n = (g[i0]*(1-f)[:, None]+g[i0+1]*f[:, None]).T; fine = rg.random((h, wd))
    # 黒漆。擦れて下地の茶が出た所と、細かな傷
    wear = np.clip((n-.66)*5, 0, 1)*(fine > .35); sc = np.zeros((h, wd))
    for _ in range(70): y, x, l = rg.integers(0, h-60), rg.integers(0, wd), rg.integers(8, 55); sc[y:y+l, (x+(np.arange(l)*rg.uniform(-.25, .25)).astype(int)) % wd] = rg.uniform(.2, .8)
    base = np.array([.016, .014, .015]); br = np.array([.105, .052, .030]); m = np.clip(wear*.75+sc*.45, 0, 1)[..., None]; col = (base*(1+.3*n[..., None]))*(1-m)+br*m; rough = np.repeat((.20+.28*m[..., 0]+.05*n)[..., None], 3, -1)
    lac = pbr('lacquer', (.016, .014, .015), 0, .25, color_img=image('saya_color', col**(1/2.2)), rough_img=image('saya_rough', rough, True)); horn = pbr('horn', (.035, .028, .024), 0, .35); cord = pbr('cord', (.10, .018, .022), 0, .85); iron = pbr('iron2', (.045, .040, .038), .9, .48)
    oval = lambda a, b, z, n=28: [(curve(z)*1.0-.0012+a*math.cos(2*math.pi*i/n), b*math.sin(2*math.pi*i/n), z) for i in range(n)]
    parts = [sweep('Saya', [oval(.0205-.0030*(z/.745), .0122-.0022*(z/.745), z) for z in np.linspace(.014, .735, 40)], lac), sweep('Koiguchi', [oval(a, b, z) for a, b, z in ((.0212, .0128, .001), (.0217, .0133, .003), (.0217, .0133, .013), (.0207, .0124, .016))], horn), sweep('Kojiri', [oval(a, b, z) for a, b, z in ((.0183, .0108, .722), (.0186, .0111, .725), (.0184, .0109, .742), (.0165, .0092, .748), (.0100, .0050, .7505))], iron)]
    parts.append(sweep('Kurigata', [[(curve(.095)-.0012+.0060*math.cos(t)*s, .0118+hh, .095+.0165*math.sin(t)*s) for t in (2*math.pi*i/20 for i in range(20))][::-1] for s, hh in ((1, 0), (1, .0055), (.75, .0085))], horn))
    # 下げ緒：栗形のところで鞘に巻き、結んだ端を垂らす
    def tube(name, pts, r, n=8):
        pts = [np.array(p, float) for p in pts]; rr = []; up = np.array([.3, .2, .93])
        for i, p in enumerate(pts):
            t = pts[min(i+1, len(pts)-1)]-pts[max(i-1, 0)]; t /= np.linalg.norm(t)+1e-9; a = np.cross(t, up); a /= np.linalg.norm(a)+1e-9; b = np.cross(t, a); rr.append([tuple(p+(a*math.cos(2*math.pi*k/n)+b*math.sin(2*math.pi*k/n)*.6)*r) for k in range(n)])
        return sweep(name, rr, cord)
    turns = 5; pts = []
    for i in range(turns*16+1): t = 2*math.pi*i/16; z = .112+.0072*i/16; pts.append((curve(z)-.0012+.0222*math.cos(t), .0139*math.sin(t), z))
    parts.append(tube('Sageo', pts, .0036))
    parts.append(tube('SageoLoop', [(x-.015, y, z) for x, y, z in [(-.012, .0135, .150), (-.024, .020, .158), (-.040, .021, .168), (-.056, .018, .170), (-.066, .015, .160), (-.060, .014, .148), (-.042, .015, .143), (-.022, .015, .146), (-.010, .0135, .150)]], .0034))
    import bmesh
    for o in parts: bm = bmesh.new(); bm.from_mesh(o.data); bmesh.ops.recalc_face_normals(bm, faces=bm.faces); bm.to_mesh(o.data); bm.free()
    return parts

if __name__ == '__main__':
    reset(); p = build_saya(); print('三角形', tris(p)); export(p, f'{ROOT}/art/mesh/saya_mumei.glb')
    if os.environ.get('WORK'): bpy.ops.wm.save_as_mainfile(filepath=os.environ['WORK']+'/saya.blend')
    if '--render' in sys.argv:
        e = bpy.data.objects.new('root', None); bpy.context.collection.objects.link(e)
        for o in p: o.parent = e
        e.rotation_euler = (math.radians(180), math.radians(76), 0); e.location = (-.36, 0, .02)
        light('AREA', (.35, -2.0, .9), (.1, 0, .1), 30, (.75, .85, 1), 1.0); light('AREA', (-.9, -.7, .5), (-.3, 0, 0), 9, (1, .62, .32), .4); light('AREA', (.3, .5, 1.0), (.1, 0, .1), 16, (.6, .75, 1), .6)
        mesh('back', [(-6, 1.6, -4), (6, 1.6, -4), (6, 1.6, 4), (-6, 1.6, 4)], [(0, 1, 2, 3)], mat=pbr('bg', (.05, .055, .07), 0, .9)); render(os.environ['WORK']+'/saya.jpg', (0, -1.5, .40), (0, 0, .06), 40, (1400, 560), 24)
