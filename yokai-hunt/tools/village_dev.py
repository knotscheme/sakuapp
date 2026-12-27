# 里の西の小路の奥「開発者の家」。庭先に、書きかけの図面を広げた机と、刀掛け、点りの試し灯籠。rbx_village.py の中で読む
DEV = (-14.8, -11.2); DR = 3.7; DLANE = 1.15
def dev_kits():
    # 机：低い文机に、巻いた図面・本・硯・行灯
    pk = [P_((0, y, .44), (1.5, .215, .05), .006, along=0) for y in (-.22, 0, .22)]+[P_((q*.64, 0, .21), (.07, .56, .42), .008) for q in (-1, 1)]+[P_((0, .20, .16), (1.24, .04, .08), .005, along=0)]
    mo = ware([box((-.10, -.04, .47), (.66, .46, .006), 'plank', 0, (0, 0, .06))], 'kami')
    for x, y, a, n in ((-.52, .12, .3, 4), (.52, -.12, -.2, 5)):
        for i in range(n): mo += ware([box((x+random.gauss(0, .012), y, .49+i*.045), (.24, .32, .04), 'plank', .004, (0, 0, a+random.gauss(0, .12)))], ('ai', 'beni', 'miso', 'urushi', 'kon')[i % 5] if 'kon' in WARE else ('ai', 'beni', 'miso', 'urushi')[i % 4])+ware([box((x, y, .49+i*.045), (.225, .33, .03), 'plank', 0, (0, 0, a))], 'kome')
    for i in range(7): mo += ware(rod_((.86+.09*(i % 3), .10+.10*(i//3), .02), (.88+.10*(i % 3), .14+.10*(i//3), .62+.05*(i % 2)), .036, .036, 9), 'kami' if i % 3 else 'kome')
    mo += ware([lathe(((0, .20), (.34, .24), (.36, .22)), 14, 'plank', 1, 1, 1.)], 'kago'); mo[-1].location = (.95, .2, 0)
    mo += ware([box((.16, .14, .485), (.12, .17, .03), 'plank', .006)], 'sumi')+ware(rod_((-.16, .10, .485), (.02, .16, .485), .007, .004, 5), 'miso')
    kit('DevDai', plank=pk, mono=mo)
    # 図面の板：からくりの絵を留めた、背の高い衝立
    bd = [P_((q*1.0, 0, .95), (.09, .09, 1.9), .01) for q in (-1, 1)]+[P_((0, .02, .55+i*.24), (1.95, .03, .235), .004, along=0) for i in range(6)]+[P_((q*1.0, 0, .05), (.12, .62, .10), .01, along=1) for q in (-1, 1)]
    pa = []
    for x, z, w, h, r in ((-.55, 1.35, .62, .80, .03), (.18, 1.48, .52, .52, -.05), (.62, 1.12, .44, .62, .04), (.10, .86, .50, .36, .02), (-.52, .74, .46, .28, -.04)):
        pa += ware([box((x, -.012, z), (w, .006, h), 'plank', 0, (0, r, 0))], 'kami')
        for a in range(3):      # 図面の輪と線
            c = (x+random.uniform(-.1, .1)*w, z+random.uniform(-.25, .25)*h); q = random.uniform(.05, .13)
            pa += ware([mesh('dw', [(c[0]+(q+d)*math.cos(t), -.020, c[1]+(q+d)*math.sin(t)) for d in (0, .010) for t in np.arange(20)*math.pi/10], [(j, (j+1) % 20, (j+1) % 20+20, j+20) for j in range(20)]+[(j+20, (j+1) % 20+20, (j+1) % 20, j) for j in range(20)], mat=M('mono'))], 'ai')
        for a in range(4): pa += ware([box((x, -.019, z-h*.38+a*.05), (w*random.uniform(.4, .8), .003, .008), 'plank', 0, (0, r, 0))], 'sumi')
        pa += ware([box((x, -.022, z+h*.45), (.025, .02, .025), 'plank', 0)], 'beni')
    kit('DevIta', plank=bd, mono=pa)
    # 刀掛け：黒漆の一本掛け。刀は画面側が置く
    kk = [box((0, 0, .50), (1.05, .34, .07), 'kurot', .01, sc=.8), box((0, 0, .24), (.80, .26, .46), 'kurot', .012, sc=.8)]+[box((q*.38, 0, .76), (.06, .10, .50), 'kurot', .008, sc=.8) for q in (-1, 1)]+[box((q*.38, -.09*s_, 1.04), (.05, .035, .10), 'kurot', .005, sc=.8) for q in (-1, 1) for s_ in (-1, 1)]+[box((q*.38, 0, .985), (.05, .20, .05), 'kurot', .005, sc=.8) for q in (-1, 1)]
    kit('DevKake', kurot=kk)
def dev_place():
    X, Y = DEV; s0 = random.getstate(); random.seed(23)
    home('Machi', X-5.0, Y, 90); lamp(X-2.3, Y+1.9, 2.42, 0, 1, .9)
    put('DevIta', X-1.2, Y+3.1, 0, 28); solid(X-1.2, Y+3.1, 28, 2.1, .4, 2); put('DevDai', X-.6, Y+2.15, 0, 20); solid(X-.6, Y+2.15, 20, 1.7, .8, .8)
    put('DevKake', X-1.5, Y-2.2, 0, 128); solid(X-1.5, Y-2.2, 128, 1.1, .5, 1.2)
    LIT.append((round(X-.9, 2), round(Y+1.7, 2), 1.5, 13, 1.5)); LIT.append((round(X-1.0, 2), round(Y-1.7, 2), 1.7, 12, 1.5)); LIT.append((X+1.6, Y, 2.8, 20, 1.2))
    put('Toro', X+2.2, Y-2.7, -.03, 30, 0, .95); solid(X+2.2, Y-2.7, 0, .6, .6, 2); LIT.append((X+2.2, round(Y-2.7, 2), 1.3, 10, 1.))
    put('Hachi', X-2.0, Y-3.2, 0, 30); put('Hachi', X+1.0, Y+3.3, 0, 80); put('Tawara', X+2.6, Y+2.6, 0, 60); solid(X+2.6, Y+2.6, 60, 1., 1.6, 1.2)
    for x in np.arange(X-1.6, -2.6, .8):      # 小路の敷石
        i = random.randrange(3); random.random() > .1 and put(f'Slab{i}', x+random.uniform(-.05, .05), Y+random.uniform(-.12, .12), -.05+random.uniform(-.015, .015), 90+random.gauss(0, 6), random.gauss(0, 1))
    g = [(-7.0, round(Y+1.45*(i/4*2-1), 2), round(2.9+.3*(i/4*2-1)**2, 2)) for i in range(5)]; RROPE.append(g); [lamp(*p[:2], p[2]-.03, 0, 1, .74) for p in g[1:-1]]
    random.setstate(s0)
