"""市女笠と垂れ布（およう）。垂れ布は透けるので、別の部品（ichimegasa_nuno）と透ける絵にする。単位は 2.576 倍 px（v は設計図の絵の中の高さ+876）。python tools/kz_ichimegasa.py [--look 出力.jpg]"""
from kz_dai import *
Z = 2.576; O = 876.; fr = zu('ichimegasa', 10, 140, 265, 460, Z); CX = 341.; aka = lambda a: (a[..., 2].astype(int)-a[..., 1] > 48) & (a[..., 1] < 130)
PY = np.array((925, 926, 930, 945, 975, 1000, 1020, 1040, 1060, 1085, 1100, 1108, 1116.)); PR = np.array((0, 30, 43, 51, 62, 86, 128, 178, 222, 258, 272, 276, 270.)); s = np.r_[0, np.cumsum(np.hypot(np.diff(PY), np.diff(PR)))]; s /= s[-1]
def P(a, t): return np.c_[np.interp(t, s, PR)*np.sin(a), np.interp(t, s, PY), np.interp(t, s, PR)*np.cos(a)]
h, w = fr.shape[:2]; m = np.zeros((h, w), np.uint8); q = [(CX+r, y-O) for y, r in zip(PY, PR)]+[(CX+276*math.cos(b), 1110-O-36*math.sin(b)) for b in np.linspace(0, math.pi, 30)]+[(CX-r, y-O) for y, r in zip(PY[::-1], PR[::-1])]; cv2.fillPoly(m, [np.int32(q)], 1); m = cv2.erode(m, np.ones((9, 9), np.uint8)); m[cv2.dilate(aka(fr).astype(np.uint8), np.ones((9, 9), np.uint8)) > 0] = 0
T = np.zeros((1024, 1024, 3), np.uint8)+np.uint8([90, 130, 160]); T[0:512] = yaku(P, 1024, 512, [(fr, m, lambda X: (lambda r, f: np.c_[CX+r*np.sin(f)*.96, X[:, 1]-O-.125*r*np.cos(f)+3])(np.hypot(X[:, 0], X[:, 2]), (lambda q: np.abs(q-math.pi/2)-math.pi/4)((np.arctan2(X[:, 0], X[:, 2])+math.pi/4) % math.pi)) if 1 else np.c_[CX+X[:, 0]*.96, X[:, 1]-O-.125*np.abs(X[:, 2])+3], lambda n: 0*n[:, 0]+1)], 1)
u = fr[int(1098-O):int(1140-O), int(CX-90):int(CX+90)]; T[530:700, 0:512] = cv2.resize(nobasu(u, cv2.erode((~aka(u)).astype(np.uint8), np.ones((7, 7), np.uint8)), 60), (512, 170), interpolation=cv2.INTER_CUBIC); T[720:776, 200:256] = himo(56, 56, (52, 46, 140))
M = Kumi(); kara(M, P, [], 48, 26, (0, 2, 1024, 510), (300, 640), 9, (256, 640)); RB = (200, 720, 256, 776); n0 = len(M.V)
def ro(L, n, r=5.): M.tube(curve(L, n), r, RB, 7, 22)
def fusa(p, k=1.): x, y, z = p; M.tama((x, y, z), 9*k, (228, 748), 24, 8, 5); M.tube([(x, y, z), (x, y+10*k, z), (x, y+32*k, z), (x, y+46*k, z)], (6*k, 10*k, 13*k, 14*k), RB, 9, 60)
def hana(x, y, z, k=1., side=False):      # 梅結び
    g = (lambda a, b, c: (x+c, y+b, z-a)) if side else (lambda a, b, c: (x+a, y+b, z+c))
    for a in (-90, -18-10, 198+10): c, q = math.cos(math.radians(a)), math.sin(math.radians(a)); ro([g(0, 0, 3), g(28*c*k-10*q*k, 28*q*k+10*c*k, 6), g(44*c*k, 44*q*k, 6), g(28*c*k+10*q*k, 28*q*k-10*c*k, 6), g(0, 0, 3)], 18, 4.6)
    M.tama((x, y, z), 9*k, (228, 748), 24, 10, 6)
for q in (1, -1):      # あごの紐
    for o in (0, 14): ro([(q*(96+o), 1092, 40), (q*(94+o*.8), 1170, 58), (q*82, 1258, 74)], 14)
    M.tama((q*82, 1260, 74), 8, (228, 748), 24, 8, 5); ro([(q*82, 1260, 74), (q*46, 1306, 92), (0, 1324, 100)], 10); ro([(0, 1324, 100), (q*30, 1334, 104), (q*48, 1366, 104), (q*34, 1376, 104), (q*14, 1348, 102), (0, 1324, 100)], 20, 4.6); ro([(0, 1326, 100), (q*18, 1380, 104), (q*22, 1450, 104)], 12, 4.6); fusa((q*22, 1452, 104), .62)
M.tama((0, 1324, 101), 11, (228, 748), 24, 10, 6)
hana(232, 1068, 0, .55, True)      # 横の飾り紐（本人の左）
ro([(238, 1070, 4), (284, 1106, 6), (284, 1196, 8)], 14); ro([(238, 1070, -4), (284, 1106, -6), (284, 1196, -8)], 14); hana(286, 1206, 0, 1.1, True); ro([(286, 1210, 6), (287, 1290, 8), (287, 1352, 9)], 12); ro([(286, 1210, -6), (287, 1290, -10), (287, 1352, -12)], 12); fusa((287, 1356, 10)); fusa((287, 1356, -13))
# 垂れ布：正面を開けて、ぐるりと。ひだは下ほど深い
N = Kumi(); A0 = math.radians(37); na, nt = 84, 16; V, TT = [], []
for j in range(nt+1):
    t = j/nt
    for i in range(na+1):
        a = A0+(2*math.pi-2*A0)*i/na; fo = math.sin(a*11+.6*math.sin(a*3))*.55+math.sin(a*19+1)*.3; e = math.exp(-min(a-A0, 2*math.pi-A0-a)*5); r = 252+18*t+fo*(3+15*t**1.3); y = 1100+(478+26*e+7*math.sin(a*5))*t; V.append((r*math.sin(a), y, r*math.cos(a))); TT.append((8+(1024-16)*i/na, 4+504*t))
F = [(j*(na+1)+i, j*(na+1)+i+1, (j+1)*(na+1)+i+1, (j+1)*(na+1)+i) for j in range(nt) for i in range(na)]; N.add(V, F, TT); N.add(V, F, TT, True)
yy, xx = np.mgrid[:512, :1024]; t = (yy-4)/504; f = np.clip((t-.42)/.5, 0, 1); f = f*f*(3-2*f); c = np.array((240, 242, 243))*(1-f[..., None])+np.array((206, 158, 178))*f[..., None]; ga = 1+.03*np.sin(yy*2.1)+.03*np.sin(xx*2.1); al = 118+84*f+18*np.sin(xx/1024*2*math.pi*19)*t; al[(yy > 496) | (yy < 12)] = 225; al[(xx < 14) | (xx > 1010)] = 225; TN = np.dstack([np.clip(c*ga[..., None], 0, 255), np.clip(al, 0, 255)]).astype(np.uint8)
if __name__ == '__main__':
    k, o0 = .50/550, (0, 1090, 0); cv2.imwrite(f'{R}/art/rbx/kz_ichimegasa_nuno.png', TN); n = N.make('ichimegasa_nuno', TN[..., :3], k, o0=o0); os.remove(f'{R}/art/rbx/kz_ichimegasa_nuno_color.jpg'); nm = n.data.copy(); o = M.make('ichimegasa', T, k, o0=o0)
    if '--look' in sys.argv:
        n = bpy.data.objects.new('nuno', nm); bpy.context.scene.collection.objects.link(n); mt = bpy.data.materials.new('n'); mt.use_nodes = True; b = mt.node_tree.nodes['Principled BSDF']; x = mt.node_tree.nodes.new('ShaderNodeTexImage'); x.image = bpy.data.images.load(f'{R}/art/rbx/kz_ichimegasa_nuno.png'); mt.node_tree.links.new(x.outputs[0], b.inputs['Base Color']); q = mt.node_tree.nodes.new('ShaderNodeMath'); q.operation = 'MULTIPLY'; q.inputs[1].default_value = .72; mt.node_tree.links.new(x.outputs[1], q.inputs[0]); mt.node_tree.links.new(q.outputs[0], b.inputs['Alpha']); nm.materials.clear(); nm.materials.append(mt); bpy.context.scene.cycles.transparent_max_bounces = 16
        out = sys.argv[sys.argv.index('--look')+1]; b = look(o, f'{R}/art/rbx/kz_ichimegasa_color.jpg', out[:-4], res=(400, 520), z=.80); r = cv2.imread(f'{R}/art/ref/kazari/ichimegasa.jpg')[130:460]; r = cv2.resize(r, (b.shape[1], int(r.shape[0]*b.shape[1]/r.shape[1]))); cv2.imwrite(out, np.vstack([r, b]))
