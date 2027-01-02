"""霧竹の森の雰囲気見本。質感は仮（Geminiの画像が届いたら差し替える）。"""
import os, random, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from kit import *

random.seed(11)
FOG = (.235, .275, .275)


def mat(name, a, b, rough=.7, scale=4., stretch=(1, 1, 1), bump=.3, paint=None, img=None, size=1., turn=0, gain=1., alpha=False, use=None):
    """2色のむら＋距離の霧。paint を渡すと、はげた塗装を重ねる。"""
    m = bpy.data.materials.new(name)
    m.use_nodes = True
    nt = m.node_tree; N = nt.nodes; K = nt.links.new
    p, out = N['Principled BSDF'], N['Material Output']
    p.inputs['Roughness'].default_value = rough
    g = N.new('ShaderNodeNewGeometry')
    mp = N.new('ShaderNodeMapping'); mp.inputs['Scale'].default_value = stretch
    K(g.outputs['Position'], mp.inputs[0])
    n = N.new('ShaderNodeTexNoise'); n.inputs['Scale'].default_value = scale; n.inputs['Detail'].default_value = 9
    K(mp.outputs[0], n.inputs['Vector'])
    r = N.new('ShaderNodeValToRGB')
    r.color_ramp.elements[0].position, r.color_ramp.elements[1].position = .35, .68
    r.color_ramp.elements[0].color, r.color_ramp.elements[1].color = (*a, 1), (*b, 1)
    K(n.outputs[0], r.inputs[0])
    col = r.outputs[0]
    if paint:
        n2 = N.new('ShaderNodeTexNoise'); n2.inputs['Scale'].default_value = 5; n2.inputs['Detail'].default_value = 12
        K(g.outputs['Position'], n2.inputs['Vector'])
        r2 = N.new('ShaderNodeValToRGB')
        r2.color_ramp.elements[0].position, r2.color_ramp.elements[1].position = .47, .52
        K(n2.outputs[0], r2.inputs[0])
        mx = N.new('ShaderNodeMixRGB'); mx.inputs[2].default_value = (*paint, 1)
        K(r2.outputs[0], mx.inputs[0]); K(col, mx.inputs[1]); col = mx.outputs[0]
    if img:
        t = N.new('ShaderNodeTexImage'); t.image = bpy.data.images.load(img if '/' in img else f'{ROOT}/art/raw/{img}.jpg')
        if alpha: K(t.outputs['Alpha'], p.inputs['Alpha'])
        elif not use: t.projection = 'BOX'; t.projection_blend = .2; mp2 = N.new('ShaderNodeMapping'); mp2.inputs['Scale'].default_value = (1/size,)*3; mp2.inputs['Rotation'].default_value = (0, turn, 0); K(g.outputs['Position'], mp2.inputs[0]); K(mp2.outputs[0], t.inputs[0])
        mg = N.new('ShaderNodeMixRGB'); mg.blend_type = 'MULTIPLY'; mg.inputs[0].default_value = 1; mg.inputs[2].default_value = (gain, gain, gain, 1); K(t.outputs[0], mg.inputs[1]); col = mg.outputs[0]
        bw = N.new('ShaderNodeRGBToBW'); K(t.outputs[0], bw.inputs[0])
    K(col, p.inputs['Base Color'])
    bp = N.new('ShaderNodeBump'); bp.inputs['Strength'].default_value = bump; bp.inputs['Distance'].default_value = .02
    K(bw.outputs[0] if img else n.outputs[0], bp.inputs['Height']); K(bp.outputs[0], p.inputs['Normal'])
    cam = N.new('ShaderNodeCameraData')
    f = N.new('ShaderNodeMath'); f.operation = 'MULTIPLY'; f.inputs[1].default_value = -.056
    e = N.new('ShaderNodeMath'); e.operation = 'EXPONENT'
    s = N.new('ShaderNodeMath'); s.operation = 'SUBTRACT'; s.inputs[0].default_value = 1
    near = N.new('ShaderNodeMath'); near.operation = 'SUBTRACT'; near.inputs[1].default_value = 4.5; near.use_clamp = False
    pos = N.new('ShaderNodeMath'); pos.operation = 'MAXIMUM'; pos.inputs[1].default_value = .3
    K(cam.outputs['View Distance'], near.inputs[0]); K(near.outputs[0], pos.inputs[0]); K(pos.outputs[0], f.inputs[0]); K(f.outputs[0], e.inputs[0]); K(e.outputs[0], s.inputs[1])
    em = N.new('ShaderNodeEmission'); em.inputs[0].default_value = (*FOG, 1)
    mix = N.new('ShaderNodeMixShader')
    K(s.outputs[0], mix.inputs[0]); K(p.outputs[0], mix.inputs[1]); K(em.outputs[0], mix.inputs[2])
    if alpha:
        tr = N.new('ShaderNodeBsdfTransparent'); m2 = N.new('ShaderNodeMixShader'); K(t.outputs['Alpha'], m2.inputs[0]); K(tr.outputs[0], m2.inputs[1]); K(mix.outputs[0], m2.inputs[2]); p.inputs['Alpha'].default_value = 1; nt.links.remove(p.inputs['Alpha'].links[0]); K(m2.outputs[0], out.inputs[0])
    else: K(mix.outputs[0], out.inputs[0])
    return m


def box(name, c, s, m, b=.02, rot=(0, 0, 0)):
    x, y, z = (q/2 for q in s)
    v = [(-x, -y, -z), (x, -y, -z), (x, y, -z), (-x, y, -z), (-x, -y, z), (x, -y, z), (x, y, z), (-x, y, z)]
    o = mesh(name, v, [(0, 3, 2, 1), (4, 5, 6, 7), (0, 1, 5, 4), (1, 2, 6, 5), (2, 3, 7, 6), (3, 0, 4, 7)], mat=m)
    o.location, o.rotation_euler = c, rot
    return bevel(o, b)


def ring(x, y, z, r, n=18, sy=1):
    return [(x + r*math.cos(2*math.pi*i/n), y + r*sy*math.sin(2*math.pi*i/n), z) for i in range(n)]


def copy(o, loc, rot=(0, 0, 0), sc=(1, 1, 1)):
    c = o.copy(); c.location, c.rotation_euler, c.scale = loc, rot, sc
    bpy.context.collection.objects.link(c)
    return c


import numpy as np
def cut(name):
    im = bpy.data.images.load(f'{ROOT}/art/raw/{name}.jpg'); w, h = im.size; a = np.empty(w*h*4, np.float32); im.pixels.foreach_get(a); a = a.reshape(h, w, 4)
    k = np.minimum(a[..., 0], a[..., 2])-a[..., 1]; al = np.clip(1-(k-.10)/.22, 0, 1); rb = np.minimum(a[..., :3], a[..., 1:2]+.10); a[..., :3] = np.where(k[..., None] > .06, rb, a[..., :3]); a[..., 3] = al
    o = bpy.data.images.new(name+'_a', w, h, alpha=True); o.pixels.foreach_set(a.ravel()); o.filepath_raw = f'{ROOT}/art/tex/{name}.png'; o.file_format = 'PNG'; o.save(); return f'{ROOT}/art/tex/{name}.png'
reset(); os.makedirs(f'{ROOT}/art/tex', exist_ok=True); LEAF, HITO = cut('cut_leaves'), cut('cut_hitogata')
wood = mat('wood', (.045, .042, .038), (.13, .125, .11), .75, 7, (6, 6, .5), .8, img='tex_torii', size=1.6, gain=1.5)
woodh = mat('woodh', (0, 0, 0), (0, 0, 0), .75, bump=.8, img='tex_torii', size=1.6, turn=math.pi/2, gain=1.5)
dark = mat('dark', (.018, .018, .018), (.06, .058, .052), .7, 7, (1, 6, 6), .5)
stone = mat('stone', (.045, .062, .038), (.17, .175, .165), .5, 5, bump=.9, img='tex_stone', size=1.5, gain=.75)
soil = mat('soil', (.016, .014, .011), (.075, .062, .043), .42, 3, bump=1, img='tex_ground', size=2.6, gain=.7)
bam = mat('bamboo', (.075, .10, .062), (.18, .20, .125), .45, 2, (3, 3, .4), .3, img='tex_bamboo', size=.9, gain=.62)
leafm = mat('leaf', (0, 0, 0), (0, 0, 0), .55, img=LEAF, alpha=True, gain=.8, bump=.1)
dead = mat('dead', (.09, .075, .05), (.25, .21, .15), .6, 3)
paper = mat('paper', (0, 0, 0), (0, 0, 0), .85, img=HITO, alpha=True, gain=.95, bump=.1)
ink = mat('ink', (.003, .003, .004), (.006, .006, .007), .12, 5)
red = mat('thread', (.42, .015, .012), (.50, .02, .015), .6)
robe = mat('robe', (.52, .52, .49), (.66, .66, .62), .85)
hair = mat('hair', (.004, .004, .005), (.008, .008, .009), .4)

# 地面と参道
G = 70
hgt = lambda x, y: .13*math.sin(x*1.3+y*.7)*math.sin(y*.9) + .10*max(0, abs(x)-1.5)**.8 + random.uniform(-.02, .02)
v = [((i/G-.5)*36, j/G*56-6, hgt((i/G-.5)*36, j/G*56-6)-.06) for j in range(G+1) for i in range(G+1)]
mesh('ground', v, [(j*(G+1)+i, j*(G+1)+i+1, (j+1)*(G+1)+i+1, (j+1)*(G+1)+i) for j in range(G) for i in range(G)], mat=soil)
y = -5.
while y < 34:
    d = random.uniform(.55, .85); x = -1.05 + random.uniform(-.1, .1)
    while x < 1.0:
        w = random.uniform(.5, .95)
        box('step', (x+w/2, y+d/2+random.uniform(-.05, .05), .03+random.uniform(-.03, .03)), (w-.05, d-.05, .16), stone, .04, (random.uniform(-.03, .03), random.uniform(-.03, .03), random.uniform(-.05, .05)))
        x += w
    y += d

# 鳥居
def torii(y, s=1., tilt=0.):
    r = bpy.data.objects.new('torii', None); bpy.context.collection.objects.link(r)
    ps = []
    for q in (-1, 1):
        ps.append(sweep('hashira', [ring(q*(1.62-.05*z), 0, z, .175-.008*z) for z in (0, 1, 2, 3, 3.7)], wood))
        ps.append(sweep('nemaki', [ring(q*1.62, 0, z, .20) for z in (0, .5, .52)], ink))
        # 墨の垂れ
        for _ in range(9):
            a, t, l = random.uniform(math.pi, 2*math.pi), random.uniform(2.6, 3.6), random.uniform(.5, 2.2)
            ps.append(sweep('drip', [ring(q*(1.62-.05*z)+(.174-.008*z)*math.cos(a), (.174-.008*z)*math.sin(a), z, w, 6) for z, w in ((t-l, .004), (t-l+.03, .013), (t-.2, .009), (t, .024))], ink))
    ps.append(box('nuki', (0, 0, 2.95), (4.3, .13, .24), woodh))
    ps.append(box('gaku', (0, 0, 3.32), (.30, .12, .5), dark))
    for nm, z, hh, dd, L, m in (('shimaki', 3.70, .22, .30, 5.0, woodh), ('kasagi', 3.90, .18, .46, 5.5, dark)):
        rr = []
        for i in range(25):
            u = i/12-1; x = u*L/2; up = .20*u*u*abs(u)
            rr.append([(x, -dd/2, z+up-hh/2), (x, -dd/2, z+up+hh/2), (x, 0, z+up+hh/2+(.07 if nm == 'kasagi' else 0)), (x, dd/2, z+up+hh/2), (x, dd/2, z+up-hh/2)])
        ps.append(sweep(nm, rr, m, smooth=False))
    for o in ps:
        if not o.parent: o.parent = r
    r.location, r.scale, r.rotation_euler = (0, y, 0), (s,)*3, (0, tilt, 0)
torii(5.0, 1, .025); torii(13.5, 1, -.03); torii(21.5, 1, .02)

# 人形の紙
def hito(c, r):
    vv = [(-.075+.15*i/3, -.010*math.cos(i*2)+.8*(.09*(j/3-.4))**2, -.075+.19*j/3) for j in range(4) for i in range(4)]; ff = [(j*4+i, j*4+i+1, j*4+i+5, j*4+i+4) for j in range(3) for i in range(3)]
    return mesh('hitogata', vv, ff, [[((c+.10+.80*(q % 4)/3)/4, (2-r+.02+.96*(q//4)/3)/3) for q in f] for f in ff], paper)
H = [hito(c, r) for c in range(4) for r in range(3)]
for q in H: q.location = (0, -50, 0)
for q in (-1, 1):
    for _ in range(105):
        z = 3.3*random.random()**.75 + .15; a = random.uniform(math.pi*1.02, math.pi*1.98); r = .186-.008*z
        copy(random.choice(H), (q*(1.62-.05*z)+r*math.cos(a)+.025*z, 5+r*math.sin(a), z), (random.uniform(-.35, .1), random.uniform(-.5, .5), a+math.pi/2), (random.uniform(.8, 1.35),)*3)
for _ in range(60):
    copy(random.choice(H), (random.uniform(-2, 2), 4.92, 2.95+random.uniform(-.09, .09)), (random.uniform(-.3, .1), random.uniform(-.5, .5), 0), (random.uniform(.8, 1.25),)*3)
for _ in range(50):
    x, yy = random.uniform(-1.6, 1.6), random.uniform(-.5, 6)
    copy(random.choice(H), (x, yy, .135), (-math.pi/2+random.uniform(-.1, .1), 0, random.uniform(0, 6.3)))

# 竹
stalk = sweep('stalk', [ring(0, 0, z+dz, .062*(1-z/20)*k, 12) for z in [i*.42 for i in range(34)] for dz, k in ((0, 1), (.012, 1.13), (.03, 1.0))], bam)
stalk.location = (0, -60, 0)
lv, lf, lu = [], [], []
for _ in range(90):
    c = Vector((random.gauss(0, .6), random.gauss(0, .6), random.uniform(3.4, 13))); a = random.uniform(0, 6.3); z = random.uniform(.55, 1.0); d = Vector((math.cos(a), math.sin(a), random.uniform(-.5, .1)))*z; u = Vector((random.gauss(0, .25), random.gauss(0, .25), 1))*z*.95
    k = len(lv); lv += [c-d*.5-u, c+d*.5-u, c+d*.5, c-d*.5]; lf.append((k, k+1, k+2, k+3)); q, r = random.randrange(3), random.randrange(2); lu.append([(q/3, r/2), ((q+1)/3, r/2), ((q+1)/3, (r+1)/2), (q/3, (r+1)/2)])
leaves = mesh('leaves', lv, lf, lu, leafm); leaves.location = (0, -60, 0)
for _ in range(330):
    y = random.uniform(-3, 40); x = random.choice((-1, 1))*(2.15+random.random()**1.5*11)
    rot, sc = (random.gauss(0, .035), random.gauss(0, .045), random.uniform(0, 6.3)), (random.uniform(.7, 1.35),)*2 + (random.uniform(.85, 1.1),)
    copy(stalk, (x, y, -.1), rot, sc)
    copy(leaves, (x, y, -.1), rot)
fl = mesh('fallen', [(-.09, 0, 0), (0, .012, .006), (.09, 0, .002), (0, -.012, .006)], [(0, 1, 2, 3)], mat=dead); fl.location = (0, -60, 0)
for _ in range(1500):
    x, yy = random.gauss(0, 2.2), random.uniform(-3, 12)
    copy(fl, (x, yy, (.125 if abs(x) < 1.05 else hgt(x, yy)+.0)), (random.uniform(-.2, .2), random.uniform(-.2, .2), random.uniform(0, 6.3)), (random.uniform(.6, 1.2),)*3)

# 赤い糸
for _ in range(9):
    a = Vector((-2.4, random.uniform(3, 11), random.uniform(1.2, 3.6))); b = Vector((2.4, random.uniform(3, 11), random.uniform(1.0, 3.6))); sag = random.uniform(.1, .5)
    pts = [a.lerp(b, i/24) - Vector((0, 0, sag*4*(i/24)*(1-i/24))) for i in range(25)]
    sweep('thread', [[(p.x, p.y+.0045*math.cos(t), p.z+.0045*math.sin(t)) for t in (0, 2.1, 4.2)] for p in pts], red)

# 登場人物
def actor(w, loc, turn, use=True):
    with bpy.data.libraries.load(f'{os.environ["WORK"]}/{w}.blend') as (a, b): b.objects = a.objects
    m = mat(w, (0, 0, 0), (0, 0, 0), .65, bump=.5, img=f'{ROOT}/art/tex/{w}_color.jpg', use=True, gain=1.0)
    for o in b.objects:
        if o and o.type == 'MESH': bpy.context.collection.objects.link(o); o.data.materials.clear(); o.data.materials.append(m); o.location, o.rotation_euler = loc, (0, 0, turn)
actor('hero', (-.62, 1.5, .11), math.pi-.12); actor('oni', (.46, 9.0, .11), -.12)
with bpy.data.libraries.load(f'{os.environ["WORK"]}/katana.blend') as (a, b): b.objects = [n for n in a.objects]
e = bpy.data.objects.new('sword', None); bpy.context.collection.objects.link(e)
for o in b.objects:
    if o and o.type == 'MESH': bpy.context.collection.objects.link(o); o.parent = e
e.location, e.rotation_euler = (-.335, 1.37, .87), (math.radians(28), math.radians(158), 0)

light('AREA', (0, 14, 13), (0, 7, 0), 3000, (.80, .93, .95), 14)
light('AREA', (-4, -3, 6), (0, 5, 1.5), 420, (.85, .93, 1), 5)
out = f'{ROOT}/art/preview/scene_ch1.jpg'
bpy.context.scene.cycles.transparent_max_bounces = 48
render(out, (.12, -1.75, 1.22), (.08, 6, 1.92), 31, (1360, 765), int(os.environ.get('SPP', 12)), FOG)
