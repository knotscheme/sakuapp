import os; exec(open(os.environ['S']+'/e70.py').read())
ed('tools/npc5_shape.py',("[24, 14, 2, -26, -42, -50, -58, -74]","[24, 14, 2, -26, -49, -58, -64, -76]"))
ed('tools/make_mob.py',("; col[k] = np.median(col[b_], 0)*(.86+.28*np.clip((lu-lu.min())/160, 0, 1))","; a_ = np.clip((pos[k, 2]-812)/34, 0, 1)[:, None]; col[k] = col[k]*(1-a_)+a_*np.median(col[b_], 0)*(.86+.28*np.clip((lu-lu.min())/160, 0, 1))"),
("(nmz == 'Body') & (pos[:, 2] > 826) & (pos[:, 1] > -34)","(nmz == 'Body') & (pos[:, 2] > 812) & (pos[:, 1] > -34)"))
