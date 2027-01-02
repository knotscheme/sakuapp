p='tools/nanashi_make.py'; s=open(p).read()
def r(a,b,c=1):
    global s
    assert s.count(a)==c,(a,s.count(a)); s=s.replace(a,b)
r("(np.abs(pos[:, 0]) < 14) | (c.mean(1) > 118)","(np.abs(pos[:, 0]) < 14)*(pos[:, 2] < 848) | (ndi.map_coordinates(ndi.minimum_filter(im.mean(2), 13), [ys, xs], order=0, mode='nearest') > 128)")
open(p,'w').write(s)
p='tools/nanashi_shape.py'; s=open(p).read()
r("[1.0, 1.03, 1.18, 1.40, 1.50, 1.42, 1.42, 1.72, 2.02, 2.20]","[1.0, 1.03, 1.18, 1.42, 1.54, 1.50, 1.45, 1.72, 2.02, 2.20]")
open(p,'w').write(s)
