def ed(p,L):
    s=open(p).read()
    for a,b in L: assert s.count(a)==1,(a,s.count(a)); s=s.replace(a,b)
    open(p,'w').write(s)
ed('tools/nanashi_shape.py',[
("def surf():","def surf(only=('torso', 'sleeve')):"),("p['name'].startswith(('torso', 'sleeve')) and not","p['name'].startswith(only) and not"),
("k = tr.query(G.reshape(-1, 3))[0].reshape(n, -1) < off;","k = np.where(((P[:, 2] < 652) & (P[:, 1] < 42) & (np.abs(P[:, 0]) > 80))[:, None], body_.query(G.reshape(-1, 3))[0].reshape(n, -1), tr.query(G.reshape(-1, 3))[0].reshape(n, -1)) < off;"),
("wid, tr, wh, off=4.2, n=72","wid, tr, wh, body_, off=4.2, n=72"),
("14.5, tr, (70, 760), off=","14.5, tr, (70, 760), tb, off="),("    tr = surf(); back =","    tr = surf(); tb = surf(('torso',)); back ="),
("((sg*92, -22, 620), (0, -.8, -.6)), ((sg*92, 12, 617), (0, 0, -1)), ((sg*89, 36, 619), (0, .8, -.4))","((sg*92, -22, 622), (sg*1., -.5, 0)), ((sg*92, 6, 616), (sg*1., 0, 0)), ((sg*89, 32, 619), (sg*.8, .7, 0))"),
])
