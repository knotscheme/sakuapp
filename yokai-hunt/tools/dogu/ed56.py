import os; exec(open(os.environ['S']+'/e70.py').read())
ed('tools/npc5_shape.py',("[(0, 38, 876, 41, 26), (0, 30, 896, 54, 40), (0, 14, 925, 60, 57)","[(0, 40, 878, 26, 14), (0, 36, 888, 42, 27), (0, 27, 902, 54, 43), (0, 14, 925, 60, 57)"),
("s.f+15*np.clip((17-d)/17, 0, 1.6)**2)","s.f+14*np.clip((26-d)/26, 0, 1.5)**2.2)"),
("(sg*4, 50, 1000), (sg*6, 22, 1010), (sg*7, 0, 1016), (sg*8.5, -14, 1017.5)], (7, 7.5, 7.5, 6.5), 4)","(sg*3, 50, 1000), (sg*3.6, 22, 1010), (sg*4.4, 0, 1016), (sg*5.4, -14, 1017.5)], (8, 8.5, 9, 8), 6)"),
("51+2*np.cos(t), 992+13*np.cos(t)) for t in np.linspace(0, 6.283, 20)], 2.6","51+2*np.cos(t), 996+14*np.cos(t)) for t in np.linspace(0, 6.283, 20)], 2.8"),
("return np.where(y > 22, side, np.maximum(side, top))","m = np.clip(.5+(side-top)/28, 0, 1); return np.where(y > 22, side, top+(side-top)*m+7*m*(1-m))"),
("fine, mid, wide = N(900), N(260), N(46)","fine, mid, wide = N(150), N(74), N(22)"),
("l = 24+22*fine+gray*(34+88*band)","l = 26+16*fine+gray*(22+56*band)"))
ed('tools/make_mob.py',("(ear_banto)","") if 0 else ("    if n == 'banto': k2 |= (nmz == 'Head') & (np.abs(pos[:, 0]) > 36) & (pos[:, 1] > -66) & (pos[:, 2] > 905) & (lu < 128)\n","    if n == 'banto': k2 |= (nmz == 'Head') & (np.abs(pos[:, 0]) > 33) & (pos[:, 1] > -66) & (pos[:, 2] > 878) & (lu < 146) & ((pos[:, 2] > 905) & (np.abs(pos[:, 0]) > 37) | (pos[:, 2] < 914)); k2 &= ~((np.abs(pos[:, 0]) > 50) & (np.hypot((pos[:, 1]-10)/15, (pos[:, 2]-921)/20) < 1))\n"),
("a_ = np.where(nmz[k] == 'Hair', 1, ","keep = np.clip((np.maximum(np.abs(nor[k, 0]), nor[k, 1])-.62)/.2, 0, 1)*np.clip((p[:, 1]+16)/16, 0, 1)*np.clip((1000-p[:, 2])/10, 0, 1)*(sk[k] < 16); a_ = np.where(nmz[k] == 'Hair', 1-.8*keep, "),
("(np.abs(p[:, 1]-51) < 3.4) & (p[:, 2] > 978) & (np.hypot(p[:, 0]/15, (p[:, 2]-992)/13) > .93) & (np.hypot(p[:, 0]/15, (p[:, 2]-992)/13) < 1.3)","(np.abs(p[:, 1]-52) < 4) & (p[:, 2] > 996) & (np.abs(p[:, 0]) < 17) & (np.hypot(p[:, 0]/15, (p[:, 2]-996)/14) > .97)"))
