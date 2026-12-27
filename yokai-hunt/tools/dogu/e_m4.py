exec(open('/tmp/claude-0/s/610201669388/scratchpad/e_m2.py').read().split("ed('tools/musume_shape.py'")[0])
ed('tools/musume_shape.py',("P[:, 0, 0] = 0; return v, P","P[:, 0, 0] = 0; P[:, -1, 0] = 0; return v, P"),
("c0[0]+7+d*np.sin(ph)*.8","c0[0]-3+d*np.sin(ph)*.8"),("(c0[0]+5)*(1-k)+(cw[0]+6)*k","(c0[0]-1)*(1-k)+(cw[0]+5)*k"))
ed('tools/musume_make.py',("'Fusa': (C[..., 0] > C[..., 1]+8) & (L > 95) | (C.min(2) > 150)","'Fusa': ((C[..., 0] > C[..., 1]+8) & (L > 95) | (C.min(2) > 150)) & (C[..., 2] < C[..., 0]+22)"),
("    if tuck == 'in'","    cut = 288+np.clip(x_-52, 0, 40)*.62+4*lk; a = np.where((c > 33.2) & (x_ < 92), a*(1-ss(v, cut-2, cut+3)), a)\n    if tuck == 'in'"))
