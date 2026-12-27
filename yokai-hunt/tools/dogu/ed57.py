import os; exec(open(os.environ['S']+'/e70.py').read())
ed('tools/make_mob.py',("*np.clip((1000-p[:, 2])/10, 0, 1)*(sk[k] < 16); ","*np.clip((1000-p[:, 2])/10, 0, 1); hk = nmz[k] == 'Hair'; col[k[hk]] = np.minimum(col[k[hk]].mean(1, keepdims=True), 118)*np.array([.97, 1., 1.02]); "),
("(pos[:, 1] > -34) & (np.abs(pos[:, 0]) > 24) | (nmz == 'Body') & (pos[:, 2] > 856)","(pos[:, 1] > -34) & ((np.abs(pos[:, 0]) > 24) | (pos[:, 1] > 20)) | (nmz == 'Body') & (pos[:, 2] > 856)"),
("*.94*(~ear))","*.94*(~ear)*(p[:, 2] > 890))"))
